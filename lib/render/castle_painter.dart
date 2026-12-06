import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/castle_data.dart';
import '../core/entities.dart';
import '../core/game.dart';
import '../core/math.dart';
import 'game_painter.dart' show cachedText;
import 'sprites.dart';

// Castle Defense art: 16 castles, each with its own silhouette, roofs and palette. Everything is drawn top-down and procedurally.
// The castle block (the collision rectangle) is exactly [-hw..hw] x [-hh..hh] around the world center.

RRect _crr(Rect r, double rad) => RRect.fromRectAndRadius(r, Radius.circular(rad));

Path _cpoly(List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 1; i < pts.length; i++) {
    p.lineTo(pts[i].dx, pts[i].dy);
  }
  p.close();
  return p;
}

List<Offset> _cstar(Offset o, double rOut, double rIn, int n, double rot) {
  final pts = <Offset>[];
  for (var i = 0; i < n * 2; i++) {
    final a = rot + i * math.pi / n;
    final r = i.isEven ? rOut : rIn;
    pts.add(Offset(o.dx + math.cos(a) * r, o.dy + math.sin(a) * r));
  }
  return pts;
}

/// Stacked roof tiers (keep): every tier is a little smaller than the one below it.
void _ctiers(Canvas c, Offset o, double w, double h, int n, int roof, int wall, int trim, {double rad = 14}) {
  for (var i = 0; i < n; i++) {
    final k = 1 - i * (0.78 / n);
    final r = Rect.fromCenter(center: Offset(o.dx, o.dy - i * 5), width: w * 2 * k, height: h * 2 * k);
    c.drawRRect(_crr(r.shift(const Offset(4, 6)), rad), fillP(0x44000000));
    c.drawRRect(_crr(r, rad), fillP(i.isEven ? roof : wall));
    c.drawRRect(_crr(r, rad), strokeP(trim, 3));
    // roof ridge
    c.drawLine(Offset(r.left + 10, r.center.dy), Offset(r.right - 10, r.center.dy), strokeP(withAlpha(trim, 0.7), 2));
  }
}

void drawCastleLayer(Canvas c, Game g, Rect view) {
  final s = g.sp;
  if (s == null || s.kind != 9) return;
  final cd = kCastles[s.castleIdx];
  final cx = g.world.cx, cy = g.world.cy;
  final rect = Rect.fromCenter(center: Offset(cx, cy), width: cd.hw * 2, height: cd.hh * 2);
  if (!rect.inflate(300).overlaps(view)) return;
  final ally = castleOf(g);
  final frac = ally == null || ally.maxHp <= 0 ? 1.0 : clampD(ally.hp / ally.maxHp, 0, 1);
  final flash = ally == null ? 0.0 : clampD(ally.hitFlash / 0.15, 0, 1);
  final t = g.clock;
  _cGround(c, cd, rect, t);
  _cWalls(c, cd, rect, flash);
  _cCourt(c, cd, rect, t);
  _cKeep(c, cd, rect, t);
  _cCornerTowers(c, cd, rect, s.turrets.length);
  _cGate(c, cd, rect);
  _cDamage(c, cd, rect, frac, t);
  _cBar(c, cd, rect, ally, frac);
}

