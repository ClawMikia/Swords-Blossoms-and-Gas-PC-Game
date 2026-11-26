import 'dart:math' as math;

import 'gfx.dart';
import 'math.dart';

/// kind: 0 glow, 1 smoke, 2 spark (streak), 3 ring, 4 petal, 5 gas wisp, 6 slash arc (s0..s1 radius, rot = centre angle)
class Particle {
  double x, y, vx, vy, life, maxLife, s0, s1, rot, vr, drag;
  int c0, c1, kind;
  Particle(this.kind, this.x, this.y, this.vx, this.vy, this.life, this.s0, this.s1, this.c0, this.c1, this.drag, this.rot, this.vr)
      : maxLife = life;

  double get t => 1 - life / maxLife; // 0 → 1 over lifetime
}

const List<int> kPetalColors = [0xFFFFC2D1, 0xFFFFB7C5, 0xFFFFA6BD, 0xFFFFD6E0, 0xFFFFFFFF, 0xFFFF9DB8];

class ParticleSystem {
  static const int defaultCap = 2400;
  final int cap;
  final List<Particle> items = [];
  final math.Random rng;
  // Own generator for the graphics density roll, so thinning particles never changes the gameplay random sequence.
  final math.Random _gfxRng = math.Random(7351);
  ParticleSystem(this.rng, {this.cap = defaultCap});

  double _r(double a, double b) => a + rng.nextDouble() * (b - a);

  void add(int kind, double x, double y, double vx, double vy, double life, double s0, double s1, int c0, int c1,
      {double drag = 0, double rot = 0, double vr = 0}) {
    if (items.length >= cap || items.length >= Gfx.p.particleCap) return;
    // Graphics preset: thin out purely cosmetic particles. Rings (3) and slash arcs (6) carry gameplay feedback and stay.
    if (kind != 3 && kind != 6) {
      final keep = (kind == 1 || kind == 5) ? Gfx.p.smokeDensity : Gfx.p.particleDensity;
      if (keep < 1 && _gfxRng.nextDouble() > keep) return;
    }
    items.add(Particle(kind, x, y, vx, vy, life, s0, s1, c0, c1, drag, rot, vr));
  }

  void update(double dt) {
    for (var i = items.length - 1; i >= 0; i--) {
      final p = items[i];
      p.life -= dt;
      if (p.life <= 0) {
        items[i] = items.last;
        items.removeLast();
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      final k = clampD(1 - p.drag * dt, 0, 1);
      p.vx *= k;
      p.vy *= k;
      p.rot += p.vr * dt;
    }
  }

  void clear() => items.clear();

  // ───────── emitters ─────────
  void impact(double x, double y, double ang, int color) {
    for (var i = 0; i < 6; i++) {
      final a = ang + kPi + _r(-0.9, 0.9), s = _r(120, 380);
      add(2, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.12, 0.28), _r(8, 16), 1, color, 0x00FFFFFF, drag: 4, rot: a);
    }
    add(0, x, y, 0, 0, 0.14, 8, 2, 0xFFFFFFFF, 0x00FFD080);
    add(3, x, y, 0, 0, 0.2, 4, 18, color, 0x00FFFFFF);
  }

