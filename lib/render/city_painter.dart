import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/city_data.dart';
import '../core/city_game.dart';
import '../core/gfx.dart';
import '../core/math.dart';
import 'crosshair.dart';
import 'game_painter.dart' show cachedText;
import 'render_scale.dart';
import 'sprites.dart';

// ───────────────────────── people ─────────────────────────
void _hair(Canvas c, PersonStyle s, double walk) {
  final h = s.hair;
  const hc = Offset(2, 0);
  void back() => c.drawArc(Rect.fromCircle(center: hc, radius: 8), kPi / 2, kPi, true, fillP(h));
  switch (s.hairStyle) {
    case 1: // short
      back();
      break;
    case 2: // long
      back();
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-13, -6.5, 12, 13), const Radius.circular(5)), fillP(h));
      break;
    case 3: // mohawk
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -2, 17, 4), const Radius.circular(2)), fillP(h));
      break;
    case 4: // bun
      back();
      c.drawCircle(const Offset(-6.5, 0), 3.6, fillP(h));
      break;
    case 5: // ponytail
      back();
      final sw = math.sin(walk) * 3;
      c.drawLine(const Offset(-5, 0), Offset(-15, sw), strokeP(h, 3.4));
      break;
    case 6: // curly
      for (var i = 0; i < 7; i++) {
        final a = kPi / 2 + i * kPi / 6;
        c.drawCircle(Offset(2 + math.cos(a) * 7, math.sin(a) * 7), 3.4, fillP(h));
      }
      break;
    case 7: // messy
      back();
      for (var i = 0; i < 4; i++) {
        final a = kPi / 2 + (i + 0.5) * kPi / 4;
        c.drawLine(Offset(2 + math.cos(a) * 6, math.sin(a) * 6), Offset(2 + math.cos(a) * 11, math.sin(a) * 11), strokeP(h, 2.2));
      }
      break;
    default:
      break;
  }
}

void _hat(Canvas c, PersonStyle s) {
  const hc = Offset(2, 0);
  switch (s.hat) {
    case 1: // cap
      c.drawCircle(hc, 8, fillP(s.accent));
      c.drawLine(const Offset(8, -5), const Offset(13, 0), strokeP(s.accent, 2.4));
      c.drawLine(const Offset(13, 0), const Offset(8, 5), strokeP(s.accent, 2.4));
      break;
    case 2: // hard hat
      c.drawCircle(hc, 8.6, fillP(s.accent));
      c.drawCircle(hc, 8.6, strokeP(0x66000000, 1));
      c.drawRect(const Rect.fromLTWH(1, -8.6, 2.4, 17.2), fillP(withAlpha(0xFFFFFFFF, 0.35)));
      break;
    case 3: // kasa
      c.drawCircle(hc, 12.5, fillP(mixColor(s.accent, 0xFF8A6A3A, 0.6)));
      c.drawCircle(hc, 8, strokeP(0x55000000, 1));
      c.drawCircle(hc, 3.4, fillP(0x44000000));
      break;
    case 4: // police cap
      c.drawCircle(hc, 8.2, fillP(s.body));
      c.drawLine(const Offset(8, -5), const Offset(13, 0), strokeP(0xFF101418, 2.4));
      c.drawLine(const Offset(13, 0), const Offset(8, 5), strokeP(0xFF101418, 2.4));
      c.drawCircle(const Offset(7, 0), 1.8, fillP(s.accent));
      break;
    case 5: // hood
      c.drawCircle(hc, 8.8, fillP(s.body));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(7, -4, 3, 8), const Radius.circular(1.5)), fillP(s.skin));
      break;
    case 6: // beret
      c.drawCircle(const Offset(1, -1), 8.6, fillP(s.accent));
      c.drawCircle(const Offset(1, -1), 1.2, fillP(0x66000000));
      break;
    case 7: // headband
      c.drawCircle(hc, 7.2, strokeP(s.accent, 2.6));
      break;
    case 8: // helmet
      c.drawCircle(hc, 8.8, fillP(mixColor(s.body, 0xFF8A94A0, 0.35)));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6, -5, 3.4, 10), const Radius.circular(1.6)), fillP(0xFF161A20));
      break;
    case 9: // ninja mask / hood
      c.drawCircle(hc, 8.4, fillP(s.body));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6.5, -4, 3, 8), const Radius.circular(1.5)), fillP(s.skin));
      c.drawLine(const Offset(-6, 0), const Offset(-15, 4), strokeP(s.accent, 2.4));
      break;
    case 10: // toque
      c.drawCircle(hc, 6.8, fillP(0xFFF4F4F4));
      c.drawCircle(const Offset(1, 0), 5, fillP(0xFFFFFFFF));
      break;
    default:
      break;
  }
}

