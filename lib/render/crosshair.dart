import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/city_data.dart';
import '../core/data.dart';

/// Crosshair colours are picked from the current map / level theme so the reticle never blends into the scenery.
/// Bright surroundings (snow, sand, tatami, daylight streets) get a dark reticle with a white halo;
/// dark surroundings (night maps, campaign darkness) get a bright reticle with a black halo.
double _lum(int argb) {
  final r = (argb >> 16) & 0xFF, g = (argb >> 8) & 0xFF, b = argb & 0xFF;
  return (0.299 * r + 0.587 * g + 0.114 * b) / 255.0;
}

/// 0 (very dark) .. 1 (very bright) brightness of a Survival / Campaign map.
double mapBrightness(MapDef m, {required bool campaign}) {
  var l = _lum(m.colA) * 0.6 + _lum(m.colB) * 0.4;
  l *= (1 - m.night.clamp(0.0, 0.8));
  // campaign stages are covered by a heavy darkness layer (only flashlights light the ground)
  if (campaign) l *= 0.35;
  return l.clamp(0.0, 1.0).toDouble();
}

/// Brightness of a Zombie City district (road and sidewalk colours dominate the screen).
double cityBrightness(CityMapDef m) {
  return (_lum(m.road) * 0.55 + _lum(m.sidewalk) * 0.3 + _lum(m.grass) * 0.15).clamp(0.0, 1.0).toDouble();
}

/// Bigger reticle (about +40 % over the old one) with an automatic dark / bright palette.
void drawCrosshair(Canvas canvas, Offset mp, double brightness, {double spin = 0, double scale = 1.0}) {
  final bright = brightness >= 0.5;
  final core = bright ? const Color(0xFF14081C) : const Color(0xFFFFFFFF);
  final tick = bright ? const Color(0xFF7A0A1E) : const Color(0xFFFFE08A);
  final halo = bright ? const Color(0xE6FFFFFF) : const Color(0xE6000000);
  final ringR = 15.5 * scale, t0 = 19.0 * scale, t1 = 28.0 * scale;
  Paint stroke(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..color = c;
  // halo first (wider, opposite colour) so the reticle stays readable on any background
  canvas.drawCircle(mp, ringR, stroke(halo, 4.6));
  for (var i = 0; i < 4; i++) {
    final a = spin + i * math.pi / 2;
    canvas.drawLine(mp + Offset(math.cos(a) * t0, math.sin(a) * t0), mp + Offset(math.cos(a) * t1, math.sin(a) * t1), stroke(halo, 5.2));
  }
  canvas.drawCircle(mp, 3.4 * scale, Paint()..color = halo);
  // reticle
  canvas.drawCircle(mp, ringR, stroke(core, 2.2));
  for (var i = 0; i < 4; i++) {
    final a = spin + i * math.pi / 2;
    canvas.drawLine(mp + Offset(math.cos(a) * t0, math.sin(a) * t0), mp + Offset(math.cos(a) * t1, math.sin(a) * t1), stroke(tick, 2.8));
  }
  canvas.drawCircle(mp, 2.4 * scale, Paint()..color = core);
}
