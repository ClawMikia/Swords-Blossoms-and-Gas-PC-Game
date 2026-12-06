import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/entities.dart';
import '../core/game.dart';
import '../core/math.dart';
import '../core/special2_data.dart';
import '../core/special_data.dart';
import 'game_painter.dart' show cachedText;
import 'mecha_art.dart';
import 'sprites.dart';

final Map<Fighter, double> _bodyAngle = {};
final Map<Fighter, (double, double)> _lastPos = {};

double _angleOf(Fighter f, double dt) {
  final lp = _lastPos[f];
  var a = _bodyAngle[f] ?? 0.0;
  if (lp != null) {
    final dx = f.x - lp.$1, dy = f.y - lp.$2;
    if (dx * dx + dy * dy > 0.6) {
      var da = math.atan2(dy, dx) - a;
      while (da > kPi) {
        da -= kTau;
      }
      while (da < -kPi) {
        da += kTau;
      }
      a += da * math.min(1.0, dt * 7);
    }
  }
  _lastPos[f] = (f.x, f.y);
  _bodyAngle[f] = a;
  return a;
}

/// Ground-level layer of Road Rage: asphalt, lane markings and the vehicle itself (drawn under the zombies and the crew).
void drawRoadLayer(Canvas canvas, Game g, Rect view) {
  final s = g.sp;
  final w = g.world;
  if (s == null || s.kind != 4 || w.loop.isEmpty) return;
  final rw = const [760.0, 900.0, 640.0, 760.0][g.cfg.smap.clamp(0, 3).toInt()];
  final path = Path()..moveTo(w.loop[0].$1, w.loop[0].$2);
  for (var i = 1; i < w.loop.length; i++) {
    path.lineTo(w.loop[i].$1, w.loop[i].$2);
  }
  path.close();
  final asphalt = Paint()
    ..color = const Color(0xFF3A3C44)
    ..style = PaintingStyle.stroke
    ..strokeWidth = rw
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(path, asphalt);
  final edge = Paint()
    ..color = const Color(0x66FFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6
    ..strokeJoin = StrokeJoin.round;
  // dashed centre line, only where it is on screen
  final vis = view.inflate(200);
  for (var d = 0.0; d < w.loopLen; d += 140) {
    final a = w.loopAt(d), b = w.loopAt(d + 60);
    if (!vis.contains(Offset(a.$1, a.$2))) continue;
    canvas.drawLine(Offset(a.$1, a.$2), Offset(b.$1, b.$2), strokeP(0xCCFFE08A, 7));
  }
  canvas.drawPath(path.shift(const Offset(0, 0)), edge..strokeWidth = 4);
  _drawFinishGate(canvas, g, s, rw);
  _drawVehicle(canvas, g, s);
}

/// The escape gate across the road. It only appears once the vehicle is close to it (the road loops, the gate is on the last lap).
void _drawFinishGate(Canvas c, Game g, SpecialState s, double rw) {
  final vd = kVehicles[s.loadout.clamp(0, kVehicles.length - 1).toInt()];
  final finish = vd.speed * vd.time;
  final remain = finish - s.vDist;
  if (remain < -200 || remain > 4200) return;
  final pos = g.world.loopAt(finish);
  final nx = -math.sin(pos.$3), ny = math.cos(pos.$3);
  final a = Offset(pos.$1 + nx * rw * 0.5, pos.$2 + ny * rw * 0.5), b = Offset(pos.$1 - nx * rw * 0.5, pos.$2 - ny * rw * 0.5);
  // chequered strip across the road
  const n = 14;
  for (var i = 0; i < n; i++) {
    final p0 = Offset.lerp(a, b, i / n)!, p1 = Offset.lerp(a, b, (i + 1) / n)!;
    c.drawLine(p0, p1, strokeP(i.isEven ? 0xFFFFFFFF : 0xFF111111, 34));
  }
  glow(c, pos.$1, pos.$2, 220, 0xFF9CFFB0, alpha: 0.35 + 0.15 * math.sin(g.clock * 4));
  c.drawLine(a, Offset(a.dx, a.dy), strokeP(0xFFD8483A, 10));
  for (final e in [a, b]) {
    c.drawCircle(e, 18, fillP(0xFFD8483A));
    c.drawCircle(e, 18, strokeP(0xFF1B1016, 3));
  }
  final tp = cachedText('脱出  ESCAPE', 0xFFE8FFEA, 28);
  tp.paint(c, Offset(pos.$1 - tp.width / 2, pos.$2 - 14));
}

void _drawVehicle(Canvas c, Game g, SpecialState s) {
  final idx = s.loadout.clamp(0, kVehicles.length - 1).toInt();
  final vd = kVehicles[idx];
  c.save();
  c.translate(s.vX, s.vY);
  c.rotate(s.vAng);
  final hl = vd.len / 2, hw = vd.wid / 2;
  final blown = s.explodeT >= 0;
  final body = blown ? 0xFF222222 : vd.color;
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(8, 12), width: vd.len + 14, height: vd.wid + 6), const Radius.circular(10)), fillP(0x55000000));
  // wheels
  for (final wx in [-hl * 0.62, hl * 0.62]) {
    for (final wy in [-hw - 4, hw + 4]) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(wx, wy), width: 34, height: 14), const Radius.circular(5)), fillP(0xFF1C1C20));
    }
  }
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: vd.len, height: vd.wid), const Radius.circular(12)), fillP(body));
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: vd.len, height: vd.wid), const Radius.circular(12)), strokeP(0xFF14141A, 3));
  switch (idx) {
    case 0: // pickup: cab in front, open bed behind
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(hl * 0.25, -hw + 4, hl * 0.7, vd.wid - 8), const Radius.circular(8)), fillP(mixColor(body, 0xFF000000, 0.25)));
      c.drawRect(Rect.fromLTWH(hl * 0.62, -hw + 8, hl * 0.22, vd.wid - 16), fillP(0xFF9FD3FF));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-hl + 8, -hw + 6, hl * 1.1, vd.wid - 12), const Radius.circular(6)), fillP(0xFF2A2018));
      break;
    case 1: // bus: window row
      for (var i = 0; i < 6; i++) {
        c.drawRect(Rect.fromLTWH(-hl + 14 + i * (vd.len - 60) / 6, -hw + 5, (vd.len - 60) / 6 - 6, 9), fillP(0xFF9FD3FF));
        c.drawRect(Rect.fromLTWH(-hl + 14 + i * (vd.len - 60) / 6, hw - 14, (vd.len - 60) / 6 - 6, 9), fillP(0xFF9FD3FF));
      }
      c.drawRect(Rect.fromLTWH(hl - 22, -hw + 6, 14, vd.wid - 12), fillP(0xFF9FD3FF));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-hl + 10, -hw + 18, vd.len - 44, vd.wid - 36), const Radius.circular(6)), fillP(mixColor(body, 0xFF000000, 0.3)));
      break;
    case 2: // jeep: open top with roll bar
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-hl + 10, -hw + 8, vd.len - 54, vd.wid - 16), const Radius.circular(6)), fillP(mixColor(body, 0xFF000000, 0.35)));
      c.drawLine(Offset(-hl * 0.2, -hw + 4), Offset(-hl * 0.2, hw - 4), strokeP(0xFFB8BEC8, 4));
      c.drawRect(Rect.fromLTWH(hl - 38, -hw + 8, 12, vd.wid - 16), fillP(0xFF9FD3FF));
      break;
    default: // hearse: long dark body with glass sides and a cross
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-hl + 10, -hw + 6, vd.len * 0.62, vd.wid - 12), const Radius.circular(8)), fillP(0xFF14141A));
      c.drawLine(Offset(-hl * 0.5, 0), Offset(-hl * 0.1, 0), strokeP(vd.accent, 4));
      c.drawLine(Offset(-hl * 0.3, -14), Offset(-hl * 0.3, 14), strokeP(vd.accent, 4));
      c.drawRect(Rect.fromLTWH(hl - 34, -hw + 6, 12, vd.wid - 12), fillP(0xFF9FD3FF));
      break;
  }
  c.drawRect(Rect.fromLTWH(-hl + 2, -3, vd.len - 4, 6), fillP(withAlpha(vd.accent, 0.8))); // stripe
  glow(c, hl + 6, -hw * 0.6, 18, 0xFFFFF0A0, alpha: 0.6);
  glow(c, hl + 6, hw * 0.6, 18, 0xFFFFF0A0, alpha: 0.6);
  if (s.vHit > 0) c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: vd.len, height: vd.wid), const Radius.circular(12)), fillP(withAlpha(0xFFFFFFFF, s.vHit * 3)));
  final frac = s.vMax <= 0 ? 1.0 : s.vHp / s.vMax;
  if (frac < 0.4 || blown) {
    final t = g.clock;
    for (var i = 0; i < 4; i++) {
      c.drawCircle(Offset(-hl * 0.2 + math.sin(t * 5 + i) * 6 - i * 16.0, math.cos(t * 4 + i) * 6), 10 + i * 3.0, fillP(withAlpha(frac < 0.2 || blown ? 0xFF222222 : 0xFF666666, 0.5 - i * 0.08)));
    }
  }
  if (frac < 0.2 || blown) glow(c, hl * 0.3, 0, 40, 0xFFFF7A2A, alpha: 0.7);
  c.restore();
}