  /// Zombie hit: sickly splash plus a few petals.
  void damage(double x, double y, double ang) {
    for (var i = 0; i < 5; i++) {
      final a = ang + _r(-0.7, 0.7), s = _r(60, 220);
      add(0, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.2, 0.4), _r(3, 6), 1, 0xFFB6D96A, 0x006A8F3A, drag: 3);
    }
    if (rng.nextDouble() < 0.5) {
      add(4, x, y, _r(-80, 80), _r(-80, 80), _r(0.5, 0.9), _r(5, 8), 3, kPetalColors[rng.nextInt(6)], 0x00FFC2D1,
          drag: 2, rot: _r(0, kTau), vr: _r(-6, 6));
    }
  }

  /// Ambient bad breath wisp from a zombie mouth.
  void breath(double x, double y, double ang) {
    final a = ang + _r(-0.4, 0.4), s = _r(20, 50);
    add(5, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.7, 1.2), 4, 16, 0x907FBF3A, 0x006A9F2A, drag: 1.2);
  }

  /// Cone of toxic gas (spit landing, boss ring, gas sprayer).
  void gasBurst(double x, double y, double ang, double spread, int count, {double speed = 140}) {
    for (var i = 0; i < count; i++) {
      final a = ang + _r(-spread, spread), s = _r(speed * 0.3, speed);
      add(5, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.6, 1.4), _r(6, 12), _r(26, 44), 0xA08AD94A, 0x00507F2A, drag: 1.8);
    }
  }

  void gasRing(double x, double y, double radius) {
    add(3, x, y, 0, 0, 0.7, 20, radius, 0xCC9AE04A, 0x00406F20);
    for (var i = 0; i < 36; i++) {
      final a = i / 36 * kTau, s = radius * 1.1;
      add(5, x, y, math.cos(a) * s, math.sin(a) * s, 0.8, 8, 30, 0xB08AD94A, 0x00507F2A, drag: 2.2);
    }
  }

  void explosion(double x, double y, double radius) {
    add(3, x, y, 0, 0, 0.45, 10, radius * 1.1, 0xFFFFE9A0, 0x00FF6A20);
    add(0, x, y, 0, 0, 0.25, radius * 0.9, radius * 0.4, 0xFFFFFFFF, 0x00FFB050);
    final n = (14 + radius * 0.2).round();
    for (var i = 0; i < n; i++) {
      final a = _r(0, kTau), s = _r(60, radius * 3.0);
      add(0, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.3, 0.7), _r(8, 18), 2, 0xFFFFB347, 0x00D03A10, drag: 3);
    }
    for (var i = 0; i < n + 8; i++) {
      final a = _r(0, kTau), s = _r(160, radius * 5);
      add(2, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.25, 0.55), _r(14, 30), 1, 0xFFFFE08A, 0x00FF7030, drag: 3.5, rot: a);
    }
    for (var i = 0; i < 8; i++) {
      final a = _r(0, kTau), s = _r(20, radius * 1.2);
      add(1, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.8, 1.5), _r(14, 22), _r(40, 70), 0xAA3A3038, 0x00201820, drag: 1.5);
    }
    petalBurst(x, y, 10, 0xFFFFC2D1);
  }

  void muzzle(double x, double y, double ang, int color) {
    add(0, x, y, 0, 0, 0.07, 12, 3, 0xFFFFFFFF, color & 0x00FFFFFF);
    for (var i = 0; i < 4; i++) {
      final a = ang + _r(-0.35, 0.35), s = _r(200, 520);
      add(2, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.06, 0.14), _r(8, 16), 1, color, 0x00FFFFFF, drag: 6, rot: a);
    }
  }

  void death(double x, double y, int color, bool big) {
    final n = big ? 26 : 9;
    for (var i = 0; i < n; i++) {
      final a = _r(0, kTau), s = _r(40, big ? 300 : 160);
      add(4, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.6, 1.2), _r(5, 9), 2, kPetalColors[rng.nextInt(6)], 0x00FFC2D1,
          drag: 2, rot: a, vr: _r(-8, 8));
    }
    for (var i = 0; i < (big ? 14 : 4); i++) {
      final a = _r(0, kTau), s = _r(20, 120);
      add(5, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.6, 1.1), 6, 24, mixColor(0xA0FFFFFF, color, 0.6), 0x00406020, drag: 2);
    }
  }

  void pickup(double x, double y, int color) {
    for (var i = 0; i < 8; i++) {
      final a = _r(0, kTau), s = _r(40, 140);
      add(0, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.25, 0.5), _r(3, 5), 0.5, color, 0x00FFFFFF, drag: 3);
    }
    add(3, x, y, 0, 0, 0.3, 4, 26, color, 0x00FFFFFF);
  }

  void petalBurst(double x, double y, int n, int color) {
    for (var i = 0; i < n; i++) {
      final a = _r(0, kTau), s = _r(50, 240);
      add(4, x, y, math.cos(a) * s, math.sin(a) * s, _r(0.7, 1.4), _r(5, 9), 3, i.isEven ? color : kPetalColors[rng.nextInt(6)],
          0x00FFC2D1, drag: 2.2, rot: a, vr: _r(-7, 7));
    }
  }

  void trail(double x, double y, int color, double size) {
    add(0, x, y, 0, 0, 0.18, size, 0.5, color, 0x00FFFFFF);
  }

  void poisonDrip(double x, double y) {
    add(5, x + _r(-8, 8), y + _r(-8, 8), _r(-10, 10), _r(-24, -6), _r(0.4, 0.7), 4, 9, 0xB0A0E050, 0x006A9F2A, drag: 1);
  }

  void dashTrail(double x, double y, int color) {
    add(0, x, y, 0, 0, 0.3, 14, 2, withAlpha(color, 0.6), 0x00FFFFFF);
    add(4, x, y, _r(-30, 30), _r(-30, 30), _r(0.4, 0.7), 5, 3, kPetalColors[rng.nextInt(6)], 0x00FFC2D1, drag: 2, rot: _r(0, kTau), vr: _r(-5, 5));
  }

  /// Blade slash arc in front of a fighter.
  void slash(double x, double y, double ang, double reach, int color) {
    add(6, x, y, 0, 0, 0.18, reach * 0.6, reach, color, 0x00FFFFFF, rot: ang);
    for (var i = 0; i < 5; i++) {
      final a = ang + _r(-0.9, 0.9), s = _r(120, 300);
      add(2, x + math.cos(a) * reach * 0.6, y + math.sin(a) * reach * 0.6, math.cos(a) * s, math.sin(a) * s, _r(0.08, 0.18), _r(8, 14), 1,
          color, 0x00FFFFFF, drag: 6, rot: a);
    }
  }

  /// Fire puff used by flame bullets, burning zombies and fire zones.
  void fire(double x, double y, {double spread = 14, double rise = 40}) {
    final a = _r(0, kTau), d = _r(0, spread);
    add(0, x + math.cos(a) * d, y + math.sin(a) * d, _r(-20, 20), _r(-rise, -rise * 0.3), _r(0.3, 0.6), _r(5, 9), 1, 0xFFFFC040, 0x00D03A10, drag: 1.5);
    if (rng.nextDouble() < 0.3) {
      add(1, x + math.cos(a) * d, y + math.sin(a) * d, _r(-15, 15), _r(-rise, -rise * 0.5), _r(0.5, 0.9), _r(6, 10), _r(16, 26), 0x88403030, 0x00201818, drag: 1);
    }
  }

  void smokeTrail(double x, double y) {
    add(1, x, y, _r(-10, 10), _r(-10, 10), _r(0.4, 0.8), 4, 14, 0x99B0A8A0, 0x00504848, drag: 1.5);
    add(0, x, y, 0, 0, 0.12, 5, 1, 0xFFFFD080, 0x00FF6A20);
  }

  void heal(double x, double y) {
    for (var i = 0; i < 10; i++) {
      add(0, x + _r(-14, 14), y + _r(-8, 8), _r(-12, 12), _r(-80, -30), _r(0.5, 0.9), _r(3, 6), 1, 0xFF9CFFB0, 0x0040C060, drag: 1);
    }
  }
}

