import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/data.dart';
import '../core/entities.dart';
import '../core/game.dart';
import '../core/gfx.dart';
import '../core/math.dart';
import '../core/wolf_data.dart';
import '../core/particles.dart';
import '../core/world.dart';
import 'crosshair.dart';
import 'ground.dart';
import 'ground_cache.dart';
import 'render_scale.dart';
import 'sentry_painter.dart';
import 'special_painter.dart';
import 'special2_painter.dart';
import 'sprites.dart';
import 'mecha_art.dart';
import '../core/special2_data.dart';

final Map<String, TextPainter> _tpCache = {};

TextPainter cachedText(String text, int color, double size, {FontWeight weight = FontWeight.w800}) {
  final key = '$text|$color|${size.round()}|${weight.value}';
  var tp = _tpCache[key];
  if (tp == null) {
    if (_tpCache.length > 400) _tpCache.clear();
    tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Color(color),
          fontSize: size,
          fontWeight: weight,
          fontFamilyFallback: const ['Yu Gothic', 'Meiryo', 'Hiragino Sans', 'Noto Sans CJK JP', 'sans-serif'],
          shadows: const [Shadow(color: Color(0xFF000000), blurRadius: 3, offset: Offset(1, 1))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    _tpCache[key] = tp;
  }
  return tp;
}

class GamePainter extends CustomPainter {
  final Game g;
  final ValueNotifier<Offset> mouse;
  GamePainter(this.g, Listenable repaint, this.mouse) : super(repaint: repaint);

  /// Never zooms out far enough to show space beyond the map edges.
  static double zoomFor(Size s, [double worldW = 0, double worldH = 0]) {
    var z = (s.height / 820).clamp(0.7, 1.5).toDouble();
    if (worldW > 0) z = math.max(z, math.max(s.width / worldW, s.height / worldH) * 1.02);
    return z;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Scene (optionally at reduced resolution, see Gfx.p.renderScale), then the cursor at native resolution.
    RenderScaler.paint(canvas, size, _scene);
    _drawCursor(canvas, size);
  }

  void _scene(Canvas canvas, Size size) {
    final zoom = zoomFor(size, g.world.w, g.world.h);
    final w = g.world;
    final m = w.map;
    final camX = g.camX + g.shakeX, camY = g.camY + g.shakeY;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(zoom);
    canvas.translate(-camX, -camY);
    final view = Rect.fromCenter(center: Offset(camX, camY), width: size.width / zoom + Gfx.p.cullMargin, height: size.height / zoom + Gfx.p.cullMargin);

    drawGroundFast(canvas, m, view, g.clock, zoom);
    _drawRooms(canvas, w, view, g.clock);

    final wallDef = kWalls[m.wallStyle];
    for (final s in w.walls) {
      if (s.x > view.right || s.x + s.w < view.left || s.y > view.bottom || s.y + s.h < view.top) continue;
      drawWall(canvas, wallDef, s, view);
    }
    for (var i = 0; i < w.obstacles.length; i++) {
      final o = w.obstacles[i];
      if (o.dead || !view.inflate(40).contains(Offset(o.x, o.y))) continue;
      canvas.save();
      canvas.translate(o.x, o.y);
      drawObstacle(canvas, o.d, o.r, hpFrac: o.d.hp > 0 ? o.hp / o.d.hp : 1, t: g.clock, seed: o.def * 7 + i);
      canvas.restore();
    }

    if (g.isWolf) _drawWolfLayer(canvas, view);
    if (g.isSpecial) drawSpecialLayer(canvas, g, view);
    _drawArsenalLayer(canvas, view);

    // burning ground
    for (final f in g.fires) {
      final a = math.min(1.0, f.ttl / 1.2);
      glow(canvas, f.x, f.y, f.r * (1.5 + 0.12 * math.sin(g.clock * 9 + f.x)), 0xFFFF6A1A, alpha: 0.8 * a);
      canvas.drawCircle(Offset(f.x, f.y), f.r * 0.7, strokeP(withAlpha(0xFFFFC040, 0.5 * a), 2));
    }
    // gas clouds
    for (final c in g.clouds) {
      final a = math.min(1.0, c.ttl / 1.2);
      canvas.drawCircle(Offset(c.x, c.y), c.r, fillP(withAlpha(0xFF6FBF3A, 0.22 * a)));
      canvas.drawCircle(Offset(c.x, c.y), c.r * (0.9 + 0.05 * math.sin(g.clock * 5)), strokeP(withAlpha(0xFF9AE04A, 0.5 * a), 2));
    }

    // pickups
    for (final k in g.pickups) {
      if (!view.contains(Offset(k.x, k.y))) continue;
      if (k.ttl < 4 && (k.ttl * 6).floor().isEven) continue;
      canvas.save();
      canvas.translate(k.x, k.y + math.sin(k.bob) * 2.5);
      drawPickup(canvas, k.kind, k.bob);
      canvas.restore();
    }

    // revive rings for downed allies
    for (final a in g.allies) {
      if (a.downed) {
        final r = Rect.fromCircle(center: Offset(a.x, a.y), radius: 26);
        canvas.drawCircle(Offset(a.x, a.y), 26, strokeP(withAlpha(0xFF9CFFB0, 0.3 + 0.2 * math.sin(g.clock * 4)), 2));
        if (a.reviveProg > 0) canvas.drawArc(r, -kPi / 2, a.reviveProg * kTau, false, strokeP(0xFF9CFFB0, 4));
      }
    }

    // round 9: sentries (Survival) and the placement ghost
    drawSentries(canvas, g, view);
    drawSentryGhost(canvas, g);

    // zombies
    for (final z in g.zombies) {
      if (!(z.d.boss ? view.inflate(600) : view).contains(Offset(z.x, z.y))) continue; // colossal bosses stay drawn while partly on screen
      canvas.save();
      canvas.translate(z.x, z.y);
      if (z.d.boss && z.d.acc >= 27 && z.d.acc <= 40) {
        // Mecha Onslaught boss mechs (acc 27..40 = map 0..13)
        drawMechaBossArt(canvas, z.d.acc - 27,
            angle: z.face,
            walk: z.walkT,
            flash: z.hitFlash,
            t: g.clock,
            burning: z.burnT > 0,
            rise: z.spawnT > 0 ? z.spawnT / 0.7 : 0,
            size: z.scale,
            radius: z.d.radius,
            hp: z.maxHp > 0 ? z.hp / z.maxHp : 1.0);
      } else {
        drawZombie(canvas, z.d,
            angle: z.face,
            walk: z.walkT,
            flash: z.hitFlash,
            swing: z.swing,
            rise: z.spawnT > 0 ? z.spawnT / 0.7 : 0,
            charge: z.chargeTele > 0 ? 1 : 0,
            t: g.clock,
            burning: z.burnT > 0,
            asleep: !z.awake,
            size: z.scale);
      }
      canvas.restore();
      if (z.hp < z.maxHp && z.spawnT <= 0) {
        final bw = z.r * 2.4;
        final frac = clampD(z.hp / z.maxHp, 0, 1);
        final top = z.y - z.r - 9;
        canvas.drawRect(Rect.fromLTWH(z.x - bw / 2, top, bw, 3.5), fillP(0xAA000000));
        canvas.drawRect(Rect.fromLTWH(z.x - bw / 2, top, bw * frac, 3.5), fillP(z.d.boss ? 0xFFFF5A5A : 0xFF9AE04A));
      }
    }

    if (g.isSpecial) drawSpecialUnits(canvas, g, view);
    final hideBodies = g.isSpecial && g.sp != null && (g.sp!.kind == 6 || (g.sp!.kind == 8 && kMechaLoadouts[g.sp!.loadout.clamp(0, kMechaLoadouts.length - 1).toInt()].isMech));

    // allies
    for (final a in g.allies) {
      if (hideBodies || (g.isSpecial && isEscortTank(g, a)) || !view.contains(Offset(a.x, a.y))) continue;
      canvas.save();
      canvas.translate(a.x, a.y);
      drawAvatar(canvas, a.def,
          angle: a.face, walk: a.walkT, weapon: a.weapon, downed: a.downed, flash: a.hitFlash, swing: a.swingT / 0.22, swingDir: a.swingDir);
      canvas.restore();
      if (!a.downed) {
        final frac = clampD(a.hp / a.maxHp, 0, 1);
        canvas.drawRect(Rect.fromLTWH(a.x - 14, a.y - 24, 28, 3.5), fillP(0xAA000000));
        canvas.drawRect(Rect.fromLTWH(a.x - 14, a.y - 24, 28 * frac, 3.5), fillP(0xFF6AC8FF));
      }
      final tp = cachedText(a.def.kanji, 0xCCFFFFFF, 10);
      tp.paint(canvas, Offset(a.x - tp.width / 2, a.y - 38));
    }

    // player
    final p = g.player;
    if (p.rageT > 0) glow(canvas, p.x, p.y, 34, 0xFFFF4A2A, alpha: 0.7);
    if (p.hasteT > 0) glow(canvas, p.x, p.y, 30, 0xFF6AC8FF, alpha: 0.5);
    // laser sight
    final sx = p.x + math.cos(p.face) * 30, sy = p.y + math.sin(p.face) * 30;
    canvas.drawLine(Offset(sx, sy), Offset(sx + math.cos(p.face) * 90, sy + math.sin(p.face) * 90), strokeP(0x22FFE08A, 1.5));
    if (!hideBodies) {
      canvas.save();
      canvas.translate(p.x, p.y);
      if (g.mechT > 0) drawMechSuit(canvas, angle: p.face, t: g.clock, rocket: g.mechKind == 1, fade: g.mechT < 5 ? (g.clock * 8 % 1.0 < 0.5 ? 1.0 : 0.4) : 1.0);
      drawAvatar(canvas, p.def,
          angle: p.face, walk: p.walkT, weapon: p.weaponId, flash: p.hitFlash, shield: p.shieldT > 0, swing: p.swingT / 0.22, swingDir: p.swingDir);
      canvas.restore();
    }
    glow(canvas, p.x, p.y - 22, 6, 0xFFFFE08A, alpha: 0.6);
    if (p.blocking && !(g.isSpecial && g.sp != null && g.sp!.kind == 3)) {
      canvas.drawArc(Rect.fromCircle(center: Offset(p.x, p.y), radius: 34), p.face - 1.35, 2.7, false, strokeP(withAlpha(0xFFFFE08A, 0.55 + 0.25 * math.sin(g.clock * 12)), 5));
      canvas.drawArc(Rect.fromCircle(center: Offset(p.x, p.y), radius: 40), p.face - 1.1, 2.2, false, strokeP(0x44FFFFFF, 2));
    }
    if (p.iaiCharge > 0) {
      final f = clampD(p.iaiCharge / 0.6, 0, 1);
      glow(canvas, p.x, p.y, 20 + 26 * f, 0xFFBFE9FF, alpha: 0.25 + 0.4 * f);
      canvas.drawArc(Rect.fromCircle(center: Offset(p.x, p.y), radius: 26), -kPi / 2, f * kTau, false, strokeP(f >= 1 ? 0xFFFFFFFF : 0xFFBFE9FF, 3));
    }
    if (p.iaiFlash > 0) glow(canvas, p.x, p.y, 60, 0xFFFFFFFF, alpha: p.iaiFlash / 0.3);
    final carried = g.wolf?.carried;
    if (carried != null) _drawFlag(canvas, p.x - math.cos(p.face) * 14, p.y - math.sin(p.face) * 14 - 6, 0xFFFFFFFF, 0.8, 1);

    // bullets
    for (final b in g.bullets) {
      final t = b.maxLife > 0 ? clampD(1 - b.life / b.maxLife, 0, 1) : 0.0;
      final h = b.lob && !b.landed ? math.sin(kPi * t) * 46 : 0.0;
      drawBullet(canvas, b.style, b.color, b.size, b.vx, b.vy, b.px, b.py, b.x, b.y, t: t, h: h, landed: b.landed, clock: g.clock);
    }

    // particles
    for (final pt in g.particles.items) {
      if (pt.x < view.left || pt.x > view.right || pt.y < view.top || pt.y > view.bottom) continue;
      final t = pt.t;
      final col = mixColor(pt.c0, pt.c1, t);
      final sz = lerpD(pt.s0, pt.s1, t);
      switch (pt.kind) {
        case 0:
          if (Gfx.p.particleHalo) canvas.drawCircle(Offset(pt.x, pt.y), sz * 1.7, fillP(withAlpha(col, ((col >> 24) & 0xFF) / 255 * 0.3)));
          canvas.drawCircle(Offset(pt.x, pt.y), sz, fillP(col));
          break;
        case 1:
        case 5:
          canvas.drawCircle(Offset(pt.x, pt.y), sz, fillP(col));
          break;
        case 2:
          canvas.drawLine(Offset(pt.x, pt.y), Offset(pt.x - math.cos(pt.rot) * sz, pt.y - math.sin(pt.rot) * sz), strokeP(col, 2));
          break;
        case 3:
          canvas.drawCircle(Offset(pt.x, pt.y), sz, strokeP(col, 3 * (1 - t) + 1));
          break;
        case 6:
          canvas.drawArc(Rect.fromCircle(center: Offset(pt.x, pt.y), radius: sz), pt.rot - 0.9, 1.8, false, strokeP(col, 8 * (1 - t) + 2));
          break;
        default:
          drawPetal(canvas, pt.x, pt.y, sz, pt.rot, col);
      }
    }

    // floating numbers
    var floatsDrawn = 0;
    for (final f in g.floats) {
      if (++floatsDrawn > Gfx.p.maxFloats) break;
      final a = clampD(f.life / f.maxLife * 1.6, 0, 1);
      final tp = cachedText(f.text, withAlpha(f.color, a), f.size);
      tp.paint(canvas, Offset(f.x - tp.width / 2, f.y - tp.height / 2));
    }

    // ping marker
    if (g.pingT > 0) {
      final pulse = (g.clock * 1.4) % 1;
      canvas.drawCircle(Offset(g.pingX, g.pingY), 14 + pulse * 40, strokeP(withAlpha(0xFFFFE08A, 1 - pulse), 3));
      drawBlossom(canvas, g.pingX, g.pingY, 12, 0xFFFFC2D1, rot: g.clock * 2);
      final tp = cachedText('集合', 0xFFFFE08A, 13);
      tp.paint(canvas, Offset(g.pingX - tp.width / 2, g.pingY - 34));
    }
    canvas.restore();

    // ───── screen-space ─────
    final rect = Offset.zero & size;
    final pc = Offset(size.width / 2 + (p.x - g.camX) * zoom, size.height / 2 + (p.y - g.camY) * zoom);
    final dawn = g.wolf?.def.kind == WolfKind.dawn;
    if (g.isCampaign || dawn) _drawDarkness(canvas, size, zoom);
    if (m.night > 0 && !g.isCampaign && !dawn) {
      final sh = RadialGradient(colors: [const Color(0x00000000), Color.fromARGB((m.night * 215).round(), 8, 10, 34)], stops: const [0.2, 1.0])
          .createShader(Rect.fromCircle(center: pc, radius: size.height * 0.85));
      canvas.drawRect(rect, Paint()..shader = sh);
    }
    if (Gfx.p.vignette) {
      final vg = RadialGradient(colors: const [Color(0x00000000), Color(0x55100008)], stops: const [0.55, 1.0])
          .createShader(Rect.fromCircle(center: rect.center, radius: size.longestSide * 0.62));
      canvas.drawRect(rect, Paint()..shader = vg);
    }
    if (g.hurtFlash > 0) {
      if (Gfx.p.softOverlays) {
        final hf = RadialGradient(colors: [const Color(0x00FF0000), Color.fromARGB((g.hurtFlash * 140).round(), 200, 20, 30)], stops: const [0.5, 1.0])
            .createShader(Rect.fromCircle(center: rect.center, radius: size.longestSide * 0.6));
        canvas.drawRect(rect, Paint()..shader = hf);
      } else {
        canvas.drawRect(rect, Paint()..color = Color.fromARGB((g.hurtFlash * 60).round().clamp(0, 255).toInt(), 200, 20, 30));
      }
    }
    if (g.player.rageT > 0) {
      canvas.drawRect(rect, Paint()..color = const Color(0x14FF3A1A));
    }

    if (g.flashT > 0) canvas.drawRect(rect, Paint()..color = Color.fromARGB((g.flashT.clamp(0.0, 1.0) * 255).round(), 255, 255, 255));
    _drawObjectiveArrow(canvas, size, zoom, pc);

  }

  /// Crosshair and reload ring, always drawn at native resolution on top of the scene.
  void _drawCursor(Canvas canvas, Size size) {
    final p = g.player;
    if (g.phase == Phase.playing) {
      final mp = mouse.value;
      // bigger reticle whose colours follow the map / level theme (dark reticle on bright maps, bright on dark maps)
      final bright = mapBrightness(g.world.map, campaign: g.isCampaign);
      drawCrosshair(canvas, mp, bright, spin: g.clock * 1.5);
      if (p.reloadT > 0) {
        final total = p.weapon.reload * p.reloadMul;
        canvas.drawArc(Rect.fromCircle(center: mp, radius: 23), -kPi / 2, (1 - p.reloadT / total) * kTau, false, strokeP(bright >= 0.5 ? 0xFF0B3A8A : 0xFF9FD3FF, 3.5));
      }
    }
  }

  /// Campaign darkness: the whole screen is dark except around flashlights carried by the player and the allies.
  void _drawDarkness(Canvas canvas, Size size, double zoom) {
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());
    canvas.drawRect(rect, Paint()..color = const Color(0xEC04050E));
    final clear = Paint()..blendMode = BlendMode.dstOut;
    final MaskFilter? blur = Gfx.p.darkness >= 2 ? MaskFilter.blur(BlurStyle.normal, 16 * zoom) : null; // blur is the costly part
    const white = Color(0xFFFFFFFF);
    void light(double wx, double wy, double ang, double cone, double reach, double ambient) {
      final c = Offset(size.width / 2 + (wx - g.camX) * zoom, size.height / 2 + (wy - g.camY) * zoom);
      final far = math.max(reach, ambient) * zoom + 40;
      if (c.dx < -far || c.dx > size.width + far || c.dy < -far || c.dy > size.height + far) return;
      // soft ambient glow around the carrier
      clear.maskFilter = null;
      clear.shader = RadialGradient(colors: const [white, white, Color(0x00FFFFFF)], stops: const [0.0, 0.45, 1.0])
          .createShader(Rect.fromCircle(center: c, radius: ambient * zoom));
      canvas.drawCircle(c, ambient * zoom, clear);
      // flashlight beam
      if (reach > 0) {
        final r = reach * zoom;
        final path = Path()
          ..moveTo(c.dx, c.dy)
          ..arcTo(Rect.fromCircle(center: c, radius: r), ang - cone, cone * 2, false)
          ..close();
        clear.maskFilter = blur;
        clear.shader = RadialGradient(colors: const [white, Color(0xDDFFFFFF), Color(0x00FFFFFF)], stops: const [0.0, 0.6, 1.0])
            .createShader(Rect.fromCircle(center: c, radius: r));
        canvas.drawPath(path, clear);
        clear.maskFilter = null;
      }
    }

    final p = g.player;
    if (g.wolf?.def.kind == WolfKind.dawn) {
      light(p.x, p.y, 0, 0, 0, 110 + 280 * g.wolfLightFrac + 6 * math.sin(g.clock * 7));
    } else {
      light(p.x, p.y, p.face, 0.5, 540, 150);
    }
    for (final a in g.allies) {
      if (a.downed) {
        light(a.x, a.y, 0, 0, 0, 60);
      } else {
        if (Gfx.p.darkness == 0) {
          light(a.x, a.y, 0, 0, 0, 150); // lowest preset: a soft ambient pool instead of a beam
        } else {
          light(a.x, a.y, a.face, 0.42, 400, 105);
        }
      }
    }
    // the safe room stays softly lit so the goal is readable once you arrive
    final w = g.world;
    if (w.hasSafeRoom) {
      final c = Offset(size.width / 2 + (w.safeCx - g.camX) * zoom, size.height / 2 + (w.safeCy - g.camY) * zoom);
      clear.maskFilter = null;
      clear.shader = RadialGradient(colors: const [Color(0xCCFFFFFF), Color(0x00FFFFFF)]).createShader(Rect.fromCircle(center: c, radius: 300 * zoom));
      canvas.drawCircle(c, 300 * zoom, clear);
    }
    canvas.restore();
  }

  /// Floors of the start room and the glowing safe room (campaign).
  void _drawRooms(Canvas canvas, World w, Rect view, double t) {
    if (w.hasStartRoom) {
      final r = Rect.fromLTRB(w.startX0 + 18, w.startY0 + 18, w.startX1 - 18, w.startY1 - 18);
      if (r.overlaps(view)) {
        canvas.drawRect(r, fillP(0x33FFE3EA));
        for (var y = r.top; y < r.bottom; y += 64) {
          canvas.drawLine(Offset(r.left, y), Offset(r.right, y), strokeP(0x22FFFFFF, 1.5));
        }
        final tp = cachedText('出発', 0x55FFFFFF, 48);
        tp.paint(canvas, Offset(r.center.dx - tp.width / 2, r.center.dy - tp.height / 2));
      }
    }
    if (w.hasSafeRoom) {
      final r = Rect.fromLTRB(w.safeX0, w.safeY0, w.safeX1, w.safeY1);
      if (r.inflate(300).overlaps(view)) {
        final pulse = 0.5 + 0.5 * math.sin(t * 2.4);
        canvas.drawRect(r, fillP(0x4466E08A));
        glow(canvas, r.center.dx, r.center.dy, 260, 0xFF9CFFB0, alpha: 0.35 + 0.2 * pulse);
        canvas.drawRect(r.deflate(8), strokeP(withAlpha(0xFF9CFFB0, 0.4 + 0.4 * pulse), 5));
        for (var i = 0; i < 8; i++) {
          final a = t * 0.3 + i * kTau / 8;
          drawBlossom(canvas, r.center.dx + math.cos(a) * 150, r.center.dy + math.sin(a) * 120, 14, 0xAAFFC2D1, rot: a);
        }
        final tp = cachedText('安全', 0x88FFFFFF, 84);
        tp.paint(canvas, Offset(r.center.dx - tp.width / 2, r.center.dy - tp.height / 2));
        final sub = cachedText('SAFE ROOM', 0xAACFFFE0, 20);
        sub.paint(canvas, Offset(r.center.dx - sub.width / 2, r.center.dy + 52));
        // doorway beacon
        glow(canvas, w.safeX0 - 40, w.safeDoorY, 70 + 12 * pulse, 0xFF9CFFB0, alpha: 0.6);
      }
    }
  }

  // ───────── mines, Plague Bell telegraphs, marked survivors ─────────
  void _drawArsenalLayer(Canvas canvas, Rect view) {
    final t = g.clock;
    for (final m in g.mines) {
      if (!view.inflate(40).contains(Offset(m.x, m.y))) continue;
      canvas.drawCircle(Offset(m.x, m.y + 2), 11, fillP(0x44000000));
      canvas.drawCircle(Offset(m.x, m.y), 9, fillP(0xFF3A3F2A));
      canvas.drawCircle(Offset(m.x, m.y), 9, strokeP(0xFFB0B8A0, 1.4));
      canvas.drawLine(Offset(m.x - 6, m.y), Offset(m.x + 6, m.y), strokeP(0xFF22262E, 1.4));
      canvas.drawLine(Offset(m.x, m.y - 6), Offset(m.x, m.y + 6), strokeP(0xFF22262E, 1.4));
      if (m.armed) {
        final on = (t * 3).floor().isEven;
        canvas.drawCircle(Offset(m.x, m.y), 2.6, fillP(on ? 0xFFFF3A3A : 0xFF6A1A1A));
        if (on) glow(canvas, m.x, m.y, 12, 0xFFFF3A3A, alpha: 0.5);
      } else {
        canvas.drawArc(Rect.fromCircle(center: Offset(m.x, m.y), radius: 13), -kPi / 2, (1 - m.armT.clamp(0.0, 1.0)) * kTau, false, strokeP(0xFFFFE08A, 2));
      }
    }
    for (final z in g.zombies) {
      if (z.dead || z.def != kBellDef) continue;
      if (!view.inflate(kBellBlastR).contains(Offset(z.x, z.y))) continue;
      if (z.fuse > 0) {
        final f = (z.fuse / kBellFuse).clamp(0.0, 1.0);
        final pulse = 0.5 + 0.5 * math.sin(t * (6 + 14 * f));
        canvas.drawCircle(Offset(z.x, z.y), kBellBlastR, fillP(withAlpha(0xFFFF3A3A, 0.05 + 0.12 * f * pulse)));
        canvas.drawCircle(Offset(z.x, z.y), kBellBlastR, strokeP(withAlpha(0xFFFF5A3A, 0.35 + 0.4 * f), 2.5));
        canvas.drawArc(Rect.fromCircle(center: Offset(z.x, z.y), radius: z.r + 14), -kPi / 2, f * kTau, false, strokeP(0xFFFFE08A, 4));
      }
      if (z.windT > 0) {
        final a = z.face;
        final path = Path()
          ..moveTo(z.x, z.y)
          ..arcTo(Rect.fromCircle(center: Offset(z.x, z.y), radius: kBellBreathRange), a - 0.5, 1.0, false)
          ..close();
        canvas.drawPath(path, fillP(withAlpha(0xFF8AE04A, 0.12 + 0.12 * math.sin(t * 20))));
      }
    }
    // survivors marked by a Plague Bell: a pulsing red mark until their horde is gone
    final fighters = <Fighter>[g.player, ...g.allies];
    for (final f in fighters) {
      if (f.downed || !g.isMarked(f)) continue;
      final r = f.r + 12 + 3 * math.sin(t * 8);
      canvas.drawCircle(Offset(f.x, f.y), r, strokeP(0xCCFF3A3A, 2.5));
      final tp = cachedText('鐘', 0xFFFF6A6A, 16);
      tp.paint(canvas, Offset(f.x - tp.width / 2, f.y - f.r - 36));
    }
  }

  // ───────── Lone Wolf world layer ─────────
  void _drawTorii(Canvas canvas, double x, double y, double sc, int color, bool lit) {
    if (lit) glow(canvas, x, y - 30 * sc, 70 * sc, color, alpha: 0.28 + 0.1 * math.sin(g.clock * 3));
    final dark = mixColor(color, 0xFF000000, 0.45);
    canvas.drawOval(Rect.fromCenter(center: Offset(x, y + 4 * sc), width: 86 * sc, height: 16 * sc), fillP(0x44000000));
    for (final dx in [-30.0, 30.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + dx * sc - 5 * sc, y - 66 * sc, 10 * sc, 70 * sc), Radius.circular(2 * sc)), fillP(color));
      canvas.drawRect(Rect.fromLTWH(x + dx * sc - 3 * sc, y - 66 * sc, 3 * sc, 70 * sc), fillP(withAlpha(0xFFFFFFFF, 0.18)));
    }
    canvas.drawRect(Rect.fromLTWH(x - 46 * sc, y - 56 * sc, 92 * sc, 8 * sc), fillP(color));
    canvas.drawPath(
        Path()
          ..moveTo(x - 54 * sc, y - 72 * sc)
          ..lineTo(x + 54 * sc, y - 72 * sc)
          ..lineTo(x + 46 * sc, y - 62 * sc)
          ..lineTo(x - 46 * sc, y - 62 * sc)
          ..close(),
        fillP(dark));
  }

  void _drawFlag(Canvas canvas, double x, double y, int color, double sc, double wave) {
    canvas.drawLine(Offset(x, y + 18 * sc), Offset(x, y - 40 * sc), strokeP(0xFF4A3220, 3 * sc));
    final sway = math.sin(g.clock * 5 + x * 0.01) * 3 * sc * wave;
    canvas.drawPath(
        Path()
          ..moveTo(x, y - 40 * sc)
          ..quadraticBezierTo(x + 14 * sc, y - 42 * sc + sway, x + 28 * sc, y - 36 * sc + sway)
          ..lineTo(x + 28 * sc, y - 18 * sc + sway)
          ..quadraticBezierTo(x + 14 * sc, y - 22 * sc + sway, x, y - 20 * sc)
          ..close(),
        fillP(color));
    canvas.drawCircle(Offset(x, y - 41 * sc), 2.4 * sc, fillP(0xFFD4A94A));
  }

  void _hpBar(Canvas canvas, double x, double y, double wd, double frac, int color) {
    canvas.drawRect(Rect.fromLTWH(x - wd / 2, y, wd, 5), fillP(0xAA000000));
    canvas.drawRect(Rect.fromLTWH(x - wd / 2, y, wd * clampD(frac, 0, 1), 5), fillP(color));
  }

  void _drawWolfLayer(Canvas canvas, Rect view) {
    final st = g.wolf;
    if (st == null) return;
    final w = g.world;
    final t = g.clock;
    if (w.hasTerritory) {
      final r = Rect.fromLTRB(w.terrX0, w.terrY0, w.terrX1, w.terrY1);
      canvas.drawRect(r, fillP(0x1CFFE08A));
      canvas.drawRect(r.deflate(6), strokeP(withAlpha(0xFFFFE08A, 0.35 + 0.1 * math.sin(t * 2)), 3));
    }
    if (st.def.kind == WolfKind.flags) {
      for (var i = 0; i < w.slots.length; i++) {
        canvas.drawCircle(Offset(w.slots[i].$1, w.slots[i].$2), 26, strokeP(0x66FFE08A, 2));
      }
    }
    if (st.def.kind == WolfKind.gas) {
      final c = Offset(w.cx, w.cy);
      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(view.inflate(600))
        ..addOval(Rect.fromCircle(center: c, radius: st.ringR));
      canvas.drawPath(path, fillP(0x55507A28));
      canvas.drawCircle(c, st.ringR, strokeP(withAlpha(0xFFB8FF6A, 0.65 + 0.3 * math.sin(t * 4)), 6));
      canvas.drawCircle(c, st.ringR - 14, strokeP(0x338AE04A, 10));
    }
    if (w.hasGoal) {
      _drawTorii(canvas, w.goalX, w.goalY, 1.8, 0xFFE0402A, true);
      final tp = cachedText('出口', 0xFFFFE08A, 16);
      tp.paint(canvas, Offset(w.goalX - tp.width / 2, w.goalY + 14));
    }
    for (var i = 0; i < st.checkpoints.length; i++) {
      final s = w.spots[i];
      _drawTorii(canvas, s.$1, s.$2, 1.0, st.checkpoints[i] ? 0xFF6E6E78 : 0xFFFFC060, !st.checkpoints[i]);
    }
    for (final s in st.scrolls) {
      if (s.taken) continue;
      glow(canvas, s.x, s.y, 34 + 4 * math.sin(t * 4), 0xFFFFE08A, alpha: 0.55);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s.x, s.y), width: 30, height: 14), const Radius.circular(5)), fillP(0xFFF2E4BE));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s.x, s.y), width: 30, height: 14), const Radius.circular(5)), strokeP(0xFF8A5A2B, 1.6));
      canvas.drawCircle(Offset(s.x - 15, s.y), 4, fillP(0xFF8A3A2A));
      canvas.drawCircle(Offset(s.x + 15, s.y), 4, fillP(0xFF8A3A2A));
      canvas.drawLine(Offset(s.x - 8, s.y - 2), Offset(s.x + 8, s.y - 2), strokeP(0xFF6A4A2A, 1));
      canvas.drawLine(Offset(s.x - 8, s.y + 2), Offset(s.x + 5, s.y + 2), strokeP(0xFF6A4A2A, 1));
    }
    for (final pr in st.props) {
      if (!view.inflate(80).contains(Offset(pr.x, pr.y))) continue;
      if (pr.kind == 0) {
        _drawTorii(canvas, pr.x, pr.y, 0.9, pr.alive ? 0xFFD4A94A : 0xFF55555E, false);
      } else {
        glow(canvas, pr.x, pr.y - 20, 50, 0xFFFF5A5A, alpha: pr.alive ? 0.3 : 0.0);
        _drawFlag(canvas, pr.x, pr.y, pr.alive ? 0xFFC8283A : 0xFF55555E, 1.4, pr.alive ? 1 : 0.2);
        final tp = cachedText('守', 0xFFFFE08A, 18);
        if (pr.alive) tp.paint(canvas, Offset(pr.x + 6, pr.y - 70));
      }
      if (pr.alive && pr.hp < pr.maxHp - 1) _hpBar(canvas, pr.x, pr.y - (pr.kind == 1 ? 78 : 80), 54, pr.hp / pr.maxHp, pr.hp / pr.maxHp < 0.3 ? 0xFFFF5A5A : 0xFF9CFFB0);
    }
    for (final f in st.flags) {
      if (f.state == 1) continue;
      final home = f.state == 0;
      if (home) glow(canvas, f.x, f.y - 14, 44 + 5 * math.sin(t * 3), 0xFFFF5A5A, alpha: 0.35);
      _drawFlag(canvas, f.x, f.y, home ? 0xFFE0402A : 0xFF3FB86A, 1.3, 1);
      if (f.state == 2 && f.hold < 0.995) {
        canvas.drawArc(Rect.fromCircle(center: Offset(f.x, f.y - 4), radius: 34), -kPi / 2, f.hold * kTau, false, strokeP(f.hold < 0.35 ? 0xFFFF5A5A : 0xFFFFE08A, 4));
      }
    }
  }

  /// Screen-edge compass pointing at the safe room.
  void _drawObjectiveArrow(Canvas canvas, Size size, double zoom, Offset pc) {
    final w = g.world;
    double wx, wy;
    String text;
    var color = 0xFF9CFFB0;
    if (g.isWolf) {
      final t = g.wolfTarget;
      if (t == null || g.phase != Phase.playing) return;
      wx = t.$1;
      wy = t.$2;
      text = g.wolfTargetLabel;
      color = 0xFFFFE08A;
    } else {
      if (!g.isCampaign || g.finalStand || g.stageDone || !w.hasSafeRoom || g.phase != Phase.playing) return;
      wx = w.safeCx;
      wy = w.safeDoorY;
      text = '安全  ${(g.safeRoomDistance / 10).round()} m';
    }
    final tx = size.width / 2 + (wx - g.camX) * zoom, ty = size.height / 2 + (wy - g.camY) * zoom;
    final margin = 70.0;
    final inside = tx > margin && tx < size.width - margin && ty > margin && ty < size.height - margin;
    if (inside) return;
    final c = Offset(size.width / 2, size.height / 2);
    final dir = Offset(tx - c.dx, ty - c.dy);
    final len = dir.distance;
    if (len < 1) return;
    final u = Offset(dir.dx / len, dir.dy / len);
    // clamp to a rounded rectangle inside the screen
    final sx = (size.width / 2 - margin) / (u.dx.abs() < 1e-3 ? 1e-3 : u.dx.abs());
    final sy = (size.height / 2 - margin) / (u.dy.abs() < 1e-3 ? 1e-3 : u.dy.abs());
    final pos = c + u * math.min(sx, sy);
    final ang = math.atan2(u.dy, u.dx);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(ang);
    final bob = 4 * math.sin(g.clock * 5);
    canvas.drawPath(
        Path()
          ..moveTo(22 + bob, 0)
          ..lineTo(-8 + bob, -14)
          ..lineTo(0 + bob, 0)
          ..lineTo(-8 + bob, 14)
          ..close(),
        fillP(color));
    canvas.restore();
    final label = cachedText(text, g.isWolf ? 0xFFFFF0C0 : 0xFFCFFFE0, 14);
    label.paint(canvas, Offset(pos.dx - label.width / 2, pos.dy + 18));
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

/// Falling sakura petals in screen space (menus and gameplay).
class PetalOverlayPainter extends CustomPainter {
  final PetalField field;
  final double alpha;
  PetalOverlayPainter(this.field, Listenable repaint, {this.alpha = 1}) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in field.petals) {
      final flutter = 0.45 + 0.55 * math.cos(p.phase * 1.3).abs();
      canvas.save();
      canvas.translate(p.x * size.width, p.y * size.height);
      canvas.rotate(p.rot);
      canvas.scale(p.size * 0.8 * flutter, p.size);
      canvas.drawPath(_petal, fillP(withAlpha(p.color, 0.85 * alpha)));
      canvas.restore();
    }
  }

  static final Path _petal = Path()
    ..moveTo(0, 1)
    ..cubicTo(-1.0, 0.5, -0.95, -0.8, -0.22, -1.0)
    ..lineTo(0, -0.62)
    ..lineTo(0.22, -1.0)
    ..cubicTo(0.95, -0.8, 1.0, 0.5, 0, 1)
    ..close();

  @override
  bool shouldRepaint(covariant PetalOverlayPainter oldDelegate) => true;
}