/// Entity-level layer: riot shields, combat suits and tanks (drawn before the pilots / crew so they sit on top of the machines).
void drawSpecialUnits(Canvas canvas, Game g, Rect view) {
  final s = g.sp;
  if (s == null) return;
  if (s.kind == 7) {
    final tk = escortTankOf(g);
    if (tk != null && !tk.downed && view.inflate(200).contains(Offset(tk.x, tk.y))) {
      final td = kTanks[s.loadout.clamp(0, kTanks.length - 1).toInt()];
      _drawTank(canvas, g, s, tk, td: td, radius: td.radius * 1.25);
    }
    return;
  }
  final crew = <Fighter>[g.player, ...g.allies];
  for (final f in crew) {
    if (f.downed || !view.inflate(120).contains(Offset(f.x, f.y))) continue;
    switch (s.kind) {
      case 3:
        _drawShield(canvas, g, s, f);
        break;
      case 5:
        _drawMech(canvas, g, f, kSuits[suitIndexFor(g, f)], f is Ally && f.pid < 0);
        break;
      case 9:
        if (s.suitMode && !identical(f, castleOf(g))) _drawMech(canvas, g, f, kSuits[suitIndexFor(g, f)], f is Ally && f.pid < 0);
        break;
      case 6:
        _drawTank(canvas, g, s, f);
        break;
      case 8:
        final loadoutIdx = mechaSuitIndexFor(g, f);
        final loadout = kMechaLoadouts[loadoutIdx.clamp(0, kMechaLoadouts.length - 1).toInt()];
        // a CPU ally that would land on foot is shown in the first mech so no pilot ever vanishes
        final selMech = kMechaLoadouts[s.loadout.clamp(0, kMechaLoadouts.length - 1).toInt()].isMech;
        final pilotIdx = !selMech ? -1 : (loadout.isMech ? loadoutIdx.clamp(0, kMechaLoadouts.length - 1).toInt() : 1);
        if (pilotIdx > 0) {
          drawMechaPilot(canvas, f, pilotIdx, kMechaLoadouts[pilotIdx], g.clock, f is Ally && f.pid < 0);
        }
        break;
    }
  }
}

