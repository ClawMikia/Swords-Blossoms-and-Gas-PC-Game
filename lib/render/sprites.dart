import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../core/data.dart';
import '../core/gfx.dart';
import '../core/round9_data.dart';
import '../core/round11_data.dart';
import '../core/math.dart';
import '../core/world.dart';

// Shared paints: every draw call copies the paint state, so mutating them between calls is safe.
final Paint _fp = Paint()..style = PaintingStyle.fill;
final Paint _sp = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;

Paint fillP(int c) {
  _fp.color = Color(c);
  return _fp;
}

Paint strokeP(int c, double w) {
  _sp.color = Color(c);
  _sp.strokeWidth = w;
  return _sp;
}

/// Cheap glow: three stacked translucent circles.
void glow(Canvas c, double x, double y, double r, int color, {double alpha = 1}) {
  final o = Offset(x, y);
  final layers = Gfx.p.glowLayers; // graphics preset: 3 = original, 2 = two circles, 1 = one circle
  if (layers >= 3) {
    c.drawCircle(o, r, fillP(withAlpha(color, 0.12 * alpha)));
    c.drawCircle(o, r * 0.66, fillP(withAlpha(color, 0.2 * alpha)));
    c.drawCircle(o, r * 0.36, fillP(withAlpha(color, 0.4 * alpha)));
  } else if (layers == 2) {
    c.drawCircle(o, r * 0.8, fillP(withAlpha(color, 0.18 * alpha)));
    c.drawCircle(o, r * 0.36, fillP(withAlpha(color, 0.4 * alpha)));
  } else {
    c.drawCircle(o, r * 0.6, fillP(withAlpha(color, 0.3 * alpha)));
  }
}

final Path _petalPath = Path()
  ..moveTo(0, 1)
  ..cubicTo(-1.0, 0.5, -0.95, -0.8, -0.22, -1.0)
  ..lineTo(0, -0.62)
  ..lineTo(0.22, -1.0)
  ..cubicTo(0.95, -0.8, 1.0, 0.5, 0, 1)
  ..close();

void drawPetal(Canvas c, double x, double y, double size, double rot, int color) {
  c.save();
  c.translate(x, y);
  c.rotate(rot);
  c.scale(size * 0.8, size);
  c.drawPath(_petalPath, fillP(color));
  c.restore();
}

/// A full five-petal sakura blossom.
void drawBlossom(Canvas c, double x, double y, double r, int color, {double rot = 0}) {
  for (var i = 0; i < 5; i++) {
    final a = rot + i * kTau / 5;
    drawPetal(c, x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55, r * 0.55, a + kPi / 2, color);
  }
  c.drawCircle(Offset(x, y), r * 0.16, fillP(0xFFFFE08A));
}

// ───────────────────────── Avatars ─────────────────────────
/// Round 9 guns (machine guns, LMGs, HMGs, toxic sprays, flamethrowers): built from the family and the tier so each looks different.
void _drawWeapon9(Canvas c, int wi) {
  final w = kWeapons[wi];
  const steel = 0xFF3A3F4A, dark = 0xFF22252B, wood = 0xFF6B4A2B;
  RRect rr(double x, double y, double wd, double h, double r) => RRect.fromRectAndRadius(Rect.fromLTWH(x, y, wd, h), Radius.circular(r));
  if (wi >= kGatlingStart) {
    // gatling gun: a cluster of rotating barrels, a big drum and a cooling shroud
    final i = wi - kGatlingStart;
    c.drawRRect(rr(-4, -4, 12, 8, 2), fillP(dark));
    c.drawRRect(rr(6, -5.5, 14, 11, 3), fillP(steel));
    for (final y in [-4.0, 0.0, 4.0]) {
      c.drawRect(Rect.fromLTWH(18, y - 1.4, 30 + (i % 3) * 2, 2.8), fillP(0xFF565C6A));
    }
    c.drawRect(const Rect.fromLTWH(30, -6, 3, 12), fillP(0xFFD4A94A));
    c.drawRect(Rect.fromLTWH(46 + (i % 3) * 2, -5.4, 3.2, 10.8), fillP(0xFF14161A));
    c.drawCircle(const Offset(12, 9), 7.5, fillP(0xFF4A5A2A));
    c.drawCircle(const Offset(12, 9), 3.2, fillP(0xFF8A9A5A));
    glow(c, 50, 0, 4 + i * 0.4, w.color, alpha: 0.35);
  } else if (wi < kLmgStart) {
    // assault rifle: stock, receiver, barrel, curved magazine, accent stripe
    final i = wi - kMgStart;
    final len = 28.0 + (i % 5) * 2.0;
    c.drawRRect(rr(0, -2.2, 8, 4.4, 1.5), fillP(i % 2 == 0 ? wood : dark));
    c.drawRRect(rr(6, -2.8, len - 6, 5.6, 2), fillP(steel));
    c.drawRect(Rect.fromLTWH(len - 2, -1.1, 12, 2.2), fillP(dark));
    c.drawRect(Rect.fromLTWH(len + 8, -2, 2.5, 4), fillP(0xFF14161A));
    final mx = 16.0 + (i % 3) * 2;
    c.drawPath(
        Path()
          ..moveTo(mx, 2.6)
          ..lineTo(mx + 4.4, 2.6)
          ..lineTo(mx + 5.6 + (i % 4) * 0.5, 10 + (i % 3))
          ..lineTo(mx + 1.4, 10 + (i % 3))
          ..close(),
        fillP(dark));
    c.drawLine(Offset(8, -2.8), Offset(len, -2.8), strokeP(w.color, 1.2));
    if (i >= 10) c.drawRect(Rect.fromLTWH(14, -5, 8, 2.4), fillP(0xFF2A2F3A)); // optic
  } else if (wi < kHmgStart) {
    // light machine gun: long barrel, box magazine, bipod
    final i = wi - kLmgStart;
    c.drawRRect(rr(0, -2.4, 9, 4.8, 1.5), fillP(wood));
    c.drawRRect(rr(7, -3.2, 26, 6.4, 2), fillP(steel));
    c.drawRect(const Rect.fromLTWH(32, -1.4, 16, 2.8), fillP(dark));
    c.drawRect(const Rect.fromLTWH(46, -2.6, 3, 5.2), fillP(0xFF14161A));
    c.drawRRect(rr(14, 3, 11, 8.5 + (i % 3), 2), fillP(0xFF4A5A2A));
    c.drawLine(const Offset(38, 1.5), const Offset(34, 9), strokeP(dark, 1.6));
    c.drawLine(const Offset(38, 1.5), const Offset(42, 9), strokeP(dark, 1.6));
    c.drawLine(const Offset(8, -3.2), Offset(32, -3.2), strokeP(w.color, 1.2));
  } else if (wi < kToxicStart) {
    // heavy machine gun: thick shrouded barrel, big ammo box, tripod feet
    final i = wi - kHmgStart;
    c.drawRRect(rr(-2, -3, 10, 6, 2), fillP(dark));
    c.drawRRect(rr(6, -4.4, 24, 8.8, 2.5), fillP(steel));
    c.drawRRect(rr(28, -3.2, 20, 6.4, 2), fillP(0xFF2A2F3A));
    c.drawRect(Rect.fromLTWH(46, -4.4, 4 + (i % 3) * 0.8, 8.8), fillP(0xFF14161A));
    c.drawRect(const Rect.fromLTWH(28, -4.6, 2.4, 9.2), fillP(0xFFD4A94A));
    c.drawRRect(rr(12, 4.4, 14, 9, 2), fillP(0xFF4A5A2A));
    c.drawLine(const Offset(36, 3), const Offset(32, 12), strokeP(dark, 2));
    c.drawLine(const Offset(36, 3), const Offset(41, 12), strokeP(dark, 2));
    glow(c, 50, 0, 4 + i * 0.3, w.color, alpha: 0.35);
  } else if (wi < kFlameStart) {
    // toxic sprayer: nozzle, hose and one or two green tanks
    final i = wi - kToxicStart;
    c.drawRRect(rr(8, -2.6, 24, 5.2, 2), fillP(steel));
    c.drawRect(const Rect.fromLTWH(30, -3.6, 4, 7.2), fillP(0xFF2A2F3A));
    c.drawCircle(const Offset(8, 7), 5.5, fillP(0xFF5FA03A));
    c.drawCircle(const Offset(8, 7), 2.4, fillP(0xFFB8F07A));
    if (i >= 3) {
      c.drawCircle(const Offset(8, -7), 5, fillP(0xFF4A8A30));
      c.drawCircle(const Offset(8, -7), 2.2, fillP(0xFFB8F07A));
    }
    c.drawLine(const Offset(10, 6), const Offset(18, 1), strokeP(0xFF2A4A1A, 1.6));
    glow(c, 35, 0, 5 + i * 0.5, w.color, alpha: 0.7);
  } else {
    // flamethrower: long nozzle, fuel tank(s), glowing tip
    final i = wi - kFlameStart;
    c.drawRRect(rr(8, -2.5, 28 + (i % 3) * 2, 5, 2), fillP(steel));
    c.drawCircle(const Offset(6, 9), 6.5, fillP(0xFFB5342E));
    c.drawCircle(const Offset(6, 9), 3, fillP(0xFFFFC08A));
    if (i >= 3) {
      c.drawCircle(const Offset(6, -9), 6, fillP(0xFF8A2A1E));
      c.drawCircle(const Offset(6, -9), 2.6, fillP(0xFFFFC08A));
    }
    final tip = 36.0 + (i % 3) * 2;
    c.drawRect(Rect.fromLTWH(tip - 2, -3.5, 5, 7), fillP(0xFFFF8A2A));
    glow(c, tip + 5, 0, 7 + i * 0.5, w.color, alpha: 0.85);
  }
}

