import 'dart:math' as math;

const double kPi = math.pi;
const double kTau = math.pi * 2;

double clampD(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);
double lerpD(double a, double b, double t) => a + (b - a) * t;

double dist2(double ax, double ay, double bx, double by) {
  final dx = ax - bx, dy = ay - by;
  return dx * dx + dy * dy;
}

double distD(double ax, double ay, double bx, double by) => math.sqrt(dist2(ax, ay, bx, by));
double angleTo(double ax, double ay, double bx, double by) => math.atan2(by - ay, bx - ax);

/// Shortest signed difference from angle [a] to angle [b], in (-pi, pi].
double angleDiff(double a, double b) {
  var d = (b - a) % kTau;
  if (d > kPi) d -= kTau;
  return d;
}

int hash2(int a, int b) {
  var h = (a * 374761393) ^ (b * 668265263);
  h = (h ^ (h >> 13)) * 1274126177;
  return (h ^ (h >> 16)) & 0x7fffffff;
}

double hashUnit(int a, int b) => (hash2(a, b) % 10000) / 10000.0;

int withAlpha(int c, double a) {
  final al = (clampD(a, 0, 1) * 255).round();
  return (al << 24) | (c & 0x00FFFFFF);
}

int mixColor(int a, int b, double t) {
  t = clampD(t, 0, 1);
  int ch(int s) {
    final av = (a >> s) & 0xFF, bv = (b >> s) & 0xFF;
    return (av + (bv - av) * t).round().clamp(0, 255);
  }

  return (ch(24) << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}