void _outfit(Canvas c, PersonStyle s) {
  switch (s.outfit) {
    case 1: // tie
      c.drawRect(Rect.fromLTWH(3, -1.3, 6.5, 2.6), fillP(s.accent));
      break;
    case 2: // apron
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -7, 11, 14), const Radius.circular(3)), fillP(withAlpha(s.accent, 0.9)));
      break;
    case 3: // stripes
      c.drawLine(const Offset(-3, -10), const Offset(-3, 10), strokeP(s.accent, 2));
      c.drawLine(const Offset(3, -10), const Offset(3, 10), strokeP(s.accent, 2));
      break;
    case 4: // vest
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -10, 12, 20), const Radius.circular(4)), fillP(withAlpha(s.accent, 0.55)));
      c.drawCircle(const Offset(4, -5), 1.4, fillP(0x66000000));
      c.drawCircle(const Offset(4, 5), 1.4, fillP(0x66000000));
      break;
    case 5: // obi
      c.drawRect(Rect.fromLTWH(-1.5, -11.5, 4, 23), fillP(s.accent));
      c.drawCircle(const Offset(-5, 0), 3, fillP(s.accent));
      break;
    case 6: // robe trim
      c.drawLine(const Offset(-8, -11.5), const Offset(8, -11.5), strokeP(s.accent, 2.4));
      c.drawLine(const Offset(-8, 11.5), const Offset(8, 11.5), strokeP(s.accent, 2.4));
      c.drawLine(const Offset(2, -11), const Offset(2, 11), strokeP(withAlpha(s.accent, 0.6), 1.6));
      break;
    case 7: // armor plates
      c.drawCircle(const Offset(0, -11), 4.6, fillP(s.accent));
      c.drawCircle(const Offset(0, 11), 4.6, fillP(s.accent));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -7, 11, 14), const Radius.circular(3)), fillP(withAlpha(mixColor(s.body, 0xFFFFFFFF, 0.25), 0.9)));
      break;
    case 8: // hoodie
      c.drawCircle(const Offset(-6, 0), 5.5, fillP(mixColor(s.body, 0xFF000000, 0.25)));
      c.drawLine(const Offset(5, -2), const Offset(5, 3), strokeP(0xAAFFFFFF, 1));
      break;
    case 9: // sailor collar
      c.drawPath(
          Path()
            ..moveTo(-2, -10)
            ..lineTo(8, 0)
            ..lineTo(-2, 10)
            ..lineTo(1, 0)
            ..close(),
          fillP(s.accent == 0 ? 0xFFFFFFFF : mixColor(s.legs, 0xFFFFFFFF, 0.15)));
      c.drawCircle(const Offset(6, 0), 1.8, fillP(s.accent));
      break;
    case 10: // cross
      c.drawRect(const Rect.fromLTWH(1.5, -1, 6, 2), fillP(s.accent));
      c.drawRect(const Rect.fromLTWH(3.5, -3, 2, 6), fillP(s.accent));
      break;
    default:
      break;
  }
}