void _drawShield(Canvas c, Game g, SpecialState s, Fighter f) {
  final sd = kShields[s.loadout.clamp(0, kShields.length - 1).toInt()];
  final isP = f is Player;
  final up = f is Player ? f.blocking : true;
  final broken = isP && s.shieldBroken > 0;
  final frac = isP && s.shieldMax > 0 ? (s.shieldHp / s.shieldMax).clamp(0.0, 1.0) : 1.0;
  final r = f.r + (up ? 22.0 : 12.0);
  final arc = up ? sd.arc : 0.55;
  final col = broken ? 0xFFFF4A4A : mixColor(0xFFFF8A4A, sd.color, frac);
  final rect = Rect.fromCircle(center: Offset(f.x, f.y), radius: r);
  c.drawArc(rect, f.face - arc, arc * 2, false, strokeP(withAlpha(0xFF000000, 0.4), up ? 11 : 7));
  if (broken) {
    for (var i = 0; i < 5; i++) {
      c.drawArc(rect, f.face - arc + i * arc * 0.4, arc * 0.18, false, strokeP(col, 6));
    }
  } else {
    c.drawArc(rect, f.face - arc, arc * 2, false, strokeP(withAlpha(col, up ? 0.95 : 0.55), up ? 8 : 5));
    c.drawArc(Rect.fromCircle(center: Offset(f.x, f.y), radius: r + 5), f.face - arc, arc * 2, false, strokeP(withAlpha(0xFFFFFFFF, up ? 0.35 : 0.15), 2));
  }
}

