import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/particles.dart';
import '../render/game_painter.dart';
import '../render/sprites.dart';

/// Animated Japanese dusk scene with falling sakura petals, used behind every menu screen.
class MenuBackdrop extends StatefulWidget {
  final Widget child;
  final bool dim;
  const MenuBackdrop({super.key, required this.child, this.dim = false});
  @override
  State<MenuBackdrop> createState() => _MenuBackdropState();
}

class _MenuBackdropState extends State<MenuBackdrop> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier(0);
  late final PetalField _petals = PetalField(Platform.isAndroid ? 60 : 130, math.Random());
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) {
      final dt = ((e - _last).inMicroseconds / 1e6).clamp(0.0, 0.05).toDouble();
      _last = e;
      _petals.update(dt, wind: 0.02);
      _time.value = e.inMicroseconds / 1e6;
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      RepaintBoundary(child: CustomPaint(painter: _SkyPainter(_time))),
      if (widget.dim) Container(color: const Color(0x66000000)),
      IgnorePointer(child: CustomPaint(painter: PetalOverlayPainter(_petals, _time))),
      widget.child,
    ]);
  }
}

class _SkyPainter extends CustomPainter {
  final ValueNotifier<double> time;
  _SkyPainter(this.time) : super(repaint: time);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width, h = size.height;
    final sky = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF141A36), Color(0xFF3A2150), Color(0xFF8B1E2D), Color(0xFFE8785A), Color(0xFFFFC08A)],
      stops: [0, 0.3, 0.55, 0.8, 1],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..shader = sky);
    // stars
    final rnd = math.Random(5);
    for (var i = 0; i < 40; i++) {
      final tw = 0.4 + 0.6 * math.sin(t * 2 + i);
      canvas.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.4), 1.2, fillP(withA(0xFFFFFFFF, tw * 0.8)));
    }
    // sun / moon
    final sc = Offset(w * 0.72, h * 0.42 + math.sin(t * 0.3) * 4);
    glow(canvas, sc.dx, sc.dy, h * 0.3, 0xFFFFD6A0, alpha: 0.7);
    canvas.drawCircle(sc, h * 0.12, fillP(0xFFFFEBC0));
    // mountains
    void mountain(double base, double amp, int color, double seed) {
      final p = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w + 20; x += 20) {
        final y = base + math.sin(x * 0.006 + seed) * amp + math.sin(x * 0.017 + seed * 2) * amp * 0.4;
        p.lineTo(x, y);
      }
      p.lineTo(w, h);
      p.close();
      canvas.drawPath(p, fillP(color));
    }

    mountain(h * 0.62, 36, 0xFF3A2A5A, 1);
    mountain(h * 0.70, 30, 0xFF2A1F44, 3);
    // mist
    for (var i = 0; i < 3; i++) {
      final x = ((t * (8 + i * 4) + i * 300) % (w + 400)) - 200;
      canvas.drawOval(Rect.fromCenter(center: Offset(x, h * (0.66 + i * 0.05)), width: 420, height: 46), fillP(0x22FFFFFF));
    }
    mountain(h * 0.80, 22, 0xFF1A1228, 5);
    // torii gate
    final gx = w * 0.18, gy = h * 0.84;
    final gw = math.min(w * 0.22, 260.0), gh = gw * 0.95;
    final red = fillP(0xFF7A1A24);
    canvas.drawRect(Rect.fromLTWH(gx - gw / 2 + gw * 0.1, gy - gh, gw * 0.07, gh), red);
    canvas.drawRect(Rect.fromLTWH(gx + gw / 2 - gw * 0.17, gy - gh, gw * 0.07, gh), fillP(0xFF7A1A24));
    canvas.drawRect(Rect.fromLTWH(gx - gw / 2, gy - gh * 0.82, gw, gw * 0.07), fillP(0xFF7A1A24));
    canvas.drawPath(
        Path()
          ..moveTo(gx - gw * 0.62, gy - gh * 0.98)
          ..quadraticBezierTo(gx, gy - gh * 0.88, gx + gw * 0.62, gy - gh * 0.98)
          ..lineTo(gx + gw * 0.56, gy - gh * 0.90)
          ..quadraticBezierTo(gx, gy - gh * 0.82, gx - gw * 0.56, gy - gh * 0.90)
          ..close(),
        fillP(0xFF1A0E14));
    // ground
    canvas.drawRect(Rect.fromLTWH(0, h * 0.9, w, h * 0.1), fillP(0xFF120A10));
    // sakura branch from the top-left corner
    final sway = math.sin(t * 0.7) * 6;
    final branch = Path()
      ..moveTo(-10, h * 0.12)
      ..quadraticBezierTo(w * 0.12, h * 0.08 + sway, w * 0.26, h * 0.2 + sway)
      ..quadraticBezierTo(w * 0.32, h * 0.25 + sway, w * 0.4, h * 0.22 + sway);
    canvas.drawPath(branch, strokeP(0xFF3A2218, 9));
    final br = math.Random(9);
    for (var i = 0; i < 26; i++) {
      final u = br.nextDouble();
      final bx = w * (0.02 + u * 0.4), by = h * (0.1 + math.sin(u * 2.2) * 0.1) + sway * u + (br.nextDouble() - 0.5) * 70;
      drawBlossom(canvas, bx, by, 9 + br.nextDouble() * 9, i % 3 == 0 ? 0xFFFFD6E0 : 0xFFFFB7C5, rot: br.nextDouble() * 6 + t * 0.05);
    }
  }

  int withA(int c, double a) => (((a.clamp(0.0, 1.0) * 255).round()) << 24) | (c & 0xFFFFFF);

  @override
  bool shouldRepaint(covariant _SkyPainter old) => false;
}