void _item(Canvas c, int item) {
  const dark = 0xFF2A2E36, wood = 0xFF8A5A2B;
  switch (item) {
    case 1:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -3, 9, 6), const Radius.circular(1.5)), fillP(0xFF6B4A2B));
      break;
    case 4:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -3, 7, 7), const Radius.circular(2)), fillP(0xFFC87A9A));
      break;
    case 5:
      glow(c, 3, 0, 6, 0xFF9FD3FF, alpha: 0.7);
      c.drawRect(const Rect.fromLTWH(0, -2, 5, 3.5), fillP(0xFF9FD3FF));
      break;
    case 6:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -3, 8, 6), const Radius.circular(1.5)), fillP(dark));
      c.drawCircle(const Offset(8, 0), 2.6, fillP(0xFF8AB0E0));
      break;
    case 7:
      c.drawLine(const Offset(0, 0), const Offset(22, -3), strokeP(0xFF1A1A1E, 3));
      break;
    case 8:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -1.6, 11, 3.2), const Radius.circular(1.2)), fillP(dark));
      break;
    case 9:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -2, 30, 4), const Radius.circular(1.5)), fillP(dark));
      c.drawRect(const Rect.fromLTWH(-6, -2.5, 6, 5), fillP(wood));
      break;
    case 10:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6, -15, 5, 30), const Radius.circular(2.5)), fillP(0xCC8AB0E0));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6, -15, 5, 30), const Radius.circular(2.5)), strokeP(0xFFD8E8F8, 1.2));
      break;
    case 11:
      c.drawRect(const Rect.fromLTWH(0, -2, 8, 4), fillP(0xFF1B1B26));
      c.drawLine(const Offset(8, 0), const Offset(36, -1), strokeP(0xFFE8EEF4, 2.6));
      break;
    case 12:
      c.drawLine(const Offset(-10, 0), const Offset(48, 0), strokeP(wood, 2.6));
      c.drawPath(
          Path()
            ..moveTo(48, -3)
            ..lineTo(60, 0)
            ..lineTo(48, 3)
            ..close(),
          fillP(0xFFE8EEF4));
      break;
    case 13:
      c.drawLine(const Offset(-12, 0), const Offset(42, 0), strokeP(wood, 3));
      break;
    case 14:
      for (var i = 0; i < 4; i++) {
        final a = i * kPi / 2 + 0.4;
        c.drawLine(const Offset(3, 0), Offset(3 + math.cos(a) * 6, math.sin(a) * 6), strokeP(0xFFB8C0D0, 2));
      }
      break;
    case 15:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -2, 42, 4), const Radius.circular(1.5)), fillP(dark));
      c.drawRect(const Rect.fromLTWH(8, -5, 10, 2.6), fillP(0xFF4A5A6A));
      break;
    case 16:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-2, -4.5, 22, 9), const Radius.circular(3)), fillP(dark));
      for (final y in [-2.5, 0.0, 2.5]) {
        c.drawLine(Offset(20, y), Offset(30, y), strokeP(0xFF8A94A0, 1.4));
      }
      break;
    case 17:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -4, 32, 8), const Radius.circular(3)), fillP(0xFF4A5A2A));
      c.drawCircle(const Offset(26, 0), 4.6, fillP(0xFF1A1A1A));
      break;
    case 18:
      c.drawOval(Rect.fromCenter(center: const Offset(4, 0), width: 15, height: 10), fillP(0xFF9A5A2A));
      c.drawLine(const Offset(10, 0), const Offset(24, 0), strokeP(0xFF5A3A1A, 2));
      break;
    case 19:
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -3, 18, 6), const Radius.circular(3)), fillP(0xFF3AD0A0));
      break;
    case 20:
      c.drawCircle(const Offset(5, 0), 6.5, fillP(0xFFE8E0D0));
      c.drawCircle(const Offset(5, 0), 6.5, strokeP(0x66000000, 1));
      break;
    case 21:
      c.drawRect(const Rect.fromLTWH(2, -9, 3, 18), fillP(0xFFFFFFFF));
      c.drawRect(const Rect.fromLTWH(2, -4, 3, 5), fillP(0xFFE83A3A));
      break;
    case 22:
      glow(c, 6, 0, 8, 0xFFFF7AC0, alpha: 0.9);
      c.drawLine(const Offset(0, 0), const Offset(13, 0), strokeP(0xFFFF9ADC, 3));
      break;
    case 23:
      c.drawLine(const Offset(0, 0), const Offset(17, 0), strokeP(wood, 2.2));
      break;
    case 24:
      c.drawLine(const Offset(0, 0), const Offset(9, -3), strokeP(0xFF2A2A2A, 2.4));
      c.drawLine(const Offset(0, 0), const Offset(9, 4), strokeP(0xFF2A2A2A, 2.4));
      break;
    case 25:
      c.drawLine(const Offset(0, 0), const Offset(14, -16), strokeP(0xAAFFFFFF, 1));
      c.drawCircle(const Offset(15, -17), 5.4, fillP(0xFFE83A5A));
      break;
    default:
      break;
  }
}

