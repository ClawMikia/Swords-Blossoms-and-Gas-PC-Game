import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../core/data.dart';
import '../core/entities.dart';
import '../core/game.dart';
import '../core/math.dart';
import '../core/round9_data.dart';
import 'game_painter.dart' show cachedText;
import 'sprites.dart';

/// Draws every sentry that is inside the camera view (Survival only).
void drawSentries(Canvas canvas, Game g, Rect view) {
  for (final s in g.sentries) {
    if (s.downed || !view.contains(Offset(s.x, s.y))) continue;
    _drawSentry(canvas, s, g.clock);
    final frac = clampD(s.hp / s.maxHp, 0, 1);
    canvas.drawRect(Rect.fromLTWH(s.x - 20, s.y - 34, 40, 4), fillP(0xAA000000));
    canvas.drawRect(Rect.fromLTWH(s.x - 20, s.y - 34, 40 * frac, 4), fillP(frac > 0.5 ? 0xFF7AE0A0 : (frac > 0.25 ? 0xFFFFD35A : 0xFFFF6A6A)));
    final tp = cachedText(s.def.kanji, 0xCCFFFFFF, 10);
    tp.paint(canvas, Offset(s.x - tp.width / 2, s.y - 48));
  }
}

/// While the sentry mode is on: where the selected sentry would be placed, with its range.
void drawSentryGhost(Canvas canvas, Game g) {
  if (!g.sentryEnabled || !g.sentryMode || g.phase != Phase.playing) return;
  final slot = g.sentrySel.clamp(0, kSentrySlots - 1).toInt();
  final d = kSentryDefs[g.sentryTypes[slot]];
  final ok = g.sentryAt(slot) == null && g.sentryCd[slot] <= 0 && g.sentrySpotOk(g.aimX, g.aimY);
  final col = ok ? 0xFF9CFFB0 : 0xFFFF6A6A;
  final r = d.range * (1 + g.fxv('sn_range'));
  canvas.drawCircle(Offset(g.aimX, g.aimY), r, fillP(withAlpha(col, 0.07)));
  canvas.drawCircle(Offset(g.aimX, g.aimY), r, strokeP(withAlpha(col, 0.45), 2));
  canvas.drawCircle(Offset(g.aimX, g.aimY), 22, fillP(withAlpha(col, 0.35)));
  canvas.drawCircle(Offset(g.aimX, g.aimY), 22, strokeP(withAlpha(col, 0.9), 2));
  final tp = cachedText(d.kanji, 0xFFFFFFFF, 14);
  tp.paint(canvas, Offset(g.aimX - tp.width / 2, g.aimY - tp.height / 2));
}