// ───────── ground, moat, shadow ─────────
void _cGround(Canvas c, CastleDef cd, Rect r, double t) {
  c.drawRRect(_crr(r.inflate(14).shift(const Offset(12, 16)), 40), fillP(0x40000000));
  final moat = cd.style == 1 || cd.style == 5 || cd.style == 9 || cd.style == 13;
  if (moat) {
    final wcol = cd.style == 13 ? 0xFF4A6A3A : (cd.style == 9 ? 0xFF3A5E7A : 0xFF3A78A8);
    c.drawRRect(_crr(r.inflate(64), 52), fillP(wcol));
    c.drawRRect(_crr(r.inflate(64), 52), strokeP(withAlpha(0xFFFFFFFF, 0.25), 3));
    for (var i = 0; i < 14; i++) {
      final a = i * 0.9 + t * 0.4;
      final x = r.center.dx + math.cos(a * 1.3 + i) * (r.width / 2 + 40);
      final y = r.center.dy + math.sin(a * 0.8 + i * 2) * (r.height / 2 + 40);
      c.drawLine(Offset(x - 12, y), Offset(x + 12, y), strokeP(withAlpha(0xFFFFFFFF, 0.28), 2));
    }
  } else if (cd.style == 4 || cd.style == 14) {
    c.drawRRect(_crr(r.inflate(44), 44), fillP(mixColor(cd.trim, 0xFF000000, 0.35)));
    c.drawRRect(_crr(r.inflate(24), 36), fillP(mixColor(cd.trim, 0xFF000000, 0.15)));
  } else if (cd.style == 7) {
    c.drawRRect(_crr(r.inflate(50), 44), fillP(0xFF2A1410));
    for (var i = 0; i < 18; i++) {
      final a = i * kTau / 18;
      final x = r.center.dx + math.cos(a) * (r.width / 2 + 36), y = r.center.dy + math.sin(a) * (r.height / 2 + 36);
      glow(c, x, y, 34 + 8 * math.sin(t * 2 + i), cd.accent, alpha: 0.4);
    }
  } else {
    c.drawRRect(_crr(r.inflate(30), 40), fillP(withAlpha(mixColor(cd.trim, 0xFF000000, 0.2), 0.55)));
  }
}

// ───────── outer walls ─────────
void _cWalls(Canvas c, CastleDef cd, Rect r, double flash) {
  final rad = cd.style == 9 ? 6.0 : (cd.style == 5 || cd.style == 10 ? 60.0 : 22.0);
  final wall = cd.style == 6 ? mixColor(cd.wall, 0xFF000000, 0.1) : cd.wall;
  c.drawRRect(_crr(r, rad), fillP(wall));
  c.drawRRect(_crr(r.deflate(14), rad * 0.7), fillP(mixColor(wall, 0xFF000000, 0.14)));
  c.drawRRect(_crr(r, rad), strokeP(cd.trim, 6));
  if (cd.style == 6) {
    // palisade: sharpened stakes all round the wall
    for (var x = r.left + 12; x < r.right; x += 26) {
      c.drawPath(_cpoly([Offset(x - 8, r.top + 4), Offset(x, r.top - 22), Offset(x + 8, r.top + 4)]), fillP(cd.roof));
      c.drawPath(_cpoly([Offset(x - 8, r.bottom - 4), Offset(x, r.bottom + 22), Offset(x + 8, r.bottom - 4)]), fillP(cd.roof));
    }
    for (var y = r.top + 12; y < r.bottom; y += 26) {
      c.drawPath(_cpoly([Offset(r.left + 4, y - 8), Offset(r.left - 22, y), Offset(r.left + 4, y + 8)]), fillP(cd.roof));
      c.drawPath(_cpoly([Offset(r.right - 4, y - 8), Offset(r.right + 22, y), Offset(r.right - 4, y + 8)]), fillP(cd.roof));
    }
  } else if (cd.style != 13) {
    // battlements
    final p = fillP(cd.trim);
    for (var x = r.left + 30; x < r.right - 20; x += 44) {
      c.drawRect(Rect.fromLTWH(x, r.top - 7, 22, 14), p);
      c.drawRect(Rect.fromLTWH(x, r.bottom - 7, 22, 14), p);
    }
    for (var y = r.top + 30; y < r.bottom - 20; y += 44) {
      c.drawRect(Rect.fromLTWH(r.left - 7, y, 14, 22), p);
      c.drawRect(Rect.fromLTWH(r.right - 7, y, 14, 22), p);
    }
  } else {
    // swamp ruin: broken sections and moss
    final gap = fillP(0xFF3E4C34);
    c.drawRect(Rect.fromLTWH(r.left + r.width * 0.22, r.top - 8, 90, 24), gap);
    c.drawRect(Rect.fromLTWH(r.right - r.width * 0.3, r.bottom - 16, 120, 24), gap);
    c.drawRect(Rect.fromLTWH(r.left - 8, r.top + r.height * 0.3, 24, 90), gap);
    for (var i = 0; i < 16; i++) {
      final x = r.left + (i * 137 % 1000) / 1000 * r.width, y = r.top + (i * 331 % 1000) / 1000 * r.height;
      c.drawCircle(Offset(x, y), 18 + (i % 4) * 6.0, fillP(withAlpha(0xFF6AA040, 0.35)));
    }
  }
  if (flash > 0) c.drawRRect(_crr(r, rad), fillP(withAlpha(0xFFFFFFFF, 0.35 * flash)));
}

