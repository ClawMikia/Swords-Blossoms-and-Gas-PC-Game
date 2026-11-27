import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/data.dart';
import '../core/gfx.dart';
import 'ground.dart';
import 'render_scale.dart';

/// Draws the themed floor through a cache of 512x512 world-unit chunks (8x8 tiles each).
///
/// Gfx.p.groundCache: 0 = original behaviour (every tile, every frame, animated water/snow),
/// 1 = each chunk recorded once as a vector picture, 2 = each chunk rasterised once into a texture.
/// Cached chunks are recorded with the animation clock at 0, so ripples and snow sparkle stand still.
class GroundCache {
  static const double chunk = 512;
  static const int _perFrame = 6; // chunks built per frame, the rest are drawn live until their turn
  static final Map<int, Object> _items = {};
  static Object? _mapKey;
  static int _mode = -1;
  static double _density = 0;
  static bool _imagesBroken = false;
  static final Paint _blit = Paint()
    ..filterQuality = ui.FilterQuality.low
    ..isAntiAlias = false;

  static void clear() {
    for (final o in _items.values) {
      if (o is ui.Image) {
        o.dispose();
      } else if (o is ui.Picture) {
        o.dispose();
      }
    }
    _items.clear();
  }

  static ui.Picture _record(MapDef m, Rect rect, double scale, bool local) {
    final rec = ui.PictureRecorder();
    final rc = Canvas(rec);
    if (scale != 1) rc.scale(scale, scale);
    if (local) rc.translate(-rect.left, -rect.top);
    rc.clipRect(rect);
    // 0.01 shorter than the chunk so the tile row/column on the boundary belongs to exactly one chunk
    drawGround(rc, m, Rect.fromLTWH(rect.left, rect.top, chunk - 0.01, chunk - 0.01), 0);
    return rec.endRecording();
  }

  static Object _build(MapDef m, Rect rect, int mode, double dens) {
    if (mode == 2 && !_imagesBroken) {
      final pic = _record(m, rect, dens, true);
      try {
        final px = (chunk * dens).round();
        final img = pic.toImageSync(px, px);
        pic.dispose();
        return img;
      } catch (_) {
        _imagesBroken = true;
        pic.dispose();
      }
    }
    return _record(m, rect, 1, false);
  }

  static void draw(Canvas c, MapDef m, Rect view, double t, double zoom) {
    // texture chunks (mode 2) need Picture.toImageSync: desktop falls back to cached vector pictures (mode 1)
    final mode = (Gfx.p.groundCache == 2 && !Gfx.textureTricks) ? 1 : Gfx.p.groundCache;
    if (mode == 0) {
      drawGround(c, m, view, t);
      return;
    }
    final dens = ((zoom * RenderScaler.dpr * Gfx.p.renderScale).clamp(0.5, 1.25) * 4).round() / 4.0;
    if (!identical(_mapKey, m) || _mode != mode || (mode == 2 && _density != dens)) {
      clear();
      _mapKey = m;
      _mode = mode;
      _density = dens;
    }
    if (_items.length > 96) clear();
    var budget = _perFrame;
    final x0 = (view.left / chunk).floor(), x1 = (view.right / chunk).floor();
    final y0 = (view.top / chunk).floor(), y1 = (view.bottom / chunk).floor();
    for (var cy = y0; cy <= y1; cy++) {
      for (var cx = x0; cx <= x1; cx++) {
        final key = ((cx + 512) << 12) | (cy + 512);
        final rect = Rect.fromLTWH(cx * chunk, cy * chunk, chunk, chunk);
        var item = _items[key];
        if (item == null && budget > 0) {
          item = _build(m, rect, mode, dens);
          _items[key] = item;
          budget--;
        }
        if (item is ui.Image) {
          final px = (chunk * dens).round().toDouble();
          c.drawImageRect(item, Rect.fromLTWH(0, 0, px, px), rect.inflate(0.6), _blit);
        } else if (item is ui.Picture) {
          c.drawPicture(item);
        } else {
          c.save();
          c.clipRect(rect);
          drawGround(c, m, Rect.fromLTWH(rect.left, rect.top, chunk - 0.01, chunk - 0.01), t);
          c.restore();
        }
      }
    }
  }
}

/// Same signature as drawGround plus the camera zoom; picks the cache mode from the active graphics profile.
void drawGroundFast(Canvas c, MapDef m, Rect view, double t, double zoom) => GroundCache.draw(c, m, view, t, zoom);