void drawWeapon(Canvas c, int wi) {
  if (wi >= kRound11Start) {
    _drawWeapon11(c, wi);
    return;
  }
  if (wi >= kRound9Start) {
    _drawWeapon9(c, wi);
    return;
  }
  final w = kWeapons[wi];
  const steel = 0xFF3A3F4A, wood = 0xFF6B4A2B, blade = 0xFFE8EEF4;
  switch (wi) {
    case kRiotWeapon: // riot shield held in front of the body
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, -15, 8, 30), const Radius.circular(4)), fillP(0xFF6A7A8A));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, -15, 8, 30), const Radius.circular(4)), strokeP(0xFF1B1016, 1.6));
      c.drawRect(const Rect.fromLTWH(14, -9, 4, 9), fillP(0xFF9FD3FF)); // visor slit
      c.drawLine(const Offset(13, 7), const Offset(19, 7), strokeP(w.color, 2));
      break;
    case 0: // pistol
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(10, -2.2, 14, 4.4), const Radius.circular(1.5)), fillP(steel));
      c.drawRect(const Rect.fromLTWH(10, -2.2, 4, 4.4), fillP(wood));
      break;
    case 1: // katana-rifle
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6, -2.6, 30, 5.2), const Radius.circular(2)), fillP(wood));
      c.drawRect(const Rect.fromLTWH(20, -1.4, 18, 2.8), fillP(steel));
      c.drawLine(const Offset(14, 4), const Offset(40, 4), strokeP(blade, 2));
      c.drawCircle(const Offset(12, 0), 2, fillP(w.color));
      break;
    case 2: // bow-rifle
      final bow = Path()
        ..moveTo(20, -14)
        ..quadraticBezierTo(32, 0, 20, 14);
      c.drawPath(bow, strokeP(0xFF8A5A2B, 3));
      c.drawLine(const Offset(20, -14), const Offset(14, 0), strokeP(0xFFEEE6D8, 1));
      c.drawLine(const Offset(14, 0), const Offset(20, 14), strokeP(0xFFEEE6D8, 1));
      c.drawRect(const Rect.fromLTWH(8, -1.6, 26, 3.2), fillP(wood));
      c.drawCircle(const Offset(34, 0), 2, fillP(w.color));
      break;
    case 3: // shotgun
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, -2.8, 28, 5.6), const Radius.circular(2)), fillP(steel));
      c.drawRect(const Rect.fromLTWH(18, -4, 8, 8), fillP(wood));
      c.drawCircle(const Offset(36, 0), 2.8, fillP(0xFF1A1A1A));
      break;
    case 4: // smg
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, -2.6, 20, 5.2), const Radius.circular(2)), fillP(steel));
      c.drawRect(const Rect.fromLTWH(14, 2, 4, 8), fillP(0xFF22252B));
      c.drawCircle(const Offset(28, 0), 2, fillP(w.color));
      break;
    case 5: // cannon
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6, -5, 28, 10), const Radius.circular(4)), fillP(0xFF4A3A2A));
      c.drawRect(const Rect.fromLTWH(14, -5, 3, 10), fillP(0xFFD4A94A));
      c.drawRect(const Rect.fromLTWH(26, -5, 3, 10), fillP(0xFFD4A94A));
      c.drawCircle(const Offset(34, 0), 5, fillP(0xFF1A1A1A));
      break;
    case 6: // rail
      c.drawRect(const Rect.fromLTWH(6, -2, 34, 4), fillP(0xFF2A2F3A));
      c.drawLine(const Offset(10, 0), const Offset(38, 0), strokeP(w.color, 2));
      c.drawLine(const Offset(22, -5), const Offset(40, -3), strokeP(0xFFB8C0D0, 2));
      c.drawLine(const Offset(22, 5), const Offset(40, 3), strokeP(0xFFB8C0D0, 2));
      break;
    case 7: // sprayer
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, -2.5, 22, 5), const Radius.circular(2)), fillP(steel));
      c.drawCircle(const Offset(10, 6), 5, fillP(0xFF5FA03A));
      c.drawCircle(const Offset(30, 0), 2.4, fillP(0xFF8AE04A));
      break;
    case 8: // katana
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, -2.2, 14, 4.4), const Radius.circular(2)), fillP(0xFF1B1B26));
      c.drawLine(const Offset(7, 0), const Offset(16, 0), strokeP(0xFFD4A94A, 1.2));
      c.drawCircle(const Offset(18, 0), 3.6, fillP(0xFFD4A94A));
      c.drawLine(const Offset(19, 0), const Offset(58, 0), strokeP(blade, 3));
      c.drawLine(const Offset(22, -1), const Offset(56, -1), strokeP(0xFFFFFFFF, 0.8));
      break;
    case 9: // naginata
      c.drawLine(const Offset(-6, 0), const Offset(74, 0), strokeP(0xFF6B4A2B, 3.2));
      c.drawCircle(const Offset(-6, 0), 2.6, fillP(0xFFD4A94A));
      c.drawPath(
          Path()
            ..moveTo(72, -2.4)
            ..quadraticBezierTo(98, -6, 104, 4)
            ..quadraticBezierTo(90, 1, 72, 2.4)
            ..close(),
          fillP(blade));
      break;
    case 10: // oni kanabo
      c.drawLine(const Offset(2, 0), const Offset(44, 0), strokeP(0xFF2A2A32, 5));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(40, -7, 22, 14), const Radius.circular(4)), fillP(0xFF3A3A44));
      for (var i = 0; i < 6; i++) {
        c.drawCircle(Offset(44 + (i % 3) * 7.0, i < 3 ? -7 : 7), 2.2, fillP(0xFFB8C0D0));
      }
      c.drawCircle(const Offset(62, 0), 2.4, fillP(0xFFB8C0D0));
      break;
    case 11: // kunai flurry
      for (final y in [-7.0, 7.0]) {
        c.drawLine(Offset(8, y), Offset(30, y), strokeP(0xFF3A3F4A, 2.4));
        c.drawPath(
            Path()
              ..moveTo(38, y)
              ..lineTo(28, y - 3)
              ..lineTo(28, y + 3)
              ..close(),
            fillP(blade));
        c.drawCircle(Offset(7, y), 2.6, strokeP(0xFFD4A94A, 1.4));
      }
      break;
    case 12: // flamethrower
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, -2.5, 28, 5), const Radius.circular(2)), fillP(steel));
      c.drawCircle(const Offset(6, 9), 6.5, fillP(0xFFB5342E));
      c.drawCircle(const Offset(6, 9), 3, fillP(0xFFFFC08A));
      c.drawRect(const Rect.fromLTWH(34, -3.5, 5, 7), fillP(0xFFFF8A2A));
      glow(c, 41, 0, 7, 0xFFFFA040, alpha: 0.8);
      break;
    case 13: // napalm thrower
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, -3.4, 30, 6.8), const Radius.circular(3)), fillP(0xFF2A2A32));
      c.drawCircle(const Offset(4, 9), 7, fillP(0xFF8A2A1E));
      c.drawCircle(const Offset(4, -9), 7, fillP(0xFF8A2A1E));
      c.drawRect(const Rect.fromLTWH(36, -4.5, 6, 9), fillP(0xFFFF5A1A));
      glow(c, 45, 0, 9, 0xFFFF6A2A, alpha: 0.9);
      break;
    case 14: // grenades
      glow(c, 22, 0, 9, 0xFF9AD05A, alpha: 0.5);
      c.drawCircle(const Offset(22, 0), 5.5, fillP(0xFF4F7A2A));
      c.drawLine(const Offset(19, 0), const Offset(25, 0), strokeP(0xFF2F4A1A, 1.2));
      c.drawCircle(const Offset(22, -6.5), 2.4, strokeP(0xFFE8D4A8, 1.4));
      break;
    case 15: // grenade launcher
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6, -5, 30, 10), const Radius.circular(4)), fillP(0xFF4A5A2A));
      c.drawCircle(const Offset(18, 7), 6, fillP(0xFFD4A94A));
      c.drawCircle(const Offset(18, 7), 3, fillP(0xFF3A3A2A));
      c.drawCircle(const Offset(36, 0), 5.4, fillP(0xFF1A1A1A));
      c.drawCircle(const Offset(36, 0), 3, fillP(0xFFFFC040));
      break;
    case 16: // rocket launcher
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-8, -5.5, 52, 11), const Radius.circular(4)), fillP(0xFF3A3F4A));
      c.drawPath(
          Path()
            ..moveTo(-8, -5.5)
            ..lineTo(-14, -9)
            ..lineTo(-14, 9)
            ..lineTo(-8, 5.5)
            ..close(),
          fillP(0xFF2A2F3A));
      c.drawPath(
          Path()
            ..moveTo(44, -4)
            ..lineTo(54, 0)
            ..lineTo(44, 4)
            ..close(),
          fillP(0xFFFF7A3A));
      c.drawRect(const Rect.fromLTWH(14, -8, 8, 3), fillP(0xFFD4A94A));
      break;
    case 17: // rocket pods
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, -8, 28, 16), const Radius.circular(3)), fillP(0xFF4A3A4A));
      for (final y in [-4.5, 0.0, 4.5]) {
        c.drawCircle(Offset(32, y), 3, fillP(0xFF1A1A1A));
        c.drawCircle(Offset(32, y), 1.6, fillP(0xFFFF9ACD));
      }
      c.drawRect(const Rect.fromLTWH(10, -8, 3, 16), fillP(0xFFFF9ACD));
      break;
    case 22: // M60: belt-fed machine gun with a bipod
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -3, 14, 6), const Radius.circular(2)), fillP(wood));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6, -3.6, 30, 7.2), const Radius.circular(2)), fillP(steel));
      c.drawLine(const Offset(36, 0), const Offset(56, 0), strokeP(0xFF22262E, 3));
      c.drawLine(const Offset(46, 0), const Offset(46, 3), strokeP(0xFF22262E, 1));
      c.drawLine(const Offset(40, 2), const Offset(36, 9), strokeP(0xFF22262E, 1.6));
      c.drawLine(const Offset(40, -2), const Offset(36, -9), strokeP(0xFF22262E, 1.6));
      c.drawRect(const Rect.fromLTWH(12, 3.4, 9, 6.5), fillP(0xFF5A5F3A));
      c.drawLine(const Offset(13, 9.5), const Offset(20, 9.5), strokeP(0xFFE8C860, 1.4));
      break;
    case 23: // minigun: spinning barrel cluster and an ammo drum
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2, -6, 26, 12), const Radius.circular(4)), fillP(0xFF3A3F4A));
      c.drawCircle(const Offset(12, 9), 7, fillP(0xFF5A5F3A));
      c.drawCircle(const Offset(12, 9), 7, strokeP(0xFFE8C860, 1.2));
      for (final oy in [-3.6, 0.0, 3.6]) {
        c.drawLine(Offset(28, oy), Offset(54, oy), strokeP(0xFF8A8F9A, 2.2));
      }
      c.drawCircle(const Offset(52, 0), 6, strokeP(0xFF22262E, 2));
      c.drawRect(const Rect.fromLTWH(26, -5, 3, 10), fillP(0xFF22262E));
      break;
    case 24: // homing missile launcher (1)
    case 25: // homing rocket launcher (1)
      final rk = wi == 25;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-8, rk ? -6 : -5, 50, rk ? 12 : 10), const Radius.circular(4)), fillP(rk ? 0xFF4A3A2A : 0xFF3A4A58));
      c.drawRect(Rect.fromLTWH(30, rk ? -6 : -5, 4, rk ? 12 : 10), fillP(0xFF22262E));
      c.drawCircle(Offset(44, 0), rk ? 5 : 4, fillP(rk ? 0xFFFF8A4A : 0xFF9FE8FF));
      c.drawRect(const Rect.fromLTWH(10, -8.5, 10, 3), fillP(0xFF22262E));
      c.drawCircle(const Offset(15, -8.5), 1.6, fillP(0xFFFF4A4A));
      break;
    case 26: // triple missile launcher
    case 27: // triple rocket launcher
      final r3 = wi == 27;
      for (final oy in [-8.0, -2.5, 3.0]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-4, oy, 44, 5.2), const Radius.circular(2)), fillP(r3 ? 0xFF4A3A2A : 0xFF3A4A58));
        c.drawCircle(Offset(41, oy + 2.6), 2.6, fillP(r3 ? 0xFFFF8A4A : 0xFF9FE8FF));
      }
      c.drawRect(const Rect.fromLTWH(8, -9.5, 4, 20), fillP(0xFF22262E));
      c.drawRect(const Rect.fromLTWH(26, -9.5, 4, 20), fillP(0xFF22262E));
      break;
    case 28: // land mine
      c.drawCircle(const Offset(20, 0), 9, fillP(0xFF3A3F2A));
      c.drawCircle(const Offset(20, 0), 9, strokeP(0xFFB0B8A0, 1.4));
      c.drawLine(const Offset(14, 0), const Offset(26, 0), strokeP(0xFF22262E, 1.4));
      c.drawLine(const Offset(20, -6), const Offset(20, 6), strokeP(0xFF22262E, 1.4));
      c.drawCircle(const Offset(20, 0), 2.2, fillP(0xFFFF4A4A));
      break;
    case 29: // flashbang canister
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, -5, 14, 10), const Radius.circular(3)), fillP(0xFFD8DCE4));
      c.drawRect(const Rect.fromLTWH(18, -5, 2.4, 10), fillP(0xFF3A3F4A));
      c.drawRect(const Rect.fromLTWH(22, -5, 2.4, 10), fillP(0xFF3A3F4A));
      c.drawCircle(const Offset(30, 0), 2.6, strokeP(0xFFE8D4A8, 1.4));
      glow(c, 22, 0, 12, 0xFFFFFFFF, alpha: 0.45);
      break;
    case 19: // iaido blade: long sheathed katana with a gold guard and a cyan edge glint
      c.drawLine(const Offset(5, 0), const Offset(17, 0), strokeP(0xFF1B1B26, 4.4));
      c.drawLine(const Offset(7, 0), const Offset(16, 0), strokeP(0xFFBFE9FF, 1.1));
      c.drawCircle(const Offset(19, 0), 3.8, fillP(0xFFD4A94A));
      c.drawLine(const Offset(21, 0), const Offset(62, 0), strokeP(0xFF22222E, 4.2));
      c.drawLine(const Offset(24, -1.6), const Offset(60, -1.6), strokeP(0xFF8A6A3A, 0.9));
      c.drawCircle(const Offset(62, 0), 2.2, fillP(0xFFBFE9FF));
      break;
    case 20: // ninjato: short straight blade, square guard, violet wrap
      c.drawLine(const Offset(3, 0), const Offset(14, 0), strokeP(0xFF3A2A5A, 3.8));
      c.drawLine(const Offset(5, 0), const Offset(13, 0), strokeP(0xFF9C8CF0, 1));
      c.drawRect(const Rect.fromLTWH(14, -4, 3, 8), fillP(0xFF1A1A22));
      c.drawLine(const Offset(17, 0), const Offset(48, 0), strokeP(0xFFD8DEE8, 3.2));
      c.drawLine(const Offset(19, -0.8), const Offset(46, -0.8), strokeP(0xFFFFFFFF, 0.7));
      c.drawPath(
          Path()
            ..moveTo(48, -1.6)
            ..lineTo(53, 0)
            ..lineTo(48, 1.6)
            ..close(),
          fillP(0xFFD8DEE8));
      break;
    case 21: // aiki bokken: oak training sword
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(4, -2.6, 58, 5.2), const Radius.circular(2.6)), fillP(0xFFC8A064));
      c.drawLine(const Offset(24, -1), const Offset(58, -1), strokeP(0xFFA07A44, 0.8));
      c.drawLine(const Offset(24, 1), const Offset(54, 1), strokeP(0xFFE0BC84, 0.7));
      c.drawRect(const Rect.fromLTWH(15, -4.4, 3, 8.8), fillP(0xFF4A3220));
      c.drawLine(const Offset(5, 0), const Offset(14, 0), strokeP(0xFF8A2A2A, 3.2));
      break;
    default: // Aiki-Jō: long wooden staff held in both hands
      c.drawLine(const Offset(-14, 0), const Offset(96, 0), strokeP(0xFF6A4A2A, 5));
      c.drawLine(const Offset(-14, -1), const Offset(96, -1), strokeP(0xFFD9B77A, 3));
      c.drawCircle(const Offset(96, 0), 2.6, fillP(0xFFB98F52));
      c.drawCircle(const Offset(-14, 0), 2.6, fillP(0xFFB98F52));
      c.drawRect(const Rect.fromLTWH(34, -3.2, 3, 6.4), fillP(0xFFC8283A));
      c.drawRect(const Rect.fromLTWH(60, -3.2, 3, 6.4), fillP(0xFFC8283A));
  }
}