// ───────── courtyard ─────────
void _cCourt(Canvas c, CastleDef cd, Rect r, double t) {
  final inner = r.deflate(46);
  if (cd.style == 5) {
    c.drawRRect(_crr(inner, 50), fillP(0xFF3E86B8));
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2 + math.pi / 4;
      c.drawCircle(Offset(r.center.dx + math.cos(a) * inner.width * 0.36, r.center.dy + math.sin(a) * inner.height * 0.36), 26, fillP(cd.wall));
    }
    return;
  }
  final base = cd.style == 7 ? 0xFF2A1A18 : (cd.style == 10 ? 0xFFDCC8A8 : mixColor(cd.wall, 0xFF000000, 0.3));
  c.drawRRect(_crr(inner, 14), fillP(base));
  final line = strokeP(withAlpha(0xFF000000, 0.14), 1.5);
  for (var x = inner.left + 40; x < inner.right; x += 40) {
    c.drawLine(Offset(x, inner.top), Offset(x, inner.bottom), line);
  }
  for (var y = inner.top + 40; y < inner.bottom; y += 40) {
    c.drawLine(Offset(inner.left, y), Offset(inner.right, y), line);
  }
  if (cd.style == 7) {
    // lava channels
    for (var i = 0; i < 3; i++) {
      final y = inner.top + inner.height * (0.25 + i * 0.25);
      final p = Path()..moveTo(inner.left + 10, y);
      for (var x = inner.left + 40; x < inner.right; x += 40) {
        p.lineTo(x, y + ((x ~/ 40) % 2 == 0 ? -14 : 14));
      }
      c.drawPath(p, strokeP(withAlpha(cd.accent, 0.5 + 0.3 * math.sin(t * 3 + i)), 7));
      c.drawPath(p, strokeP(0xFFFFE08A, 2.5));
    }
  }
}

