import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../render/sprites.dart';

class Pal {
  static const ink = Color(0xFF1B1016);
  static const inkLight = Color(0xFF2A1A22);
  static const crimson = Color(0xFF8B1E2D);
  static const crimsonBright = Color(0xFFC8323F);
  static const sakura = Color(0xFFFFB7C5);
  static const sakuraPale = Color(0xFFFFE3EA);
  static const paper = Color(0xFFF5ECD9);
  static const gold = Color(0xFFD4A94A);
  static const goldDim = Color(0xFF8A6E32);
  static const indigo = Color(0xFF1F2A44);
  static const jade = Color(0xFF6FD08C);
}

const List<String> kSerif = ['Yu Mincho', 'MS Mincho', 'Hiragino Mincho ProN', 'Noto Serif CJK JP', 'Noto Serif JP', 'serif'];

TextStyle jp(double size, {Color color = Pal.paper, FontWeight weight = FontWeight.w700, double? spacing, double? height, List<Shadow>? shadows}) {
  return TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
    fontFamilyFallback: kSerif,
    shadows: shadows ?? const [Shadow(color: Color(0xAA000000), blurRadius: 4, offset: Offset(1, 2))],
  );
}

/// Ornate lacquered panel with gold border and sakura corners.
class SamuraiPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double? width, height;
  final Color? tint;
  final bool corners;
  const SamuraiPanel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.width, this.height, this.tint, this.corners = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [(tint ?? Pal.inkLight).withValues(alpha: 0.94), Pal.ink.withValues(alpha: 0.96)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Pal.gold, width: 2),
        boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Stack(children: [
        if (corners) ...[
          const Positioned(left: 2, top: 2, child: _CornerBlossom()),
          const Positioned(right: 2, bottom: 2, child: _CornerBlossom()),
        ],
        Padding(padding: padding, child: child),
      ]),
    );
  }
}

class _CornerBlossom extends StatelessWidget {
  const _CornerBlossom();
  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(22, 22), painter: _BlossomPainter());
}

class _BlossomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => drawBlossom(canvas, size.width / 2, size.height / 2, 9, 0xAAFFB7C5);
  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Sliding paper entrance animation.
class Appear extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final Offset from;
  const Appear({super.key, required this.child, this.delayMs = 0, this.from = const Offset(0, 0.12)});
  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> {
  bool _on = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) setState(() => _on = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _on ? 1 : 0,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOut,
      child: AnimatedSlide(offset: _on ? Offset.zero : widget.from, duration: const Duration(milliseconds: 560), curve: Curves.easeOutCubic, child: widget.child),
    );
  }
}

/// Menu button: hover glow, katana-line sweep, press squash, click sound.
class SamuraiButton extends StatefulWidget {
  final String label, kanji;
  final VoidCallback? onTap;
  final double width, height;
  final bool primary;
  final double fontSize;
  const SamuraiButton({super.key, required this.label, this.kanji = '', this.onTap, this.width = 260, this.height = 52, this.primary = false, this.fontSize = 20});
  @override
  State<SamuraiButton> createState() => _SamuraiButtonState();
}

