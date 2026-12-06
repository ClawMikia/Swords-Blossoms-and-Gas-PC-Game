import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/game.dart';
import '../core/math.dart';
import '../core/special_data.dart';
import 'castle_painter.dart';
import 'game_painter.dart' show cachedText;
import 'special2_painter.dart';
import 'sprites.dart';

/// World-space layer of the Special Ops modes: rooftops, panels, final point, turrets, tracers and air strikes.
void drawSpecialLayer(Canvas canvas, Game g, Rect view) {
  final s = g.sp;
  if (s == null) return;
  final t = g.clock;
  final w = g.world;
  final accent = w.map.accent;
  if (s.kind == 4) drawRoadLayer(canvas, g, view);
  if (s.kind == 9) drawCastleLayer(canvas, g, view);

  // rooftops of the big blocks (they are solid walls)
  for (final b in w.buildings) {
    final r = Rect.fromLTWH(b.$1, b.$2, b.$3, b.$4);
    if (!r.overlaps(view)) continue;
    final seed = hash2(b.$1.round(), b.$2.round());
    final base = mixColor(0xFF2E323C, accent, 0.12 + (seed % 5) * 0.012);
    canvas.drawRect(r.deflate(4), fillP(base));
    canvas.drawRect(r.deflate(4), strokeP(withAlpha(accent, 0.55), 3));
    canvas.drawRect(r.deflate(14), strokeP(withAlpha(0xFFFFFFFF, 0.08), 2));
    // skylights / AC units
    final n = 2 + seed % 4;
    for (var i = 0; i < n; i++) {
      final fx = hashUnit(seed, i * 3 + 1), fy = hashUnit(seed, i * 3 + 2);
      final u = Rect.fromLTWH(r.left + 30 + fx * (r.width - 100), r.top + 30 + fy * (r.height - 90), 40 + (i % 2) * 16, 28);
      canvas.drawRect(u, fillP(0xFF50555F));
      canvas.drawRect(u, strokeP(0x55000000, 1.5));
      canvas.drawCircle(u.center, 7, strokeP(0x66FFFFFF, 1.2));
    }
    // lit windows along the edges
    final lit = withAlpha(0xFFFFE08A, 0.35 + 0.15 * math.sin(t * 0.7 + seed));
    for (var x = r.left + 22; x < r.right - 22; x += 38) {
      if (hash2(seed, x.round()) % 3 == 0) canvas.drawRect(Rect.fromLTWH(x, r.top + 8, 12, 5), fillP(lit));
    }
  }

  // Turret Zone: the roam area
  if (w.hasZone) {
    final z = Rect.fromLTRB(w.zoneX0, w.zoneY0, w.zoneX1, w.zoneY1);
    canvas.drawRect(z, fillP(0x1A6AC8FF));
    final dash = strokeP(withAlpha(0xFF6AC8FF, 0.55 + 0.15 * math.sin(t * 2)), 3);
    for (var x = z.left; x < z.right; x += 40) {
      canvas.drawLine(Offset(x, z.top + 6), Offset(math.min(x + 20, z.right), z.top + 6), dash);
      canvas.drawLine(Offset(x, z.bottom - 6), Offset(math.min(x + 20, z.right), z.bottom - 6), dash);
    }
    final tp = cachedText('戦闘区域  ROAM ZONE', 0x88FFFFFF, 18);
    tp.paint(canvas, Offset(z.center.dx - tp.width / 2, z.top + 16));
  }

  // control panels
  for (var i = 0; i < s.panels.length; i++) {
    final p = s.panels[i];
    if (!view.inflate(120).contains(Offset(p.x, p.y))) continue;
    final on = p.on;
    final col = on ? 0xFF6FD08C : 0xFFFF5A5A;
    final pulse = 0.5 + 0.5 * math.sin(t * (on ? 2 : 5) + i);
    glow(canvas, p.x, p.y, on ? 54 : 46, col, alpha: on ? 0.5 : 0.35 + 0.3 * pulse);
    final box = Rect.fromCenter(center: Offset(p.x, p.y), width: 38, height: 46);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(5)), fillP(0xFF2A2D36));
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(5)), strokeP(0xFFB0B6C2, 2.5));
    canvas.drawRect(Rect.fromCenter(center: Offset(p.x, p.y - 8), width: 26, height: 16), fillP(on ? 0xFF1E6A3A : 0xFF4A1414));
    canvas.drawCircle(Offset(p.x - 8, p.y + 12), 3.4, fillP(col));
    canvas.drawCircle(Offset(p.x + 8, p.y + 12), 3.4, fillP(withAlpha(col, 0.4 + 0.6 * pulse)));
    if (!on) {
      canvas.drawCircle(Offset(p.x, p.y), 62, strokeP(0x33FFFFFF, 1.5));
      if (p.prog > 0) {
        canvas.drawArc(Rect.fromCircle(center: Offset(p.x, p.y), radius: 36), -kPi / 2, p.prog * kTau, false, strokeP(0xFFFFE08A, 5));
      }
      final tp = cachedText('HOLD  E', 0xCCFFFFFF, 11);
      tp.paint(canvas, Offset(p.x - tp.width / 2, p.y + 28));
    } else if (s.alarmT > 0) {
      final k = (t * 1.4 + i * 0.3) % 1.0;
      canvas.drawCircle(Offset(p.x, p.y), 40 + k * 340, strokeP(withAlpha(0xFFFF5A5A, 0.5 * (1 - k)), 4));
    }
  }

  // final point
  if (w.hasGoal && (s.kind == 0 || s.kind == 3 || s.kind == 6 || s.kind == 7)) {
    final gx = w.goalX, gy = w.goalY;
    final wide = s.kind != 0; // Riot Wall / Tank Escort: a big, unmissable destination
    final gr = wide ? 260.0 : 175.0;
    if (s.finalOpen) {
      final pulse = 0.5 + 0.5 * math.sin(t * 3);
      glow(canvas, gx, gy, gr * 0.9, 0xFF6FD08C, alpha: 0.6 + 0.2 * pulse);
      canvas.drawCircle(Offset(gx, gy), gr, fillP(withAlpha(0xFF6FD08C, 0.08 + 0.05 * pulse)));
      canvas.drawCircle(Offset(gx, gy), gr, strokeP(withAlpha(0xFF9CFFB0, 0.8), 6));
      canvas.drawCircle(Offset(gx, gy), gr * (0.6 + 0.4 * pulse), strokeP(withAlpha(0xFF9CFFB0, 0.35), 3));
      if (wide) {
        // torii-style gate marking the destination
        canvas.drawRect(Rect.fromLTWH(gx - 120, gy - 150, 240, 16), fillP(0xFFD8483A));
        canvas.drawRect(Rect.fromLTWH(gx - 90, gy - 118, 180, 10), fillP(0xFFD8483A));
        canvas.drawRect(Rect.fromLTWH(gx - 96, gy - 134, 18, 150), fillP(0xFFB0362C));
        canvas.drawRect(Rect.fromLTWH(gx + 78, gy - 134, 18, 150), fillP(0xFFB0362C));
      }
      if (s.finalHold > 0) canvas.drawArc(Rect.fromCircle(center: Offset(gx, gy), radius: gr + 22), -kPi / 2, math.min(1.0, s.finalHold / 1.5) * kTau, false, strokeP(0xFFFFE08A, 7));
      final tp = cachedText(s.kind == 0 ? '脱出  EXTRACTION' : '目的地  DESTINATION', 0xFFE8FFEA, wide ? 26 : 22);
      tp.paint(canvas, Offset(gx - tp.width / 2, gy + (wide ? 40 : -12)));
    } else {
      canvas.drawCircle(Offset(gx, gy), 175, strokeP(0x44FFFFFF, 3));
      final tp = cachedText('LOCKED  ${s.activated}/${s.panels.length}', 0x88FFFFFF, 18);
      tp.paint(canvas, Offset(gx - tp.width / 2, gy - 10));
    }
  }

  // turrets
  for (final tu in s.turrets) {
    if (!view.inflate(120).contains(Offset(tu.x, tu.y))) continue;
    final d = tu.def;
    final heat = (tu.heat / 100).clamp(0.0, 1.0);
    canvas.drawCircle(Offset(tu.x, tu.y), 24, fillP(0xFF2A2D36));
    canvas.drawCircle(Offset(tu.x, tu.y), 24, strokeP(tu.over ? 0xFFFF4A2A : 0xFFB0B6C2, 3));
    canvas.save();
    canvas.translate(tu.x, tu.y);
    canvas.rotate(tu.ang);
    final bl = 18.0 + (tu.type == 4 ? 4 : 0) + (tu.type == 2 || tu.type == 5 ? 10 : 0);
    final barrelCol = mixColor(0xFF9CA3B0, 0xFFFF4A2A, heat);
    if (tu.type == 4) {
      for (final o in [-6.0, -2.0, 2.0, 6.0]) {
        canvas.drawRect(Rect.fromLTWH(8, o - 1.3, bl, 2.6), fillP(barrelCol));
      }
    } else if (tu.type == 0) {
      canvas.drawRect(Rect.fromLTWH(8, -5.5, bl, 3.4), fillP(barrelCol));
      canvas.drawRect(Rect.fromLTWH(8, 2.1, bl, 3.4), fillP(barrelCol));
    } else if (tu.type == 1) {
      for (var k = 0; k < 4; k++) {
        final a = k * kPi / 2 + g.clock * 9 * (tu.over ? 0 : 1);
        canvas.drawRect(Rect.fromLTWH(8, math.sin(a) * 5 - 1.4, bl, 2.8), fillP(barrelCol));
      }
    } else {
      canvas.drawRect(Rect.fromLTWH(8, -2.5, bl, 5), fillP(barrelCol));
      if (tu.type == 5) canvas.drawRect(Rect.fromLTWH(8 + bl, -1.2, 8, 2.4), fillP(d.color));
    }
    canvas.drawCircle(Offset.zero, 11, fillP(d.color));
    canvas.drawCircle(Offset.zero, 11, strokeP(0xFF1B1016, 2));
    if (tu.flash > 0) {
      glow(canvas, 12 + bl, 0, 20, 0xFFFFE08A, alpha: tu.flash);
    }
    canvas.restore();
    // heat gauge
    final gx0 = tu.x - 24, gy0 = tu.y + 30;
    canvas.drawRect(Rect.fromLTWH(gx0, gy0, 48, 6), fillP(0xAA000000));
    canvas.drawRect(Rect.fromLTWH(gx0, gy0, 48 * heat, 6), fillP(tu.over ? 0xFFFF2A2A : mixColor(0xFFFFE08A, 0xFFFF4A2A, heat)));
    if (tu.over) {
      final tp = cachedText('OVERHEAT', 0xFFFF6A5A, 11);
      tp.paint(canvas, Offset(tu.x - tp.width / 2, gy0 + 8));
      glow(canvas, tu.x, tu.y, 40, 0xFFFF4A2A, alpha: 0.35 + 0.25 * math.sin(t * 12));
    }
  }
  for (final tr in s.tracers) {
    canvas.drawLine(Offset(tr.x1, tr.y1), Offset(tr.x2, tr.y2), strokeP(withAlpha(tr.color, 0.9), 2.2));
  }

  if (s.kind == 2) _drawAir(canvas, g, s, view, t);
}