// ───────── keep (one per style) ─────────
void _cKeep(Canvas c, CastleDef cd, Rect r, double t) {
  final o = r.center;
  final kw = cd.hw * 0.40, kh = cd.hh * 0.40;
  switch (cd.style) {
    case 0: // white heron: four curved tiers and a golden ornament
      _ctiers(c, o, kw, kh, 4, cd.roof, cd.wall, cd.trim, rad: 16);
      for (final sx in [-1.0, 1.0]) {
        c.drawCircle(Offset(o.dx + sx * kw * 0.34, o.dy - 16), 9, fillP(cd.accent));
      }
      c.drawCircle(Offset(o.dx, o.dy - 18), 14, fillP(cd.accent));
      break;
    case 1: // crow: black keep, red bridge to the gate
      c.drawRect(Rect.fromLTWH(o.dx - 30, o.dy + kh * 0.6, 60, r.bottom - o.dy - kh * 0.6 + 40), fillP(cd.accent));
      c.drawRect(Rect.fromLTWH(o.dx - 30, o.dy + kh * 0.6, 60, r.bottom - o.dy - kh * 0.6 + 40), strokeP(0xFF501010, 3));
      _ctiers(c, o, kw, kh, 3, cd.roof, cd.wall, 0xFF8A8A98, rad: 10);
      c.drawCircle(o, 16, fillP(cd.accent));
      break;
    case 2: // ice spires
      final spire = [
        (0.0, 0.0, 1.0),
        (-0.55, -0.35, 0.55),
        (0.55, -0.35, 0.55),
        (-0.5, 0.45, 0.5),
        (0.5, 0.45, 0.5),
      ];
      for (final sp in spire) {
        final p = Offset(o.dx + sp.$1 * kw, o.dy + sp.$2 * kh);
        final s = sp.$3;
        c.drawPath(_cpoly([Offset(p.dx, p.dy - kh * 0.9 * s), Offset(p.dx + kw * 0.38 * s, p.dy), Offset(p.dx, p.dy + kh * 0.9 * s), Offset(p.dx - kw * 0.38 * s, p.dy)]), fillP(cd.roof));
        c.drawPath(_cpoly([Offset(p.dx, p.dy - kh * 0.9 * s), Offset(p.dx + kw * 0.38 * s, p.dy), Offset(p.dx, p.dy)]), fillP(withAlpha(0xFFFFFFFF, 0.55)));
        c.drawPath(_cpoly([Offset(p.dx, p.dy - kh * 0.9 * s), Offset(p.dx + kw * 0.38 * s, p.dy), Offset(p.dx, p.dy + kh * 0.9 * s), Offset(p.dx - kw * 0.38 * s, p.dy)]), strokeP(0xFFFFFFFF, 2));
      }
      glow(c, o.dx, o.dy, kw * 1.2, 0xFF9AE0FF, alpha: 0.25 + 0.1 * math.sin(t * 2));
      break;
    case 3: // sandstone domes
      c.drawRRect(_crr(Rect.fromCenter(center: o, width: kw * 2.4, height: kh * 2.2), 18), fillP(cd.wall));
      c.drawCircle(o, kh * 0.95, fillP(cd.roof));
      c.drawCircle(o, kh * 0.95, strokeP(cd.trim, 4));
      c.drawCircle(o, kh * 0.4, fillP(0xFFFFF0A0));
      for (final sx in [-1.0, 1.0]) {
        for (final sy in [-1.0, 1.0]) {
          final p = Offset(o.dx + sx * kw * 1.05, o.dy + sy * kh * 0.9);
          c.drawCircle(p, kh * 0.36, fillP(cd.roof));
          c.drawCircle(p, kh * 0.36, strokeP(cd.trim, 3));
          c.drawCircle(p, kh * 0.12, fillP(cd.accent));
        }
      }
      break;
    case 4: // mountain terraces
      for (var i = 0; i < 4; i++) {
        final k = 1 - i * 0.2;
        final rr = Rect.fromCenter(center: Offset(o.dx, o.dy + (3 - i) * 7 - 14), width: kw * 2.5 * k, height: kh * 2.3 * k);
        c.drawRect(rr, fillP(mixColor(cd.wall, i.isEven ? 0xFF000000 : 0xFFFFFFFF, 0.12 + i * 0.03)));
        c.drawRect(rr, strokeP(cd.trim, 3));
      }
      c.drawRect(Rect.fromCenter(center: Offset(o.dx, o.dy - 10), width: kw * 0.8, height: kh * 0.7), fillP(cd.roof));
      c.drawLine(Offset(o.dx, o.dy + kh * 1.1), Offset(o.dx, o.dy + kh * 0.4), strokeP(cd.accent, 5));
      break;
    case 5: // floating castle: round keep on the water
      c.drawCircle(o, kh * 1.25, fillP(cd.wall));
      c.drawCircle(o, kh * 1.25, strokeP(cd.trim, 4));
      c.drawCircle(o, kh * 0.95, fillP(cd.roof));
      c.drawCircle(o, kh * 0.6, fillP(cd.wall));
      c.drawCircle(o, kh * 0.32, fillP(cd.accent));
      break;
    case 6: // bamboo stockade: timber halls
      for (final dx in [-0.55, 0.55]) {
        final rr = Rect.fromCenter(center: Offset(o.dx + dx * kw, o.dy), width: kw * 0.9, height: kh * 1.5);
        c.drawRect(rr, fillP(cd.wall));
        c.drawRect(rr, strokeP(cd.trim, 3));
        c.drawRect(rr.deflate(8), fillP(cd.roof));
      }
      c.drawRect(Rect.fromCenter(center: o, width: kw * 0.7, height: kh * 1.1), fillP(cd.roof));
      c.drawCircle(o, 12, fillP(cd.accent));
      break;
    case 7: // forge: basalt keep with glowing chimneys
      _ctiers(c, o, kw, kh, 3, cd.roof, cd.wall, 0xFF6A5058, rad: 8);
      for (var i = 0; i < 3; i++) {
        final p = Offset(o.dx + (i - 1) * kw * 0.6, o.dy - kh * 0.15);
        c.drawCircle(p, 15, fillP(0xFF14100F));
        glow(c, p.dx, p.dy, 30 + 6 * math.sin(t * 4 + i), cd.accent, alpha: 0.6);
        c.drawCircle(p, 8, fillP(0xFFFF9A3A));
      }
      break;
    case 8: // imperial palace: gold-roofed pavilions
      for (var ix = -1; ix <= 1; ix++) {
        for (var iy = -1; iy <= 1; iy++) {
          if (ix == 0 && iy == 0) continue;
          final p = Offset(o.dx + ix * kw * 0.95, o.dy + iy * kh * 0.9);
          final rr = Rect.fromCenter(center: p, width: kw * 0.62, height: kh * 0.56);
          c.drawRRect(_crr(rr, 6), fillP(cd.roof));
          c.drawRRect(_crr(rr, 6), strokeP(cd.trim, 2.5));
        }
      }
      _ctiers(c, o, kw * 0.7, kh * 0.7, 3, cd.roof, cd.wall, cd.accent, rad: 10);
      c.drawCircle(o, 10, fillP(0xFFFFFFFF));
      break;
    case 9: // star fortress
      c.drawPath(_cpoly(_cstar(o, math.min(r.width, r.height) * 0.46, math.min(r.width, r.height) * 0.30, 8, math.pi / 8)), fillP(withAlpha(cd.wall, 0.95)));
      c.drawPath(_cpoly(_cstar(o, math.min(r.width, r.height) * 0.46, math.min(r.width, r.height) * 0.30, 8, math.pi / 8)), strokeP(cd.trim, 5));
      c.drawPath(_cpoly(_cstar(o, kh * 0.95, kh * 0.6, 6, 0)), fillP(cd.roof));
      c.drawPath(_cpoly(_cstar(o, kh * 0.95, kh * 0.6, 6, 0)), strokeP(cd.accent, 3));
      c.drawCircle(o, kh * 0.25, fillP(cd.accent));
      break;
    case 10: // sakura keep wrapped in blossom trees
      _ctiers(c, o, kw * 0.85, kh * 0.85, 3, cd.roof, cd.wall, 0xFFFFFFFF, rad: 30);
      for (var i = 0; i < 14; i++) {
        final a = i * kTau / 14 + 0.2;
        final p = Offset(o.dx + math.cos(a) * kw * 1.55, o.dy + math.sin(a) * kh * 1.5);
        c.drawCircle(p, 26, fillP(withAlpha(0xFF7A5A3A, 0.9)));
        c.drawCircle(p, 22, fillP(withAlpha(cd.accent, 0.85)));
        c.drawCircle(p.translate(-6, -6), 10, fillP(withAlpha(0xFFFFFFFF, 0.5)));
      }
      break;
    case 11: // iron bastion: steel drums and rivets
      c.drawPath(_cpoly(_cstar(o, kh * 1.05, kh * 1.05, 8, math.pi / 8)), fillP(cd.wall));
      c.drawPath(_cpoly(_cstar(o, kh * 1.05, kh * 1.05, 8, math.pi / 8)), strokeP(cd.accent, 4));
      c.drawCircle(o, kh * 0.55, fillP(cd.roof));
      c.drawCircle(o, kh * 0.55, strokeP(cd.accent, 3));
      for (var i = 0; i < 8; i++) {
        final a = i * kTau / 8;
        c.drawCircle(Offset(o.dx + math.cos(a) * kh * 0.8, o.dy + math.sin(a) * kh * 0.8), 5, fillP(cd.trim));
      }
      for (final sx in [-1.0, 1.0]) {
        for (final sy in [-1.0, 1.0]) {
          final p = Offset(o.dx + sx * kw * 1.45, o.dy + sy * kh * 1.2);
          c.drawCircle(p, 38, fillP(cd.wall));
          c.drawCircle(p, 38, strokeP(cd.accent, 3));
          c.drawCircle(p, 16, fillP(cd.roof));
        }
      }
      break;
    case 12: // moon pagoda: nested diamonds
      for (var i = 0; i < 6; i++) {
        final k = 1 - i * 0.15;
        final rr = kh * 1.35 * k;
        c.drawPath(_cpoly([Offset(o.dx, o.dy - rr), Offset(o.dx + rr, o.dy), Offset(o.dx, o.dy + rr), Offset(o.dx - rr, o.dy)]), fillP(i.isEven ? cd.wall : cd.roof));
        c.drawPath(_cpoly([Offset(o.dx, o.dy - rr), Offset(o.dx + rr, o.dy), Offset(o.dx, o.dy + rr), Offset(o.dx - rr, o.dy)]), strokeP(cd.accent, 2));
      }
      glow(c, o.dx, o.dy, kh * 1.0, 0xFFE8F0FF, alpha: 0.35 + 0.15 * math.sin(t * 2));
      break;
    case 13: // swamp ruin: broken keep
      _ctiers(c, o, kw * 0.9, kh * 0.9, 2, cd.roof, cd.wall, cd.trim, rad: 6);
      c.drawRect(Rect.fromCenter(center: Offset(o.dx + kw * 0.5, o.dy - kh * 0.4), width: kw * 0.5, height: kh * 0.5), fillP(0xFF3E4C34));
      for (var i = 0; i < 7; i++) {
        c.drawCircle(Offset(o.dx + math.cos(i * 1.9) * kw * 0.8, o.dy + math.sin(i * 2.7) * kh * 0.7), 14, fillP(withAlpha(0xFF6AA040, 0.5)));
      }
      break;
    case 14: // storm cliff: keep with lightning rods
      _ctiers(c, o, kw, kh, 3, cd.roof, cd.wall, 0xFF8A94B8, rad: 12);
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2 + math.pi / 4;
        final p = Offset(o.dx + math.cos(a) * kw * 0.8, o.dy + math.sin(a) * kh * 0.8);
        c.drawLine(p, p.translate(0, -22), strokeP(0xFFCCD4F0, 3));
        final fl = 0.5 + 0.5 * math.sin(t * 9 + i * 2);
        glow(c, p.dx, p.dy - 22, 18 + 10 * fl, cd.accent, alpha: 0.5 + 0.4 * fl);
      }
      break;
    default: // grand citadel: concentric walls, four keeps and a golden throne tower
      c.drawRRect(_crr(r.deflate(96), 16), strokeP(cd.accent, 6));
      c.drawRRect(_crr(r.deflate(112), 12), strokeP(withAlpha(cd.trim, 0.8), 3));
      for (final sx in [-1.0, 1.0]) {
        for (final sy in [-1.0, 1.0]) {
          final p = Offset(o.dx + sx * (r.width / 2 - 170), o.dy + sy * (r.height / 2 - 150));
          _ctiers(c, p, 62, 62, 3, cd.roof, cd.wall, cd.accent, rad: 10);
        }
      }
      _ctiers(c, o, kw * 0.9, kh * 0.9, 5, cd.roof, cd.wall, cd.accent, rad: 14);
      c.drawCircle(o, 22, fillP(cd.accent));
      glow(c, o.dx, o.dy, 90, cd.accent, alpha: 0.35 + 0.12 * math.sin(t * 2));
      break;
  }
}