/// Top-down samurai, facing +x after [angle] rotation.
void drawAvatar(Canvas c, AvatarDef a,
    {double angle = 0, double walk = 0, int weapon = 0, double scale = 1, bool downed = false, double flash = 0, bool shield = false, double swing = 0, double swingDir = 1}) {
  c.save();
  c.rotate(angle);
  if (scale != 1) c.scale(scale);
  c.drawOval(Rect.fromCenter(center: const Offset(0, 3), width: 36, height: 28), fillP(0x33000000));
  if (downed) {
    c.rotate(0.5);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 30, height: 20), fillP(mixColor(a.kimono, 0xFF808080, 0.6)));
    c.drawCircle(const Offset(8, 0), 7, fillP(mixColor(a.skin, 0xFF999999, 0.4)));
    c.restore();
    return;
  }
  final sw = math.sin(walk);
  // feet
  c.drawOval(Rect.fromCenter(center: Offset(4 * sw, -6), width: 11, height: 7), fillP(a.hakama));
  c.drawOval(Rect.fromCenter(center: Offset(-4 * sw, 6), width: 11, height: 7), fillP(a.hakama));
  // hakama skirt + kimono body
  c.drawOval(Rect.fromCenter(center: const Offset(-3, 0), width: 22, height: 27), fillP(a.hakama));
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 0), width: 17, height: 28), const Radius.circular(8)), fillP(a.kimono));
  // obi sash
  c.drawRect(Rect.fromCenter(center: const Offset(2, 0), width: 5, height: 25), fillP(a.accent));
  c.drawCircle(const Offset(-3, 0), 2.6, fillP(a.accent));
  // sakura pattern on kimono
  const pink = 0xFFFFC2D1;
  c.drawCircle(const Offset(-4, -8), 1.7, fillP(pink));
  c.drawCircle(const Offset(-2, 8), 1.7, fillP(pink));
  c.drawCircle(const Offset(5, -9), 1.4, fillP(pink));
  c.drawCircle(const Offset(6, 8.5), 1.4, fillP(pink));
  // arms to weapon
  c.drawLine(const Offset(2, -11), const Offset(15, -1.5), strokeP(a.kimono, 5));
  c.drawLine(const Offset(2, 11), const Offset(19, 2), strokeP(a.kimono, 5));
  c.save();
  c.translate(1, 0);
  if (swing > 0) {
    c.rotate((-1.2 + 2.4 * (1 - swing)) * swingDir);
  } else if (kWeapons[weapon].isMelee) {
    c.rotate(0.35);
  }
  drawWeapon(c, weapon);
  c.restore();
  c.drawCircle(const Offset(15, -1.5), 2.4, fillP(a.skin));
  c.drawCircle(const Offset(19, 2), 2.4, fillP(a.skin));
  // head
  c.drawCircle(const Offset(0, 0), 8.5, fillP(a.skin));
  switch (a.hairStyle) {
    case 0: // topknot
      c.drawCircle(const Offset(-2.5, 0), 7.5, fillP(a.hair));
      c.drawCircle(const Offset(-9, 0), 3.4, fillP(a.hair));
      c.drawLine(const Offset(-9, 0), const Offset(-4, 0), strokeP(a.accent, 1.5));
      break;
    case 1: // ponytail
      c.drawCircle(const Offset(-2.5, 0), 7.6, fillP(a.hair));
      c.drawLine(const Offset(-8, 0), Offset(-18, 5 * math.sin(walk * 0.7)), strokeP(a.hair, 4));
      c.drawCircle(const Offset(-8, 0), 2.2, fillP(a.accent));
      break;
    case 2: // kasa hat
      c.drawCircle(Offset.zero, 15, fillP(0xFFD9B97A));
      c.drawCircle(Offset.zero, 10, strokeP(0xFFB08E4A, 1.2));
      c.drawCircle(Offset.zero, 5, strokeP(0xFFB08E4A, 1.2));
      c.drawCircle(Offset.zero, 2.4, fillP(a.accent));
      break;
    case 3: // kabuto
      c.drawCircle(Offset.zero, 10.5, fillP(0xFF6A6F7A));
      c.drawCircle(Offset.zero, 7, fillP(0xFF8A90A0));
      c.drawLine(const Offset(5, -4), const Offset(17, -11), strokeP(a.accent, 3));
      c.drawLine(const Offset(5, 4), const Offset(17, 11), strokeP(a.accent, 3));
      c.drawCircle(Offset.zero, 2.2, fillP(a.accent));
      break;
    case 4: // long hair
      c.drawOval(Rect.fromCenter(center: const Offset(-9, 0), width: 20, height: 17), fillP(a.hair));
      c.drawCircle(const Offset(-2, 0), 7.5, fillP(a.hair));
      c.drawCircle(const Offset(-2, -6), 2, fillP(a.accent));
      break;
    case 5: // headband
      c.drawCircle(const Offset(-2.5, 0), 7.5, fillP(a.hair));
      c.drawCircle(Offset.zero, 8.6, strokeP(a.accent, 2.6));
      c.drawLine(const Offset(-8, 0), Offset(-16, 4 * sw), strokeP(a.accent, 2));
      c.drawLine(const Offset(-8, 0), Offset(-15, -4 * sw - 2), strokeP(a.accent, 2));
      break;
    case 6: // bald monk with beads
      c.drawCircle(const Offset(-1, 0), 11.5, strokeP(a.accent, 2));
      c.drawCircle(const Offset(5, 0), 1.2, fillP(0xFF8A2A1A));
      break;
    default: // ninja hood
      c.drawCircle(const Offset(-1, 0), 9.4, fillP(a.hair));
      c.drawLine(const Offset(6, -3), const Offset(6, 3), strokeP(a.skin, 2.4));
      c.drawLine(const Offset(-8, 0), Offset(-17, 4 * sw), strokeP(a.accent, 3));
  }
  if (a.hairStyle != 2 && a.hairStyle != 7) {
    c.drawCircle(const Offset(6.5, -3), 1.1, fillP(0xFF1A1A1A));
    c.drawCircle(const Offset(6.5, 3), 1.1, fillP(0xFF1A1A1A));
  }
  if (flash > 0) c.drawCircle(Offset.zero, 17, fillP(withAlpha(0xFFFFFFFF, flash * 2.2)));
  if (shield) {
    c.drawCircle(Offset.zero, 22, strokeP(0xCCFFE08A, 2.5));
    c.drawCircle(Offset.zero, 22, fillP(0x22FFE08A));
  }
  c.restore();
}