void _drawAir(Canvas canvas, Game g, SpecialState s, Rect view, double t) {
  // aiming reticle for the local player (player-flown strikes)
  if (!s.airCpu && g.phase == Phase.playing && !g.player.downed) {
    _drawPattern(canvas, kStrikes[s.sel], g.aimX, g.aimY, g.aimX - g.player.x, g.aimY - g.player.y, g.airRadMul, 0.55 + 0.25 * math.sin(t * 6), ready: s.cd[s.sel] <= 0);
  }
  // CPU doctrine: show the ping marker when it matters
  if (s.airCpu && s.doctrine == 2 && g.pingT > 0) {
    canvas.drawCircle(Offset(g.pingX, g.pingY), 22, strokeP(0xAAFFE08A, 3));
  }
  for (final k in s.strikes) {
    final d = k.def;
    final urgency = k.t > 0 ? 0.55 + 0.4 * math.sin(t * 14) : 0.9;
    _drawPattern(canvas, d, k.x, k.y, k.dx, k.dy, g.airRadMul, urgency, ready: false, incoming: true);
    // smoke marker
    if (k.t > 0) {
      canvas.drawCircle(Offset(k.x, k.y), 7, fillP(0xFFFF4A4A));
      for (var i = 0; i < 4; i++) {
        final a = t * 0.8 + i * 1.6;
        canvas.drawCircle(Offset(k.x + math.cos(a) * 10, k.y - 12 - i * 14 + math.sin(a) * 4), 7 + i * 2.0, fillP(withAlpha(0xFFFF6A5A, 0.25 - i * 0.04)));
      }
      // jet flyover just before impact
      if (k.t < 1.6) {
        final prog = 1 - k.t / 1.6;
        final span = 1500.0;
        final jx = k.x + k.dx * (-span / 2 + span * prog), jy = k.y + k.dy * (-span / 2 + span * prog);
        _drawJet(canvas, jx, jy, math.atan2(k.dy, k.dx));
      }
    }
  }
}