// ───────── corner towers (match the tower mounts used by the castle turrets) ─────────
void _cCornerTowers(Canvas c, CastleDef cd, Rect r, int towers) {
  final round = cd.style != 9 && cd.style != 4 && cd.style != 8;
  final rad = cd.style == 15 ? 74.0 : 54.0;
  for (final sx in [-1.0, 1.0]) {
    for (final sy in [-1.0, 1.0]) {
      final p = Offset(r.center.dx + sx * r.width / 2, r.center.dy + sy * r.height / 2);
      if (round) {
        c.drawCircle(p.translate(5, 7), rad, fillP(0x44000000));
        c.drawCircle(p, rad, fillP(cd.trim));
        c.drawCircle(p, rad * 0.78, fillP(cd.roof));
        c.drawCircle(p, rad * 0.30, fillP(cd.accent));
      } else {
        final rr = Rect.fromCenter(center: p, width: rad * 2, height: rad * 2);
        c.drawRRect(_crr(rr.shift(const Offset(5, 7)), 8), fillP(0x44000000));
        c.drawRRect(_crr(rr, 8), fillP(cd.trim));
        c.drawRRect(_crr(rr.deflate(12), 6), fillP(cd.roof));
        c.drawCircle(p, rad * 0.26, fillP(cd.accent));
      }
    }
  }
  // garrison towers (built in the supply cache) get a small stone base under the turret
  final mounts = castleMounts(cd, r.center.dx, r.center.dy);
  for (var i = 4; i < towers && i < mounts.length; i++) {
    final p = Offset(mounts[i].$1, mounts[i].$2);
    c.drawCircle(p, 30, fillP(cd.trim));
    c.drawCircle(p, 22, fillP(cd.roof));
  }
}