// ───────────────────────── Zombies ─────────────────────────
void drawZombie(Canvas c, ZombieDef d,
    {double angle = 0, double walk = 0, double flash = 0, double swing = 0, double rise = 0, double charge = 0, double t = 0, bool burning = false, bool asleep = false, double size = 1}) {
  if (d.acc >= 27) {
    drawMechaBoss(c, d, angle: angle, walk: walk, flash: flash, t: t, burning: burning, rise: rise, size: size);
    return;
  }
  if (d.acc >= 20) {
    drawRaider(c, d, angle: angle, walk: walk, flash: flash, t: t, burning: burning, rise: rise);
    return;
  }
  c.save();
  c.rotate(angle);
  final s = d.radius * size / 13 * (1 - 0.5 * rise);
  c.scale(s);
  final sw = math.sin(walk * 2);
  c.drawOval(Rect.fromCenter(center: const Offset(0, 3), width: 36, height: 28), fillP(0x40000000));
  if (d.boss) {
    glow(c, 0, 0, 34, 0xFF9AE04A, alpha: 0.5 + 0.3 * math.sin(t * 4));
  }
  if (charge > 0) glow(c, 0, 0, 26, 0xFFFF4A4A, alpha: 0.9);
  // legs
  c.drawOval(Rect.fromCenter(center: Offset(3 * sw, -6), width: 10, height: 7), fillP(mixColor(d.cloth, 0xFF000000, 0.3)));
  c.drawOval(Rect.fromCenter(center: Offset(-3 * sw, 6), width: 10, height: 7), fillP(mixColor(d.cloth, 0xFF000000, 0.3)));
  // reaching arms
  final reach = 15 + 8 * swing + 2 * sw;
  c.drawLine(const Offset(0, -10), Offset(reach, -6 - sw), strokeP(d.body, 4.6));
  c.drawLine(const Offset(0, 10), Offset(reach - 2 * sw, 6 + sw), strokeP(d.body, 4.6));
  for (final sy in [-1.0, 1.0]) {
    final hx = reach + (sy > 0 ? -2 * sw : 0), hy = sy * (6 + sy * sw);
    c.drawLine(Offset(hx, hy), Offset(hx + 5, hy - 1.5), strokeP(0xFFE8E4D4, 1.2));
    c.drawLine(Offset(hx, hy), Offset(hx + 5, hy + 1.5), strokeP(0xFFE8E4D4, 1.2));
  }
  // torso
  c.drawOval(Rect.fromCenter(center: const Offset(-1, 0), width: 19, height: 26), fillP(d.cloth));
  c.drawLine(const Offset(-5, -6), const Offset(2, 2), strokeP(0xAA2A1A1A, 1.4));
  c.drawCircle(const Offset(-3, 6), 2.2, fillP(0xAA5A1A1A));
  if (d.acc == 5) {
    for (var i = 0; i < 14; i++) {
      final a = i / 14 * kTau;
      c.drawLine(Offset(math.cos(a) * 8, math.sin(a) * 10), Offset(math.cos(a) * 15, math.sin(a) * 17), strokeP(d.cloth, 2.4));
    }
  }
  // head
  final headC = d.acc == 13 ? 0xFFEDE8D8 : d.body;
  c.drawCircle(const Offset(2, 0), d.acc == 13 ? 9.5 : 8, fillP(headC));
  switch (d.acc) {
    case 1: // kabuto
      c.drawCircle(const Offset(1, 0), 9.6, fillP(0xFF4A4F5A));
      c.drawCircle(const Offset(1, 0), 6, fillP(0xFF6A7080));
      c.drawArc(Rect.fromCircle(center: const Offset(-2, 0), radius: 11), 1.9, 2.5, false, strokeP(0xFF3A3F4A, 3));
      break;
    case 2: // kasa
      c.drawCircle(const Offset(1, 0), 13, fillP(0xFFB89A5A));
      c.drawCircle(const Offset(1, 0), 8, strokeP(0xFF8A6E3A, 1.2));
      c.drawCircle(const Offset(1, 0), 3.5, strokeP(0xFF8A6E3A, 1.2));
      break;
    case 3: // oni mask
      c.drawCircle(const Offset(4, 0), 6.5, fillP(0xFFC83A3A));
      c.drawLine(const Offset(6, -5), const Offset(14, -8), strokeP(0xFFEEE6D8, 2.6));
      c.drawLine(const Offset(6, 5), const Offset(14, 8), strokeP(0xFFEEE6D8, 2.6));
      c.drawLine(const Offset(9, -2), const Offset(9, 2), strokeP(0xFFFFFFFF, 1.4));
      break;
    case 4: // long hair
      c.drawOval(Rect.fromCenter(center: const Offset(-6, 0), width: 22, height: 20), fillP(0xFF14141A));
      c.drawCircle(const Offset(1, 0), 7.5, fillP(0xFF14141A));
      for (var i = -2; i <= 2; i++) {
        c.drawLine(Offset(-8, i * 3.0), Offset(-18 - sw * 2, i * 4.0), strokeP(0xFF14141A, 1.6));
      }
      break;
    case 6: // ronin topknot and sword
      c.drawCircle(const Offset(0, 0), 7, fillP(0xFF1A1A1A));
      c.drawCircle(const Offset(-8, 0), 3, fillP(0xFF1A1A1A));
      c.drawLine(const Offset(-10, -9), const Offset(10, 9), strokeP(0xFFC8CCD6, 2));
      break;
    case 7: // hachimaki
      c.drawCircle(const Offset(2, 0), 8.8, strokeP(0xFFE8E4D4, 2.6));
      c.drawLine(const Offset(-5, 0), Offset(-13, 4 * sw), strokeP(0xFFE8E4D4, 2));
      break;
    case 8: // tengu
      c.drawPath(
          Path()
            ..moveTo(7, -3)
            ..lineTo(22, 0)
            ..lineTo(7, 3)
            ..close(),
          fillP(0xFFD83A2A));
      c.drawRect(const Rect.fromLTWH(-2, -3, 6, 6), fillP(0xFF1A1A1A));
      break;
    case 9: // monk beads
      c.drawCircle(const Offset(1, 0), 11, strokeP(0xFF6A3A1A, 2.4));
      break;
    case 10: // kanzashi hair
      c.drawCircle(const Offset(-3, 0), 7.5, fillP(0xFF14141A));
      c.drawCircle(const Offset(-6, -5), 2.2, fillP(0xFFFF8FB0));
      c.drawCircle(const Offset(-6, 5), 2.2, fillP(0xFFFFE08A));
      c.drawLine(const Offset(-8, -5), const Offset(-14, -9), strokeP(0xFFFFE08A, 1.4));
      break;
    case 11: // plague beak
      c.drawCircle(const Offset(1, 0), 12, fillP(0xFF1E1E24));
      c.drawPath(
          Path()
            ..moveTo(6, -4)
            ..lineTo(21, 0)
            ..lineTo(6, 4)
            ..close(),
          fillP(0xFF8A8A94));
      c.drawCircle(const Offset(6, -4), 2, fillP(0xFFFFE08A));
      c.drawCircle(const Offset(6, 4), 2, fillP(0xFFFFE08A));
      break;
    case 14: // Plague Bell: a bronze bell seen from above
      c.drawCircle(const Offset(0, 0), 11.5, fillP(0xFFB8863A));
      c.drawCircle(const Offset(0, 0), 11.5, strokeP(0xFF6A4A1A, 1.6));
      c.drawCircle(const Offset(0, 0), 7.2, strokeP(0xFFE0B860, 1.4));
      c.drawCircle(const Offset(-3, -3), 2.2, fillP(0x66FFFFFF));
      c.drawCircle(const Offset(0, 0), 3, fillP(0xFF4A2A10));
      break;
    case 12: // boss horns + crown
      c.drawLine(const Offset(2, -6), const Offset(14, -16), strokeP(0xFFEEE6D8, 4));
      c.drawLine(const Offset(2, 6), const Offset(14, 16), strokeP(0xFFEEE6D8, 4));
      c.drawCircle(const Offset(0, 0), 9.2, strokeP(0xFFD4A94A, 2.2));
      break;
    case 13: // skull helm
      c.drawCircle(const Offset(5, -3), 2.4, fillP(0xFF1A1A1A));
      c.drawCircle(const Offset(5, 3), 2.4, fillP(0xFF1A1A1A));
      c.drawLine(const Offset(10, -2), const Offset(10, 2), strokeP(0xFF1A1A1A, 1.6));
      break;
    default:
      break;
  }
  if (d.acc != 3 && d.acc != 11 && d.acc != 2 && d.acc != 13) {
    c.drawCircle(const Offset(7, -3), 1.7, fillP(0xFFFFE04A));
    c.drawCircle(const Offset(7, 3), 1.7, fillP(0xFFFFE04A));
    if (d.acc != 8) c.drawOval(Rect.fromCenter(center: const Offset(9.5, 0), width: 3.4, height: 4.6), fillP(0xFF3A1A1A));
  }
  if (flash > 0) c.drawCircle(const Offset(0, 0), 16, fillP(withAlpha(0xFFFFFFFF, flash * 5)));
  if (burning) {
    glow(c, 0, 0, 24 + math.sin(t * 18) * 3, 0xFFFF8A2A, alpha: 0.9);
    c.drawCircle(Offset(math.sin(t * 22) * 5, -4), 5, fillP(0xCCFFD060));
  }
  if (asleep) c.drawCircle(const Offset(0, 0), 14, fillP(0x22000000));
  c.restore();
}