void _drawPattern(Canvas canvas, StrikeDef d, double x, double y, double dx, double dy, double radMul, double alpha, {required bool ready, bool incoming = false}) {
  final r = d.radius * radMul;
  var ux = dx, uy = dy;
  final l = math.sqrt(ux * ux + uy * uy);
  if (l < 1) {
    ux = 1;
    uy = 0;
  } else {
    ux /= l;
    uy /= l;
  }
  final base = ready || incoming ? 0xFFFF5A4A : 0xFF888888;
  void ring(double cx, double cy) {
    canvas.drawCircle(Offset(cx, cy), r, fillP(withAlpha(base, 0.08 * alpha)));
    canvas.drawCircle(Offset(cx, cy), r, strokeP(withAlpha(base, 0.8 * alpha), 3));
    canvas.drawCircle(Offset(cx, cy), r * kDangerCloseFrac, fillP(withAlpha(0xFFFF1A1A, 0.12 * alpha)));
    canvas.drawCircle(Offset(cx, cy), r * kDangerCloseFrac, strokeP(withAlpha(0xFFFF2A2A, 0.9 * alpha), 2.2));
  }

  if (d.count <= 1 || d.length <= 0) {
    ring(x, y);
  } else {
    final n = math.min(d.count, 8);
    for (var i = 0; i < n; i++) {
      final u = n <= 1 ? 0.0 : i / (n - 1) - 0.5;
      ring(x + ux * d.length * u, y + uy * d.length * u);
    }
    canvas.drawLine(Offset(x - ux * d.length * 0.6, y - uy * d.length * 0.6), Offset(x + ux * d.length * 0.6, y + uy * d.length * 0.6), strokeP(withAlpha(base, 0.5 * alpha), 2));
  }
  canvas.drawLine(Offset(x - 10, y), Offset(x + 10, y), strokeP(withAlpha(0xFFFFFFFF, 0.9), 2));
  canvas.drawLine(Offset(x, y - 10), Offset(x, y + 10), strokeP(withAlpha(0xFFFFFFFF, 0.9), 2));
}

void _drawJet(Canvas canvas, double x, double y, double ang) {
  canvas.save();
  canvas.translate(x, y);
  canvas.rotate(ang);
  canvas.scale(2.4);
  final p = Path()
    ..moveTo(26, 0)
    ..lineTo(6, -4)
    ..lineTo(-4, -24)
    ..lineTo(-10, -24)
    ..lineTo(-6, -4)
    ..lineTo(-20, -2)
    ..lineTo(-24, -9)
    ..lineTo(-27, -9)
    ..lineTo(-25, 0)
    ..lineTo(-27, 9)
    ..lineTo(-24, 9)
    ..lineTo(-20, 2)
    ..lineTo(-6, 4)
    ..lineTo(-10, 24)
    ..lineTo(-4, 24)
    ..lineTo(6, 4)
    ..close();
  canvas.drawPath(p.shift(const Offset(6, 10)), fillP(0x44000000));
  canvas.drawPath(p, fillP(0xFF4A5260));
  canvas.drawPath(p, strokeP(0xFF9AA3B2, 1.2));
  canvas.drawOval(const Rect.fromLTWH(8, -3, 10, 6), fillP(0xFF9FD3FF));
  canvas.restore();
}
