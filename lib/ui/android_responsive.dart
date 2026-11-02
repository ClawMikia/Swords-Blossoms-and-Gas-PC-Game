import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Scales the complete Android UI to fit compact landscape displays.
class AndroidResponsiveViewport extends StatelessWidget {
  final Widget child;

  const AndroidResponsiveViewport({super.key, required this.child});

  static const double _designWidth = 1280;
  static const double _designHeight = 720;

  EdgeInsets _scaleInsets(EdgeInsets insets, double factor) =>
      EdgeInsets.fromLTRB(
        insets.left * factor,
        insets.top * factor,
        insets.right * factor,
        insets.bottom * factor,
      );

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : media.size.width;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : media.size.height;
        if (width <= 0 || height <= 0) return child;

        final scale = math.min(
            1.0, math.min(width / _designWidth, height / _designHeight));
        final designSize = Size(width / scale, height / scale);
        final inverseScale = 1 / scale;
        final designMedia = media.copyWith(
          size: designSize,
          padding: _scaleInsets(media.padding, inverseScale),
          viewPadding: _scaleInsets(media.viewPadding, inverseScale),
          viewInsets: _scaleInsets(media.viewInsets, inverseScale),
          systemGestureInsets:
              _scaleInsets(media.systemGestureInsets, inverseScale),
        );

        return ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox.fromSize(
              size: designSize,
              child: MediaQuery(data: designMedia, child: child),
            ),
          ),
        );
      },
    );
  }
}