void _drawMech(Canvas c, Game g, Fighter f, SuitDef sd, bool cpu) {
  final u = sd.scale;
  final moving = f.vx * f.vx + f.vy * f.vy > 100;
  final step = moving ? math.sin(f.walkT * 1.2) : 0.0;
  c.save();
  c.translate(f.x, f.y);
  c.rotate(f.face);
  c.drawOval(Rect.fromCenter(center: const Offset(2, 5), width: 34 * u, height: 26 * u), fillP(0x55000000));
  // legs
  for (final sy in [-1.0, 1.0]) {
    final off = step * 6 * sy;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(off, sy * 9 * u), width: 18 * u, height: 8 * u), Radius.circular(3 * u)), fillP(mixColor(sd.color, 0xFF000000, 0.35)));
    c.drawRect(Rect.fromCenter(center: Offset(off + 8 * u, sy * 9 * u), width: 5 * u, height: 9 * u), fillP(0xFF2A2A30));
  }
  // torso and shoulder armor
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 22 * u, height: 24 * u), Radius.circular(6 * u)), fillP(sd.color));
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 22 * u, height: 24 * u), Radius.circular(6 * u)), strokeP(0xFF14141A, 2));
  for (final sy in [-1.0, 1.0]) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-2 * u, sy * 13 * u), width: 14 * u, height: 8 * u), Radius.circular(3 * u)), fillP(mixColor(sd.color, 0xFFFFFFFF, 0.15)));
  }
  c.drawRect(Rect.fromCenter(center: Offset(-9 * u, 0), width: 5 * u, height: 14 * u), fillP(0xFF2A2A30)); // backpack
  // weapon rig by suit
  final accent = sd.accent;
  final kind = kSuits.indexOf(sd);
  switch (kind) {
    case 0: // gatling: spinning barrel cluster on the right arm
      c.drawRect(Rect.fromLTWH(8 * u, 5 * u, 22 * u, 8 * u), fillP(0xFF3A3A44));
      for (var i = 0; i < 4; i++) {
        final a = g.clock * 14 + i * kPi / 2;
        c.drawRect(Rect.fromLTWH(10 * u, 9 * u + math.sin(a) * 3 * u - 1, 26 * u, 2.4), fillP(0xFFB8BEC8));
      }
      break;
    case 1: // m60: long single barrel with ammo box
      c.drawRect(Rect.fromLTWH(8 * u, 6 * u, 30 * u, 4 * u), fillP(0xFF3A3A44));
      c.drawRect(Rect.fromLTWH(34 * u, 5 * u, 7 * u, 6 * u), fillP(0xFFB8BEC8));
      c.drawRect(Rect.fromLTWH(6 * u, 11 * u, 10 * u, 7 * u), fillP(0xFF5A6A3A));
      break;
    case 2: // missiles: shoulder pods
      for (final sy in [-1.0, 1.0]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-2 * u, sy * 15 * u - 5 * u, 22 * u, 10 * u), Radius.circular(2 * u)), fillP(0xFF3A3A44));
        for (var i = 0; i < 3; i++) {
          c.drawCircle(Offset(18 * u, sy * 15 * u - 3 * u + i * 3.2 * u), 1.6 * u, fillP(accent));
        }
      }
      break;
    case 3: // rockets: twin tubes
      for (final sy in [-1.0, 1.0]) {
        c.drawRect(Rect.fromLTWH(0, sy * 14 * u - 3 * u, 30 * u, 6 * u), fillP(0xFF4A4A54));
        c.drawCircle(Offset(30 * u, sy * 14 * u), 3.4 * u, fillP(0xFF14141A));
      }
      break;
    case 4: // napalm: red fuel tank and nozzle
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-12 * u, -8 * u, 9 * u, 16 * u), Radius.circular(4 * u)), fillP(0xFFC8442A));
      c.drawRect(Rect.fromLTWH(8 * u, 6 * u, 24 * u, 5 * u), fillP(0xFF3A3A44));
      glow(c, 34 * u, 8.5 * u, 6 * u, 0xFFFF9A2A, alpha: 0.7 + 0.3 * math.sin(g.clock * 12));
      break;
    default: // toxic: green tank and wide nozzle
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-12 * u, -8 * u, 9 * u, 16 * u), Radius.circular(4 * u)), fillP(0xFF6AB83A));
      c.drawPath(Path()..moveTo(8 * u, 4 * u)..lineTo(30 * u, 0)..lineTo(30 * u, 17 * u)..lineTo(8 * u, 12 * u)..close(), fillP(0xFF3A5A2A));
      glow(c, 32 * u, 8.5 * u, 7 * u, 0xFF8AE04A, alpha: 0.6 + 0.3 * math.sin(g.clock * 10));
      break;
  }
  c.drawCircle(Offset.zero, 5 * u, fillP(withAlpha(accent, 0.85))); // cockpit ring around the pilot
  c.restore();
  // HP bar
  final frac = f.maxHp <= 0 ? 0.0 : (f.hp / f.maxHp).clamp(0.0, 1.0);
  final bw = 34.0 * u;
  c.drawRect(Rect.fromLTWH(f.x - bw / 2, f.y - 22 * u - 6, bw, 4), fillP(0xAA000000));
  c.drawRect(Rect.fromLTWH(f.x - bw / 2, f.y - 22 * u - 6, bw * frac, 4), fillP(cpu ? 0xFF6AC8FF : 0xFF9CFFB0));
}

