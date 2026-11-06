import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/quests.dart';

/// Every quest gets its own icon, drawn from scratch in code.
/// Glyph = what the quest tracks (14 designs), frame = period (4 shapes),
/// palette (12) and ornament (3) come from the quest's tier, so no two quests share the same icon.
const List<List<int>> _palettes = [
  [0xFFD4A94A, 0xFF4A2A12], [0xFF6FD08C, 0xFF123A22], [0xFF6AC8FF, 0xFF10304A], [0xFFFFB7C5, 0xFF4A1A2A],
  [0xFFFF8A4A, 0xFF4A1E0A], [0xFFC9A0FF, 0xFF2A1A4A], [0xFFFFE08A, 0xFF3A3010], [0xFF9AF0E0, 0xFF0E3A38],
  [0xFFFF6A6A, 0xFF4A1010], [0xFFB8D0FF, 0xFF1A2A4A], [0xFFE0E0E0, 0xFF2A2A2A], [0xFFFFC04A, 0xFF4A2A00],
];

class QuestIcon extends StatelessWidget {
  final QuestDef quest;
  final double size;
  final bool done;
  const QuestIcon({super.key, required this.quest, this.size = 56, this.done = false});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: QuestIconPainter(quest.metricIndex, quest.period.index, quest.tier, done)),
      );
}

class QuestIconPainter extends CustomPainter {
  final int glyph, period, tier;
  final bool done;
  const QuestIconPainter(this.glyph, this.period, this.tier, this.done);

  @override
  bool shouldRepaint(covariant QuestIconPainter o) => o.glyph != glyph || o.period != period || o.tier != tier || o.done != done;