class Petal {
  double x, y, rot, vr, size, fall, sway, phase, drift;
  int color;
  Petal(this.x, this.y, this.rot, this.vr, this.size, this.fall, this.sway, this.phase, this.drift, this.color);
}

/// Screen-space falling sakura petals. x/y are 0..1 fractions of the viewport.
class PetalField {
  final List<Petal> petals = [];
  final math.Random rng;
  double time = 0;

  PetalField(int count, this.rng) {
    final n = (count * Gfx.p.petalScale).round(); // graphics preset scales the number of falling petals
    for (var i = 0; i < n; i++) {
      petals.add(_make(randomY: true));
    }
  }

  Petal _make({bool randomY = false}) => Petal(
        rng.nextDouble() * 1.3 - 0.15,
        randomY ? rng.nextDouble() : -0.05 - rng.nextDouble() * 0.1,
        rng.nextDouble() * kTau,
        (rng.nextDouble() - 0.5) * 4,
        4 + rng.nextDouble() * 7,
        0.06 + rng.nextDouble() * 0.1,
        0.02 + rng.nextDouble() * 0.05,
        rng.nextDouble() * kTau,
        0.02 + rng.nextDouble() * 0.04,
        kPetalColors[rng.nextInt(kPetalColors.length)],
      );

  void update(double dt, {double wind = 0.0}) {
    time += dt;
    final gust = math.sin(time * 0.4) * 0.03 + wind;
    for (var i = 0; i < petals.length; i++) {
      final p = petals[i];
      p.phase += dt * 1.6;
      p.y += p.fall * dt;
      p.x += (p.drift + gust + math.sin(p.phase) * p.sway) * dt;
      p.rot += p.vr * dt;
      if (p.y > 1.05 || p.x > 1.2) petals[i] = _make();
    }
  }
}