/// Top-down person facing +x. [zombie] gives green skin, outstretched arms and glowing eyes.
void drawPerson(Canvas c, PersonStyle s,
    {double angle = 0, double walk = 0, bool zombie = false, double flash = 0, double scale = 1, bool downed = false, double attack = 0, bool breathing = false}) {
  c.save();
  c.rotate(angle);
  final k = s.size * scale;
  if (k != 1) c.scale(k);
  c.drawOval(Rect.fromCenter(center: const Offset(0, 3), width: 30, height: 24), fillP(0x33000000));
  final skin = zombie ? mixColor(s.skin, 0xFF7FAE55, 0.6) : s.skin;
  var body = s.body;
  if (flash > 0) body = mixColor(body, 0xFFFFFFFF, clampD(flash * 5, 0, 0.7));
  if (downed) {
    c.rotate(0.6);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 28, height: 18), fillP(mixColor(body, 0xFF808080, 0.5)));
    c.drawCircle(const Offset(8, 0), 6.5, fillP(mixColor(skin, 0xFF999999, 0.3)));
    c.restore();
    return;
  }
  final sw = math.sin(walk);
  // backpack goes behind the body
  if (!zombie && s.item == 3) {
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-13, -8, 9, 16), const Radius.circular(3)), fillP(s.accent));
  }
  // legs
  c.drawOval(Rect.fromCenter(center: Offset(4 * sw, -5.5), width: 11, height: 6.5), fillP(s.legs));
  c.drawOval(Rect.fromCenter(center: Offset(-4 * sw, 5.5), width: 11, height: 6.5), fillP(s.legs));
  // torso
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 14, height: 24), const Radius.circular(6)), fillP(body));
  _outfit(c, s);
  if (zombie) {
    c.drawCircle(const Offset(-2, -6), 1.6, fillP(0xAA7A1A1A));
    c.drawCircle(const Offset(2, 7), 2, fillP(0xAA7A1A1A));
  }
  // arms
  if (zombie) {
    final reach = 15 + (breathing ? 2 : 0) + math.sin(walk * 0.5) * 1.5;
    c.drawLine(const Offset(2, -10), Offset(reach, -6.5), strokeP(body, 4.4));
    c.drawLine(const Offset(2, 10), Offset(reach, 6.5), strokeP(body, 4.4));
    c.drawCircle(Offset(reach, -6.5), 2.4, fillP(skin));
    c.drawCircle(Offset(reach, 6.5), 2.4, fillP(skin));
  } else {
    c.drawLine(const Offset(0, -10.5), Offset(5 + 3 * sw, -9), strokeP(body, 4.2));
    c.drawLine(const Offset(0, 10.5), Offset(5 - 3 * sw, 9), strokeP(body, 4.2));
    if (s.item != 0) {
      c.save();
      c.translate(10, 8);
      if (attack > 0) c.rotate(-1.0 + 2.0 * (1 - attack));
      _item(c, s.item);
      c.restore();
    }
    c.drawCircle(Offset(5 + 3 * sw, -9), 2.2, fillP(skin));
    c.drawCircle(Offset(10, 8), 2.2, fillP(skin));
  }
  // head
  c.drawCircle(const Offset(2, 0), 7.4, fillP(skin));
  _hair(c, s, walk);
  _hat(c, s);
  if (zombie) {
    c.drawCircle(const Offset(7.4, -2.6), 1.3, fillP(0xFFFF3A3A));
    c.drawCircle(const Offset(7.4, 2.6), 1.3, fillP(0xFFFF3A3A));
    if (breathing) c.drawCircle(const Offset(9, 0), 2.2, fillP(0xFF2A3A1A));
  }
  // umbrella covers the person from above
  if (!zombie && s.item == 2) {
    c.drawCircle(const Offset(1, 0), 14, fillP(withAlpha(s.accent, 0.92)));
    for (var i = 0; i < 6; i++) {
      final a = i * kPi / 3;
      c.drawLine(const Offset(1, 0), Offset(1 + math.cos(a) * 14, math.sin(a) * 14), strokeP(0x55000000, 1));
    }
  }
  c.restore();
}

// ───────────────────────── city ─────────────────────────
class CityPainter extends CustomPainter {
  final CityGame g;
  final ValueNotifier<Offset> mouse;
  CityPainter(this.g, Listenable repaint, this.mouse) : super(repaint: repaint);