// ───────────────────────── Obstacles ─────────────────────────
void drawObstacle(Canvas c, ObstacleDef d, double r, {double hpFrac = 1, double t = 0, int seed = 0}) {
  c.drawOval(Rect.fromCenter(center: Offset(3, 5), width: r * 2.4, height: r * 2.0), fillP(0x40000000));
  switch (d.drawer) {
    case 0: // stone lantern
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 1.7, height: r * 1.7), Radius.circular(r * 0.3)), fillP(d.c2));
      c.drawPath(
          Path()
            ..moveTo(0, -r * 1.25)
            ..lineTo(r * 1.25, 0)
            ..lineTo(0, r * 1.25)
            ..lineTo(-r * 1.25, 0)
            ..close(),
          fillP(d.c1));
      c.drawCircle(Offset.zero, r * 0.55, fillP(d.c2));
      glow(c, 0, 0, r * 1.5 + math.sin(t * 3 + seed) * 2, 0xFFFFD98A, alpha: 0.9);
      c.drawCircle(Offset.zero, r * 0.28, fillP(0xFFFFF3C0));
      break;
    case 1: // torii pillar
      c.drawCircle(Offset(-r, 0), r * 0.55, fillP(d.c2));
      c.drawCircle(Offset(r, 0), r * 0.55, fillP(d.c2));
      c.drawCircle(Offset(-r, 0), r * 0.38, fillP(d.c1));
      c.drawCircle(Offset(r, 0), r * 0.38, fillP(d.c1));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 2.9, height: r * 0.6), const Radius.circular(3)), fillP(d.c2));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 2.5, height: r * 0.34), const Radius.circular(2)), fillP(d.c1));
      c.drawCircle(Offset(0, -r * 0.55), r * 0.14, fillP(d.c3));
      break;
    case 2: // sake barrel
      c.drawCircle(Offset.zero, r, fillP(d.c2));
      c.drawCircle(Offset.zero, r * 0.88, fillP(d.c1));
      for (var i = 0; i < 6; i++) {
        final a = i * kPi / 6;
        c.drawLine(Offset(math.cos(a) * r * 0.85, math.sin(a) * r * 0.85), Offset(-math.cos(a) * r * 0.85, -math.sin(a) * r * 0.85), strokeP(d.c2, 1));
      }
      c.drawCircle(Offset.zero, r * 0.55, strokeP(d.c3, 1.6));
      c.drawCircle(Offset.zero, r * 0.18, fillP(d.c3));
      break;
    case 3: // crate
      final rect = Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2);
      c.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), fillP(d.c1));
      c.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), strokeP(d.c2, 2.4));
      c.drawLine(rect.topLeft, rect.bottomRight, strokeP(d.c2, 2));
      c.drawLine(rect.topRight, rect.bottomLeft, strokeP(d.c2, 2));
      for (final o in [rect.topLeft, rect.topRight, rect.bottomLeft, rect.bottomRight]) {
        c.drawCircle(Offset(o.dx + (o.dx < 0 ? 3 : -3), o.dy + (o.dy < 0 ? 3 : -3)), 1.4, fillP(d.c3));
      }
      break;
    case 4: // bonsai
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r * 1.6, height: r * 1.6), const Radius.circular(4)), fillP(d.c2));
      const green = 0xFF4F8A4A;
      for (final o in [const Offset(-6, -4), const Offset(6, -3), const Offset(0, 6), const Offset(-1, -1)]) {
        c.drawCircle(o * (r / 22), r * 0.62, fillP(mixColor(green, d.c1, 0.15)));
      }
      for (var i = 0; i < 7; i++) {
        final a = i * 0.9 + seed;
        drawBlossom(c, math.cos(a) * r * 0.55, math.sin(a) * r * 0.5, 4, i.isEven ? d.c1 : d.c3, rot: a);
      }
      break;
    case 5: // boulder
      final p = Path();
      for (var i = 0; i < 9; i++) {
        final a = i / 9 * kTau;
        final rr = r * (0.82 + 0.28 * hashUnit(seed, i));
        final pt = Offset(math.cos(a) * rr, math.sin(a) * rr);
        if (i == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      p.close();
      c.drawPath(p, fillP(d.c2));
      c.save();
      c.translate(-2, -3);
      c.scale(0.82);
      c.drawPath(p, fillP(d.c1));
      c.restore();
      c.drawCircle(Offset(r * 0.3, -r * 0.2), r * 0.22, fillP(d.c3));
      c.drawCircle(Offset(-r * 0.4, r * 0.3), r * 0.16, fillP(d.c3));
      break;
    case 6: // bamboo cluster
      final bg = mixColor(0xFF4F9A4F, d.c1, 0.3);
      for (var i = 0; i < 5; i++) {
        final a = i / 5 * kTau + seed;
        final o = Offset(math.cos(a) * r * 0.5, math.sin(a) * r * 0.5);
        c.drawCircle(o, r * 0.42, fillP(mixColor(bg, 0xFF000000, 0.2)));
        c.drawCircle(o, r * 0.32, fillP(bg));
        c.drawCircle(o, r * 0.14, fillP(d.c3));
        c.drawLine(o, o + Offset(math.cos(a) * r * 0.9, math.sin(a) * r * 0.9), strokeP(bg, 2));
      }
      break;
    case 7: // taiko
      c.drawCircle(Offset.zero, r, fillP(d.c2));
      c.drawCircle(Offset.zero, r * 0.82, fillP(d.c1));
      for (var i = 0; i < 12; i++) {
        final a = i / 12 * kTau;
        c.drawCircle(Offset(math.cos(a) * r * 0.92, math.sin(a) * r * 0.92), 1.4, fillP(d.c3));
      }
      for (var i = 0; i < 3; i++) {
        final a = i / 3 * kTau + t * 0.2;
        c.drawCircle(Offset(math.cos(a) * r * 0.32, math.sin(a) * r * 0.32), r * 0.2, fillP(d.c2));
      }
      break;
    case 8: // well
      c.drawCircle(Offset.zero, r, fillP(d.c2));
      for (var i = 0; i < 10; i++) {
        final a = i / 10 * kTau;
        c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r * 0.9), a, 0.5, false, strokeP(d.c1, r * 0.26));
      }
      c.drawCircle(Offset.zero, r * 0.55, fillP(0xFF2E6A8A));
      c.drawCircle(Offset.zero, r * 0.3 + math.sin(t * 2) * 2, strokeP(0x66FFFFFF, 1));
      c.drawLine(Offset(-r, 0), Offset(r, 0), strokeP(d.c3, 3));
      break;
    default: // gas urn
      glow(c, 0, 0, r * 2.0 + math.sin(t * 4 + seed) * 2, d.c3, alpha: 0.8);
      c.drawCircle(Offset.zero, r, fillP(d.c2));
      c.drawCircle(Offset.zero, r * 0.85, fillP(d.c1));
      c.drawCircle(Offset.zero, r * 0.42, fillP(0xFF1A1A1A));
      c.drawCircle(Offset.zero, r * 0.3, fillP(d.c3));
      c.drawLine(Offset(-r * 0.6, -r * 0.6), Offset(r * 0.6, r * 0.6), strokeP(d.c2, 1.6));
      c.drawLine(Offset(r * 0.6, -r * 0.6), Offset(-r * 0.6, r * 0.6), strokeP(d.c2, 1.6));
  }
  if (d.hp > 0 && hpFrac < 0.55) {
    c.drawLine(Offset(-r * 0.5, -r * 0.6), Offset(r * 0.1, r * 0.2), strokeP(0xCC000000, 1.6));
    c.drawLine(Offset(r * 0.1, r * 0.2), Offset(r * 0.6, r * 0.1), strokeP(0xCC000000, 1.6));
  }
}

// ───────────────────────── Walls ─────────────────────────
void drawWall(Canvas c, WallDef d, WallSeg s, Rect view) {
  final rect = Rect.fromLTWH(s.x, s.y, s.w, s.h);
  c.drawRect(rect.shift(const Offset(4, 6)), fillP(0x38000000));
  c.drawRect(rect, fillP(d.c1));
  final horiz = s.w >= s.h;
  final a0 = horiz ? math.max(s.x, view.left) : math.max(s.y, view.top);
  final a1 = horiz ? math.min(s.x + s.w, view.right) : math.min(s.y + s.h, view.bottom);
  if (a1 <= a0) return;
  final thick = horiz ? s.h : s.w;
  final base = horiz ? s.y : s.x;
  // helper: line across or along
  void along(double off, int col, double w) {
    if (horiz) {
      c.drawLine(Offset(a0, base + off), Offset(a1, base + off), strokeP(col, w));
    } else {
      c.drawLine(Offset(base + off, a0), Offset(base + off, a1), strokeP(col, w));
    }
  }

  void across(double pos, int col, double w, {double from = 0, double? to}) {
    final e = to ?? thick;
    if (horiz) {
      c.drawLine(Offset(pos, base + from), Offset(pos, base + e), strokeP(col, w));
    } else {
      c.drawLine(Offset(base + from, pos), Offset(base + e, pos), strokeP(col, w));
    }
  }

  switch (d.pattern) {
    case 0: // plank fence
      along(thick * 0.25, d.c2, 1.4);
      along(thick * 0.5, d.c2, 1.4);
      along(thick * 0.75, d.c2, 1.4);
      for (var p = (a0 / 90).floor() * 90.0; p < a1; p += 90) {
        if (p < a0) continue;
        if (horiz) {
          c.drawRect(Rect.fromLTWH(p - 4, base - 2, 8, thick + 4), fillP(d.c2));
          c.drawRect(Rect.fromLTWH(p - 2, base - 2, 4, 4), fillP(d.c3));
        } else {
          c.drawRect(Rect.fromLTWH(base - 2, p - 4, thick + 4, 8), fillP(d.c2));
          c.drawRect(Rect.fromLTWH(base - 2, p - 2, 4, 4), fillP(d.c3));
        }
      }
      break;
    case 1: // stone rampart
      for (var row = 0; row < 3; row++) {
        final off = row * thick / 3;
        along(off, d.c2, 1.2);
        final shift = row.isOdd ? 14.0 : 0.0;
        for (var p = (a0 / 28).floor() * 28.0 + shift; p < a1; p += 28) {
          if (p < a0) continue;
          across(p, d.c2, 1.2, from: off, to: off + thick / 3);
        }
      }
      along(1, d.c3, 2);
      break;
    case 2: // shoji screen
      for (var p = (a0 / 36).floor() * 36.0; p < a1; p += 36) {
        if (p < a0) continue;
        across(p, d.c2, 1.6);
        if (horiz) {
          c.drawLine(Offset(p, base + thick / 2), Offset(p + 36, base + thick / 2), strokeP(d.c2, 1));
        } else {
          c.drawLine(Offset(base + thick / 2, p), Offset(base + thick / 2, p + 36), strokeP(d.c2, 1));
        }
        if (hash2(p.floor(), (horiz ? s.y : s.x).floor()) % 4 == 0) {
          final mid = p + 18;
          drawBlossom(c, horiz ? mid : base + thick / 2, horiz ? base + thick / 2 : mid, 6, d.c3);
        }
      }
      c.drawRect(rect, strokeP(d.c2, 2.6)..style = PaintingStyle.stroke);
      _sp.style = PaintingStyle.stroke;
      break;
    case 3: // bamboo fence
      for (var p = (a0 / 40).floor() * 40.0; p < a1; p += 40) {
        if (p < a0) continue;
        across(p, d.c2, 2.4);
        if (horiz) {
          c.drawCircle(Offset(p, base + thick / 2), 2.2, fillP(d.c3));
        } else {
          c.drawCircle(Offset(base + thick / 2, p), 2.2, fillP(d.c3));
        }
      }
      along(thick * 0.3, d.c3, 1.6);
      along(thick * 0.7, d.c2, 1.6);
      break;
    default: // plaster wall with tile cap
      along(thick * 0.2, d.c2, thick * 0.4);
      for (var p = (a0 / 14).floor() * 14.0; p < a1; p += 14) {
        if (p < a0) continue;
        c.drawCircle(horiz ? Offset(p, base + thick * 0.2) : Offset(base + thick * 0.2, p), 3.6, fillP(d.c3));
      }
      along(thick * 0.85, mixColor(d.c1, 0xFF000000, 0.2), thick * 0.3);
  }
}