class _SamuraiButtonState extends State<SamuraiButton> {
  bool _hover = false, _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final active = enabled && _hover;
    final base = widget.primary ? Pal.crimson : Pal.inkLight;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (!enabled) return;
        App.audio.sfx('hover', vol: 0.5);
        setState(() => _hover = true);
      },
      onExit: (_) => setState(() {
        _hover = false;
        _down = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: enabled
            ? () {
                App.audio.sfx('click');
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.96 : (active ? 1.05 : 1.0),
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: widget.width,
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                active ? Color.lerp(base, Pal.crimsonBright, 0.5)! : base,
                Pal.ink,
              ]),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: active ? Pal.sakura : (enabled ? Pal.gold : Pal.goldDim), width: 2),
              boxShadow: [BoxShadow(color: active ? Pal.sakura.withValues(alpha: 0.55) : const Color(0x66000000), blurRadius: active ? 20 : 8)],
            ),
            child: Stack(alignment: Alignment.center, children: [
              Positioned(
                bottom: 4,
                left: 0,
                child: AnimatedContainer(duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic, width: active ? widget.width - 32 : 0, height: 2, color: Pal.sakura),
              ),
              Row(mainAxisSize: MainAxisSize.min, children: [
                if (widget.kanji.isNotEmpty) ...[
                  Text(widget.kanji, style: jp(widget.fontSize + 2, color: enabled ? Pal.gold : Pal.goldDim)),
                  const SizedBox(width: 10),
                ],
                Flexible(child: Text(widget.label, overflow: TextOverflow.ellipsis, style: jp(widget.fontSize, color: enabled ? Pal.paper : const Color(0xFF8A8078), spacing: 1))),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Horizontal value bar with animated fill.
class SBar extends StatelessWidget {
  final double frac;
  final Color color;
  final double height, width;
  final Widget? label;
  const SBar({super.key, required this.frac, required this.color, this.height = 14, this.width = 180, this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: const Color(0xFF0C0709), borderRadius: BorderRadius.circular(height / 2), border: Border.all(color: Pal.goldDim, width: 1.4)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Stack(alignment: Alignment.center, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: frac.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 220),
              builder: (_, v, __) => FractionallySizedBox(
                widthFactor: v,
                child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.white, 0.35)!]))),
              ),
            ),
          ),
          if (label != null) label!,
        ]),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String kanji, text;
  const SectionTitle(this.kanji, this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(kanji, style: jp(26, color: Pal.gold)),
      const SizedBox(width: 10),
      Text(text, style: jp(18, color: Pal.sakuraPale, spacing: 2)),
      const SizedBox(width: 10),
      SizedBox(width: 60, height: 14, child: CustomPaint(painter: _DividerPainter())),
    ]);
  }
}

class _DividerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width - 12, size.height / 2), strokeP(0xFFD4A94A, 1.6));
    drawBlossom(canvas, size.width - 7, size.height / 2, 6, 0xFFFFB7C5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Shoji (paper sliding door) page transition: doors close, page swaps, doors open.
Route<T> shojiRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 900),
    reverseTransitionDuration: const Duration(milliseconds: 700),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (context, anim, sec, child) {
      return AnimatedBuilder(
        animation: anim,
        builder: (_, __) {
          final t = anim.value;
          final close = Curves.easeInOut.transform(1 - (t - 0.5).abs() * 2);
          return Stack(fit: StackFit.expand, children: [
            if (t >= 0.5) child,
            if (close > 0.001) IgnorePointer(child: CustomPaint(painter: _ShojiPainter(close))),
          ]);
        },
      );
    },
  );
}

class _ShojiPainter extends CustomPainter {
  final double close;
  _ShojiPainter(this.close);
  @override
  void paint(Canvas canvas, Size size) {
    final half = size.width / 2;
    void door(double x0) {
      final r = Rect.fromLTWH(x0, 0, half, size.height);
      canvas.drawRect(r, fillP(0xFFF3E8D2));
      canvas.drawRect(r, strokeP(0xFF5A3A22, 6)..style = PaintingStyle.stroke);
      final cols = 4, rows = 6;
      for (var i = 1; i < cols; i++) {
        canvas.drawLine(Offset(x0 + i * half / cols, 0), Offset(x0 + i * half / cols, size.height), strokeP(0xFF7A5A3A, 2.4));
      }
      for (var j = 1; j < rows; j++) {
        canvas.drawLine(Offset(x0, j * size.height / rows), Offset(x0 + half, j * size.height / rows), strokeP(0xFF7A5A3A, 2.4));
      }
      final rnd = math.Random(x0.toInt());
      for (var i = 0; i < 6; i++) {
        drawBlossom(canvas, x0 + rnd.nextDouble() * half, rnd.nextDouble() * size.height, 14 + rnd.nextDouble() * 10, 0x99FFB7C5, rot: rnd.nextDouble() * 6);
      }
    }

    door(-half * (1 - close));
    door(half + half * (1 - close));
    canvas.drawRect(Rect.fromLTWH(half - 3, 0, 6, size.height), fillP(withAlphaInt(0xFFD4A94A, close)));
  }

  int withAlphaInt(int c, double a) => (((a.clamp(0.0, 1.0) * 255).round()) << 24) | (c & 0xFFFFFF);

  @override
  bool shouldRepaint(covariant _ShojiPainter old) => old.close != close;
}

/// Convenience: a full-screen opaque shield that blocks pointer events from reaching the game underneath.
class Shield extends StatelessWidget {
  final Widget child;
  const Shield({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return MouseRegion(cursor: SystemMouseCursors.basic, child: Listener(behavior: HitTestBehavior.opaque, child: child));
  }
}