  /// Never zooms out far enough to show space beyond the map edges.
  static double zoomFor(Size s, [double worldW = 0, double worldH = 0]) {
    var z = (s.height / 900).clamp(0.6, 1.4).toDouble();
    if (worldW > 0) z = math.max(z, math.max(s.width / worldW, s.height / worldH) * 1.02);
    return z;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Scene (optionally at reduced resolution, see Gfx.p.renderScale), then the cursor at native resolution.
    RenderScaler.paint(canvas, size, _scene);
    _drawCursor(canvas, size);
  }

  static final PictureSlot _miniStatic = PictureSlot();

  void _scene(Canvas canvas, Size size) {
    final zoom = zoomFor(size, g.world.w, g.world.h);
    final w = g.world;
    final def = w.def;
    final camX = g.camX + g.shakeX, camY = g.camY + g.shakeY;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(zoom);
    canvas.translate(-camX, -camY);
    final view = Rect.fromCenter(center: Offset(camX, camY), width: size.width / zoom + Gfx.p.cullMargin + 40, height: size.height / zoom + Gfx.p.cullMargin + 40);

    // asphalt
    canvas.drawRect(Rect.fromLTWH(0, 0, w.w, w.h), fillP(def.road));
    final pitch = def.block + def.street;
    // sidewalks per block
    for (var r = 0; r < def.rows; r++) {
      for (var c = 0; c < def.cols; c++) {
        final bx = def.street + c * pitch, by = def.street + r * pitch;
        if (bx > view.right || bx + def.block < view.left || by > view.bottom || by + def.block < view.top) continue;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, def.block, def.block), const Radius.circular(10)), fillP(def.sidewalk));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, def.block, def.block), const Radius.circular(10)), strokeP(0x33000000, 2));
      }
    }
    // lane markings (dashed centre lines) and crosswalks
    final lane = fillP(def.lane);
    for (var r = 0; r <= def.rows; r++) {
      final y = r * pitch + def.street / 2;
      if (y < view.top - 20 || y > view.bottom + 20) continue;
      for (var x = math.max(0.0, (view.left / 60).floor() * 60.0); x < math.min(w.w, view.right); x += 60) {
        canvas.drawRect(Rect.fromLTWH(x, y - 2, 30, 4), lane);
      }
    }
    for (var c = 0; c <= def.cols; c++) {
      final x = c * pitch + def.street / 2;
      if (x < view.left - 20 || x > view.right + 20) continue;
      for (var y = math.max(0.0, (view.top / 60).floor() * 60.0); y < math.min(w.h, view.bottom); y += 60) {
        canvas.drawRect(Rect.fromLTWH(x - 2, y, 4, 30), lane);
      }
    }
    final zebra = fillP(0x55FFFFFF);
    for (var r = 0; r < def.rows; r++) {
      for (var c = 0; c < def.cols; c++) {
        final bx = def.street + c * pitch, by = def.street + r * pitch;
        if (bx > view.right || bx + def.block < view.left || by > view.bottom || by + def.block < view.top) continue;
        // crosswalk stripes at the corner of each block (top and left sides)
        for (var i = 0; i < 6; i++) {
          canvas.drawRect(Rect.fromLTWH(bx + def.block * 0.5 - 40 + i * 14, by - def.street + 14, 7, def.street - 28), zebra);
          canvas.drawRect(Rect.fromLTWH(bx - def.street + 14, by + def.block * 0.5 - 40 + i * 14, def.street - 28, 7), zebra);
        }
      }
    }
    // parks and plazas
    for (final p in w.parks) {
      if (!view.overlaps(Rect.fromLTWH(p.x, p.y, p.w, p.h))) continue;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.x, p.y, p.w, p.h), const Radius.circular(14)), fillP(def.grass));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.x + 4, p.y + 4, p.w - 8, p.h - 8), const Radius.circular(12)), strokeP(0x22FFFFFF, 2));
    }
    for (final p in w.plazas) {
      if (!view.overlaps(Rect.fromLTWH(p.x, p.y, p.w, p.h))) continue;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.x, p.y, p.w, p.h), const Radius.circular(14)), fillP(mixColor(def.sidewalk, 0xFFFFFFFF, 0.22)));
      for (var i = 1; i < 6; i++) {
        canvas.drawLine(Offset(p.x + p.w * i / 6, p.y), Offset(p.x + p.w * i / 6, p.y + p.h), strokeP(0x14000000, 1));
        canvas.drawLine(Offset(p.x, p.y + p.h * i / 6), Offset(p.x + p.w, p.y + p.h * i / 6), strokeP(0x14000000, 1));
      }
    }
    // buildings
    for (final b in w.buildings) {
      if (b.x > view.right || b.x + b.w < view.left || b.y > view.bottom || b.y + b.h < view.top) continue;
      canvas.drawRect(Rect.fromLTWH(b.x + 9, b.y + 11, b.w, b.h), fillP(0x44000000));
      canvas.drawRect(Rect.fromLTWH(b.x, b.y, b.w, b.h), fillP(mixColor(b.color, 0xFF000000, 0.25)));
      canvas.drawRect(Rect.fromLTWH(b.x + 5, b.y + 5, b.w - 10, b.h - 10), fillP(b.roof));
      canvas.drawRect(Rect.fromLTWH(b.x + 5, b.y + 5, b.w - 10, b.h - 10), strokeP(0x22000000, 1.5));
      final hs = hash2(b.x.toInt(), b.y.toInt());
      // rooftop details
      final n = 1 + hs % 3;
      for (var i = 0; i < n; i++) {
        final rx = b.x + 14 + ((hs >> (i * 3)) % 100) / 100.0 * math.max(1.0, b.w - 52);
        final ry = b.y + 14 + ((hs >> (i * 4 + 2)) % 100) / 100.0 * math.max(1.0, b.h - 52);
        canvas.drawRect(Rect.fromLTWH(rx, ry, 24, 18), fillP(0xFF6A727C));
        canvas.drawCircle(Offset(rx + 12, ry + 9), 6, strokeP(0xFF3A424C, 2));
      }
      // neon sign strip along one edge
      if (hs % 3 != 0) {
        final horizontal = hs % 2 == 0;
        final sign = horizontal ? Rect.fromLTWH(b.x + 12, b.y + b.h - 11, b.w - 24, 5) : Rect.fromLTWH(b.x + b.w - 11, b.y + 12, 5, b.h - 24);
        canvas.drawRect(sign.inflate(3), fillP(withAlpha(def.accent, 0.16)));
        canvas.drawRect(sign, fillP(withAlpha(def.accent, 0.85)));
      }
    }
    // trees and fountains
    for (final t in w.trees) {
      if (t.x < view.left - 40 || t.x > view.right + 40 || t.y < view.top - 40 || t.y > view.bottom + 40) continue;
      if (t.fountain) {
        canvas.drawCircle(Offset(t.x, t.y), t.r, fillP(0xFF8A8A92));
        canvas.drawCircle(Offset(t.x, t.y), t.r - 6, fillP(0xFF4AA0D8));
        canvas.drawCircle(Offset(t.x, t.y), 8, fillP(0xFFD8F0FF));
        canvas.drawCircle(Offset(t.x, t.y), 14 + math.sin(g.clock * 3) * 2, strokeP(0x88FFFFFF, 1.5));
      } else {
        canvas.drawCircle(Offset(t.x + 5, t.y + 7), t.r, fillP(0x33000000));
        canvas.drawCircle(Offset(t.x, t.y), t.r, fillP(0xFF2F7A3A));
        canvas.drawCircle(Offset(t.x - t.r * 0.25, t.y - t.r * 0.25), t.r * 0.62, fillP(0xFF4A9A4A));
      }
    }

    bool onScreen(double x, double y) => x > view.left && x < view.right && y > view.top && y < view.bottom;

    // civilians
    for (final c in g.civs) {
      if (!onScreen(c.x, c.y)) continue;
      canvas.save();
      canvas.translate(c.x, c.y);
      drawPerson(canvas, c.def.style, angle: c.face, walk: c.walkT, flash: c.hitFlash);
      canvas.restore();
      if (c.aware && c.panicT > 0) {
        final tp = cachedText('!', 0xFFFFE08A, 14);
        tp.paint(canvas, Offset(c.x - tp.width / 2, c.y - 34));
      }
    }
    // enforcers
    for (final e in g.enfs) {
      if (!onScreen(e.x, e.y)) continue;
      final d = e.def;
      final col = kEnforcerClassColors[d.cls];
      canvas.drawCircle(Offset(e.x, e.y), 17, fillP(withAlpha(col, 0.28)));
      canvas.drawCircle(Offset(e.x, e.y), 17, strokeP(withAlpha(col, 0.9), 2));
      canvas.save();
      canvas.translate(e.x, e.y);
      drawPerson(canvas, d.style, angle: e.face, walk: e.walkT, attack: e.atkAnim, flash: e.hitFlash);
      canvas.restore();
      if (e.aggro && e.hp < e.maxHp) {
        final f = clampD(e.hp / e.maxHp, 0, 1);
        canvas.drawRect(Rect.fromLTWH(e.x - 15, e.y - 28, 30, 4), fillP(0xAA000000));
        canvas.drawRect(Rect.fromLTWH(e.x - 15, e.y - 28, 30 * f, 4), fillP(0xFFFF6A6A));
      }
    }
    // zombies: allies and followers first, then the player on top
    for (final a in g.allies) {
      if (!onScreen(a.x, a.y)) continue;
      _drawZombie(canvas, a, a.isConvert ? 0xFF9AE04A : 0xFFFFC2D1);
    }
    _drawZombie(canvas, g.player, 0xFFFFE08A);

    // enemy fire
    for (final b in g.bullets) {
      if (!onScreen(b.x, b.y)) continue;
      final ang = math.atan2(b.vy, b.vx);
      switch (b.kind) {
        case 1:
          canvas.save();
          canvas.translate(b.x, b.y);
          canvas.rotate(g.clock * 20);
          for (var i = 0; i < 4; i++) {
            final a = i * kPi / 2;
            canvas.drawLine(Offset.zero, Offset(math.cos(a) * 6, math.sin(a) * 6), strokeP(b.color, 2.2));
          }
          canvas.restore();
          break;
        case 2:
          glow(canvas, b.x, b.y, 10, b.color, alpha: 0.8);
          canvas.drawCircle(Offset(b.x, b.y), b.size, fillP(b.color));
          break;
        default:
          canvas.drawLine(Offset(b.x - math.cos(ang) * 14, b.y - math.sin(ang) * 14), Offset(b.x, b.y), strokeP(b.color, 2.6));
          glow(canvas, b.x, b.y, 5, b.color, alpha: 0.6);
      }
    }

    // particles
    for (final pt in g.particles.items) {
      if (!onScreen(pt.x, pt.y)) continue;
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
    var floatsDrawn = 0;
    for (final f in g.floats) {
      if (++floatsDrawn > Gfx.p.maxFloats) break;
      final a = clampD(f.life / f.maxLife * 1.6, 0, 1);
      final tp = cachedText(f.text, withAlpha(f.color, a), f.size);
      tp.paint(canvas, Offset(f.x - tp.width / 2, f.y - tp.height / 2));
    }
    canvas.restore();

    // ───── screen space ─────
    final rect = Offset.zero & size;
    if (Gfx.p.vignette) {
      final vg = RadialGradient(colors: const [Color(0x00000000), Color(0x66100008)], stops: const [0.55, 1.0])
          .createShader(Rect.fromCircle(center: rect.center, radius: size.longestSide * 0.62));
      canvas.drawRect(rect, Paint()..shader = vg);
    }
    if (g.hurtFlash > 0) {
      if (Gfx.p.softOverlays) {
        final hf = RadialGradient(colors: [const Color(0x00FF0000), Color.fromARGB((g.hurtFlash * 150).round(), 200, 20, 30)], stops: const [0.5, 1.0])
            .createShader(Rect.fromCircle(center: rect.center, radius: size.longestSide * 0.6));
        canvas.drawRect(rect, Paint()..shader = hf);
      } else {
        canvas.drawRect(rect, Paint()..color = Color.fromARGB((g.hurtFlash * 60).round().clamp(0, 255).toInt(), 200, 20, 30));
      }
    }
    // wanted tint: the city turns red with the wanted level
    final wl = g.wantedLevel;
    if (wl >= 3) {
      final pulse = 0.5 + 0.5 * math.sin(g.clock * (3 + wl));
      canvas.drawRect(rect, fillP((((wl - 2) * 5 + pulse * wl * 2).round().clamp(0, 90).toInt() << 24) | 0x00C81428));
    }
    _drawMinimap(canvas, size);
  }

  void _drawCursor(Canvas canvas, Size size) {
    drawCrosshair(canvas, mouse.value, cityBrightness(g.world.def));
  }

  void _drawZombie(Canvas canvas, CZ z, int ring) {
    canvas.drawCircle(Offset(z.x, z.y), z.r + 5, strokeP(withAlpha(ring, z.downed ? 0.4 : 0.85), 2));
    if (z.burstFlash > 0) {
      canvas.drawCircle(Offset(z.x, z.y), z.r + 20 * (1 - z.burstFlash / 0.35), strokeP(withAlpha(0xFF9AE04A, z.burstFlash / 0.35), 4));
    }
    canvas.save();
    canvas.translate(z.x, z.y);
    drawPerson(canvas, z.style, angle: z.face, walk: z.walkT, zombie: true, flash: z.hitFlash, downed: z.downed, breathing: z.breathing);
    canvas.restore();
    if (z.downed && z.reviveProg > 0) {
      canvas.drawArc(Rect.fromCircle(center: Offset(z.x, z.y), radius: 24), -kPi / 2, kTau * z.reviveProg, false, strokeP(0xFF9CFFB0, 4));
    }
    if (!z.downed && z.hp < z.maxHp) {
      final f = clampD(z.hp / z.maxHp, 0, 1);
      canvas.drawRect(Rect.fromLTWH(z.x - 14, z.y - z.r - 14, 28, 4), fillP(0xAA000000));
      canvas.drawRect(Rect.fromLTWH(z.x - 14, z.y - z.r - 14, 28 * f, 4), fillP(f > 0.35 ? 0xFF9AE04A : 0xFFE0503A));
    }
  }

  void _drawMinimap(Canvas canvas, Size size) {
    final w = g.world;
    const mw = 190.0;
    final mh = mw * w.h / w.w;
    final ox = size.width - mw - 14, oy = 70.0;
    final sx = mw / w.w, sy = mh / w.h;
    // roads, parks and buildings never change: recorded once into a picture (re-recorded if the window is resized)
    _miniStatic.draw(canvas, (w, size.width), (canvas) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(ox - 4, oy - 4, mw + 8, mh + 8), const Radius.circular(8)), fillP(0xAA0A0610));
      canvas.drawRect(Rect.fromLTWH(ox, oy, mw, mh), fillP(mixColor(w.def.road, 0xFF000000, 0.2)));
      for (final p in w.parks) {
        canvas.drawRect(Rect.fromLTWH(ox + p.x * sx, oy + p.y * sy, p.w * sx, p.h * sy), fillP(withAlpha(w.def.grass, 0.8)));
      }
      for (final b in w.buildings) {
        canvas.drawRect(Rect.fromLTWH(ox + b.x * sx, oy + b.y * sy, math.max(1.0, b.w * sx), math.max(1.0, b.h * sy)), fillP(0xFF5A5664));
      }
    });
    for (final c in g.civs) {
      canvas.drawRect(Rect.fromLTWH(ox + c.x * sx - 0.6, oy + c.y * sy - 0.6, 1.4, 1.4), fillP(0xCCFFFFFF));
    }
    for (final e in g.enfs) {
      canvas.drawCircle(Offset(ox + e.x * sx, oy + e.y * sy), 2.3, fillP(kEnforcerClassColors[e.def.cls]));
    }
    for (final a in g.allies) {
      canvas.drawCircle(Offset(ox + a.x * sx, oy + a.y * sy), 2.2, fillP(a.isConvert ? 0xFF9AE04A : 0xFFFFC2D1));
    }
    canvas.drawCircle(Offset(ox + g.player.x * sx, oy + g.player.y * sy), 3.4, fillP(0xFFFFE08A));
    canvas.drawRect(Rect.fromLTWH(ox, oy, mw, mh), strokeP(0x88FFC2D1, 1.5));
    final vw = 1400 * sx, vh = 800 * sy;
    canvas.drawRect(Rect.fromCenter(center: Offset(ox + g.camX * sx, oy + g.camY * sy), width: vw, height: vh), strokeP(0x66FFFFFF, 1));
  }

  @override
  bool shouldRepaint(covariant CityPainter oldDelegate) => true;
}