// ───────────────────────── Pickups & bullets ─────────────────────────
void drawPickup(Canvas c, int kind, double t) {
  switch (kind) {
    case 0: // koban coin
      glow(c, 0, 0, 14, 0xFFFFD35A, alpha: 0.8);
      c.save();
      c.scale(0.55 + 0.45 * math.cos(t).abs(), 1);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 14, height: 18), fillP(0xFFE8B83A));
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 14, height: 18), strokeP(0xFFFFF0A0, 1.4));
      c.drawRect(Rect.fromCenter(center: Offset.zero, width: 4, height: 4), fillP(0xFF8A6A1E));
      c.restore();
      break;
    case 1: // sake gourd
      glow(c, 0, 0, 18, 0xFF9CFFB0, alpha: 0.9);
      c.drawCircle(const Offset(0, 5), 8, fillP(0xFFB5753A));
      c.drawCircle(const Offset(0, -5), 5.5, fillP(0xFFC8863F));
      c.drawRect(const Rect.fromLTWH(-1.5, -12, 3, 5), fillP(0xFF5A3A1A));
      c.drawLine(const Offset(-6, 0), const Offset(6, 0), strokeP(0xFFFFE3EA, 1.6));
      break;
    case 2: // rage
      glow(c, 0, 0, 20, 0xFFFF4A2A);
      c.drawPath(
          Path()
            ..moveTo(0, -11)
            ..lineTo(5, -2)
            ..lineTo(11, 0)
            ..lineTo(5, 3)
            ..lineTo(0, 11)
            ..lineTo(-5, 3)
            ..lineTo(-11, 0)
            ..lineTo(-5, -2)
            ..close(),
          fillP(0xFFFF6A3A));
      break;
    case 3: // haste
      glow(c, 0, 0, 20, 0xFF6AC8FF);
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: 8), 0.5, 4.2, false, strokeP(0xFF9FD3FF, 3));
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: 4), 1.5, 4.2, false, strokeP(0xFFFFFFFF, 2));
      break;
    case 4: // shield
      glow(c, 0, 0, 20, 0xFFFFE08A);
      c.drawCircle(Offset.zero, 9, strokeP(0xFFFFD35A, 3));
      c.drawCircle(Offset.zero, 4.5, fillP(0xFFFFF3C0));
      break;
    case 5: // bomb
      glow(c, 0, 0, 20, 0xFFFFA040);
      c.drawCircle(Offset.zero, 8.5, fillP(0xFF22222A));
      c.drawLine(const Offset(4, -7), const Offset(9, -12), strokeP(0xFFB89A5A, 2));
      c.drawCircle(const Offset(9.5, -12.5), 2.2 + math.sin(t * 9).abs() * 1.5, fillP(0xFFFFC040));
      break;
    case 8: // ammo box for mines and flashbangs
      glow(c, 0, 0, 22, 0xFFE8D090, alpha: 0.6 + 0.2 * math.sin(t * 4));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 2), width: 20, height: 14), const Radius.circular(2.5)), fillP(0xFF4A5A2A));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 2), width: 20, height: 14), const Radius.circular(2.5)), strokeP(0xFFE8D090, 1.4));
      for (final ox in [-5.0, 0.0, 5.0]) {
        c.drawLine(Offset(ox, -2), Offset(ox, 6), strokeP(0xFFE8C860, 2));
      }
      break;
    case 7: // oil flask for the Dawn Watch lantern
      glow(c, 0, 0, 22, 0xFFFFB84A, alpha: 0.85 + 0.15 * math.sin(t * 4));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 3), width: 12, height: 14), const Radius.circular(4)), fillP(0xFF8A4A1E));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 3), width: 12, height: 14), const Radius.circular(4)), strokeP(0xFFFFC060, 1.2));
      c.drawRect(const Rect.fromLTWH(-2.5, -8, 5, 5), fillP(0xFF6A3A16));
      c.drawCircle(Offset(0, -11 - math.sin(t * 9).abs() * 1.2), 2.6, fillP(0xFFFFD070));
      break;
    default: // weapon crate
      glow(c, 0, 0, 24, 0xFFFFC2D1, alpha: 0.9 + 0.1 * math.sin(t * 3));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 20, height: 16), const Radius.circular(2)), fillP(0xFF8A5A2B));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 20, height: 16), const Radius.circular(2)), strokeP(0xFFD4A94A, 1.6));
      drawBlossom(c, 0, 0, 6, 0xFFFFC2D1, rot: t);
  }
}

void drawBullet(Canvas c, int style, int color, double size, double vx, double vy, double px, double py, double x, double y,
    {double t = 0, double h = 0, bool landed = false, double clock = 0}) {
  final ang = math.atan2(vy, vx);
  switch (style) {
    case 6: // flame
      final r = size * (0.7 + 2.4 * t);
      final col = mixColor(0xFFFFE08A, 0xFFFF4A1A, t);
      c.drawCircle(Offset(x, y), r * 1.5, fillP(withAlpha(col, 0.18 * (1 - t))));
      c.drawCircle(Offset(x, y), r, fillP(withAlpha(col, 0.55 * (1 - t * 0.6))));
      c.drawCircle(Offset(x, y), r * 0.45, fillP(withAlpha(0xFFFFFFFF, 0.5 * (1 - t))));
      return;
    case 11: // homing missile: slim, fast, cyan flame
      c.save();
      c.translate(x, y);
      c.rotate(ang);
      glow(c, -12, 0, 9, 0xFF9FE8FF, alpha: 0.85);
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-8, -2.2, 15, 4.4), const Radius.circular(2)), fillP(0xFFE8F0F8));
      c.drawPath(
          Path()
            ..moveTo(7, -2.2)
            ..lineTo(12, 0)
            ..lineTo(7, 2.2)
            ..close(),
          fillP(0xFF3AA8E8));
      c.drawPath(
          Path()
            ..moveTo(-8, -2.2)
            ..lineTo(-11, -5.5)
            ..lineTo(-4, -2.2)
            ..close(),
          fillP(0xFF3A5A7A));
      c.drawPath(
          Path()
            ..moveTo(-8, 2.2)
            ..lineTo(-11, 5.5)
            ..lineTo(-4, 2.2)
            ..close(),
          fillP(0xFF3A5A7A));
      c.restore();
      return;
    case 12: // flashbang canister
      c.drawOval(Rect.fromCenter(center: Offset(x, y + 3), width: 10, height: 5), fillP(0x55000000));
      final fy = y - h;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, fy), width: 7, height: 10), const Radius.circular(2.5)), fillP(0xFFE8ECF4));
      c.drawRect(Rect.fromCenter(center: Offset(x, fy - 1), width: 7, height: 2), fillP(0xFF3A3F4A));
      final blink = landed && (clock * 14).floor().isEven;
      glow(c, x, fy, blink ? 16 : 8, 0xFFFFFFFF, alpha: blink ? 0.9 : 0.4);
      return;
    case 7: // rocket
      c.save();
      c.translate(x, y);
      c.rotate(ang);
      glow(c, -14, 0, 11, 0xFFFFA040, alpha: 0.9);
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -3, 17, 6), const Radius.circular(2)), fillP(0xFFB8C0D0));
      c.drawPath(
          Path()
            ..moveTo(8, -3)
            ..lineTo(14, 0)
            ..lineTo(8, 3)
            ..close(),
          fillP(0xFFFF5A3A));
      c.drawPath(
          Path()
            ..moveTo(-9, -3)
            ..lineTo(-13, -7)
            ..lineTo(-6, -3)
            ..close(),
          fillP(0xFF8A2A2A));
      c.drawPath(
          Path()
            ..moveTo(-9, 3)
            ..lineTo(-13, 7)
            ..lineTo(-6, 3)
            ..close(),
          fillP(0xFF8A2A2A));
      c.restore();
      return;
    case 8:
    case 10: // lobbed grenade / launcher shell: arc height + ground shadow
      c.drawOval(Rect.fromCenter(center: Offset(x, y + 3), width: 10, height: 5), fillP(0x55000000));
      final gy = y - h;
      if (style == 8) {
        c.drawCircle(Offset(x, gy), 5.5, fillP(0xFF4F7A2A));
        c.drawCircle(Offset(x - 1.5, gy - 1.5), 1.8, fillP(0x55FFFFFF));
        final on = landed && (clock * 10).floor().isEven;
        c.drawCircle(Offset(x, gy - 6), 1.8, fillP(on ? 0xFFFF3A3A : 0xFF8A2A2A));
        if (landed) c.drawCircle(Offset(x, gy), 9 + math.sin(clock * 12) * 2, strokeP(0x55FF5A3A, 1.4));
      } else {
        c.drawCircle(Offset(x, gy), 5, fillP(0xFF22222A));
        c.drawCircle(Offset(x, gy), 5, strokeP(0xFFFFC040, 1.6));
        glow(c, x, gy, 9, 0xFFFFC040, alpha: 0.5);
      }
      return;
    case 1: // arrow
      c.save();
      c.translate(x, y);
      c.rotate(ang);
      c.drawLine(const Offset(-18, 0), const Offset(2, 0), strokeP(0xFFE8D4A8, 2));
      c.drawPath(
          Path()
            ..moveTo(6, 0)
            ..lineTo(-1, -3.4)
            ..lineTo(-1, 3.4)
            ..close(),
          fillP(0xFFE8EEF4));
      c.drawLine(const Offset(-18, 0), const Offset(-14, -3), strokeP(0xFFFFB7C5, 1.6));
      c.drawLine(const Offset(-18, 0), const Offset(-14, 3), strokeP(0xFFFFB7C5, 1.6));
      c.restore();
      break;
    case 2:
      c.drawCircle(Offset(x, y), size * 0.6, fillP(color));
      break;
    case 3:
    case 9:
      c.drawCircle(Offset(x, y), size * 1.2, fillP(withAlpha(color, 0.45)));
      c.drawCircle(Offset(x, y), size * 0.7, fillP(withAlpha(0xFFE8FFA0, 0.8)));
      break;
    case 4:
      glow(c, x, y, size * 2.4, color);
      c.drawCircle(Offset(x, y), size * 0.7, fillP(0xFF22222A));
      break;
    case 5:
      c.drawLine(Offset(x - math.cos(ang) * 60, y - math.sin(ang) * 60), Offset(x, y), strokeP(withAlpha(color, 0.35), 8));
      c.drawLine(Offset(x - math.cos(ang) * 50, y - math.sin(ang) * 50), Offset(x, y), strokeP(0xFFFFFFFF, 2.4));
      break;
    default:
      c.drawLine(Offset(px, py), Offset(x, y), strokeP(withAlpha(color, 0.6), size * 0.8));
      glow(c, x, y, size * 2.2, color);
      c.drawCircle(Offset(x, y), size * 0.5, fillP(0xFFFFFFFF));
}
  }

  // ───────────────────────── Mecha Onslaught boss ─────────────────────────
  void drawMechaBoss(Canvas c, ZombieDef d,
      {double angle = 0, double walk = 0, double flash = 0, double t = 0, bool burning = false, double rise = 0, double size = 1}) {
    c.save();
    c.rotate(angle);
    final u = d.radius * size * 2.0 * (1 - 0.3 * rise);
    c.drawOval(Rect.fromCenter(center: Offset(0, u * 0.1), width: u * 2.0, height: u * 1.6), fillP(0x44000000));
    final body = d.cloth;
    final metal = d.body;
    final accent = 0xFF4AFF4A; // All mecha bosses use toxic green
    // Torso - massive mech chassis
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -u * 0.15), width: u * 1.6, height: u * 1.0), Radius.circular(u * 0.1)), fillP(metal));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -u * 0.15), width: u * 1.3, height: u * 0.7), Radius.circular(u * 0.08)), fillP(mixColor(body, metal, 0.3)));
    // Core glow
    c.drawCircle(Offset(0, -u * 0.15), u * 0.2, fillP(accent));
    c.drawCircle(Offset(0, -u * 0.15), u * 0.35, strokeP(accent, 3));
    // Shoulders
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 0.9, -u * 0.3), width: u * 0.6, height: u * 0.5), Radius.circular(u * 0.08)), fillP(metal));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(u * 0.9, -u * 0.3), width: u * 0.6, height: u * 0.5), Radius.circular(u * 0.08)), fillP(metal));
    // Shoulder cannons
    c.drawRect(Rect.fromCenter(center: Offset(-u * 1.1, -u * 0.3), width: u * 0.3, height: u * 0.2), fillP(accent));
    c.drawRect(Rect.fromCenter(center: Offset(u * 1.1, -u * 0.3), width: u * 0.3, height: u * 0.2), fillP(accent));
    // Arms
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 1.3, u * 0.2), width: u * 0.35, height: u * 0.8), Radius.circular(u * 0.08)), fillP(metal));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(u * 1.3, u * 0.2), width: u * 0.35, height: u * 0.8), Radius.circular(u * 0.08)), fillP(metal));
    // Hands/claws
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 1.3, u * 0.65), width: u * 0.45, height: u * 0.25), Radius.circular(u * 0.05)), fillP(mixColor(metal, accent, 0.5)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(u * 1.3, u * 0.65), width: u * 0.45, height: u * 0.25), Radius.circular(u * 0.05)), fillP(mixColor(metal, accent, 0.5)));
    // Legs - heavy mech legs
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 0.45, u * 0.7), width: u * 0.5, height: u * 1.0), Radius.circular(u * 0.1)), fillP(metal));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(u * 0.45, u * 0.7), width: u * 0.5, height: u * 1.0), Radius.circular(u * 0.1)), fillP(metal));
    // Feet
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 0.45, u * 1.2), width: u * 0.6, height: u * 0.25), Radius.circular(u * 0.05)), fillP(mixColor(metal, 0xFF000000, 0.3)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(u * 0.45, u * 1.2), width: u * 0.6, height: u * 0.25), Radius.circular(u * 0.05)), fillP(mixColor(metal, 0xFF000000, 0.3)));
    // Back thrusters
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, u * 0.5), width: u * 0.8, height: u * 0.3), Radius.circular(u * 0.08)), fillP(metal));
    glow(c, -u * 0.2, u * 0.5, u * 0.4, accent, alpha: 0.8 + 0.2 * math.sin(t * 8));
    glow(c, u * 0.2, u * 0.5, u * 0.4, accent, alpha: 0.8 + 0.2 * math.sin(t * 8 + 1));
    // Head/sensor array
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -u * 0.55), width: u * 0.7, height: u * 0.35), Radius.circular(u * 0.08)), fillP(metal));
    c.drawRect(Rect.fromCenter(center: Offset(0, -u * 0.55), width: u * 0.5, height: u * 0.12), fillP(accent));
    // Boss glow
    glow(c, 0, -u * 0.15, u * 1.2, accent, alpha: 0.5 + 0.3 * math.sin(t * 4));
    if (burning) {
      glow(c, 0, 0, u * 1.5 + math.sin(t * 18) * 3, 0xFFFF8A2A, alpha: 0.9);
    }
    if (flash > 0) c.drawCircle(Offset.zero, u * 1.2, fillP(withAlpha(0xFFFFFFFF, flash * 3)));
    c.restore();
  }


  // ───────────────────────── Road Rage raiders: zombies on vehicles (acc 20-26), drawn facing +x ─────────────────────────
