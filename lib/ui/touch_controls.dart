import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'kit.dart';

class TouchAction {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onHoldChanged;

  const TouchAction({
    required this.label,
    required this.icon,
    this.onTap,
    this.onHoldChanged,
  });
}

/// Twin-stick and action controls for Android landscape gameplay.
class AndroidTouchControls extends StatelessWidget {
  final ValueChanged<Offset> onMove;
  final ValueChanged<Offset> onAim;
  final ValueChanged<bool> onFireChanged;
  final List<TouchAction> actions;

  const AndroidTouchControls({
    super.key,
    required this.onMove,
    required this.onAim,
    required this.onFireChanged,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 20,
          bottom: 20,
          child: _VirtualJoystick(
            semanticsLabel: 'Move',
            onChanged: onMove,
            onActiveChanged: (_) {},
          ),
        ),
        Positioned(
          right: 20,
          bottom: 20,
          child: _VirtualJoystick(
            semanticsLabel: 'Aim and attack',
            onChanged: onAim,
            onActiveChanged: onFireChanged,
          ),
        ),
        Positioned(
          right: 24,
          bottom: 218,
          child: SizedBox(
            width: 174,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final action in actions)
                  _TouchActionButton(action: action),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VirtualJoystick extends StatefulWidget {
  final String semanticsLabel;
  final ValueChanged<Offset> onChanged;
  final ValueChanged<bool> onActiveChanged;

  const _VirtualJoystick({
    required this.semanticsLabel,
    required this.onChanged,
    required this.onActiveChanged,
  });

  @override
  State<_VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<_VirtualJoystick> {
  static const double _size = 188;
  Offset _direction = Offset.zero;
  bool _active = false;

  void _update(Offset localPosition) {
    const center = Offset(_size / 2, _size / 2);
    final delta = localPosition - center;
    const maxRadius = _size * 0.36;
    final distance = delta.distance;
    final offset =
        distance > maxRadius ? delta * (maxRadius / distance) : delta;
    final direction = Offset(offset.dx / maxRadius, offset.dy / maxRadius);
    setState(() {
      _direction = direction;
      _active = direction.distance > 0.12;
    });
    widget.onChanged(direction);
    widget.onActiveChanged(_active);
  }

  void _release() {
    setState(() {
      _direction = Offset.zero;
      _active = false;
    });
    widget.onChanged(Offset.zero);
    widget.onActiveChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${widget.semanticsLabel} joystick',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (details) => _update(details.localPosition),
        onPanUpdate: (details) => _update(details.localPosition),
        onPanEnd: (_) => _release(),
        onPanCancel: _release,
        child: SizedBox.square(
          dimension: _size,
          child: CustomPaint(
            painter: _JoystickPainter(direction: _direction, active: _active),
          ),
        ),
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  final Offset direction;
  final bool active;

  const _JoystickPainter({required this.direction, required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.45;
    final outer = Paint()
      ..color = const Color(0xCC120A10)
      ..style = PaintingStyle.fill;
    final rim = Paint()
      ..color = active ? Pal.sakura : Pal.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final inner = Paint()
      ..color = const Color(0x442A1A22)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, outer);
    canvas.drawCircle(center, radius, rim);
    canvas.drawCircle(
        center,
        radius * 0.68,
        inner
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    canvas.drawCircle(center, radius * 0.35, inner..style = PaintingStyle.fill);

    final knobCenter = center + direction * radius * 0.55;
    canvas.drawCircle(
      knobCenter,
      radius * 0.28,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFE3EA), Color(0xFFD4A94A), Color(0xFF8B1E2D)],
        ).createShader(
            Rect.fromCircle(center: knobCenter, radius: radius * 0.28)),
    );
    canvas.drawCircle(
      knobCenter,
      radius * 0.28,
      Paint()
        ..color = Pal.sakura
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final angle = direction.distance == 0
        ? -math.pi / 2
        : math.atan2(direction.dy, direction.dx);
    canvas.drawCircle(
      center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.82,
      3,
      Paint()..color = Pal.gold,
    );
  }

  @override
  bool shouldRepaint(covariant _JoystickPainter oldDelegate) =>
      oldDelegate.direction != direction || oldDelegate.active != active;
}

class _TouchActionButton extends StatelessWidget {
  final TouchAction action;

  const _TouchActionButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final holdChanged = action.onHoldChanged;
    return Semantics(
      button: true,
      label: action.label,
      child: GestureDetector(
        onTap: holdChanged == null ? action.onTap : null,
        onTapDown: holdChanged == null ? null : (_) => holdChanged(true),
        onTapUp: holdChanged == null ? null : (_) => holdChanged(false),
        onTapCancel: holdChanged == null ? null : () => holdChanged(false),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xDD1B1016),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Pal.gold, width: 2),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x88000000),
                  blurRadius: 8,
                  offset: Offset(0, 3)),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(action.icon, color: Pal.sakura, size: 21),
              const SizedBox(height: 1),
              Text(
                action.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: jp(8,
                    color: Pal.paper,
                    weight: FontWeight.w600,
                    shadows: const []),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
