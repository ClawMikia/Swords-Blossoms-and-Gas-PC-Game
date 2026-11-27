import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/gfx.dart';

/// Draws a whole scene at a reduced resolution and stretches it to the screen.
///
/// The scene is recorded once, rasterised on the GPU into a smaller texture (Picture.toImageSync, no CPU
/// read-back) and blitted to the real canvas, so fill-rate-bound devices shade fewer pixels.
/// The scale is relative to the physical pixels (devicePixelRatio is taken into account).
class RenderScaler {
  static bool _broken = false;
  static ui.Image? _prev, _prev2;
  static final Paint _blit = Paint()
    ..filterQuality = ui.FilterQuality.low
    ..isAntiAlias = false;

  static double get dpr {
    try {
      final views = WidgetsBinding.instance.platformDispatcher.views;
      return views.isEmpty ? 1.0 : views.first.devicePixelRatio;
    } catch (_) {
      return 1.0;
    }
  }

  static void paint(Canvas canvas, Size size, void Function(Canvas, Size) scene) {
    final s = Gfx.p.renderScale;
    if (!Gfx.textureTricks || s >= 0.98 || _broken || size.isEmpty) {
      scene(canvas, size);
      return;
    }
    final k = dpr * s;
    final w = (size.width * k).round(), h = (size.height * k).round();
    if (w < 16 || h < 16) {
      scene(canvas, size);
      return;
    }
    final rec = ui.PictureRecorder();
    final rc = Canvas(rec);
    rc.scale(k, k);
    scene(rc, size);
    final pic = rec.endRecording();
    ui.Image? img;
    try {
      img = pic.toImageSync(w, h);
    } catch (_) {
      _broken = true; // this engine can't do it: fall back to drawing the recorded scene directly
    }
    if (img == null) {
      canvas.save();
      canvas.scale(1 / k, 1 / k);
      canvas.drawPicture(pic);
      canvas.restore();
      pic.dispose();
      return;
    }
    pic.dispose();
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Offset.zero & size, _blit);
    // The engine keeps its own reference while the frame is pending; release ours two frames late to be safe.
    _prev2?.dispose();
    _prev2 = _prev;
    _prev = img;
  }
}

/// One cached ui.Picture that is re-recorded only when [key] changes (records give structural equality).
class PictureSlot {
  ui.Picture? _pic;
  Object? _key;

  void draw(Canvas c, Object key, void Function(Canvas) record) {
    if (_pic == null || _key != key) {
      _pic?.dispose();
      final rec = ui.PictureRecorder();
      record(Canvas(rec));
      _pic = rec.endRecording();
      _key = key;
    }
    c.drawPicture(_pic!);
  }
}