void _wheel(Canvas c, double x, double y, double r, int tyre, double spin, {bool knobby = false}) {
  c.drawCircle(Offset(x, y), r, fillP(tyre));
  c.drawCircle(Offset(x, y), r * 0.5, fillP(0xFF8A8F98));
  if (knobby) {
    for (var i = 0; i < 6; i++) {
      final a = spin + i * math.pi / 3;
      c.drawLine(Offset(x + math.cos(a) * r * 0.8, y + math.sin(a) * r * 0.8), Offset(x + math.cos(a) * r * 1.15, y + math.sin(a) * r * 1.15), strokeP(tyre, 2));
    }
  } else {
    c.drawLine(Offset(x, y), Offset(x + math.cos(spin) * r * 0.45, y + math.sin(spin) * r * 0.45), strokeP(0xFF2A2A2E, 1.5));
  }
}

void _riderHead(Canvas c, double x, double y, double r, int body, {bool skull = false}) {
  c.drawCircle(Offset(x, y), r, fillP(skull ? 0xFFEDE8D8 : body));
  c.drawCircle(Offset(x + r * 0.35, y - r * 0.3), r * 0.18, fillP(0xFF2A1A1A));
  c.drawCircle(Offset(x + r * 0.35, y + r * 0.3), r * 0.18, fillP(0xFF2A1A1A));
}

void drawRaider(Canvas c, ZombieDef d, {double angle = 0, double walk = 0, double flash = 0, double t = 0, bool burning = false, double rise = 0}) {
  final u = d.radius * (1 - 0.4 * rise);
  c.save();
  c.rotate(angle);
  c.drawOval(Rect.fromCenter(center: Offset(0, u * 0.15), width: u * 2.9, height: u * 1.9), fillP(0x44000000));
  final spin = walk * 3;
  final body = d.cloth;
  switch (d.acc) {
    case 20: // motorcycle
    case 26: // dirty bike
      final dirty = d.acc == 26;
      _wheel(c, -u * 0.95, 0, u * 0.42, 0xFF1E1E22, spin, knobby: dirty);
      _wheel(c, u * 0.95, 0, u * 0.42, 0xFF1E1E22, spin, knobby: dirty);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, 0), width: u * 1.7, height: u * 0.5), Radius.circular(u * 0.2)), fillP(body));
      c.drawRect(Rect.fromCenter(center: Offset(u * 0.8, 0), width: u * 0.2, height: u * 0.9), fillP(0xFF8A8F98));
      if (dirty) {
        for (var i = 0; i < 4; i++) {
          c.drawCircle(Offset(-u * 0.9 + i * u * 0.5, (i.isEven ? -1 : 1) * u * 0.12), u * 0.1, fillP(0xFF4A3420));
        }
      }
      _riderHead(c, u * 0.1, 0, u * 0.36, d.body);
      c.drawLine(Offset(u * 0.2, -u * 0.2), Offset(u * 0.8, -u * 0.45), strokeP(d.body, u * 0.2));
      c.drawLine(Offset(u * 0.2, u * 0.2), Offset(u * 0.8, u * 0.45), strokeP(d.body, u * 0.2));
      break;
    case 25: // chopper bike: long fork, fat rear wheel, upright skull rider
      _wheel(c, -u * 0.8, 0, u * 0.5, 0xFF1E1E22, spin);
      _wheel(c, u * 1.2, 0, u * 0.36, 0xFF1E1E22, spin);
      c.drawLine(Offset(u * 0.1, 0), Offset(u * 1.2, 0), strokeP(0xFFB8BEC8, u * 0.14));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 0.2, 0), width: u * 1.0, height: u * 0.55), Radius.circular(u * 0.25)), fillP(body));
      c.drawLine(Offset(u * 0.6, -u * 0.5), Offset(u * 0.6, u * 0.5), strokeP(0xFFB8BEC8, u * 0.1));
      _riderHead(c, -u * 0.25, 0, u * 0.36, d.body, skull: true);
      break;
    case 24: // tricycle
      _wheel(c, -u * 0.7, -u * 0.75, u * 0.4, 0xFF1E1E22, spin);
      _wheel(c, -u * 0.7, u * 0.75, u * 0.4, 0xFF1E1E22, spin);
      _wheel(c, u * 0.9, 0, u * 0.4, 0xFF1E1E22, spin);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 0.2, 0), width: u * 1.7, height: u * 1.0), Radius.circular(u * 0.2)), fillP(body));
      c.drawRect(Rect.fromCenter(center: Offset(-u * 0.5, 0), width: u * 0.8, height: u * 0.7), fillP(0xFF3A3020));
      _riderHead(c, u * 0.4, 0, u * 0.34, d.body);
      break;
    case 23: // truck: cab and a long cargo box with zombies on top
      _wheel(c, -u * 0.9, -u * 0.62, u * 0.36, 0xFF1E1E22, spin);
      _wheel(c, -u * 0.9, u * 0.62, u * 0.36, 0xFF1E1E22, spin);
      _wheel(c, u * 0.7, -u * 0.62, u * 0.36, 0xFF1E1E22, spin);
      _wheel(c, u * 0.7, u * 0.62, u * 0.36, 0xFF1E1E22, spin);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 0.35, 0), width: u * 1.9, height: u * 1.4), Radius.circular(u * 0.12)), fillP(mixColor(body, 0xFF000000, 0.25)));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(u * 1.0, 0), width: u * 0.9, height: u * 1.3), Radius.circular(u * 0.2)), fillP(body));
      c.drawRect(Rect.fromCenter(center: Offset(u * 1.22, 0), width: u * 0.22, height: u * 1.0), fillP(0xFF9FD3FF));
      for (final p in [Offset(-u * 0.9, -u * 0.3), Offset(-u * 0.2, u * 0.3), Offset(-u * 0.6, u * 0.1)]) {
        _riderHead(c, p.dx, p.dy, u * 0.24, d.body);
      }
      break;
    default: // 21 car, 22 dirty sedan
      final dirty = d.acc == 22;
      _wheel(c, -u * 0.8, -u * 0.62, u * 0.34, 0xFF1E1E22, spin);
      _wheel(c, -u * 0.8, u * 0.62, u * 0.34, 0xFF1E1E22, spin);
      _wheel(c, u * 0.8, -u * 0.62, u * 0.34, 0xFF1E1E22, spin);
      _wheel(c, u * 0.8, u * 0.62, u * 0.34, 0xFF1E1E22, spin);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: u * 2.3, height: u * 1.3), Radius.circular(u * 0.3)), fillP(body));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-u * 0.1, 0), width: u * 1.2, height: u * 1.0), Radius.circular(u * 0.2)), fillP(mixColor(body, 0xFF000000, 0.3)));
      c.drawRect(Rect.fromCenter(center: Offset(u * 0.6, 0), width: u * 0.3, height: u * 0.95), fillP(dirty ? 0xFF6A7A6A : 0xFF9FD3FF));
      if (dirty) {
        for (var i = 0; i < 5; i++) {
          c.drawCircle(Offset(-u * 0.9 + i * u * 0.42, (i % 3 - 1) * u * 0.35), u * 0.15, fillP(0xFF5A3A1A));
        }
        c.drawLine(Offset(-u * 0.4, -u * 0.55), Offset(u * 0.1, u * 0.1), strokeP(0xFF1A1A1A, 1.5));
      }
      _riderHead(c, -u * 0.2, -u * 0.15, u * 0.26, d.body);
      _riderHead(c, -u * 0.2, u * 0.25, u * 0.24, d.body);
      glow(c, u * 1.2, -u * 0.4, u * 0.5, 0xFFFFF0A0, alpha: 0.5);
      glow(c, u * 1.2, u * 0.4, u * 0.5, 0xFFFFF0A0, alpha: 0.5);
      break;
  }
  if (flash > 0) c.drawOval(Rect.fromCenter(center: Offset.zero, width: u * 2.6, height: u * 1.6), fillP(withAlpha(0xFFFFFFFF, 0.6 * flash)));
  if (burning) glow(c, 0, 0, u * 1.2, 0xFFFF7A2A, alpha: 0.7);
  c.restore();
}