// ───────── gate ─────────
void _cGate(Canvas c, CastleDef cd, Rect r) {
  final gw = math.min(130.0, r.width * 0.2);
  final gr = Rect.fromLTWH(r.center.dx - gw / 2, r.bottom - 26, gw, 40);
  c.drawRRect(_crr(gr, 8), fillP(0xFF2A1A12));
  c.drawRRect(_crr(gr, 8), strokeP(cd.accent, 4));
  c.drawLine(Offset(gr.center.dx, gr.top + 2), Offset(gr.center.dx, gr.bottom - 2), strokeP(withAlpha(cd.accent, 0.6), 2));
}

// ───────── damage ─────────
void _cDamage(Canvas c, CastleDef cd, Rect r, double frac, double t) {
  if (frac > 0.72) return;
  final n = frac > 0.45 ? 6 : (frac > 0.2 ? 11 : 16);
  final o = r.center;
  for (var i = 0; i < n; i++) {
    final x = o.dx + math.cos(i * 2.399) * r.width * 0.42 * (0.4 + (i % 5) * 0.13);
    final y = o.dy + math.sin(i * 1.713) * r.height * 0.42 * (0.4 + (i % 4) * 0.15);
    final p = Offset(x, y);
    // cracks
    c.drawPath(
        Path()
          ..moveTo(p.dx, p.dy)
          ..lineTo(p.dx + 22, p.dy + 10)
          ..lineTo(p.dx + 12, p.dy + 30)
          ..lineTo(p.dx + 34, p.dy + 44),
        strokeP(0xCC1A1210, 3));
    if (frac < 0.45 && i % 2 == 0) {
      c.drawCircle(p, 26, fillP(withAlpha(0xFF000000, 0.35)));
      glow(c, p.dx, p.dy, 34 + 8 * math.sin(t * 6 + i), 0xFFFF7A2A, alpha: 0.55);
    }
    if (frac < 0.2 && i % 3 == 0) {
      c.drawCircle(p.translate(math.sin(t * 2 + i) * 6, -26 - (t * 20 + i * 9) % 40), 14, fillP(withAlpha(0xFF3A3A3A, 0.35)));
    }
  }
}

// ───────── name and health bar above the castle ─────────
void _cBar(Canvas c, CastleDef cd, Rect r, Ally? ally, double frac) {
  final w = math.min(r.width, 560.0);
  final x = r.center.dx - w / 2, y = r.top - 74;
  c.drawRRect(_crr(Rect.fromLTWH(x - 4, y - 4, w + 8, 24), 8), fillP(0xCC120A10));
  c.drawRRect(_crr(Rect.fromLTWH(x, y, w * frac, 16), 6), fillP(frac < 0.3 ? 0xFFFF4A4A : (frac < 0.6 ? 0xFFFFB84A : 0xFF6AE08A)));
  final hp = ally == null ? '' : '${ally.hp.round()} / ${ally.maxHp.round()}';
  final tp = cachedText(hp, 0xFFFFFFFF, 13);
  tp.paint(c, Offset(r.center.dx - tp.width / 2, y + 0));
  final nm = cachedText('${cd.kanji}  ${cd.name}', 0xFFFFE9B0, 20);
  nm.paint(c, Offset(r.center.dx - nm.width / 2, y - 30));
}
