import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../core/data.dart';
import '../core/math.dart';
import 'sprites.dart';

const double kTile = 64;

/// Draws the themed floor for the visible [view] rectangle. [t] animates water and snow sparkle.
void drawGround(Canvas c, MapDef m, Rect view, double t) {
  c.drawRect(view, fillP(m.colA));
  final tx0 = (view.left / kTile).floor(), tx1 = (view.right / kTile).floor();
  final ty0 = (view.top / kTile).floor(), ty1 = (view.bottom / kTile).floor();
  final dark = mixColor(m.colA, 0xFF000000, 0.25);
  for (var ty = ty0; ty <= ty1; ty++) {
    for (var tx = tx0; tx <= tx1; tx++) {
      final x = tx * kTile, y = ty * kTile;
      final u = hashUnit(tx, ty);
      final u2 = hashUnit(ty + 77, tx - 31);
      switch (m.ground) {
        case 0: // grass with flowers
          if ((tx + ty) % 2 == 0) c.drawRect(Rect.fromLTWH(x, y, kTile, kTile), fillP(withAlpha(m.colB, 0.55)));
          if (u < 0.35) {
            final gx = x + u2 * 50 + 6, gy = y + u * 150 % 50 + 6;
            c.drawLine(Offset(gx, gy), Offset(gx - 2, gy - 6), strokeP(dark, 1.4));
            c.drawLine(Offset(gx, gy), Offset(gx + 2, gy - 5), strokeP(dark, 1.4));
          }
          if (u > 0.9) drawBlossom(c, x + u2 * 56 + 4, y + (u - 0.9) * 500 + 6, 4.5, u2 > 0.5 ? m.accent : 0xFFFFFFFF, rot: u * 6);
          break;
        case 1: // stone paving
          c.drawRect(Rect.fromLTWH(x, y, kTile, kTile), fillP(mixColor(m.colA, m.colB, u)));
          c.drawRect(Rect.fromLTWH(x + 0.5, y + 0.5, kTile - 1, kTile - 1), strokeP(withAlpha(dark, 0.7), 1.2));
          if (u2 > 0.88) c.drawLine(Offset(x + 10, y + 12), Offset(x + 30, y + 30), strokeP(withAlpha(dark, 0.6), 1));
          if (u > 0.93) c.drawCircle(Offset(x + 20, y + 40), 7, fillP(withAlpha(0xFF5E8C4A, 0.5)));
          break;
        case 2: // tatami
          final horiz = ((tx >> 1) + ty).isEven;
          c.drawRect(Rect.fromLTWH(x, y, kTile, kTile), fillP(mixColor(m.colA, m.colB, horiz ? 0.2 : 0.7)));
          c.drawLine(Offset(x, y), Offset(x + kTile, y), strokeP(withAlpha(m.accent, 0.5), 1.6));
          if (tx.isEven) c.drawLine(Offset(x, y), Offset(x, y + kTile), strokeP(withAlpha(m.accent, 0.5), 1.6));
          for (var i = 1; i < 4; i++) {
            c.drawLine(Offset(x, y + i * 16.0), Offset(x + kTile, y + i * 16.0), strokeP(withAlpha(dark, 0.14), 1));
          }
          break;
        case 3: // wooden deck
          for (var i = 0; i < 4; i++) {
            final shade = mixColor(m.colA, m.colB, hashUnit(tx * 4 + i, ty));
            c.drawRect(Rect.fromLTWH(x, y + i * 16.0, kTile, 16), fillP(shade));
            c.drawLine(Offset(x, y + i * 16.0), Offset(x + kTile, y + i * 16.0), strokeP(withAlpha(dark, 0.7), 1.2));
          }
          if (u > 0.5) c.drawLine(Offset(x + u2 * 60, y), Offset(x + u2 * 60, y + 16), strokeP(withAlpha(dark, 0.7), 1));
          break;
        case 4: // pond water
          c.drawRect(Rect.fromLTWH(x, y, kTile, kTile), fillP((tx + ty) % 2 == 0 ? withAlpha(m.colB, 0.5) : 0x00000000));
          if (u < 0.3) {
            final rr = ((t * 9 + u * 90) % 26);
            c.drawCircle(Offset(x + 32, y + 32), rr, strokeP(withAlpha(0xFFFFFFFF, 0.25 * (1 - rr / 26)), 1.4));
          }
          if (u > 0.95) {
            c.drawCircle(Offset(x + 32, y + 32), 14, fillP(0xFF3F8F4A));
            drawBlossom(c, x + 34, y + 30, 5, 0xFFFFC2D1, rot: u);
          }
          if (u > 0.985) {
            final fx = x + 32 + math.sin(t * 0.8 + u * 50) * 22, fy = y + 32 + math.cos(t * 0.6 + u * 30) * 16;
            c.drawOval(Rect.fromCenter(center: Offset(fx, fy), width: 18, height: 8), fillP(withAlpha(0xFFFF9A5A, 0.8)));
          }
          break;
        case 5: // snow
          if ((tx + ty) % 2 == 0) c.drawRect(Rect.fromLTWH(x, y, kTile, kTile), fillP(withAlpha(m.colB, 0.6)));
          if (u > 0.7) {
            final tw = 0.5 + 0.5 * math.sin(t * 3 + u * 40);
            c.drawCircle(Offset(x + u2 * 60, y + u * 60 % 60), 1.5, fillP(withAlpha(0xFFFFFFFF, tw)));
          }
          if (u < 0.1) c.drawOval(Rect.fromLTWH(x + 10, y + 20, 30, 8), fillP(withAlpha(0xFF9FB8D0, 0.35)));
          break;
        case 6: // zen sand with raked lines
          for (var i = 0; i < 5; i++) {
            final yy = y + i * 13.0 + 6;
            c.drawLine(Offset(x, yy + math.sin((x + i * 20) * 0.03) * 2), Offset(x + kTile, yy + math.sin((x + kTile + i * 20) * 0.03) * 2), strokeP(withAlpha(m.colB, 0.8), 1.4));
          }
          if (u > 0.96) c.drawCircle(Offset(x + 32, y + 32), 4, fillP(withAlpha(dark, 0.5)));
          break;
        case 7: // dirt path with moss
          if (u < 0.35) c.drawCircle(Offset(x + u2 * 50 + 6, y + u * 140 % 50 + 6), 12 + u * 20, fillP(withAlpha(m.colB, 0.7)));
          if (u2 > 0.85) c.drawCircle(Offset(x + 20, y + 44), 2.4, fillP(withAlpha(0xFF8A8A8A, 0.8)));
          if (u > 0.8) {
            final gx = x + u2 * 50 + 6;
            c.drawLine(Offset(gx, y + 40), Offset(gx - 2, y + 32), strokeP(0xFF4E7A3A, 1.4));
            c.drawLine(Offset(gx, y + 40), Offset(gx + 2, y + 33), strokeP(0xFF4E7A3A, 1.4));
          }
          break;
        case 8: // night cobble with lantern glow
          c.drawRect(Rect.fromLTWH(x, y, kTile, kTile), fillP(mixColor(m.colA, m.colB, u)));
          c.drawRect(Rect.fromLTWH(x + 0.5, y + 0.5, kTile - 1, kTile - 1), strokeP(withAlpha(0xFF000000, 0.35), 1.2));
          if (u2 > 0.975) glow(c, x + 32, y + 32, 80 + math.sin(t * 2 + u * 9) * 5, m.accent, alpha: 0.35);
          break;
        default: // tea field rows
          for (var i = 0; i < 4; i++) {
            final cx = x + i * 16.0 + 8;
            c.drawRect(Rect.fromLTWH(x + i * 16.0, y, 16, kTile), fillP(i.isEven ? withAlpha(m.colB, 0.5) : 0x00000000));
            if (i.isEven) {
              c.drawCircle(Offset(cx, y + 16), 8, fillP(mixColor(0xFF3F8A3A, m.colA, 0.3)));
              c.drawCircle(Offset(cx, y + 48), 8, fillP(mixColor(0xFF3F8A3A, m.colA, 0.3)));
            }
          }
      }
    }
  }
}