  Paint _f(int c) => Paint()..color = Color(c);
  Paint _s(int c, double w) => Paint()
    ..color = Color(c)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    final pal = _palettes[tier % _palettes.length];
    final light = pal[0], dark = pal[1];
    final orn = (tier ~/ _palettes.length) % 3;
    _frame(canvas, light, dark);
    canvas.save();
    canvas.translate(32, 32);
    _glyph(canvas, glyph, light, dark);
    canvas.restore();
    _ornament(canvas, orn, light);
    if (done) {
      canvas.drawCircle(const Offset(52, 12), 9, _f(0xFF2E9E54));
      canvas.drawPath(Path()..moveTo(47.5, 12)..lineTo(51, 15.5)..lineTo(57, 8.5), _s(0xFFFFFFFF, 2.6));
    }
    canvas.restore();
  }

  void _frame(Canvas c, int light, int dark) {
    final bg = _f(dark);
    final edge = _s(light, 3);
    Path path;
    switch (period) {
      case 0: // daily: circle
        c.drawCircle(const Offset(32, 32), 29, bg);
        c.drawCircle(const Offset(32, 32), 29, edge);
        c.drawCircle(const Offset(32, 32), 24, _s(light.withAlphaInt(0.35), 1.2));
        return;
      case 1: // weekly: hexagon
        path = Path();
        for (var i = 0; i < 6; i++) {
          final a = -math.pi / 2 + i * math.pi / 3;
          final p = Offset(32 + math.cos(a) * 30, 32 + math.sin(a) * 30);
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
        break;
      case 2: // monthly: shield
        path = Path()
          ..moveTo(32, 3)
          ..lineTo(58, 11)
          ..lineTo(58, 33)
          ..quadraticBezierTo(56, 52, 32, 62)
          ..quadraticBezierTo(8, 52, 6, 33)
          ..lineTo(6, 11)
          ..close();
        break;
      default: // yearly: 8-point star medal
        path = Path();
        for (var i = 0; i < 16; i++) {
          final a = -math.pi / 2 + i * math.pi / 8;
          final r = i.isEven ? 31.0 : 25.0;
          final p = Offset(32 + math.cos(a) * r, 32 + math.sin(a) * r);
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
    }
    c.drawPath(path, bg);
    c.drawPath(path, edge);
  }

  void _ornament(Canvas c, int orn, int light) {
    if (orn == 1) {
      // laurel dots along the bottom
      for (var i = 0; i < 5; i++) {
        c.drawCircle(Offset(18 + i * 7.0, 57 - (i - 2).abs() * 1.2), 1.7, _f(light));
      }
    } else if (orn == 2) {
      // crown of three gems on top
      for (var i = -1; i <= 1; i++) {
        final p = Path()
          ..moveTo(32.0 + i * 8, 3.5)
          ..lineTo(35.0 + i * 8, 7.5)
          ..lineTo(32.0 + i * 8, 11.5)
          ..lineTo(29.0 + i * 8, 7.5)
          ..close();
        c.drawPath(p, _f(0xFFFFFFFF));
        c.drawPath(p, _s(light, 1));
      }
    }
  }

  void _glyph(Canvas c, int g, int light, int dark) {
    final fl = _f(light), st = _s(light, 3.2), thin = _s(light, 1.8), dk = _f(dark);
    switch (g) {
      case 0: // crossed swords
        for (final s in [-1.0, 1.0]) {
          c.save();
          c.rotate(s * math.pi / 4);
          c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-2, -19, 4, 30), const Radius.circular(2)), fl);
          c.drawRect(const Rect.fromLTWH(-7, 9, 14, 3), fl);
          c.drawRect(const Rect.fromLTWH(-2, 12, 4, 7), _f(0xFFFFFFFF));
          c.restore();
        }
        break;
      case 1: // katana slash
        c.drawArc(const Rect.fromLTWH(-19, -19, 38, 38), -2.6, 2.2, false, _s(light, 4));
        c.save();
        c.rotate(-0.8);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-1.8, -20, 3.6, 34), const Radius.circular(1.8)), fl);
        c.drawRect(const Rect.fromLTWH(-6, 14, 12, 3), _f(0xFFFFFFFF));
        c.restore();
        break;
      case 2: // flame
        final f = Path()
          ..moveTo(0, -20)
          ..cubicTo(14, -6, 16, 4, 11, 12)
          ..cubicTo(8, 19, -8, 19, -11, 12)
          ..cubicTo(-15, 4, -8, -2, -5, -9)
          ..cubicTo(-2, -4, 0, -2, 0, -20)
          ..close();
        c.drawPath(f, fl);
        c.drawPath(Path()..moveTo(0, 0)..cubicTo(6, 6, 6, 12, 0, 15)..cubicTo(-6, 12, -5, 6, 0, 0)..close(), _f(0xFFFFFFFF));
        break;
      case 3: // oni head
        c.drawCircle(const Offset(0, 3), 13, fl);
        c.drawPath(Path()..moveTo(-10, -6)..lineTo(-15, -19)..lineTo(-4, -10)..close(), _f(0xFFFFFFFF));
        c.drawPath(Path()..moveTo(10, -6)..lineTo(15, -19)..lineTo(4, -10)..close(), _f(0xFFFFFFFF));
        c.drawCircle(const Offset(-5, 1), 2.6, dk);
        c.drawCircle(const Offset(5, 1), 2.6, dk);
        c.drawPath(Path()..moveTo(-6, 10)..lineTo(-3, 7)..lineTo(0, 10)..lineTo(3, 7)..lineTo(6, 10), _s(0xFF000000, 1.6));
        break;
      case 4: // heart with plus
        final h = Path()
          ..moveTo(0, 17)
          ..cubicTo(-22, 2, -14, -16, 0, -6)
          ..cubicTo(14, -16, 22, 2, 0, 17)
          ..close();
        c.drawPath(h, fl);
        c.drawLine(const Offset(0, -3), const Offset(0, 9), _s(0xFFFFFFFF, 3.4));
        c.drawLine(const Offset(-6, 3), const Offset(6, 3), _s(0xFFFFFFFF, 3.4));
        break;
      case 5: // horde: three heads
        for (final p in [const Offset(-10, 6), const Offset(10, 6), const Offset(0, -6)]) {
          c.drawCircle(p, 8, fl);
          c.drawCircle(p + const Offset(-2.6, -1), 1.5, dk);
          c.drawCircle(p + const Offset(2.6, -1), 1.5, dk);
          c.drawLine(p + const Offset(-3, 3.6), p + const Offset(3, 3.6), _s(0xFF000000, 1.2));
        }
        break;
      case 6: // waves
        for (var k = -1; k <= 1; k++) {
          final p = Path()..moveTo(-19, k * 10.0);
          for (var i = 0; i <= 38; i += 2) {
            p.lineTo(-19.0 + i, k * 10.0 + math.sin(i / 38 * math.pi * 3) * 4);
          }
          c.drawPath(p, k == 0 ? st : thin);
        }
        break;
      case 7: // coin
        c.drawCircle(Offset.zero, 17, fl);
        c.drawCircle(Offset.zero, 13, _s(dark, 1.6));
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: 9, height: 9), dk);
        break;
      case 8: // circular arrow (a finished run)
        c.drawArc(const Rect.fromLTWH(-16, -16, 32, 32), -1.2, 4.9, false, _s(light, 4));
        c.drawPath(Path()..moveTo(8, -20)..lineTo(18, -14)..lineTo(6, -8)..close(), fl);
        c.drawLine(const Offset(0, -6), const Offset(0, 1), _s(0xFFFFFFFF, 2.4));
        c.drawLine(const Offset(0, 1), const Offset(6, 5), _s(0xFFFFFFFF, 2.4));
        break;
      case 9: // control panel
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-15, -16, 30, 32), const Radius.circular(3)), fl);
        c.drawRect(const Rect.fromLTWH(-10, -11, 20, 10), dk);
        c.drawCircle(const Offset(-6, 8), 2.8, dk);
        c.drawCircle(const Offset(6, 8), 2.8, _f(0xFFFF5A5A));
        c.drawPath(Path()..moveTo(2, -10)..lineTo(-3, -5)..lineTo(1, -5)..lineTo(-2, 0)..lineTo(4, -6)..lineTo(0, -6)..close(), _f(0xFFFFE08A));
        break;
      case 10: // turret
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-14, 4, 28, 12), const Radius.circular(3)), fl);
        c.drawCircle(const Offset(-2, 2), 8, fl);
        c.drawRect(const Rect.fromLTWH(2, -2, 20, 5), _f(0xFFFFFFFF));
        c.drawRect(const Rect.fromLTWH(20, -4, 3, 9), _f(0xFFFFFFFF));
        c.drawCircle(const Offset(-2, 2), 3, dk);
        break;
      case 11: // jet
        final j = Path()
          ..moveTo(0, -20)
          ..lineTo(4, -6)
          ..lineTo(20, 6)
          ..lineTo(20, 10)
          ..lineTo(4, 5)
          ..lineTo(3, 14)
          ..lineTo(8, 18)
          ..lineTo(8, 20)
          ..lineTo(0, 18)
          ..lineTo(-8, 20)
          ..lineTo(-8, 18)
          ..lineTo(-3, 14)
          ..lineTo(-4, 5)
          ..lineTo(-20, 10)
          ..lineTo(-20, 6)
          ..lineTo(-4, -6)
          ..close();
        c.drawPath(j, fl);
        c.drawOval(const Rect.fromLTWH(-2.2, -12, 4.4, 9), dk);
        break;
      case 12: // bomb with blast
        c.drawCircle(const Offset(-2, 4), 12, fl);
        c.drawRect(const Rect.fromLTWH(1, -12, 7, 5), fl);
        c.drawPath(Path()..moveTo(8, -10)..quadraticBezierTo(14, -16, 17, -10), thin);
        for (var i = 0; i < 6; i++) {
          final a = -math.pi / 2 + i * math.pi / 3 + 0.3;
          c.drawLine(Offset(17 + math.cos(a) * 2, -10 + math.sin(a) * 2), Offset(17 + math.cos(a) * 6, -10 + math.sin(a) * 6), _s(0xFFFFE08A, 1.6));
        }
        c.drawCircle(const Offset(-6, 0), 3, _f(0x66FFFFFF));
        break;
      default: // torii flag: victory
        c.drawRect(const Rect.fromLTWH(-17, -15, 34, 5), fl);
        c.drawRect(const Rect.fromLTWH(-13, -7, 26, 3), fl);
        c.drawRect(const Rect.fromLTWH(-11, -10, 4, 26), fl);
        c.drawRect(const Rect.fromLTWH(7, -10, 4, 26), fl);
        c.drawPath(Path()..moveTo(-4, 4)..lineTo(0, -2)..lineTo(4, 4)..close(), _f(0xFFFFFFFF));
    }
  }
}

extension _ColorInt on int {
  int withAlphaInt(double a) => (((a * 255).round().clamp(0, 255)) << 24) | (this & 0x00FFFFFF);
}
