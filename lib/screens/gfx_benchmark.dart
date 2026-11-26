import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../app.dart';
import '../core/gfx.dart';
import '../ui/kit.dart';

/// Short graphics benchmark used by Auto-detect (first launch, and the "Run benchmark" button in Settings).
///
/// It paints a fixed, heavy test scene (ground tiles, ~1400 glowing particles, petals, a blurred flashlight
/// darkness layer and full-screen gradients) for a few seconds and reads the engine's own frame timings
/// (build and raster time per frame, independent of the display's refresh rate). The score decides the tier:
/// see Gfx.tierForCost.
class GfxBenchmarkScreen extends StatefulWidget {
  const GfxBenchmarkScreen({super.key});
  @override
  State<GfxBenchmarkScreen> createState() => _GfxBenchmarkScreenState();
}

class _GfxBenchmarkScreenState extends State<GfxBenchmarkScreen> with SingleTickerProviderStateMixin {
  static const double _total = 4.6; // seconds: ~1 s warm-up, ~2.5 s measured, ~1 s for the engine to report timings
  static const int _warmupFrames = 40;
  static const int _maxSamples = 160;

  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final List<double> _costs = [];
  int _seen = 0;
  double _elapsed = 0;
  bool _done = false;
  GfxTier? _result;
  Timer? _closeTimer;

  @override
  void initState() {
    super.initState();
    Hotkeys.suspended = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _ticker = createTicker((d) {
      _elapsed = d.inMicroseconds / 1e6;
      _frame.value++;
      if (_elapsed >= _total && !_done) _finish();
    })
      ..start();
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _closeTimer?.cancel();
    _ticker.dispose();
    _frame.dispose();
    Hotkeys.suspended = false;
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    if (_done) return;
    for (final t in timings) {
      _seen++;
      if (_seen <= _warmupFrames) continue; // shader compilation and first-frame work
      if (_costs.length >= _maxSamples) continue;
      final build = t.buildDuration.inMicroseconds / 1000.0;
      final raster = t.rasterDuration.inMicroseconds / 1000.0;
      _costs.add(math.max(build, raster)); // the two threads are pipelined: the slower one limits the frame rate
    }
  }

  GfxTier _decide() {
    if (_costs.length < 20) {
      // almost no frames were produced in the time window: the device is far too slow, or timings are unavailable
      return _seen < 60 && _seen > 0 ? GfxTier.low : Gfx.defaultGuess();
    }
    final s = List<double>.from(_costs)..sort();
    final median = s[s.length ~/ 2];
    final p90 = s[math.min(s.length - 1, (s.length * 0.9).floor())];
    return Gfx.tierForCost(0.5 * median + 0.5 * p90);
  }