void _drawSentry(Canvas c, Sentry s, double t) {
  final d = s.def;
  c.save();
  c.translate(s.x, s.y);
  // ground shadow and the octagonal base plate
  c.drawCircle(const Offset(0, 4), 23, fillP(0x55000000));
  final base = Path();
  for (var i = 0; i < 8; i++) {
    final a = i * kTau / 8 + kTau / 16;
    final px = math.cos(a) * 21, py = math.sin(a) * 21;
    if (i == 0) {
      base.moveTo(px, py);
    } else {
      base.lineTo(px, py);
    }
  }
  base.close();
  c.drawPath(base, fillP(0xFF2B2F38));
  c.drawPath(base, strokeP(0xFF11141A, 2));
  c.drawCircle(Offset.zero, 15, strokeP(withAlpha(d.color, 0.55), 2));
  c.drawCircle(Offset.zero, 12, fillP(0xFF3A3F4A));
  // turret
  c.rotate(s.face);
  final dark = 0xFF1A1D23, steel = 0xFF4A5060;
  switch (s.type) {
    case 0: // gatling: a bundle of three barrels that jitter while firing
      final j = s.flash > 0 ? math.sin(t * 60) * 1.2 : 0.0;
      for (final y in [-4.0 + j, 0.0, 4.0 - j]) {
        c.drawRect(Rect.fromLTWH(4, y - 1.4, 28, 2.8), fillP(steel));
      }
      c.drawRect(const Rect.fromLTWH(26, -6, 3, 12), fillP(dark));
      break;
    case 1: // grenade mortar
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2, -6, 24, 12), const Radius.circular(3)), fillP(steel));
      c.drawCircle(const Offset(26, 0), 5.4, fillP(dark));
      c.drawCircle(const Offset(26, 0), 3, fillP(0xFF9AD05A));
      break;
    case 10: // four mortar tubes
      for (final y in [-7.0, -2.4, 2.4, 7.0]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4, y - 2.2, 22, 4.4), const Radius.circular(2)), fillP(steel));
        c.drawCircle(Offset(26, y), 2.4, fillP(0xFFBAE06A));
      }
      break;
    case 2: // flamethrower
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2, -3, 26, 6), const Radius.circular(2)), fillP(steel));
      c.drawCircle(const Offset(-4, 0), 8, fillP(0xFFB5342E));
      c.drawCircle(const Offset(-4, 0), 3.6, fillP(0xFFFFC08A));
      c.drawRect(const Rect.fromLTWH(26, -4, 5, 8), fillP(0xFFFF8A2A));
      glow(c, 33, 0, 6, 0xFFFFA040, alpha: 0.7);
      break;
    case 3: // toxic sprayer
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2, -3, 24, 6), const Radius.circular(2)), fillP(steel));
      c.drawCircle(const Offset(-4, 0), 8, fillP(0xFF5FA03A));
      c.drawCircle(const Offset(-4, 0), 3.6, fillP(0xFFB8F07A));
      c.drawRect(const Rect.fromLTWH(24, -5, 4, 10), fillP(dark));
      glow(c, 30, 0, 6, 0xFF8AE04A, alpha: 0.6);
      break;
    case 4: // single missile rail
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -4, 30, 8), const Radius.circular(3)), fillP(steel));
      c.drawPath(
          Path()
            ..moveTo(36, 0)
            ..lineTo(28, -3)
            ..lineTo(28, 3)
            ..close(),
          fillP(0xFF9FE8FF));
      break;
    case 5: // heavy rocket tube
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -7, 38, 14), const Radius.circular(4)), fillP(steel));
      c.drawRect(const Rect.fromLTWH(28, -7, 4, 14), fillP(0xFFD4A94A));
      c.drawCircle(const Offset(32, 0), 4.6, fillP(0xFFFF7A3A));
      break;
    case 11: // rapid machine gun: slim barrel with a drum
      c.drawRect(const Rect.fromLTWH(4, -2, 30, 4), fillP(steel));
      c.drawRect(const Rect.fromLTWH(30, -3.4, 4, 6.8), fillP(dark));
      c.drawCircle(const Offset(-2, 0), 7, fillP(0xFF4A5A2A));
      break;
    case 12: // heavy machine gun: thick shrouded barrel and an ammo box
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -5, 34, 10), const Radius.circular(3)), fillP(steel));
      c.drawRect(const Rect.fromLTWH(30, -6, 5, 12), fillP(dark));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-8, -6, 12, 12), const Radius.circular(2)), fillP(0xFF4A5A2A));
      break;
    case 13: // twin machine guns
      for (final y in [-5.0, 5.0]) {
        c.drawRect(Rect.fromLTWH(2, y - 1.8, 30, 3.6), fillP(steel));
        c.drawRect(Rect.fromLTWH(28, y - 3, 4, 6), fillP(dark));
      }
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -8, 10, 16), const Radius.circular(2)), fillP(0xFF4A5A2A));
      break;
    default: // 6..9: three-tube salvo launcher; homing ones (8, 9) carry a little radar dish
      for (final y in [-7.0, 0.0, 7.0]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, y - 3, 30, 6), const Radius.circular(2.5)), fillP(steel));
        c.drawCircle(Offset(30, y), 3, fillP(withAlpha(d.color, 0.9)));
      }
      if (s.type == 8 || s.type == 9) {
        c.drawCircle(const Offset(-5, 0), 5, fillP(dark));
        c.drawCircle(const Offset(-5, 0), 3, strokeP(0xFF9FE8FF, 1.4));
      }
      break;
  }
  if (s.flash > 0) glow(c, 34, 0, 8 + 8 * s.flash, d.color, alpha: 0.9 * s.flash);
  c.restore();
  if (s.hitFlash > 0) c.drawCircle(Offset(s.x, s.y), 22, fillP(withAlpha(0xFFFFFFFF, 0.5 * clampD(s.hitFlash / 0.15, 0, 1))));
}