/// Round 11 heavy melee weapons: nunchaku, samurai swords, ninja swords, torches and pitchforks. All point along +x.
void _drawWeapon11(Canvas c, int wi) {
  final w = kWeapons[wi];
  const wood = 0xFF6B4A2B, dark = 0xFF22252B, steel = 0xFFB8C0D0, gold = 0xFFD4A94A;
  final i = (wi - kRound11Start) % 3;
  final group = (wi - kRound11Start) ~/ 3;
  switch (group) {
    case 0: // nunchaku: two sticks joined by a chain
      final cap = w.color;
      c.drawLine(const Offset(2, -6), const Offset(24, -9), strokeP(i == 0 ? dark : wood, 4.4));
      c.drawLine(const Offset(2, -6), const Offset(6, -6.6), strokeP(cap, 4.8));
      c.drawLine(const Offset(24, -9), const Offset(21, -8.7), strokeP(cap, 4.8));
      for (var k = 0; k < 4; k++) {
        final t = k / 3.0;
        c.drawCircle(Offset(25 + 7 * t, -8 + 12 * t + 3 * math.sin(t * kPi)), 1.5, fillP(steel));
      }
      c.drawLine(const Offset(33, 5), const Offset(56, 8), strokeP(i == 0 ? dark : wood, 4.4));
      c.drawLine(const Offset(56, 8), const Offset(52.6, 7.6), strokeP(cap, 4.8));
      c.drawLine(const Offset(33, 5), const Offset(36, 5.3), strokeP(cap, 4.8));
      if (i == 2) glow(c, 56, 8, 7, cap, alpha: 0.45);
      break;
    case 1: // samurai swords: long curved blade, gold tsuba
      final len = 66.0 + i * 8;
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-2, -2.4, 18, 4.8), const Radius.circular(2)), fillP(0xFF1B1B26));
      for (var k = 0; k < 4; k++) {
        c.drawLine(Offset(1.0 + k * 4, -2.4), Offset(3.0 + k * 4, 2.4), strokeP(gold, 1));
      }
      c.drawCircle(const Offset(18, 0), 4.2, fillP(gold));
      c.drawCircle(const Offset(18, 0), 2, fillP(0xFF1B1B26));
      final blade = Path()
        ..moveTo(20, -2)
        ..quadraticBezierTo(20 + len * 0.55, -4.4, 20 + len, -0.6)
        ..lineTo(20 + len - 4, 1.4)
        ..quadraticBezierTo(20 + len * 0.55, -0.4, 20, 2)
        ..close();
      c.drawPath(blade, fillP(0xFFE8EEF4));
      c.drawLine(Offset(24, -0.4), Offset(14 + len, -1.8), strokeP(w.color, 1.1));
      if (i >= 1) glow(c, 20 + len * 0.6, -2, 6 + i * 2.0, w.color, alpha: 0.35);
      break;
    case 2: // ninja swords: short straight blade, square guard, cord tail
      final nl = 40.0 + i * 5;
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -2, 14, 4), const Radius.circular(1.5)), fillP(dark));
      c.drawLine(const Offset(-4, 0), Offset(-12, 5 + 2.0 * i), strokeP(w.color, 1.6));
      c.drawRect(const Rect.fromLTWH(10, -5, 3, 10), fillP(0xFF3A3F4A));
      c.drawRect(Rect.fromLTWH(13, -1.8, nl, 3.6), fillP(0xFFD8DCE8));
      c.drawLine(Offset(14, 0), Offset(11 + nl, 0), strokeP(w.color, 1.2));
      c.drawPath(
          Path()
            ..moveTo(13 + nl, -1.8)
            ..lineTo(19 + nl, 0)
            ..lineTo(13 + nl, 1.8)
            ..close(),
          fillP(0xFFD8DCE8));
      if (i == 2) glow(c, 14 + nl, 0, 6, w.color, alpha: 0.4);
      break;
    case 3: // torches: wooden handle with a burning head
      c.drawLine(const Offset(-2, 0), const Offset(44, 0), strokeP(wood, 4.4));
      c.drawLine(const Offset(30, 0), const Offset(46, 0), strokeP(0xFF2A2A30, 5.6));
      c.drawCircle(const Offset(46, 0), 5.2, fillP(0xFF3A2A22));
      final f = 1.0 + i * 0.35;
      glow(c, 52, 0, 12 * f, w.color, alpha: 0.55);
      c.drawPath(
          Path()
            ..moveTo(46, -5)
            ..quadraticBezierTo(60 * f, -6 * f, 62 * f, 0)
            ..quadraticBezierTo(60 * f, 6 * f, 46, 5)
            ..close(),
          fillP(w.color));
      c.drawPath(
          Path()
            ..moveTo(46, -3)
            ..quadraticBezierTo(54 * f, -3.4, 56 * f, 0)
            ..quadraticBezierTo(54 * f, 3.4, 46, 3)
            ..close(),
          fillP(0xFFFFE08A));
      break;
    default: // pitchforks: long handle, crossbar and three prongs
      c.drawLine(const Offset(-8, 0), const Offset(72, 0), strokeP(wood, 3.6));
      c.drawCircle(const Offset(-8, 0), 2.4, fillP(gold));
      final m = i == 0 ? 0xFF9A9AA4 : (i == 1 ? 0xFFB8C0D0 : 0xFFFF7A5A);
      c.drawLine(const Offset(72, -8), const Offset(72, 8), strokeP(m, 3));
      for (final y in [-8.0, 0.0, 8.0]) {
        c.drawLine(Offset(72, y), Offset(98 + i * 4, y), strokeP(m, 2.6));
        c.drawPath(
            Path()
              ..moveTo(98 + i * 4, y - 2.2)
              ..lineTo(106 + i * 4, y)
              ..lineTo(98 + i * 4, y + 2.2)
              ..close(),
            fillP(m));
      }
      if (i == 2) glow(c, 98, 0, 14, w.color, alpha: 0.4);
      break;
  }
}

/// The floating metal mech the survivor flies in for 60 seconds (see core/mech_supply.dart). Drawn under the survivor, in player space.
void drawMechSuit(Canvas c, {required double angle, required double t, required bool rocket, double fade = 1}) {
  final main = rocket ? 0xFFFF8A4A : 0xFF9FE8FF;
  final bob = math.sin(t * 3.2) * 2.2;
  c.save();
  // ground shadow (the mech hovers)
  c.drawOval(Rect.fromCenter(center: const Offset(0, 22), width: 70, height: 26), fillP(0x33000000));
  c.translate(0, -6 + bob);
  // thruster glow underneath
  glow(c, 0, 10, 30, main, alpha: 0.35 * fade);
  for (final a in [0.0, kPi / 2, kPi, 3 * kPi / 2]) {
    final px = math.cos(a + t * 5) * 30, py = math.sin(a + t * 5) * 20;
    glow(c, px, py + 8, 6, 0xFFFFE08A, alpha: 0.55 * fade);
  }
  // hull: layered metallic discs
  c.drawOval(Rect.fromCenter(center: const Offset(0, 6), width: 64, height: 40), fillP(0xFF3A3F4A));
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: 60, height: 38), fillP(0xFF7A8294));
  c.drawOval(Rect.fromCenter(center: const Offset(0, -2), width: 46, height: 28), fillP(0xFFB8C0D0));
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: 60, height: 38), strokeP(0xFF1B1F2E, 2));
  c.drawArc(Rect.fromCenter(center: Offset.zero, width: 52, height: 32), -2.6, 1.4, false, strokeP(0x88FFFFFF, 2));
  // pods that swing toward the aim direction
  c.save();
  c.rotate(angle);
  for (final y in [-18.0, 18.0]) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(8, y - 5, 26, 10), const Radius.circular(3)), fillP(0xFF2A2F3A));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(8, y - 5, 26, 10), const Radius.circular(3)), strokeP(0xFF8A92A4, 1.2));
    for (var k = 0; k < (rocket ? 3 : 4); k++) {
      c.drawCircle(Offset(30 - k * 5.5, y), 1.9, fillP(main));
    }
  }
  c.restore();
  // cockpit ring and canopy glow
  c.drawOval(Rect.fromCenter(center: const Offset(0, -1), width: 34, height: 24), strokeP(main, 2));
  glow(c, 0, -1, 15, main, alpha: 0.3 * fade);
  // spinning rotor blades
  for (var k = 0; k < 3; k++) {
    final a = t * 14 + k * kTau / 3;
    c.drawLine(Offset(math.cos(a) * 8, -15 + math.sin(a) * 3), Offset(math.cos(a) * 26, -15 + math.sin(a) * 9), strokeP(0x55FFFFFF, 1.6));
  }
  c.restore();
}