void _drawTank(Canvas c, Game g, SpecialState s, Fighter f, {TankDef? td, double? radius}) {
  final tdef = td ?? kTanks[tankIndexFor(g, f)];
  final r = radius ?? f.r;
  final body = _angleOf(f, 1 / 60);
  final turret = f.face;
  final moving = f.vx * f.vx + f.vy * f.vy > 100;
  c.save();
  c.translate(f.x, f.y);
  c.rotate(body);
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(4, 8), width: r * 2.3, height: r * 1.9), Radius.circular(r * 0.3)), fillP(0x55000000));
  // tracks
  for (final sy in [-1.0, 1.0]) {
    final tr = Rect.fromCenter(center: Offset(0, sy * r * 0.78), width: r * 2.2, height: r * 0.5);
    c.drawRRect(RRect.fromRectAndRadius(tr, Radius.circular(r * 0.2)), fillP(0xFF1C1C22));
    final shift = moving ? (g.clock * 60) % 10 : 0.0;
    for (var x = tr.left + 4 + shift; x < tr.right - 2; x += 10) {
      c.drawLine(Offset(x, tr.top + 2), Offset(x, tr.bottom - 2), strokeP(0xFF4A4A54, 2));
    }
  }
  // hull
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 2.0, height: r * 1.25), Radius.circular(r * 0.22)), fillP(tdef.color));
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 2.0, height: r * 1.25), Radius.circular(r * 0.22)), strokeP(0xFF14141A, 3));
  c.drawRect(Rect.fromCenter(center: Offset(r * 0.9, 0), width: r * 0.22, height: r * 0.9), fillP(mixColor(tdef.color, 0xFFFFFFFF, 0.2)));
  c.restore();
  // turret
  c.save();
  c.translate(f.x, f.y);
  c.rotate(turret);
  final flash = s.tanks[f]?.flash ?? 0.0;
  final recoil = flash * 6;
  c.drawRect(Rect.fromLTWH(r * 0.2 - recoil, -r * 0.1, r * 1.55, r * 0.2), fillP(0xFF2A2A30)); // cannon
  c.drawRect(Rect.fromLTWH(r * 1.65 - recoil, -r * 0.14, r * 0.2, r * 0.28), fillP(0xFF14141A));
  for (final sy in [-1.0, 1.0]) {
    c.drawRect(Rect.fromLTWH(r * 0.15, sy * r * 0.34 - 1.5, r * 0.85, 3), fillP(0xFF3A3A44)); // machine guns
  }
  c.drawCircle(Offset.zero, r * 0.52, fillP(mixColor(tdef.color, 0xFF000000, 0.15)));
  c.drawCircle(Offset.zero, r * 0.52, strokeP(0xFF14141A, 2.5));
  c.drawCircle(Offset.zero, r * 0.2, fillP(tdef.accent));
  if (flash > 0) glow(c, r * 1.9, 0, r * 0.7, 0xFFFFC04A, alpha: flash);
  c.restore();
  final frac = f.maxHp <= 0 ? 0.0 : (f.hp / f.maxHp).clamp(0.0, 1.0);
  final bw = r * 2.0;
  c.drawRect(Rect.fromLTWH(f.x - bw / 2, f.y - r - 14, bw, 5), fillP(0xAA000000));
  c.drawRect(Rect.fromLTWH(f.x - bw / 2, f.y - r - 14, bw * frac, 5), fillP(f is Player ? 0xFF9CFFB0 : 0xFF6AC8FF));
  final tp = cachedText(tdef.kanji, 0xCCFFFFFF, 11);
  tp.paint(c, Offset(f.x - tp.width / 2, f.y - r - 30));
}