  void _finish({bool skipped = false}) {
    if (_done) return;
    _done = true;
    final tier = skipped ? Gfx.defaultGuess() : _decide();
    Gfx.recordBenchmark(tier);
    App.persist();
    if (!mounted) return;
    setState(() => _result = Gfx.benchmarkTier ?? tier);
    _closeTimer = Timer(Duration(milliseconds: skipped ? 0 : 1800), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        RepaintBoundary(child: CustomPaint(painter: _StressPainter(_frame), size: Size.infinite)),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SamuraiPanel(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle('測', 'Tuning graphics'),
                const SizedBox(height: 8),
                if (result == null) ...[
                  Text('Testing how fast this device draws the game so it can pick the best preset. Please wait a few seconds.',
                      style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
                  const SizedBox(height: 12),
                  ValueListenableBuilder<int>(
                    valueListenable: _frame,
                    builder: (_, __, ___) => LinearProgressIndicator(
                      value: (_elapsed / _total).clamp(0.0, 1.0).toDouble(),
                      color: Pal.sakura,
                      backgroundColor: const Color(0xFF4A3A40),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SamuraiButton(label: 'Skip', kanji: '飛', width: 200, height: 40, fontSize: 15, onTap: () => _finish(skipped: true)),
                ] else ...[
                  Text('Detected preset: ${Gfx.profiles[result.index].name}  ${Gfx.profiles[result.index].kanji}',
                      style: jp(20, color: Pal.gold)),
                  const SizedBox(height: 6),
                  Text('You can change it any time in Settings.', style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
                ],
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// A deliberately heavy fixed scene that resembles the game's worst frames.
class _StressPainter extends CustomPainter {
  final ValueListenable<int> frame;
  _StressPainter(this.frame) : super(repaint: frame);

  static final math.Random _rng = math.Random(357);
  static final List<List<double>> _dots = List.generate(1400, (_) => [_rng.nextDouble(), _rng.nextDouble(), _rng.nextDouble() * 0.2 - 0.1, _rng.nextDouble() * 0.2 - 0.1, 2 + _rng.nextDouble() * 6]);
  static final List<List<double>> _petals = List.generate(120, (_) => [_rng.nextDouble(), _rng.nextDouble(), _rng.nextDouble() * 6.28, 4 + _rng.nextDouble() * 8]);
  static final Path _petal = Path()
    ..moveTo(0, 1)
    ..cubicTo(-1.0, 0.5, -0.95, -0.8, -0.22, -1.0)
    ..lineTo(0, -0.62)
    ..lineTo(0.22, -1.0)
    ..cubicTo(0.95, -0.8, 1.0, 0.5, 0, 1)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, t = frame.value / 60.0;
    final rect = Offset.zero & size;
    final paint = Paint();

    // ground tiles
    const tile = 48.0;
    paint.color = const Color(0xFF2B3B2C);
    canvas.drawRect(rect, paint);
    for (var y = 0.0; y < h; y += tile) {
      for (var x = 0.0; x < w; x += tile) {
        final odd = ((x / tile).floor() + (y / tile).floor()).isOdd;
        if (odd) {
          paint.color = const Color(0x55587A4A);
          canvas.drawRect(Rect.fromLTWH(x, y, tile, tile), paint);
        }
        paint
          ..color = const Color(0x33101A10)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        canvas.drawLine(Offset(x + 10, y + 30), Offset(x + 8, y + 22), paint);
        canvas.drawLine(Offset(x + 10, y + 30), Offset(x + 13, y + 23), paint);
        paint.style = PaintingStyle.fill;
      }
    }

    // glowing particles with halos
    for (final d in _dots) {
      final x = ((d[0] + d[2] * t) % 1.0) * w, y = ((d[1] + d[3] * t) % 1.0) * h, r = d[4];
      paint.color = const Color(0x33FFB347);
      canvas.drawCircle(Offset(x, y), r * 1.7, paint);
      paint.color = const Color(0xCCFFB347);
      canvas.drawCircle(Offset(x, y), r, paint);
    }

    // petals
    for (final p in _petals) {
      canvas.save();
      canvas.translate(((p[0] + 0.03 * t) % 1.0) * w, ((p[1] + 0.06 * t) % 1.0) * h);
      canvas.rotate(p[2] + t * 2);
      canvas.scale(p[3] * 0.8 * (0.5 + 0.5 * math.cos(t * 3 + p[2]).abs()), p[3]);
      paint.color = const Color(0xD9FFC2D1);
      canvas.drawPath(_petal, paint);
      canvas.restore();
    }

    // flashlight darkness: translucent layer, soft holes and blurred beams (the costly part)
    canvas.saveLayer(rect, Paint());
    paint.color = const Color(0xEC04050E);
    canvas.drawRect(rect, paint);
    final clear = Paint()..blendMode = BlendMode.dstOut;
    final blur = MaskFilter.blur(BlurStyle.normal, 16);
    for (var i = 0; i < 5; i++) {
      final c = Offset(w * (0.15 + 0.17 * i), h * (0.5 + 0.2 * math.sin(t + i)));
      clear.maskFilter = null;
      clear.shader = const RadialGradient(colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)], stops: [0.0, 0.45, 1.0])
          .createShader(Rect.fromCircle(center: c, radius: 150));
      canvas.drawCircle(c, 150, clear);
      final ang = t * 0.7 + i;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..arcTo(Rect.fromCircle(center: c, radius: 420), ang - 0.45, 0.9, false)
        ..close();
      clear.maskFilter = blur;
      clear.shader = const RadialGradient(colors: [Color(0xFFFFFFFF), Color(0xDDFFFFFF), Color(0x00FFFFFF)], stops: [0.0, 0.6, 1.0])
          .createShader(Rect.fromCircle(center: c, radius: 420));
      canvas.drawPath(path, clear);
    }
    canvas.restore();

    // full-screen gradients (vignette, hurt flash)
    paint.shader = const RadialGradient(colors: [Color(0x00000000), Color(0x55100008)], stops: [0.55, 1.0])
        .createShader(Rect.fromCircle(center: rect.center, radius: size.longestSide * 0.62));
    canvas.drawRect(rect, paint);
    paint.shader = const RadialGradient(colors: [Color(0x00FF0000), Color(0x66C8141E)], stops: [0.5, 1.0])
        .createShader(Rect.fromCircle(center: rect.center, radius: size.longestSide * 0.6));
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _StressPainter oldDelegate) => true;
}
