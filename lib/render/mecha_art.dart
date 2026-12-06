// Mecha Onslaught art: five aesthetic boss mechs (one per map) and six pilot mechs (one per loadout).
// Everything is drawn procedurally (layered parts, glow, smooth animation), top-down, facing +x.
import 'dart:math' as math;
import 'dart:ui';

import '../core/entities.dart';
import '../core/math.dart';
import '../core/special2_data.dart';
import 'sprites.dart';

// ───────────────────────── small drawing helpers ─────────────────────────

double _c01(double v) => v < 0 ? 0.0 : (v > 1 ? 1.0 : v);

/// 0..1 sine pulse.
double _pl(double t, double speed, [double ph = 0]) => 0.5 + 0.5 * math.sin(t * speed + ph);

int _dk(int c, double a) => mixColor(c, 0xFF000000, a);

int _lt(int c, double a) => mixColor(c, 0xFFFFFFFF, a);

void _rr(Canvas c, double x, double y, double w, double h, double r, int col) {
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: w, height: h), Radius.circular(r)), fillP(col));
}

void _rrs(Canvas c, double x, double y, double w, double h, double r, int col, double lw) {
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: w, height: h), Radius.circular(r)), strokeP(col, lw));
}

void _oval(Canvas c, double x, double y, double w, double h, int col) {
  c.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h), fillP(col));
}

Path _pth(List<double> p) {
  final path = Path()..moveTo(p[0], p[1]);
  for (var i = 2; i + 1 < p.length; i += 2) {
    path.lineTo(p[i], p[i + 1]);
  }
  path.close();
  return path;
}

/// Filled closed polygon from a flat x,y list.
void _pg(Canvas c, List<double> p, int col) {
  c.drawPath(_pth(p), fillP(col));
}

/// Outlined closed polygon from a flat x,y list.
void _pgs(Canvas c, List<double> p, int col, double lw) {
  c.drawPath(_pth(p), strokeP(col, lw));
}

/// Open poly-line from a flat x,y list.
void _wire(Canvas c, List<double> p, int col, double lw) {
  final path = Path()..moveTo(p[0], p[1]);
  for (var i = 2; i + 1 < p.length; i += 2) {
    path.lineTo(p[i], p[i + 1]);
  }
  c.drawPath(path, strokeP(col, lw));
}

void _ln(Canvas c, double x0, double y0, double x1, double y1, int col, double lw) {
  c.drawLine(Offset(x0, y0), Offset(x1, y1), strokeP(col, lw));
}

void _dc(Canvas c, double x, double y, double r, int col) {
  c.drawCircle(Offset(x, y), r, fillP(col));
}

void _rg(Canvas c, double x, double y, double r, int col, double lw) {
  c.drawCircle(Offset(x, y), r, strokeP(col, lw));
}

void _ac(Canvas c, double x, double y, double r, double a0, double sweep, int col, double lw) {
  c.drawArc(Rect.fromCircle(center: Offset(x, y), radius: r), a0, sweep, false, strokeP(col, lw));
}

/// Regular polygon as a flat x,y list.
List<double> _ngon(double r, int n, [double rot = 0, double cx = 0, double cy = 0]) {
  final p = <double>[];
  for (var i = 0; i < n; i++) {
    final a = rot + i * kTau / n;
    p.add(cx + math.cos(a) * r);
    p.add(cy + math.sin(a) * r);
  }
  return p;
}

// ───────────────────────── boss mechs ─────────────────────────

const List<String> kMechaBossArtNames = ['Kurenai Shogun', 'Tetsu Golem', 'Hi-no-Kami Reactor', 'Neon Colossus', 'Magma Forge Colossus', 'Glacier Sovereign', 'Doku-Mori Spore Titan', 'Raijin Storm Walker', 'Tenkai Void Emperor', 'Ares Prime', 'Maneki Neko-Tetsu'];

/// Draws one Mecha Onslaught boss. [design] 0..8 = map index (Mecha Crater, Scrap Titan Yard, Furnace Core, Neon Colossus Plaza, Volcanic Forge, then the six colossal ones).
/// The canvas must already be translated to the boss. [hp] is the remaining health fraction (it drives the phase look and the damage effects).
void drawMechaBossArt(Canvas c, int design,
    {double angle = 0, double walk = 0, double flash = 0, double t = 0, bool burning = false, double rise = 0, double size = 1, double radius = 48, double hp = 1}) {
  final u = radius * size * 1.35 * (1 - 0.3 * rise);
  final ph = hp > 0.8 ? 0 : (hp > 0.6 ? 1 : (hp > 0.4 ? 2 : (hp > 0.2 ? 3 : 4)));
  final dmg = _c01(1 - hp);
  c.save();
  c.rotate(angle);
  _oval(c, 0.08 * u, 0.12 * u, 3.1 * u, 2.5 * u, 0x44000000);
  switch (design) {
    case 0:
      _bossShogun(c, u, t, walk, ph);
      break;
    case 1:
      _bossGolem(c, u, t, walk, ph);
      break;
    case 2:
      _bossReactor(c, u, t, walk, ph);
      break;
    case 3:
      _bossNeon(c, u, t, walk, ph);
      break;
    case 4:
      _bossForge(c, u, t, walk, ph);
      break;
    case 5:
      _bossGlacier(c, u, t, walk, ph);
      break;
    case 6:
      _bossSpore(c, u, t, walk, ph);
      break;
    case 7:
      _bossRaijin(c, u, t, walk, ph);
      break;
    case 8:
      _bossVoid(c, u, t, walk, ph);
      break;
    case 9:
      _bossAres(c, u, t, walk, ph);
      break;
    case 11:
      _bossCrab(c, u, t, walk, ph);
      break;
    case 12:
      _bossSpider(c, u, t, walk, ph);
      break;
    case 13:
      _bossMole(c, u, t, walk, ph);
      break;
    default:
      _bossCat(c, u, t, walk, ph);
      break;
  }
  _bossDamage(c, u, t, dmg);
  if (burning) glow(c, 0, 0, 1.6 * u + math.sin(t * 18) * 3, 0xFFFF8A2A, alpha: 0.9);
  if (flash > 0) c.drawCircle(Offset.zero, 1.5 * u, fillP(withAlpha(0xFFFFFFFF, flash * 2.5)));
  c.restore();
}

/// Sparks and smoke once the boss is badly hurt.
void _bossDamage(Canvas c, double u, double t, double dmg) {
  if (dmg < 0.35) return;
  final n = dmg > 0.7 ? 5 : 3;
  for (var k = 0; k < n; k++) {
    final x = math.cos(k * 2.1 + 0.7) * 0.8 * u, y = math.sin(k * 3.3 + 0.2) * 0.8 * u;
    if (math.sin(t * 13 + k * 5.0) > 0.55) {
      for (var j = 0; j < 4; j++) {
        final a = j * kPi / 2 + t * 9 + k;
        _ln(c, x, y, x + math.cos(a) * 0.14 * u, y + math.sin(a) * 0.14 * u, 0xFFFFE9A0, 0.025 * u);
      }
      glow(c, x, y, 0.22 * u, 0xFFFFC04A, alpha: 0.8);
    }
  }
  if (dmg > 0.6) {
    for (var k = 0; k < 4; k++) {
      final tt = (t * 0.5 + k * 0.25) % 1.0;
      _dc(c, math.cos(k * 1.9) * 0.5 * u - tt * 0.3 * u, math.sin(k * 2.7) * 0.5 * u, (0.12 + 0.2 * tt) * u, withAlpha(0xFF2A2A2E, 0.4 * (1 - tt)));
    }
  }
}

/// Map 0, Mecha Crater: Kurenai Shogun, a crimson samurai-armour mech with an energy katana, a plasma cannon and drifting sakura petals.
void _bossShogun(Canvas c, double u, double t, double walk, int ph) {
  const crimson = 0xFFB8264E, lacquer = 0xFF2A1A2E, gold = 0xFFFFC857, neon = 0xFFFF4A8A;
  final step = math.sin(walk * 1.1);
  final beat = _pl(t, 3.0);
  // back thruster flames
  for (final sy in [-1.0, 1.0]) {
    final fl = 0.75 + 0.25 * math.sin(t * 31 + sy * 2);
    _pg(c, [-0.8 * u, sy * 0.3 * u - 0.12 * u, -(1.2 + 0.45 * fl) * u, sy * 0.3 * u, -0.8 * u, sy * 0.3 * u + 0.12 * u], withAlpha(neon, 0.75));
    _pg(c, [-0.8 * u, sy * 0.3 * u - 0.06 * u, -(1.0 + 0.3 * fl) * u, sy * 0.3 * u, -0.8 * u, sy * 0.3 * u + 0.06 * u], withAlpha(0xFFFFFFFF, 0.85));
    glow(c, -0.95 * u, sy * 0.3 * u, 0.5 * u, neon, alpha: 0.7 * fl);
  }
  // legs
  for (final sy in [-1.0, 1.0]) {
    final off = step * sy * 0.17 * u;
    _rr(c, off - 0.05 * u, sy * 0.52 * u, 0.85 * u, 0.4 * u, 0.1 * u, _dk(lacquer, 0.1));
    _rr(c, off + 0.45 * u, sy * 0.52 * u, 0.34 * u, 0.5 * u, 0.08 * u, lacquer);
    _ln(c, off - 0.35 * u, sy * 0.52 * u, off + 0.25 * u, sy * 0.52 * u, withAlpha(gold, 0.8), 0.03 * u);
    _dc(c, off + 0.3 * u, sy * 0.52 * u, 0.05 * u, withAlpha(neon, 0.6 + 0.4 * beat));
  }
  // hip skirt plates
  for (var i = -2; i <= 2; i++) {
    final ay = i * 0.2 * u;
    _pg(c, [-0.3 * u, ay - 0.1 * u, -0.85 * u, ay - 0.12 * u, -0.85 * u, ay + 0.12 * u, -0.3 * u, ay + 0.1 * u], _dk(crimson, i.isEven ? 0.4 : 0.55));
  }
  // katana arm
  final sw = math.sin(t * 1.3) * 0.22;
  _ln(c, 0.1 * u, -0.82 * u, 0.62 * u, -0.98 * u, _dk(crimson, 0.2), 0.3 * u);
  _ln(c, 0.62 * u, -0.98 * u, 1.0 * u, -0.78 * u, _dk(crimson, 0.4), 0.26 * u);
  _dc(c, 1.0 * u, -0.78 * u, 0.15 * u, lacquer);
  final ba = -0.1 + sw;
  final bx = 1.0 * u, by = -0.78 * u, bl = 1.9 * u;
  final nx = -math.sin(ba), ny = math.cos(ba);
  final ex = bx + math.cos(ba) * bl, ey = by + math.sin(ba) * bl;
  glow(c, (bx + ex) / 2, (by + ey) / 2, 0.9 * u, neon, alpha: 0.35 + 0.25 * beat);
  _pg(c, [bx + nx * 0.06 * u, by + ny * 0.06 * u, ex, ey, bx - nx * 0.06 * u, by - ny * 0.06 * u], withAlpha(0xFFFFE0F0, 0.95));
  _ln(c, bx, by, ex, ey, withAlpha(neon, 0.9), 0.025 * u);
  _ln(c, bx + nx * 0.13 * u, by + ny * 0.13 * u, bx - nx * 0.13 * u, by - ny * 0.13 * u, gold, 0.05 * u);
  // plasma cannon arm
  _ln(c, 0.1 * u, 0.82 * u, 0.62 * u, 0.98 * u, _dk(crimson, 0.2), 0.3 * u);
  _ln(c, 0.62 * u, 0.98 * u, 0.95 * u, 0.8 * u, _dk(crimson, 0.4), 0.26 * u);
  _rr(c, 1.3 * u, 0.8 * u, 0.85 * u, 0.24 * u, 0.06 * u, lacquer);
  _rr(c, 1.05 * u, 0.8 * u, 0.4 * u, 0.34 * u, 0.06 * u, crimson);
  _ln(c, 0.95 * u, 0.8 * u, 1.7 * u, 0.8 * u, withAlpha(neon, 0.5 + 0.4 * beat), 0.04 * u);
  final chg = _pl(t, 2.4, 1.0);
  glow(c, 1.78 * u, 0.8 * u, (0.3 + 0.25 * chg) * u, neon, alpha: 0.5 + 0.5 * chg);
  _rg(c, 1.78 * u, 0.8 * u, (0.12 + 0.1 * chg) * u, withAlpha(0xFFFFFFFF, 0.8), 0.025 * u);
  // torso: layered lamellar armour
  _rr(c, 0.0, 0.0, 1.0 * u, 1.25 * u, 0.18 * u, crimson);
  for (var i = -2; i <= 2; i++) {
    final x = i * 0.17 * u;
    _ln(c, x, -0.55 * u, x, 0.55 * u, withAlpha(lacquer, 0.55), 0.025 * u);
  }
  _rrs(c, 0.0, 0.0, 1.0 * u, 1.25 * u, 0.18 * u, lacquer, 0.04 * u);
  _rrs(c, 0.0, 0.0, 0.88 * u, 1.1 * u, 0.14 * u, withAlpha(gold, 0.85), 0.02 * u);
  // shoulders
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 0.02 * u, sy * 0.8 * u, 0.78 * u, 0.42 * u, 0.1 * u, crimson);
    _rr(c, 0.0, sy * 0.8 * u, 0.62 * u, 0.3 * u, 0.08 * u, _dk(crimson, 0.25));
    _rr(c, -0.04 * u, sy * 0.8 * u, 0.46 * u, 0.18 * u, 0.06 * u, _dk(crimson, 0.45));
    _rrs(c, 0.02 * u, sy * 0.8 * u, 0.78 * u, 0.42 * u, 0.1 * u, gold, 0.03 * u);
    _dc(c, 0.3 * u, sy * 0.8 * u, 0.04 * u, withAlpha(neon, 0.6 + 0.4 * beat));
  }
  // chest core with a rotating tick ring
  glow(c, -0.08 * u, 0, 0.6 * u, neon, alpha: 0.4 + 0.4 * beat);
  _dc(c, -0.08 * u, 0, 0.17 * u, _lt(neon, 0.55));
  for (var i = 0; i < 8; i++) {
    final a = t * 1.4 + i * kTau / 8;
    _ln(c, -0.08 * u + math.cos(a) * 0.24 * u, math.sin(a) * 0.24 * u, -0.08 * u + math.cos(a) * 0.31 * u, math.sin(a) * 0.31 * u, gold, 0.03 * u);
  }
  // kabuto helmet with horn crest
  final hx = 0.58 * u;
  final hel = [hx - 0.2 * u, -0.3 * u, hx + 0.25 * u, -0.22 * u, hx + 0.4 * u, 0.0, hx + 0.25 * u, 0.22 * u, hx - 0.2 * u, 0.3 * u];
  _pg(c, hel, lacquer);
  _pgs(c, hel, gold, 0.03 * u);
  for (final sy in [-1.0, 1.0]) {
    _wire(c, [hx + 0.1 * u, sy * 0.16 * u, hx + 0.5 * u, sy * 0.3 * u, hx + 0.85 * u, sy * 0.62 * u], gold, 0.06 * u);
  }
  _ac(c, hx + 0.3 * u, 0, 0.22 * u, -1.1, 2.2, gold, 0.05 * u);
  glow(c, hx + 0.3 * u, 0, 0.3 * u, 0xFFFF6A6A, alpha: 0.5);
  _rr(c, hx + 0.3 * u, 0, 0.1 * u, 0.3 * u, 0.03 * u, withAlpha(0xFFFF6A6A, 0.6 + 0.4 * _pl(t, 5)));
  // drifting sakura petals
  for (var i = 0; i < 7; i++) {
    final a = t * 0.5 + i * 0.9;
    final rr = (1.4 + 0.25 * math.sin(t * 1.1 + i)) * u;
    _oval(c, math.cos(a) * rr, math.sin(a) * rr * 0.9, 0.12 * u, 0.07 * u, withAlpha(0xFFFFC2D1, 0.75));
  }
  _rg(c, 0, 0, (1.55 + 0.04 * math.sin(t * 3)) * u, withAlpha(neon, 0.15 + 0.1 * ph), (0.03 + 0.01 * ph) * u);
}

/// Map 1, Scrap Titan Yard: Tetsu Golem, a tracked junk-built titan with a wrecking-ball crane, a roaring saw and smoking stacks.
void _bossGolem(Canvas c, double u, double t, double walk, int ph) {
  const rust = 0xFF7A4A34, steel = 0xFF8A8F98, iron = 0xFF3A3A44, hot = 0xFFFF7A2A, haz = 0xFFFFC21A;
  final tread = (walk * 5 + t * 0.6) * 0.14 * u;
  // caterpillar tracks
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 0.0, sy * 0.78 * u, 1.9 * u, 0.52 * u, 0.22 * u, 0xFF1C1C22);
    for (var i = 0; i < 13; i++) {
      final x = ((i * 0.14 * u + tread) % (1.82 * u)) - 0.91 * u;
      _ln(c, x, sy * 0.78 * u - 0.2 * u, x, sy * 0.78 * u + 0.2 * u, 0xFF4A4A54, 0.04 * u);
    }
    _dc(c, -0.78 * u, sy * 0.78 * u, 0.2 * u, rust);
    _dc(c, 0.78 * u, sy * 0.78 * u, 0.2 * u, rust);
    _rrs(c, 0.0, sy * 0.78 * u, 1.9 * u, 0.52 * u, 0.22 * u, 0xFF0E0E12, 0.03 * u);
  }
  // crane arm (behind the hull)
  _ln(c, 0.2 * u, -0.62 * u, 1.2 * u, -1.0 * u, steel, 0.16 * u);
  _ln(c, 0.3 * u, -0.5 * u, 1.1 * u, -0.9 * u, iron, 0.07 * u);
  // saw arm
  _ln(c, 0.2 * u, 0.62 * u, 0.95 * u, 0.95 * u, steel, 0.16 * u);
  // hull of mismatched plates
  _rr(c, -0.05 * u, 0.0, 1.3 * u, 1.0 * u, 0.12 * u, rust);
  _pg(c, [-0.6 * u, -0.5 * u, -0.1 * u, -0.5 * u, -0.15 * u, -0.1 * u, -0.6 * u, -0.05 * u], steel);
  _pg(c, [0.1 * u, 0.05 * u, 0.6 * u, 0.1 * u, 0.58 * u, 0.4 * u, 0.15 * u, 0.4 * u], _dk(steel, 0.25));
  _pg(c, [0.15 * u, -0.5 * u, 0.6 * u, -0.45 * u, 0.55 * u, -0.1 * u, 0.2 * u, -0.12 * u], _dk(rust, 0.35));
  for (var i = 0; i < 6; i++) {
    final x0 = -0.62 * u + i * 0.2 * u;
    _pg(c, [x0, 0.4 * u, x0 + 0.1 * u, 0.4 * u, x0 + 0.2 * u, 0.5 * u, x0 + 0.1 * u, 0.5 * u], i.isEven ? haz : 0xFF1A1A1A);
  }
  for (var i = 0; i < 8; i++) {
    _dc(c, -0.6 * u + i * 0.17 * u, -0.5 * u + 0.03 * u, 0.025 * u, 0xFF2A2A30);
  }
  // furnace grate on the back of the hull
  final fk = 0.6 + 0.2 * math.sin(t * 17) + 0.2 * math.sin(t * 7.3);
  glow(c, -0.25 * u, 0, 0.6 * u, hot, alpha: fk);
  _rr(c, -0.25 * u, 0, 0.5 * u, 0.34 * u, 0.04 * u, 0xFF140C0A);
  for (var i = 0; i < 4; i++) {
    final x = -0.42 * u + i * 0.11 * u;
    _ln(c, x, -0.14 * u, x, 0.14 * u, withAlpha(0xFFFFB060, 0.6 + 0.4 * fk), 0.04 * u);
  }
  // smoke stacks with rising puffs
  for (final sy in [-1.0, 1.0]) {
    for (var k = 0; k < 5; k++) {
      final tt = (t * 0.7 + k * 0.2 + (sy > 0 ? 0.1 : 0.0)) % 1.0;
      _dc(c, -0.5 * u - tt * 0.9 * u, sy * 0.35 * u + math.sin(k * 2 + t) * 0.08 * u * tt, (0.1 + 0.25 * tt) * u, withAlpha(0xFF3A3A40, 0.5 * (1 - tt)));
    }
    _dc(c, -0.5 * u, sy * 0.35 * u, 0.15 * u, 0xFF16161A);
    _rg(c, -0.5 * u, sy * 0.35 * u, 0.15 * u, withAlpha(hot, 0.6), 0.03 * u);
  }
  // wrecking ball orbiting the crane tip
  final ax = 1.2 * u, ay = -1.0 * u;
  final ba = t * 1.3;
  final bx = ax + math.cos(ba) * 0.8 * u, by = ay + math.sin(ba) * 0.8 * u;
  for (var k = 1; k <= 4; k++) {
    _dc(c, ax + (bx - ax) * k / 5, ay + (by - ay) * k / 5, 0.04 * u, 0xFF9AA0AA);
  }
  _dc(c, ax, ay, 0.2 * u, steel);
  _rg(c, ax, ay, 0.2 * u, iron, 0.04 * u);
  if (math.sin(t * 22) > 0.2) {
    _wire(c, [ax, ay, ax + (bx - ax) * 0.3 + 0.05 * u, ay + (by - ay) * 0.3 - 0.05 * u, ax + (bx - ax) * 0.55, ay + (by - ay) * 0.55 + 0.04 * u], 0xFFFFE08A, 0.02 * u);
  }
  _dc(c, bx, by, 0.27 * u, iron);
  _dc(c, bx - 0.06 * u, by - 0.06 * u, 0.09 * u, withAlpha(0xFFFFFFFF, 0.25));
  for (var i = 0; i < 8; i++) {
    final a = i * kTau / 8 + ba * 2;
    _ln(c, bx + math.cos(a) * 0.27 * u, by + math.sin(a) * 0.27 * u, bx + math.cos(a) * 0.38 * u, by + math.sin(a) * 0.38 * u, 0xFF6A6A74, 0.06 * u);
  }
  // rotary saw
  final sx = 1.05 * u, sy0 = 1.0 * u;
  _dc(c, sx, sy0, 0.46 * u, 0xFF6A6A74);
  for (var i = 0; i < 14; i++) {
    final a = t * 16 + i * kTau / 14;
    _pg(c, [sx + math.cos(a - 0.1) * 0.44 * u, sy0 + math.sin(a - 0.1) * 0.44 * u, sx + math.cos(a + 0.05) * 0.58 * u, sy0 + math.sin(a + 0.05) * 0.58 * u, sx + math.cos(a + 0.12) * 0.44 * u, sy0 + math.sin(a + 0.12) * 0.44 * u], 0xFFC8CCD4);
  }
  _dc(c, sx, sy0, 0.3 * u, iron);
  _dc(c, sx, sy0, 0.1 * u, rust);
  for (var k = 0; k < 4; k++) {
    final a = 0.2 + k * 0.5 + math.sin(t * 20 + k) * 0.2;
    if (math.sin(t * 25 + k * 3.0) > 0.0) {
      _ln(c, sx + math.cos(a) * 0.58 * u, sy0 + math.sin(a) * 0.58 * u, sx + math.cos(a) * 0.82 * u, sy0 + math.sin(a) * 0.82 * u, 0xFFFFE08A, 0.03 * u);
    }
  }
  // cab with a cracked glowing eye
  _rr(c, 0.55 * u, 0, 0.55 * u, 0.42 * u, 0.1 * u, iron);
  glow(c, 0.78 * u, 0, 0.3 * u, hot, alpha: 0.6 + 0.4 * _pl(t, 6));
  _rr(c, 0.78 * u, 0, 0.1 * u, 0.26 * u, 0.03 * u, 0xFFFFD08A);
  _wire(c, [0.7 * u, -0.1 * u, 0.78 * u, -0.02 * u, 0.72 * u, 0.1 * u], 0xFF140C0A, 0.02 * u);
  _dc(c, 0.4 * u, -0.28 * u, 0.04 * u, math.sin(t * 4) > 0 ? 0xFFFF4A4A : 0xFF4A1A1A);
  _rg(c, 0, 0, (1.55 + 0.04 * math.sin(t * 3)) * u, withAlpha(hot, 0.1 + 0.08 * ph), (0.03 + 0.01 * ph) * u);
}

/// Map 2, Furnace Core: Hi-no-Kami Reactor, a black-iron war machine around a white-hot reactor, a spinning cooling fan and flame lances.
void _bossReactor(Canvas c, double u, double t, double walk, int ph) {
  const iron = 0xFF2C2024, plate = 0xFF4A3036, hot = 0xFFFF7A2A, white = 0xFFFFE8C0, steel = 0xFF7A747C;
  final step = math.sin(walk * 1.1);
  final pul = _pl(t, 2.6);
  // piston legs
  for (final sy in [-1.0, 1.0]) {
    final off = step * sy * 0.15 * u;
    _rr(c, off, sy * 0.6 * u, 0.9 * u, 0.46 * u, 0.12 * u, iron);
    _rr(c, off + 0.1 * u, sy * 0.6 * u, 0.5 * u, 0.2 * u, 0.06 * u, steel);
    _rr(c, off + 0.5 * u, sy * 0.6 * u, 0.36 * u, 0.5 * u, 0.1 * u, plate);
    _ln(c, off - 0.3 * u, sy * 0.6 * u, off + 0.3 * u, sy * 0.6 * u, withAlpha(hot, 0.5 + 0.4 * pul), 0.03 * u);
  }
  // radiator shoulders with steam
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 0.05 * u, sy * 0.92 * u, 0.72 * u, 0.36 * u, 0.08 * u, iron);
    for (var i = 0; i < 6; i++) {
      final x = -0.27 * u + i * 0.11 * u;
      _ln(c, x, sy * 0.92 * u - 0.14 * u, x, sy * 0.92 * u + 0.14 * u, mixColor(hot, white, _pl(t, 3, i * 0.7)), 0.04 * u);
    }
    for (var k = 0; k < 3; k++) {
      final tt = (t * 0.8 + k / 3 + (sy > 0 ? 0.0 : 0.17)) % 1.0;
      _dc(c, -0.1 * u - tt * 0.6 * u, sy * (0.92 + 0.4 * tt) * u, (0.06 + 0.14 * tt) * u, withAlpha(0xFFE8E0E0, 0.35 * (1 - tt)));
    }
  }
  // flame lance arms
  for (final sy in [-1.0, 1.0]) {
    _ln(c, 0.15 * u, sy * 0.92 * u, 0.7 * u, sy * 0.98 * u, plate, 0.26 * u);
    _rr(c, 1.25 * u, sy * 0.98 * u, 1.2 * u, 0.22 * u, 0.06 * u, iron);
    for (var i = 0; i < 3; i++) {
      _rr(c, (0.85 + 0.3 * i) * u, sy * 0.98 * u, 0.07 * u, 0.3 * u, 0.02 * u, hot);
    }
    final fl = 0.35 + 0.15 * math.sin(t * 18 + sy) + 0.05 * ph;
    _pg(c, [1.85 * u, sy * 0.98 * u - 0.1 * u, (1.85 + 1.4 * fl) * u, sy * 0.98 * u, 1.85 * u, sy * 0.98 * u + 0.1 * u], withAlpha(hot, 0.85));
    _pg(c, [1.85 * u, sy * 0.98 * u - 0.05 * u, (1.85 + 0.8 * fl) * u, sy * 0.98 * u, 1.85 * u, sy * 0.98 * u + 0.05 * u], withAlpha(white, 0.9));
    glow(c, 1.9 * u, sy * 0.98 * u, 0.4 * u, hot, alpha: 0.6 + 0.3 * pul);
  }
  // octagonal hull
  _pg(c, _ngon(0.8 * u, 8, kPi / 8), iron);
  _pg(c, _ngon(0.66 * u, 8, kPi / 8), plate);
  _pgs(c, _ngon(0.8 * u, 8, kPi / 8), withAlpha(hot, 0.35 + 0.4 * pul), 0.04 * u);
  for (var i = 0; i < 8; i++) {
    final a = i * kTau / 8;
    _ln(c, math.cos(a) * 0.4 * u, math.sin(a) * 0.4 * u, math.cos(a) * 0.66 * u, math.sin(a) * 0.66 * u, withAlpha(hot, 0.35), 0.02 * u);
  }
  // spinning cooling fan on the back
  glow(c, -0.42 * u, 0, 0.7 * u, hot, alpha: 0.35 + 0.25 * pul);
  _dc(c, -0.42 * u, 0, 0.36 * u, 0xFF181012);
  for (var i = 0; i < 8; i++) {
    final a = t * 9 + i * kTau / 8;
    _ln(c, -0.42 * u + math.cos(a) * 0.07 * u, math.sin(a) * 0.07 * u, -0.42 * u + math.cos(a + 0.25) * 0.33 * u, math.sin(a + 0.25) * 0.33 * u, steel, 0.07 * u);
  }
  _rg(c, -0.42 * u, 0, 0.37 * u, steel, 0.04 * u);
  _dc(c, -0.42 * u, 0, 0.06 * u, white);
  // white-hot reactor chest
  final rx = 0.3 * u;
  glow(c, rx, 0, (1.0 + 0.3 * pul) * u, hot, alpha: 0.4 + 0.3 * pul);
  _dc(c, rx, 0, 0.3 * u, 0xFF140A0C);
  for (var i = 0; i < 3; i++) {
    _ac(c, rx, 0, 0.27 * u, t * 1.4 + i * kTau / 3, 1.5, hot, 0.05 * u);
  }
  for (var i = 0; i < 2; i++) {
    _ac(c, rx, 0, 0.19 * u, -t * 2.1 + i * kPi, 2.2, white, 0.035 * u);
  }
  _dc(c, rx, 0, (0.1 + 0.04 * pul) * u, white);
  final wv = (t * 0.8) % 1.0;
  _rg(c, rx, 0, (0.3 + wv * 1.0) * u, withAlpha(hot, 0.5 * (1 - wv)), 0.04 * u);
  // dome head
  _dc(c, 0.82 * u, 0, 0.2 * u, steel);
  _dc(c, 0.82 * u, 0, 0.15 * u, iron);
  glow(c, 0.9 * u, 0, 0.3 * u, hot, alpha: 0.6);
  _rr(c, 0.9 * u, 0, 0.06 * u, 0.22 * u, 0.02 * u, hot);
  // orbiting plasma motes with trails
  for (var i = 0; i < 4; i++) {
    final a = t * (0.8 + 0.2 * i) + i * 1.57;
    for (var k = 3; k >= 0; k--) {
      final a2 = a - k * 0.13;
      _dc(c, math.cos(a2) * 1.45 * u, math.sin(a2) * 1.45 * u * 0.8, (0.07 - 0.012 * k) * u, withAlpha(k == 0 ? white : hot, 0.85 - 0.2 * k));
    }
    glow(c, math.cos(a) * 1.45 * u, math.sin(a) * 1.45 * u * 0.8, 0.25 * u, hot, alpha: 0.6);
  }
}

/// Map 3, Neon Colossus Plaza: Neon Colossus, a sleek cyber mech with holographic wings, rotating halos, rail cannons and glitch flicker.
void _bossNeon(Canvas c, double u, double t, double walk, int ph) {
  const chassis = 0xFF1E1230, deep = 0xFF2C1A48, pink = 0xFFFF4AC8, cyan = 0xFF4AF0FF;
  final step = math.sin(walk * 1.1);
  final pul = _pl(t, 3.2);
  final glitch = math.sin(t * 23) > 0.93;
  // holographic wings
  for (final sy in [-1.0, 1.0]) {
    for (var i = 0; i < 3; i++) {
      final fl = math.sin(t * 1.8 + i * 0.6 + (sy > 0 ? 0.0 : 0.5)) * 0.1;
      final tx = (-0.5 - 0.35 * i) * u, ty = sy * (1.3 + 0.28 * i + fl) * u;
      final wing = [-0.2 * u, sy * 0.5 * u, tx, ty, tx + 0.42 * u, ty - sy * 0.12 * u, (-0.05 - 0.15 * i) * u, sy * (0.85 + 0.15 * i) * u];
      _pg(c, wing, withAlpha(cyan, 0.16 + 0.06 * pul));
      _pgs(c, wing, withAlpha(cyan, 0.7), 0.02 * u);
    }
  }
  // digitigrade legs
  for (final sy in [-1.0, 1.0]) {
    final k = step * sy;
    final hx = -0.1 * u, hy = sy * 0.42 * u;
    final kx = (0.25 + 0.2 * k) * u, ky = sy * 0.95 * u;
    final fx = (0.7 + 0.3 * k) * u, fy = sy * 0.72 * u;
    _ln(c, hx, hy, kx, ky, chassis, 0.24 * u);
    _ln(c, kx, ky, fx, fy, deep, 0.2 * u);
    _ln(c, hx, hy, kx, ky, withAlpha(pink, 0.7), 0.025 * u);
    _ln(c, kx, ky, fx, fy, withAlpha(cyan, 0.7), 0.025 * u);
    _dc(c, kx, ky, 0.09 * u, withAlpha(pink, 0.6 + 0.4 * pul));
    _oval(c, fx, fy, 0.4 * u, 0.24 * u, chassis);
    glow(c, fx, fy, 0.3 * u, cyan, alpha: 0.4);
  }
  // rail cannons
  for (final sy in [-1.0, 1.0]) {
    final by = sy * 0.62 * u;
    _rr(c, 1.15 * u, by, 1.5 * u, 0.2 * u, 0.05 * u, chassis);
    _ln(c, 0.45 * u, by, 1.85 * u, by, withAlpha(cyan, 0.5 + 0.4 * pul), 0.03 * u);
    for (var k = 0; k < 3; k++) {
      final tt = (t * 1.6 + k / 3) % 1.0;
      final x = (0.5 + tt * 1.35) * u;
      _ln(c, x, by - 0.14 * u, x, by + 0.14 * u, withAlpha(pink, 0.7 * (1 - tt)), 0.03 * u);
    }
    glow(c, 1.9 * u, by, (0.25 + 0.15 * pul) * u, pink, alpha: 0.7);
  }
  // kite-shaped chassis
  final kite = [0.95 * u, 0.0, 0.3 * u, -0.7 * u, -0.6 * u, -0.55 * u, -0.8 * u, 0.0, -0.6 * u, 0.55 * u, 0.3 * u, 0.7 * u];
  _pg(c, kite, chassis);
  _pg(c, [0.7 * u, 0.0, 0.25 * u, -0.5 * u, -0.45 * u, -0.4 * u, -0.6 * u, 0.0, -0.45 * u, 0.4 * u, 0.25 * u, 0.5 * u], deep);
  _pgs(c, kite, withAlpha(pink, 0.55 + 0.4 * pul), 0.035 * u);
  _wire(c, [0.5 * u, -0.35 * u, 0.1 * u, 0.0, 0.5 * u, 0.35 * u], withAlpha(cyan, 0.7), 0.025 * u);
  glow(c, 0.0, 0, 0.7 * u, pink, alpha: 0.25 + 0.2 * pul);
  _pg(c, [0.3 * u, 0.0, 0.0, -0.22 * u, -0.3 * u, 0.0, 0.0, 0.22 * u], pink);
  _pg(c, [0.14 * u, 0.0, 0.0, -0.1 * u, -0.14 * u, 0.0, 0.0, 0.1 * u], withAlpha(0xFFFFFFFF, 0.6 + 0.4 * pul));
  // head visor with a sliding highlight
  _rr(c, 0.78 * u, 0, 0.08 * u, 0.32 * u, 0.03 * u, withAlpha(cyan, 0.9));
  _rr(c, 0.78 * u, math.sin(t * 3) * 0.1 * u, 0.1 * u, 0.05 * u, 0.02 * u, 0xFFFFFFFF);
  // scanning laser
  final sy2 = math.sin(t * 1.8) * 0.5 * u;
  _ln(c, 0.9 * u, sy2, 1.9 * u, sy2, withAlpha(cyan, 0.35), 0.02 * u);
  // rotating halos
  for (var i = 0; i < 6; i++) {
    _ac(c, 0.1 * u, 0, 1.0 * u, t * 0.9 + i * kTau / 6, 0.55, withAlpha(cyan, 0.65), 0.025 * u);
  }
  for (var i = 0; i < 4; i++) {
    _ac(c, 0.1 * u, 0, (1.18 + 0.02 * ph) * u, -t * 0.6 + i * kPi / 2, 0.8, withAlpha(pink, 0.5), 0.02 * u);
  }
  if (glitch) {
    c.save();
    c.translate(0.05 * u, 0);
    _pg(c, kite, withAlpha(cyan, 0.35));
    c.translate(-0.1 * u, 0);
    _pg(c, kite, withAlpha(pink, 0.35));
    c.restore();
  }
}

/// Vein lines (in boss units) for the Magma Forge Colossus: more of them glow as its health drops.
const List<List<double>> _forgeVeins = [
  [-0.5, -0.4, -0.2, -0.25, -0.1, 0.0, 0.2, 0.1],
  [0.3, -0.5, 0.1, -0.3, 0.15, -0.1],
  [-0.6, 0.3, -0.35, 0.25, -0.3, 0.05],
  [0.25, 0.5, 0.35, 0.3, 0.55, 0.2],
  [-0.2, 0.55, -0.05, 0.35, 0.05, 0.2],
  [0.6, -0.2, 0.45, -0.05, 0.5, 0.15],
  [-0.1, -0.6, -0.3, -0.45, -0.45, -0.5],
  [0.0, 0.1, 0.25, 0.3, 0.1, 0.5],
];

/// Map 4, Volcanic Forge: Magma Forge Colossus, an obsidian smith-god with lava veins, a slamming forge hammer, a pouring crucible and fire stacks.
void _bossForge(Canvas c, double u, double t, double walk, int ph) {
  const obsid = 0xFF1A1214, plateBrown = 0xFF3A2620, hot = 0xFFFF6A1A, white = 0xFFFFE0B0, steel = 0xFF6A5A58;
  final step = math.sin(walk * 1.1);
  final pul = _pl(t, 2.2);
  // molten footprints
  for (final sy in [-1.0, 1.0]) {
    for (var k = 1; k <= 3; k++) {
      _oval(c, (-0.35 - 0.38 * k) * u, sy * 0.58 * u, 0.5 * u, 0.28 * u, withAlpha(hot, 0.22 / k));
    }
  }
  // stout legs with lava seams
  for (final sy in [-1.0, 1.0]) {
    final off = step * sy * 0.14 * u;
    _rr(c, off, sy * 0.58 * u, 0.95 * u, 0.55 * u, 0.14 * u, obsid);
    _rr(c, off + 0.42 * u, sy * 0.58 * u, 0.4 * u, 0.62 * u, 0.1 * u, plateBrown);
    _ln(c, off - 0.3 * u, sy * 0.58 * u, off + 0.2 * u, sy * 0.58 * u, withAlpha(hot, 0.5 + 0.4 * pul), 0.04 * u);
  }
  // forge hammer arm: lift, slam, recover
  final cyc = (t * 0.7) % 1.0;
  double ha;
  if (cyc < 0.7) {
    final e = cyc / 0.7;
    ha = -0.15 - 0.95 * (e * e * (3 - 2 * e));
  } else if (cyc < 0.82) {
    final e = (cyc - 0.7) / 0.12;
    ha = -1.1 + 1.5 * e * e;
  } else {
    final e = (cyc - 0.82) / 0.18;
    ha = 0.4 - 0.55 * e;
  }
  final sx0 = 0.1 * u, sy0 = -0.9 * u;
  final hx2 = sx0 + math.cos(ha) * 1.2 * u, hy2 = sy0 + math.sin(ha) * 1.2 * u;
  _ln(c, sx0, sy0, hx2, hy2, plateBrown, 0.26 * u);
  _ln(c, sx0, sy0, hx2, hy2, withAlpha(hot, 0.5), 0.05 * u);
  c.save();
  c.translate(hx2, hy2);
  c.rotate(ha);
  _rr(c, 0.15 * u, 0, 0.6 * u, 0.5 * u, 0.06 * u, obsid);
  _rrs(c, 0.15 * u, 0, 0.6 * u, 0.5 * u, 0.06 * u, 0xFF5A4038, 0.03 * u);
  _rr(c, 0.42 * u, 0, 0.08 * u, 0.44 * u, 0.02 * u, withAlpha(hot, 0.9));
  c.restore();
  if (cyc > 0.8) {
    final e = (cyc - 0.8) / 0.2;
    final ix = hx2 + math.cos(ha) * 0.5 * u, iy = hy2 + math.sin(ha) * 0.5 * u;
    _rg(c, ix, iy, e * 1.0 * u, withAlpha(hot, 0.7 * (1 - e)), (0.08 * (1 - e) + 0.01) * u);
    glow(c, ix, iy, 0.6 * u, white, alpha: 1 - e);
    for (var i = 0; i < 8; i++) {
      final a = i * kTau / 8 + 0.3;
      _ln(c, ix + math.cos(a) * e * 0.5 * u, iy + math.sin(a) * e * 0.5 * u, ix + math.cos(a) * (e * 0.5 + 0.2) * u, iy + math.sin(a) * (e * 0.5 + 0.2) * u, withAlpha(0xFFFFC04A, 1 - e), 0.03 * u);
    }
  }
  // crucible arm: tongs, molten metal and drips
  _ln(c, 0.1 * u, 0.9 * u, 0.8 * u, 1.0 * u, plateBrown, 0.22 * u);
  _ln(c, 0.8 * u, 1.0 * u, 1.1 * u, 0.86 * u, steel, 0.05 * u);
  _ln(c, 0.8 * u, 1.0 * u, 1.1 * u, 1.14 * u, steel, 0.05 * u);
  glow(c, 1.15 * u, 1.0 * u, 0.6 * u, hot, alpha: 0.5 + 0.3 * pul);
  _dc(c, 1.15 * u, 1.0 * u, 0.26 * u, 0xFF14100E);
  _dc(c, 1.15 * u, 1.0 * u, 0.2 * u, mixColor(hot, white, 0.4 * pul));
  for (var k = 0; k < 4; k++) {
    final tt = (t * 1.1 + k * 0.25) % 1.0;
    _dc(c, (1.3 + tt * 0.35) * u, (1.1 + tt * 0.8) * u, 0.05 * u * (1 - tt * 0.5), withAlpha(hot, 1 - tt * 0.6));
  }
  // craggy obsidian body
  final crag = <double>[];
  for (var i = 0; i < 10; i++) {
    final a = i * kTau / 10 + 0.1;
    final r = (i.isEven ? 0.86 : 0.74) * u;
    crag.add(math.cos(a) * r);
    crag.add(math.sin(a) * r);
  }
  _pg(c, crag, obsid);
  final inner = <double>[for (var i = 0; i < crag.length; i++) crag[i] * 0.8];
  _pg(c, inner, _lt(obsid, 0.07));
  _pgs(c, crag, 0xFF4A3028, 0.035 * u);
  // lava veins: more of them as health drops
  final veins = math.min(_forgeVeins.length, 3 + ph);
  for (var i = 0; i < veins; i++) {
    final pts = <double>[for (final v in _forgeVeins[i]) v * u];
    _wire(c, pts, withAlpha(hot, 0.25), 0.1 * u);
    _wire(c, pts, mixColor(hot, white, _pl(t, 2.2, i * 1.3) * 0.6), 0.035 * u);
  }
  // furnace mouth in the chest
  glow(c, 0.5 * u, 0, 0.7 * u, hot, alpha: 0.35 + 0.3 * pul);
  _rr(c, 0.5 * u, 0, 0.36 * u, 0.5 * u, 0.12 * u, 0xFF0A0606);
  for (var k = -1; k <= 1; k++) {
    final tip = 0.38 + 0.22 + 0.1 * math.sin(t * 11 + k * 2.0);
    _pg(c, [0.38 * u, k * 0.13 * u - 0.06 * u, tip * u, k * 0.13 * u, 0.38 * u, k * 0.13 * u + 0.06 * u], withAlpha(0xFFFFA040, 0.9));
  }
  // chain belt across the torso
  _ac(c, 0, 0, 0.55 * u, 2.2, 1.7, 0xFF7A6A66, 0.05 * u);
  for (var i = 0; i < 6; i++) {
    final a = 2.2 + i * 0.3;
    _dc(c, math.cos(a) * 0.55 * u, math.sin(a) * 0.55 * u, 0.04 * u, 0xFFB0A09A);
  }
  // fire stacks with embers
  for (final sy in [-1.0, 1.0]) {
    final sx = -0.55 * u, syy = sy * 0.45 * u;
    glow(c, sx, syy, 0.45 * u, hot, alpha: 0.5 + 0.3 * pul);
    _dc(c, sx, syy, 0.2 * u, 0xFF0E0A0A);
    _rg(c, sx, syy, 0.2 * u, withAlpha(hot, 0.7), 0.04 * u);
    for (var k = 0; k < 6; k++) {
      final tt = (t * 0.6 + k / 6) % 1.0;
      _dc(c, sx - tt * 1.2 * u, syy + math.sin(k + t * 2) * 0.1 * u, 0.05 * u * (1 - tt), withAlpha(hot, 1 - tt));
    }
  }
  // anvil head with horns
  final head = [0.72 * u, -0.34 * u, 1.25 * u, -0.22 * u, 1.35 * u, 0.0, 1.25 * u, 0.22 * u, 0.72 * u, 0.34 * u];
  _pg(c, head, obsid);
  _pgs(c, head, 0xFF5A4038, 0.035 * u);
  for (final sy in [-1.0, 1.0]) {
    _wire(c, [0.95 * u, sy * 0.3 * u, 1.2 * u, sy * 0.6 * u, 1.45 * u, sy * 0.5 * u], 0xFF5A4038, 0.07 * u);
    _dc(c, 1.45 * u, sy * 0.5 * u, 0.045 * u, withAlpha(hot, 0.9));
  }
  glow(c, 1.1 * u, 0, 0.35 * u, hot, alpha: 0.6);
  _rr(c, 1.1 * u, 0, 0.08 * u, 0.28 * u, 0.02 * u, mixColor(hot, white, 0.5 + 0.5 * _pl(t, 5)));
  _rg(c, 0, 0, (1.55 + 0.04 * math.sin(t * 3)) * u, withAlpha(hot, 0.1 + 0.08 * ph), (0.03 + 0.01 * ph) * u);
}

// ───────────────────────── colossal bosses (maps 5..8, twice the size of the first five) ─────────────────────────

/// Map 5, Frostbound Citadel: Glacier Sovereign, a crystalline ice mech with aurora ribbon wings, a rotating snowflake core and orbiting ice shards.
void _bossGlacier(Canvas c, double u, double t, double walk, int ph) {
  const ice = 0xFF9ADCF4, deep = 0xFF2A5A8A, snow = 0xFFEAF8FF, aqua = 0xFF6AF0FF, vio = 0xFFB08AFF, mint = 0xFF6AFFB0;
  final step = math.sin(walk * 1.1);
  final pul = _pl(t, 2.0);
  // aurora ribbon wings
  for (final sy in [-1.0, 1.0]) {
    for (var b = 0; b < 3; b++) {
      final col = b == 0 ? aqua : (b == 1 ? mint : vio);
      final pts = <double>[];
      for (var i = 0; i <= 8; i++) {
        final f = i / 8.0;
        pts.add((-0.3 - 1.5 * f) * u);
        pts.add(sy * ((0.6 + b * 0.22) * u + f * (0.7 + b * 0.2) * u + math.sin(t * 1.6 + f * 4 + b) * 0.12 * u * f));
      }
      _wire(c, pts, withAlpha(col, 0.55), (0.06 + 0.02 * b) * u);
      _wire(c, pts, withAlpha(0xFFFFFFFF, 0.35), 0.015 * u);
    }
  }
  // crystalline legs with a frost trail
  for (final sy in [-1.0, 1.0]) {
    final off = step * sy * 0.15 * u;
    for (var k = 1; k <= 3; k++) {
      _oval(c, (-0.4 - 0.4 * k) * u, sy * 0.62 * u, 0.5 * u, 0.3 * u, withAlpha(snow, 0.2 / k));
    }
    final leg = [off - 0.5 * u, sy * 0.62 * u - 0.22 * u, off + 0.3 * u, sy * 0.62 * u - 0.3 * u, off + 0.65 * u, sy * 0.62 * u, off + 0.3 * u, sy * 0.62 * u + 0.3 * u, off - 0.5 * u, sy * 0.62 * u + 0.22 * u];
    _pg(c, leg, deep);
    _pgs(c, leg, withAlpha(aqua, 0.7), 0.025 * u);
    _pg(c, [off + 0.6 * u, sy * 0.62 * u - 0.12 * u, off + 0.95 * u, sy * 0.62 * u, off + 0.6 * u, sy * 0.62 * u + 0.12 * u], snow);
  }
  // ice claw arms
  for (final sy in [-1.0, 1.0]) {
    final hx = 1.0 * u, hy = sy * 1.05 * u;
    _ln(c, 0.1 * u, sy * 0.85 * u, hx, hy, deep, 0.3 * u);
    _ln(c, 0.1 * u, sy * 0.85 * u, hx, hy, withAlpha(aqua, 0.5), 0.04 * u);
    for (var j = -1; j <= 1; j++) {
      final a = j * 0.38 - sy * 0.15;
      _pg(c, [hx + math.cos(a - 0.1) * 0.1 * u, hy + math.sin(a - 0.1) * 0.1 * u, hx + math.cos(a) * 0.75 * u, hy + math.sin(a) * 0.75 * u, hx + math.cos(a + 0.1) * 0.1 * u, hy + math.sin(a + 0.1) * 0.1 * u], snow);
    }
    glow(c, hx, hy, 0.4 * u, aqua, alpha: 0.4 + 0.3 * pul);
  }
  // hexagonal crystal body
  _pg(c, _ngon(0.85 * u, 6, 0), ice);
  _pg(c, _ngon(0.7 * u, 6, 0), _lt(ice, 0.35));
  for (var i = 0; i < 6; i++) {
    final a = i * kTau / 6;
    _ln(c, 0, 0, math.cos(a) * 0.85 * u, math.sin(a) * 0.85 * u, withAlpha(0xFFFFFFFF, 0.45), 0.02 * u);
  }
  _pgs(c, _ngon(0.85 * u, 6, 0), snow, 0.04 * u);
  // shoulder crystals
  for (final sy in [-1.0, 1.0]) {
    _pg(c, [0.0, sy * 0.8 * u, 0.6 * u, sy * 0.95 * u, 0.1 * u, sy * 1.4 * u], _lt(deep, 0.15));
    _pgs(c, [0.0, sy * 0.8 * u, 0.6 * u, sy * 0.95 * u, 0.1 * u, sy * 1.4 * u], aqua, 0.025 * u);
  }
  // rotating snowflake core
  glow(c, 0, 0, 0.9 * u, aqua, alpha: 0.35 + 0.3 * pul);
  for (var i = 0; i < 6; i++) {
    final a = t * 0.4 + i * kTau / 6;
    final tx = math.cos(a) * 0.45 * u, ty = math.sin(a) * 0.45 * u;
    _ln(c, 0, 0, tx, ty, snow, 0.05 * u);
    for (final s in [-1.0, 1.0]) {
      _ln(c, tx * 0.6, ty * 0.6, tx * 0.6 + math.cos(a + s * 0.7) * 0.16 * u, ty * 0.6 + math.sin(a + s * 0.7) * 0.16 * u, snow, 0.035 * u);
    }
  }
  _dc(c, 0, 0, (0.09 + 0.03 * pul) * u, 0xFFFFFFFF);
  // ice crown head
  final head = [0.62 * u, -0.3 * u, 1.05 * u, -0.18 * u, 1.2 * u, 0.0, 1.05 * u, 0.18 * u, 0.62 * u, 0.3 * u];
  _pg(c, head, deep);
  _pgs(c, head, aqua, 0.03 * u);
  for (var j = -2; j <= 2; j++) {
    _pg(c, [0.75 * u, j * 0.12 * u - 0.04 * u, (1.45 - j.abs() * 0.1) * u, j * 0.2 * u, 0.75 * u, j * 0.12 * u + 0.04 * u], snow);
  }
  glow(c, 1.0 * u, 0, 0.35 * u, aqua, alpha: 0.7);
  _rr(c, 1.0 * u, 0, 0.08 * u, 0.26 * u, 0.02 * u, 0xFFFFFFFF);
  // orbiting ice shards
  for (var i = 0; i < 8; i++) {
    final a = t * 0.7 + i * kTau / 8;
    final rr = (1.7 + 0.12 * math.sin(t * 2 + i)) * u;
    final x = math.cos(a) * rr, y = math.sin(a) * rr;
    _pg(c, [x + math.cos(a) * 0.22 * u, y + math.sin(a) * 0.22 * u, x + math.cos(a + 2.4) * 0.1 * u, y + math.sin(a + 2.4) * 0.1 * u, x + math.cos(a - 2.4) * 0.1 * u, y + math.sin(a - 2.4) * 0.1 * u], withAlpha(snow, 0.85));
    glow(c, x, y, 0.2 * u, aqua, alpha: 0.4);
  }
  // falling snow and frost breath
  for (var k = 0; k < 14; k++) {
    final a = k * 0.9 + t * 0.3;
    final rr = (0.5 + (k * 0.13 + t * 0.2) % 1.2) * u * 1.3;
    _dc(c, math.cos(a) * rr, math.sin(a) * rr, 0.035 * u, withAlpha(snow, 0.7));
  }
  for (var k = 0; k < 4; k++) {
    final tt = (t * 0.7 + k * 0.25) % 1.0;
    _dc(c, 1.35 * u + tt * 1.0 * u, math.sin(k * 2.0 + t) * 0.2 * u * tt, (0.1 + 0.3 * tt) * u, withAlpha(snow, 0.35 * (1 - tt)));
  }
  _rg(c, 0, 0, (1.9 + 0.04 * math.sin(t * 3)) * u, withAlpha(aqua, 0.1 + 0.08 * ph), (0.03 + 0.01 * ph) * u);
}

/// Map 6, Spore Cathedral: Doku-Mori Spore Titan, a bio-mech with a giant eye, mushroom-cap shoulders, writhing tentacles and spore pods.
void _bossSpore(Canvas c, double u, double t, double walk, int ph) {
  const bark = 0xFF3A3A24, flesh = 0xFF6A7A3A, cap = 0xFF7A3A8A, lime = 0xFFB0FF4A, bone = 0xFFD8D4A8;
  final step = math.sin(walk * 1.1);
  final pul = _pl(t, 2.6);
  // spore pods on the back releasing spores
  for (var i = 0; i < 5; i++) {
    final py = (i - 2) * 0.34 * u;
    final px = -0.75 * u - (2 - (i - 2).abs()) * 0.12 * u;
    for (var k = 0; k < 3; k++) {
      final tt = (t * 0.5 + i * 0.2 + k / 3) % 1.0;
      _dc(c, px - tt * 1.2 * u, py + math.sin(i + t * 2) * 0.15 * u * tt, (0.05 + 0.15 * tt) * u, withAlpha(lime, 0.5 * (1 - tt)));
    }
    final pr = (0.17 + 0.04 * math.sin(t * 3 + i)) * u;
    glow(c, px, py, pr * 2.2, lime, alpha: 0.35 + 0.3 * pul);
    _dc(c, px, py, pr, _dk(flesh, 0.3));
    _rg(c, px, py, pr, lime, 0.03 * u);
  }
  // root legs
  for (final sy in [-1.0, 1.0]) {
    for (var k = 0; k < 3; k++) {
      final spread = (k - 1) * 0.28 * u;
      _wire(c, [0.0, sy * 0.4 * u, 0.2 * u + step * 0.15 * u * sy, sy * 0.8 * u + spread, 0.55 * u + step * 0.2 * u * sy, sy * 0.95 * u + spread * 1.6], bark, 0.17 * u);
      _dc(c, 0.55 * u + step * 0.2 * u * sy, sy * 0.95 * u + spread * 1.6, 0.08 * u, _dk(bark, 0.3));
    }
  }
  // tentacle arms
  for (final sy in [-1.0, 1.0]) {
    for (var k = 0; k < 2; k++) {
      for (var j = 0; j <= 8; j++) {
        final f = j / 8.0;
        final x = 0.3 * u + f * 1.5 * u;
        final y = sy * (0.9 * u + f * (0.3 + k * 0.2) * u) + math.sin(t * 2.2 + f * 5 + k + (sy > 0 ? 0.0 : 2.0)) * 0.25 * u * f;
        _dc(c, x, y, (0.13 - 0.09 * f) * u, mixColor(flesh, lime, f * 0.8));
        if (j == 8) glow(c, x, y, 0.25 * u, lime, alpha: 0.6 + 0.3 * pul);
      }
    }
  }
  // lumpy body
  _dc(c, 0, 0, 0.7 * u, flesh);
  _dc(c, -0.2 * u, -0.3 * u, 0.4 * u, _lt(flesh, 0.1));
  _dc(c, 0.1 * u, 0.35 * u, 0.38 * u, _dk(flesh, 0.2));
  _wire(c, [-0.5 * u, -0.1 * u, -0.2 * u, 0.0, 0.0, 0.25 * u, 0.2 * u, 0.2 * u], withAlpha(cap, 0.7), 0.03 * u);
  _wire(c, [-0.3 * u, 0.45 * u, -0.1 * u, 0.3 * u, -0.05 * u, 0.1 * u], withAlpha(cap, 0.7), 0.025 * u);
  // mushroom cap shoulders
  for (final sy in [-1.0, 1.0]) {
    c.drawArc(Rect.fromCircle(center: Offset(0.05 * u, sy * 0.95 * u), radius: 0.5 * u), sy > 0 ? 0.0 : -kPi, kPi, true, fillP(cap));
    c.drawArc(Rect.fromCircle(center: Offset(0.05 * u, sy * 0.95 * u), radius: 0.5 * u), sy > 0 ? 0.0 : -kPi, kPi, true, strokeP(_dk(cap, 0.4), 0.03 * u));
    for (var i = 0; i < 4; i++) {
      _dc(c, (-0.25 + i * 0.17) * u, sy * (0.95 + 0.22 * (i.isEven ? 1 : 0.6)) * u, 0.05 * u, bone);
    }
  }
  // the giant eye
  glow(c, 0.45 * u, 0, 0.7 * u, lime, alpha: 0.35 + 0.25 * pul);
  _dc(c, 0.45 * u, 0, 0.28 * u, 0xFFE8F0A0);
  for (var i = 0; i < 6; i++) {
    final a = i * kTau / 6 + 0.3;
    _ln(c, 0.45 * u + math.cos(a) * 0.2 * u, math.sin(a) * 0.2 * u, 0.45 * u + math.cos(a) * 0.27 * u, math.sin(a) * 0.27 * u, 0xFFB03A3A, 0.015 * u);
  }
  _dc(c, 0.47 * u + math.sin(t * 0.9) * 0.04 * u, math.cos(t * 0.7) * 0.04 * u, 0.17 * u, lime);
  _rr(c, 0.49 * u + math.sin(t * 0.9) * 0.04 * u, math.cos(t * 0.7) * 0.04 * u, 0.06 * u, (0.22 + 0.08 * math.sin(t * 0.8)) * u, 0.03 * u, 0xFF0A1204);
  _rg(c, 0.45 * u, 0, 0.28 * u, _dk(flesh, 0.5), 0.04 * u);
  // rising bubbles
  for (var k = 0; k < 8; k++) {
    final tt = (t * 0.4 + k * 0.125) % 1.0;
    _rg(c, math.cos(k * 2.4) * 0.9 * u, math.sin(k * 2.4) * 0.9 * u - tt * 0.3 * u, (0.04 + 0.04 * tt) * u, withAlpha(lime, 0.6 * (1 - tt)), 0.015 * u);
  }
  _rg(c, 0, 0, (1.9 + 0.04 * math.sin(t * 3)) * u, withAlpha(lime, 0.1 + 0.08 * ph), (0.03 + 0.01 * ph) * u);
}

/// Map 7, Stormcaller Plateau: Raijin Storm Walker, a storm-god mech ringed by thunder drums, with lightning rods, a golden mane and crackling arcs.
void _bossRaijin(Canvas c, double u, double t, double walk, int ph) {
  const slate = 0xFF3A4668, deep = 0xFF1E2438, gold = 0xFFFFE04A, white = 0xFFFFFFF0, drum = 0xFFE8D0A0, red = 0xFFD02A2A;
  final step = math.sin(walk * 1.1);
  final strike = math.sin(t * 2.3) > 0.97 || math.sin(t * 5.1 + 1) > 0.985;
  // storm cloud base
  for (var i = 0; i < 6; i++) {
    final a = i * 1.05 + t * 0.2;
    _oval(c, math.cos(a) * 0.7 * u, math.sin(a) * 0.7 * u, 1.1 * u, 0.7 * u, withAlpha(0xFF4A5470, 0.28));
  }
  // armoured legs
  for (final sy in [-1.0, 1.0]) {
    final off = step * sy * 0.15 * u;
    _rr(c, off, sy * 0.62 * u, 1.0 * u, 0.5 * u, 0.12 * u, deep);
    _rr(c, off + 0.5 * u, sy * 0.62 * u, 0.4 * u, 0.55 * u, 0.1 * u, slate);
    _ln(c, off - 0.35 * u, sy * 0.62 * u, off + 0.3 * u, sy * 0.62 * u, withAlpha(gold, 0.7), 0.03 * u);
  }
  // ring of thunder drums with lightning to the body
  for (var i = 0; i < 7; i++) {
    final a = t * 0.9 + i * kTau / 7;
    final dx = math.cos(a) * 1.3 * u, dy = math.sin(a) * 1.3 * u;
    if (strike || math.sin(t * 9 + i * 2.0) > 0.6) {
      _wire(c, [dx, dy, dx * 0.7 + math.sin(t * 40 + i) * 0.12 * u, dy * 0.7 + math.cos(t * 37 + i) * 0.12 * u, dx * 0.4 + math.cos(t * 33 + i) * 0.1 * u, dy * 0.4 + math.sin(t * 29 + i) * 0.1 * u, dx * 0.2, dy * 0.2], withAlpha(white, 0.85), 0.025 * u);
      _wire(c, [dx, dy, dx * 0.7 + math.sin(t * 40 + i) * 0.12 * u, dy * 0.7 + math.cos(t * 37 + i) * 0.12 * u, dx * 0.4 + math.cos(t * 33 + i) * 0.1 * u, dy * 0.4 + math.sin(t * 29 + i) * 0.1 * u, dx * 0.2, dy * 0.2], withAlpha(gold, 0.35), 0.07 * u);
    }
    glow(c, dx, dy, 0.4 * u, gold, alpha: 0.35);
    _dc(c, dx, dy, 0.24 * u, deep);
    _dc(c, dx, dy, 0.2 * u, drum);
    for (var j = 0; j < 3; j++) {
      _ac(c, dx, dy, 0.11 * u, t * 3 + j * 2.094, 1.4, red, 0.06 * u);
    }
  }
  // octagonal storm armour
  _pg(c, _ngon(0.8 * u, 8, kPi / 8), slate);
  _pg(c, _ngon(0.62 * u, 8, kPi / 8), _lt(slate, 0.12));
  _pgs(c, _ngon(0.8 * u, 8, kPi / 8), gold, 0.035 * u);
  glow(c, 0, 0, 0.6 * u, gold, alpha: 0.3 + 0.2 * _pl(t, 4));
  _wire(c, [0.15 * u, -0.3 * u, -0.05 * u, -0.05 * u, 0.12 * u, 0.0, -0.1 * u, 0.32 * u], gold, 0.06 * u);
  // lightning-rod arms and the arc between their tips
  final tips = <double>[];
  for (final sy in [-1.0, 1.0]) {
    _ln(c, 0.1 * u, sy * 0.8 * u, 0.9 * u, sy * 0.95 * u, deep, 0.28 * u);
    _ln(c, 0.1 * u, sy * 0.8 * u, 0.9 * u, sy * 0.95 * u, withAlpha(gold, 0.5), 0.03 * u);
    _ln(c, 0.9 * u, sy * 0.95 * u, 1.9 * u, sy * 0.8 * u, 0xFFB8BEC8, 0.07 * u);
    glow(c, 1.9 * u, sy * 0.8 * u, 0.35 * u, white, alpha: 0.5 + 0.4 * _pl(t, 9, sy));
    tips.add(1.9 * u);
    tips.add(sy * 0.8 * u);
  }
  if (math.sin(t * 30) > -0.3) {
    final j = math.sin(t * 50) * 0.1 * u;
    _wire(c, [tips[0], tips[1], 1.7 * u + j, tips[1] * 0.5, 1.95 * u - j, 0.0, 1.7 * u - j, tips[3] * 0.5, tips[2], tips[3]], withAlpha(white, 0.9), 0.04 * u);
  }
  // head with a golden mane
  for (var j = -3; j <= 3; j++) {
    final a = j * 0.42;
    _pg(c, [0.6 * u + math.cos(a - 0.12) * 0.18 * u, math.sin(a - 0.12) * 0.18 * u, 0.6 * u + math.cos(a) * 0.75 * u, math.sin(a) * 0.75 * u, 0.6 * u + math.cos(a + 0.12) * 0.18 * u, math.sin(a + 0.12) * 0.18 * u], gold);
  }
  _dc(c, 0.6 * u, 0, 0.22 * u, _lt(slate, 0.2));
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 0.72 * u, sy * 0.09 * u, 0.1 * u, 0.04 * u, 0.01 * u, white);
  }
  if (strike) glow(c, 0, 0, 1.9 * u, white, alpha: 0.6);
  _rg(c, 0, 0, (1.95 + 0.04 * math.sin(t * 3)) * u, withAlpha(gold, 0.1 + 0.08 * ph), (0.03 + 0.01 * ph) * u);
}

/// Map 8, Abyssal Throne: Tenkai Void Emperor, a cosmic god-mech with a black-hole core, golden feather wings, floating gauntlets and orbiting planets.
void _bossVoid(Canvas c, double u, double t, double walk, int ph) {
  const void0 = 0xFF140A28, violet = 0xFFB06AFF, gold = 0xFFFFD36A, star = 0xFFFFFFFF, pink = 0xFFFF6AD0, cyan = 0xFF6AE0FF;
  final pul = _pl(t, 1.8);
  // rotating rune circle
  _rg(c, 0, 0, 1.5 * u, withAlpha(violet, 0.35), 0.03 * u);
  _rg(c, 0, 0, 1.3 * u, withAlpha(gold, 0.3), 0.02 * u);
  for (var i = 0; i < 24; i++) {
    final a = t * 0.3 + i * kTau / 24;
    final r0 = i % 3 == 0 ? 1.34 : 1.4;
    _ln(c, math.cos(a) * r0 * u, math.sin(a) * r0 * u, math.cos(a) * 1.5 * u, math.sin(a) * 1.5 * u, withAlpha(gold, 0.5), 0.02 * u);
  }
  // golden feather wings
  for (final sy in [-1.0, 1.0]) {
    for (var i = 0; i < 4; i++) {
      final sway = math.sin(t * 1.2 + i * 0.7) * 0.08;
      final a = sy * (kPi - (0.9 + i * 0.28) + sway);
      final dx = math.cos(a), dy = math.sin(a);
      final len = (1.5 + 0.2 * i) * u;
      final bx = -0.2 * u, by = sy * 0.4 * u;
      final mx = bx + dx * len * 0.6, my = by + dy * len * 0.6;
      final feather = [bx, by, mx - dy * 0.1 * u, my + dx * 0.1 * u, bx + dx * len, by + dy * len, mx + dy * 0.1 * u, my - dx * 0.1 * u];
      _pg(c, feather, withAlpha(gold, 0.85));
      _pg(c, [bx, by, mx, my, bx + dx * len, by + dy * len], withAlpha(0xFFFFF0C0, 0.5));
      _pgs(c, feather, withAlpha(star, 0.7), 0.015 * u);
    }
  }
  // robed body with nebula and stars
  _dc(c, 0, 0, 0.78 * u, void0);
  for (var k = 0; k < 5; k++) {
    final a = t * 0.2 + k * 1.26;
    _dc(c, math.cos(a) * 0.35 * u, math.sin(a) * 0.35 * u, 0.35 * u, withAlpha(k.isEven ? violet : pink, 0.14));
  }
  for (var k = 0; k < 18; k++) {
    final r = math.sqrt(k / 18.0) * 0.7 * u;
    _dc(c, math.cos(k * 2.399) * r, math.sin(k * 2.399) * r, 0.014 * u, withAlpha(star, 0.4 + 0.5 * _pl(t, 3, k * 1.7)));
  }
  _rg(c, 0, 0, 0.78 * u, gold, 0.04 * u);
  for (var i = 0; i < 8; i++) {
    _ac(c, 0, 0, 0.62 * u, i * kPi / 4 + 0.1, 0.5, withAlpha(gold, 0.6), 0.02 * u);
  }
  // black-hole core with accretion rings
  glow(c, 0.15 * u, 0, 0.9 * u, violet, alpha: 0.35 + 0.25 * pul);
  for (var i = 0; i < 3; i++) {
    _ac(c, 0.15 * u, 0, (0.22 + 0.07 * i) * u, t * (1.5 - 0.4 * i) + i, 4.2, i.isEven ? gold : violet, 0.035 * u);
  }
  _dc(c, 0.15 * u, 0, 0.16 * u, 0xFF000000);
  _rg(c, 0.15 * u, 0, 0.19 * u, withAlpha(star, 0.5 + 0.3 * pul), 0.02 * u);
  // floating gauntlets with beams to the core
  for (final sy in [-1.0, 1.0]) {
    final gx = 0.95 * u + math.sin(t * 1.3 + sy) * 0.12 * u, gy = sy * (1.15 + math.cos(t * 1.1) * 0.1) * u;
    _ln(c, gx, gy, 0.15 * u, 0, withAlpha(violet, 0.3 + 0.2 * pul), 0.03 * u);
    glow(c, gx, gy, 0.45 * u, violet, alpha: 0.4);
    _rr(c, gx, gy, 0.5 * u, 0.36 * u, 0.1 * u, gold);
    _rrs(c, gx, gy, 0.5 * u, 0.36 * u, 0.1 * u, 0xFF8A6A2A, 0.03 * u);
    _dc(c, gx, gy, 0.07 * u, pink);
    for (var j = -1; j <= 1; j++) {
      _ln(c, gx + 0.2 * u, gy + j * 0.1 * u, gx + 0.5 * u, gy + j * 0.12 * u, gold, 0.05 * u);
    }
  }
  // crowned head
  _dc(c, 0.75 * u, 0, 0.2 * u, void0);
  _rg(c, 0.75 * u, 0, 0.2 * u, gold, 0.03 * u);
  for (var j = -2; j <= 2; j++) {
    _pg(c, [0.9 * u, j * 0.1 * u - 0.04 * u, (1.2 + (2 - j.abs()) * 0.08) * u, j * 0.14 * u, 0.9 * u, j * 0.1 * u + 0.04 * u], gold);
  }
  glow(c, 0.82 * u, 0, 0.3 * u, pink, alpha: 0.7);
  _rr(c, 0.82 * u, 0, 0.07 * u, 0.2 * u, 0.02 * u, 0xFFFFFFFF);
  // orbiting planets
  final pcol = [pink, cyan, gold];
  for (var i = 0; i < 3; i++) {
    final a = t * (0.5 + 0.2 * i) + i * 2.1;
    final x = math.cos(a) * 1.75 * u, y = math.sin(a) * 1.35 * u;
    final r = (0.16 + 0.04 * i) * u;
    glow(c, x, y, r * 2.4, pcol[i], alpha: 0.4);
    _dc(c, x, y, r, pcol[i]);
    _dc(c, x - r * 0.3, y - r * 0.3, r * 0.4, withAlpha(0xFFFFFFFF, 0.35));
    _oval(c, x, y, r * 3.0, r * 0.8, withAlpha(star, 0.3));
  }
  _rg(c, 0, 0, (1.95 + 0.04 * math.sin(t * 3)) * u, withAlpha(violet, 0.12 + 0.08 * ph), (0.03 + 0.01 * ph) * u);
}

/// Map 9, Orbital Dockyard: Ares Prime, a colossal humanoid mecha with a V-fin helmet, beam rifle, energy shield, thruster binders and beam sabers.
void _bossAres(Canvas c, double u, double t, double walk, int ph) {
  const white = 0xFFF2F4FA, blue = 0xFF2A5AC8, red = 0xFFD83A3A, yel = 0xFFFFD23A, dark = 0xFF2A2E3A, beam = 0xFF7AFFB0, pink = 0xFFFF6AD0;
  final step = math.sin(walk * 1.1);
  final pul = _pl(t, 2.4);
  final sb = math.sin(t * 0.8);
  final bl = sb > 0.3 ? (sb - 0.3) / 0.7 * 1.8 * u : 0.0;
  // thruster binders with flames
  for (final sy in [-1.0, 1.0]) {
    final fl = 0.7 + 0.3 * math.sin(t * 28 + sy * 2);
    final wing = [-0.5 * u, sy * 0.25 * u, -1.35 * u, sy * 0.9 * u, -1.55 * u, sy * 0.7 * u, -0.8 * u, sy * 0.2 * u];
    _pg(c, wing, _dk(white, 0.15));
    _pgs(c, wing, blue, 0.03 * u);
    _ln(c, -0.9 * u, sy * 0.35 * u, -1.35 * u, sy * 0.78 * u, red, 0.04 * u);
    _pg(c, [-0.75 * u, sy * 0.3 * u - 0.12 * u, -(1.1 + 0.6 * fl) * u, sy * 0.3 * u, -0.75 * u, sy * 0.3 * u + 0.12 * u], withAlpha(beam, 0.75));
    _pg(c, [-0.75 * u, sy * 0.3 * u - 0.06 * u, -(0.95 + 0.4 * fl) * u, sy * 0.3 * u, -0.75 * u, sy * 0.3 * u + 0.06 * u], withAlpha(0xFFFFFFFF, 0.9));
    glow(c, -0.9 * u, sy * 0.3 * u, 0.55 * u, beam, alpha: 0.6 * fl);
    _rr(c, -0.7 * u, sy * 0.3 * u, 0.25 * u, 0.3 * u, 0.06 * u, dark);
  }
  // legs
  for (final sy in [-1.0, 1.0]) {
    final off = step * sy * 0.17 * u;
    _rr(c, off - 0.05 * u, sy * 0.5 * u, 0.95 * u, 0.42 * u, 0.1 * u, white);
    _rr(c, off + 0.5 * u, sy * 0.5 * u, 0.4 * u, 0.5 * u, 0.08 * u, blue);
    _dc(c, off + 0.1 * u, sy * 0.5 * u, 0.15 * u, red);
    _ln(c, off - 0.45 * u, sy * 0.5 * u, off + 0.0, sy * 0.5 * u, yel, 0.03 * u);
  }
  // shield arm
  _ln(c, 0.1 * u, -0.85 * u, 0.9 * u, -0.85 * u, _dk(white, 0.2), 0.28 * u);
  final shield = [0.8 * u, -1.45 * u, 1.6 * u, -1.3 * u, 1.7 * u, -0.7 * u, 1.2 * u, -0.45 * u, 0.8 * u, -0.6 * u];
  _pg(c, shield, white);
  _pg(c, [0.9 * u, -1.35 * u, 1.5 * u, -1.22 * u, 1.58 * u, -0.74 * u, 1.2 * u, -0.56 * u, 0.9 * u, -0.68 * u], blue);
  _ln(c, 0.85 * u, -1.0 * u, 1.65 * u, -1.0 * u, red, 0.07 * u);
  _ln(c, 1.2 * u, -1.4 * u, 1.2 * u, -0.5 * u, yel, 0.04 * u);
  _pgs(c, shield, withAlpha(beam, 0.5 + 0.4 * pul), 0.03 * u);
  final sh = (t * 0.8) % 1.0;
  _ln(c, (0.85 + sh * 0.8) * u, -1.4 * u, (0.85 + sh * 0.8) * u, -0.55 * u, withAlpha(0xFFFFFFFF, 0.5 * (1 - sh)), 0.04 * u);
  // beam rifle arm
  _ln(c, 0.1 * u, 0.85 * u, 0.6 * u, 1.0 * u, _dk(white, 0.2), 0.28 * u);
  _ln(c, 0.6 * u, 1.0 * u, 0.95 * u, 0.78 * u, _dk(white, 0.3), 0.24 * u);
  _rr(c, 1.55 * u, 0.78 * u, 1.4 * u, 0.2 * u, 0.05 * u, dark);
  _rr(c, 1.0 * u, 0.78 * u, 0.5 * u, 0.3 * u, 0.06 * u, white);
  _ln(c, 0.8 * u, 0.7 * u, 1.2 * u, 0.7 * u, yel, 0.03 * u);
  _rg(c, 2.0 * u, 0.78 * u, 0.13 * u, blue, 0.04 * u);
  final chg = _pl(t, 3.0, 1.0);
  glow(c, 2.3 * u, 0.78 * u, (0.3 + 0.25 * chg) * u, beam, alpha: 0.5 + 0.5 * chg);
  for (var k = 0; k < 2; k++) {
    final tt = (t * 1.5 + k * 0.5) % 1.0;
    _ln(c, (2.35 + tt * 1.2) * u, 0.78 * u, (2.5 + tt * 1.2) * u, 0.78 * u, withAlpha(beam, 1 - tt), 0.06 * u);
  }
  // torso
  _rr(c, 0, 0, 1.0 * u, 1.2 * u, 0.16 * u, white);
  _rr(c, 0.28 * u, -0.3 * u, 0.22 * u, 0.28 * u, 0.04 * u, blue);
  _rr(c, 0.28 * u, 0.3 * u, 0.22 * u, 0.28 * u, 0.04 * u, blue);
  for (var i = 0; i < 3; i++) {
    _ln(c, 0.34 * u + i * 0.06 * u, -0.4 * u, 0.34 * u + i * 0.06 * u, -0.2 * u, yel, 0.02 * u);
    _ln(c, 0.34 * u + i * 0.06 * u, 0.2 * u, 0.34 * u + i * 0.06 * u, 0.4 * u, yel, 0.02 * u);
  }
  glow(c, 0.0, 0, 0.55 * u, red, alpha: 0.35 + 0.3 * pul + 0.05 * ph);
  _dc(c, 0.0, 0, 0.14 * u, red);
  _dc(c, 0.0, 0, 0.07 * u, 0xFFFFE0E0);
  _rrs(c, 0, 0, 1.0 * u, 1.2 * u, 0.16 * u, dark, 0.03 * u);
  // pauldrons, with beam sabers that flare out
  for (final sy in [-1.0, 1.0]) {
    if (bl > 0) {
      _ln(c, -0.1 * u, sy * 1.0 * u, -0.1 * u + 0.25 * u, sy * (1.0 * u + bl), withAlpha(pink, 0.9), 0.07 * u);
      _ln(c, -0.1 * u, sy * 1.0 * u, -0.1 * u + 0.25 * u, sy * (1.0 * u + bl), withAlpha(0xFFFFFFFF, 0.9), 0.025 * u);
      glow(c, -0.1 * u + 0.12 * u, sy * (1.0 * u + bl * 0.5), 0.5 * u, pink, alpha: 0.4);
    }
    _rr(c, 0.0, sy * 0.88 * u, 0.7 * u, 0.4 * u, 0.1 * u, white);
    _ln(c, -0.3 * u, sy * 0.88 * u, 0.3 * u, sy * 0.88 * u, red, 0.06 * u);
    _rrs(c, 0.0, sy * 0.88 * u, 0.7 * u, 0.4 * u, 0.1 * u, dark, 0.025 * u);
  }
  // head with the V-fin
  _dc(c, 0.68 * u, 0, 0.24 * u, white);
  _rg(c, 0.68 * u, 0, 0.24 * u, dark, 0.03 * u);
  for (final sy in [-1.0, 1.0]) {
    _pg(c, [0.78 * u, sy * 0.05 * u, 1.2 * u, sy * 0.34 * u, 1.26 * u, sy * 0.26 * u, 0.82 * u, sy * 0.0], yel);
    _dc(c, 0.9 * u, sy * 0.14 * u, 0.02 * u, dark);
  }
  glow(c, 0.82 * u, 0, 0.3 * u, beam, alpha: 0.6);
  _rr(c, 0.83 * u, 0, 0.08 * u, 0.3 * u, 0.02 * u, withAlpha(beam, 0.7 + 0.3 * pul));
  // drifting particles
  for (var k = 0; k < 10; k++) {
    final a = t * 0.4 + k * 0.63;
    final rr = (1.9 + 0.3 * math.sin(t + k)) * u;
    glow(c, math.cos(a) * rr, math.sin(a) * rr * 0.8, 0.14 * u, beam, alpha: 0.5);
    _dc(c, math.cos(a) * rr, math.sin(a) * rr * 0.8, 0.03 * u, withAlpha(0xFFFFFFFF, 0.8));
  }
  _rg(c, 0, 0, (2.0 + 0.04 * math.sin(t * 3)) * u, withAlpha(red, 0.1 + 0.08 * ph), (0.03 + 0.01 * ph) * u);
}

/// Map 10, Maneki Shrine Courtyard: Maneki Neko-Tetsu, a colossal mechanical lucky cat with a segmented tail, laser whiskers, back cannons and a waving golden paw.
void _bossCat(Canvas c, double u, double t, double walk, int ph) {
  const silver = 0xFFE6E8F0, gold = 0xFFFFC857, orange = 0xFFE8873A, ink = 0xFF2A2630, pinkc = 0xFFFF8AB8, eye = 0xFFFFE04A, cyan = 0xFF6AF0FF;
  final step = math.sin(walk * 1.1);
  final pul = _pl(t, 2.2);
  final breathe = 1.0 + 0.015 * math.sin(t * 1.6);
  // segmented tail with a glowing tip
  for (var j = 0; j <= 9; j++) {
    final f = j / 9.0;
    final x = -0.9 * u - f * 1.7 * u, y = math.sin(t * 1.8 - f * 3.0) * 0.45 * u * f;
    _dc(c, x, y, (0.14 - 0.07 * f) * u, j.isEven ? silver : gold);
    _rg(c, x, y, (0.14 - 0.07 * f) * u, ink, 0.015 * u);
    if (j == 9) glow(c, x, y, 0.35 * u, pinkc, alpha: 0.6 + 0.3 * pul);
  }
  // four paws with glowing claws
  for (final sy in [-1.0, 1.0]) {
    for (var k = 0; k < 2; k++) {
      final front = k == 0;
      final ph0 = (front ? step : -step) * sy;
      final px = (front ? 0.62 : -0.6) * u + ph0 * 0.18 * u, py = sy * (front ? 0.66 : 0.7) * u;
      _rr(c, px - 0.15 * u, py, 0.7 * u, 0.28 * u, 0.1 * u, _dk(silver, 0.25));
      _dc(c, px + 0.28 * u, py, 0.2 * u, silver);
      _dc(c, px + 0.3 * u, py, 0.09 * u, pinkc);
      for (var j = -1; j <= 1; j++) {
        _pg(c, [px + 0.42 * u, py + j * 0.09 * u - 0.02 * u, px + 0.58 * u, py + j * 0.11 * u, px + 0.42 * u, py + j * 0.09 * u + 0.02 * u], cyan);
      }
    }
  }
  // armoured body with calico plates
  c.save();
  c.scale(breathe, breathe);
  _rr(c, 0, 0, 2.0 * u, 1.05 * u, 0.5 * u, silver);
  _rr(c, -0.4 * u, -0.2 * u, 0.55 * u, 0.4 * u, 0.15 * u, orange);
  _rr(c, 0.05 * u, 0.25 * u, 0.45 * u, 0.3 * u, 0.12 * u, ink);
  _rr(c, -0.6 * u, 0.22 * u, 0.35 * u, 0.28 * u, 0.1 * u, orange);
  for (var i = 0; i < 6; i++) {
    final x = (-0.75 + i * 0.3) * u;
    _rr(c, x, 0, 0.26 * u, 0.55 * u, 0.1 * u, _dk(silver, 0.12));
    _rrs(c, x, 0, 0.26 * u, 0.55 * u, 0.1 * u, gold, 0.02 * u);
  }
  _ln(c, -0.85 * u, 0, 0.8 * u, 0, withAlpha(cyan, 0.5 + 0.4 * pul), 0.03 * u);
  _rrs(c, 0, 0, 2.0 * u, 1.05 * u, 0.5 * u, ink, 0.03 * u);
  c.restore();
  // twin back cannons
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 0.45 * u, sy * 0.3 * u, 1.1 * u, 0.16 * u, 0.04 * u, ink);
    glow(c, 1.05 * u, sy * 0.3 * u, (0.18 + 0.1 * pul) * u, cyan, alpha: 0.7);
  }
  // waving golden maneki paw
  final wv = math.sin(t * 3.0) * 0.5;
  final sx0 = 0.55 * u, sy0 = -0.62 * u;
  final wpx = sx0 + math.cos(-1.2 + wv) * 0.85 * u, wpy = sy0 + math.sin(-1.2 + wv) * 0.85 * u;
  _ln(c, sx0, sy0, wpx, wpy, gold, 0.2 * u);
  _dc(c, wpx, wpy, 0.2 * u, gold);
  _dc(c, wpx, wpy, 0.09 * u, pinkc);
  glow(c, wpx, wpy, 0.4 * u, gold, alpha: 0.4);
  // bell collar
  _ln(c, 0.8 * u, -0.5 * u, 0.8 * u, 0.5 * u, 0xFFD83A3A, 0.1 * u);
  final bell = math.sin(t * 2.4) * 0.05 * u;
  _dc(c, 0.9 * u + bell, 0, 0.1 * u, gold);
  _dc(c, 0.9 * u + bell, 0, 0.04 * u, ink);
  // head: ears, laser whiskers, almond eyes
  final hx = 1.2 * u;
  for (final sy in [-1.0, 1.0]) {
    final tw = math.sin(t * 5 + sy) > 0.95 ? 0.1 : 0.0;
    _pg(c, [hx - 0.1 * u, sy * 0.26 * u, hx - 0.28 * u, sy * (0.72 + tw) * u, hx + 0.12 * u, sy * 0.4 * u], silver);
    _pg(c, [hx - 0.08 * u, sy * 0.32 * u, hx - 0.22 * u, sy * (0.6 + tw) * u, hx + 0.06 * u, sy * 0.4 * u], pinkc);
    _pgs(c, [hx - 0.1 * u, sy * 0.26 * u, hx - 0.28 * u, sy * (0.72 + tw) * u, hx + 0.12 * u, sy * 0.4 * u], ink, 0.02 * u);
  }
  _dc(c, hx, 0, 0.46 * u, silver);
  _rg(c, hx, 0, 0.46 * u, ink, 0.03 * u);
  _dc(c, hx - 0.15 * u, 0, 0.09 * u, gold);
  _rg(c, hx - 0.15 * u, 0, 0.09 * u, 0xFFD83A3A, 0.015 * u);
  final blink = math.sin(t * 0.6) > 0.985 ? 0.2 : 1.0;
  for (final sy in [-1.0, 1.0]) {
    glow(c, hx + 0.22 * u, sy * 0.17 * u, 0.28 * u, eye, alpha: 0.5 + 0.3 * pul);
    _oval(c, hx + 0.22 * u, sy * 0.17 * u, 0.14 * u, 0.2 * u * blink, eye);
    _rr(c, hx + 0.23 * u, sy * 0.17 * u, 0.04 * u, 0.2 * u * blink, 0.02 * u, ink);
    for (var j = -1; j <= 1; j++) {
      final wl = 0.8 + 0.2 * math.sin(t * 14 + j * 2 + sy);
      _ln(c, hx + 0.3 * u, sy * 0.1 * u, hx + (0.3 + 0.9 * wl) * u, sy * (0.25 + j * 0.2 + 0.1) * u, withAlpha(j == 0 ? pinkc : cyan, 0.7), 0.015 * u);
    }
  }
  _pg(c, [hx + 0.36 * u, -0.05 * u, hx + 0.46 * u, 0.0, hx + 0.36 * u, 0.05 * u], pinkc);
  // orbiting gold coins
  for (var i = 0; i < 6; i++) {
    final a = t * 0.6 + i * 1.047;
    final x = math.cos(a) * 1.9 * u, y = math.sin(a) * 1.5 * u;
    final flip = math.cos(t * 3 + i).abs();
    glow(c, x, y, 0.22 * u, gold, alpha: 0.4);
    _oval(c, x, y, 0.2 * u * flip + 0.03 * u, 0.2 * u, gold);
    _rrs(c, x, y, 0.06 * u, 0.06 * u, 0.01 * u, 0xFF8A6A2A, 0.012 * u);
  }
  _rg(c, 0, 0, (2.0 + 0.04 * math.sin(t * 3)) * u, withAlpha(gold, 0.1 + 0.08 * ph), (0.03 + 0.01 * ph) * u);
}

// ───────────────────────── pilot mechs (Mech Loadout, index 1..6 of kMechaLoadouts) ─────────────────────────

/// Draws the pilot mech of a fighter in Mecha Onslaught (world coordinates, HP bar included).
/// [idx] is the index into kMechaLoadouts (1 gatling, 2 M60, 3 missiles, 4 rockets, 5 napalm, 6 toxic).
void drawMechaPilot(Canvas c, Fighter f, int idx, MechaLoadoutDef ld, double clock, bool cpu) {
  final r = 11.0 * ld.scale;
  final moving = f.vx * f.vx + f.vy * f.vy > 100;
  final step = moving ? math.sin(f.walkT * 1.2) : 0.0;
  c.save();
  c.translate(f.x, f.y);
  c.rotate(f.face);
  drawMechaPilotArt(c, idx, r: r, color: ld.color, accent: ld.accent, clock: clock, step: step, fire: _c01(f.fireCd * 5), flash: f.hitFlash);
  c.restore();
  final frac = f.maxHp <= 0 ? 0.0 : _c01(f.hp / f.maxHp);
  final bw = 3.0 * r;
  c.drawRect(Rect.fromLTWH(f.x - bw / 2, f.y - 2.1 * r - 6, bw, 4), fillP(0xAA000000));
  c.drawRect(Rect.fromLTWH(f.x - bw / 2, f.y - 2.1 * r - 6, bw * frac, 4), fillP(cpu ? 0xFF6AC8FF : 0xFF9CFFB0));
}

/// Canvas already translated to the mech and rotated to its facing. [r] is the mech's body radius.
void drawMechaPilotArt(Canvas c, int idx,
    {required double r, required int color, required int accent, required double clock, required double step, required double fire, required double flash}) {
  _oval(c, 0.1 * r, 0.22 * r, 3.0 * r, 2.4 * r, 0x55000000);
  switch (idx) {
    case 1:
      _pilotGatling(c, r, color, accent, clock, step, fire);
      break;
    case 2:
      _pilotM60(c, r, color, accent, clock, step, fire);
      break;
    case 3:
      _pilotMissile(c, r, color, accent, clock, step, fire);
      break;
    case 4:
      _pilotRocket(c, r, color, accent, clock, step, fire);
      break;
    case 5:
      _pilotNapalm(c, r, color, accent, clock, step, fire);
      break;
    case 7:
      _pilotHeavyMg(c, r, color, accent, clock, step, fire);
      break;
    case 8:
      _pilotGatlingHeavy(c, r, color, accent, clock, step, fire);
      break;
    case 9:
      _pilotFlame(c, r, color, accent, clock, step, fire);
      break;
    case 10:
      _pilotYamata(c, r, color, accent, clock, step, fire);
      break;
    case 11:
      _pilotRail(c, r, color, accent, clock, step, fire);
      break;
    case 12:
      _pilotSiege(c, r, color, accent, clock, step, fire);
      break;
    default:
      _pilotToxic(c, r, color, accent, clock, step, fire);
      break;
  }
  if (flash > 0) c.drawCircle(Offset.zero, r * 1.3, fillP(withAlpha(0xFFFFFFFF, flash * 2.2)));
}

void _pilotLegs(Canvas c, double r, int col, double step) {
  for (final sy in [-1.0, 1.0]) {
    final off = step * r * 0.3 * sy;
    _rr(c, off, sy * 0.62 * r, 1.5 * r, 0.62 * r, 0.2 * r, _dk(col, 0.4));
    _rr(c, off + 0.62 * r, sy * 0.62 * r, 0.5 * r, 0.7 * r, 0.14 * r, 0xFF2A2A30);
  }
}

void _pilotTorso(Canvas c, double r, int col) {
  _rr(c, 0, 0, 1.7 * r, 1.9 * r, 0.4 * r, col);
  _rr(c, 0.05 * r, 0, 1.3 * r, 1.4 * r, 0.3 * r, _lt(col, 0.12));
  _rrs(c, 0, 0, 1.7 * r, 1.9 * r, 0.4 * r, 0xFF14141A, 0.09 * r);
}

void _pilotCockpit(Canvas c, double r, int acc) {
  _dc(c, 0.1 * r, 0, 0.42 * r, 0xFF14141A);
  _dc(c, 0.1 * r, 0, 0.34 * r, withAlpha(acc, 0.55));
  _dc(c, 0.04 * r, -0.08 * r, 0.1 * r, withAlpha(0xFFFFFFFF, 0.5));
}

/// 1: Raiu Gatling Mech: twin spinning gatlings, a feed drum and arcing lightning.
void _pilotGatling(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  _pilotLegs(c, r, col, step);
  _dc(c, -0.95 * r, 0, 0.48 * r, 0xFF2A2A34);
  _rg(c, -0.95 * r, 0, 0.48 * r, acc, 0.06 * r);
  for (var i = 0; i < 4; i++) {
    final a = clock * 2 + i * kPi / 2;
    _ln(c, -0.95 * r + math.cos(a) * 0.1 * r, math.sin(a) * 0.1 * r, -0.95 * r + math.cos(a) * 0.4 * r, math.sin(a) * 0.4 * r, 0xFF5A5A66, 0.05 * r);
  }
  for (final sy in [-1.0, 1.0]) {
    for (var k = 0; k < 4; k++) {
      final tt = (clock * 2.4 + k * 0.25) % 1.0;
      _dc(c, (-0.8 + tt * 1.5) * r, sy * (0.3 + tt * 0.75) * r, 0.06 * r, withAlpha(0xFFFFD36A, 0.9));
    }
  }
  _pilotTorso(c, r, col);
  for (final sy in [-1.0, 1.0]) {
    final gy = sy * 1.05 * r;
    _dc(c, 0, gy, 0.52 * r, _lt(col, 0.2));
    _rg(c, 0, gy, 0.52 * r, acc, 0.07 * r);
    _rr(c, 0.85 * r, gy, 1.0 * r, 0.5 * r, 0.1 * r, 0xFF3A3A44);
    for (var i = 0; i < 3; i++) {
      final oy = math.sin(clock * 14 + i * 2.094 + (sy > 0 ? 0.0 : 1.0)) * 0.15 * r;
      _ln(c, 1.3 * r, gy + oy, 2.5 * r, gy + oy, 0xFFB8BEC8, 0.09 * r);
    }
    _rg(c, 2.5 * r, gy, 0.22 * r, 0xFF5A5A66, 0.05 * r);
    if (fire > 0) glow(c, 2.65 * r, gy, 0.7 * r, 0xFFFFD36A, alpha: 0.5 + 0.5 * fire);
  }
  if (math.sin(clock * 20) > -0.2) {
    final j = math.sin(clock * 40) * 0.14 * r;
    _wire(c, [0.05 * r, -0.9 * r, 0.3 * r + j, -0.4 * r, -0.05 * r - j, 0.0, 0.3 * r + j, 0.4 * r, 0.05 * r, 0.9 * r], withAlpha(0xFFBFE8FF, 0.85), 0.05 * r);
  }
  _pilotCockpit(c, r, acc);
}

/// 2: Arashi M60 Mech: a long belt-fed gun, an ammo box with a moving belt, camo patches and wind swirls.
void _pilotM60(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  _pilotLegs(c, r, col, step);
  _pilotTorso(c, r, col);
  _dc(c, -0.3 * r, -0.45 * r, 0.28 * r, _dk(col, 0.3));
  _dc(c, 0.35 * r, 0.3 * r, 0.22 * r, _dk(col, 0.25));
  _dc(c, -0.1 * r, 0.5 * r, 0.18 * r, _lt(col, 0.18));
  _dc(c, 0.45 * r, -0.5 * r, 0.16 * r, _lt(col, 0.1));
  // vented left shoulder
  _rr(c, 0, -1.05 * r, 1.0 * r, 0.7 * r, 0.18 * r, _lt(col, 0.15));
  for (var i = 0; i < 4; i++) {
    _ln(c, (-0.3 + i * 0.2) * r, -1.25 * r, (-0.3 + i * 0.2) * r, -0.85 * r, _dk(col, 0.5), 0.05 * r);
  }
  // heavy gun on the right arm
  _dc(c, 0, 0.95 * r, 0.5 * r, _lt(col, 0.2));
  _rg(c, 0, 0.95 * r, 0.5 * r, acc, 0.06 * r);
  _rr(c, 1.55 * r, 0.95 * r, 2.2 * r, 0.26 * r, 0.05 * r, 0xFF3A3A44);
  _rr(c, 1.3 * r, 0.95 * r, 1.1 * r, 0.42 * r, 0.06 * r, 0xFF4A4A54);
  for (var i = 0; i < 4; i++) {
    _dc(c, (0.95 + 0.22 * i) * r, 0.95 * r, 0.05 * r, 0xFF14141A);
  }
  _rr(c, 2.7 * r, 0.95 * r, 0.3 * r, 0.36 * r, 0.05 * r, 0xFFB8BEC8);
  _rr(c, 0.35 * r, 1.5 * r, 0.8 * r, 0.5 * r, 0.1 * r, 0xFF5A6A3A);
  for (var k = 0; k < 6; k++) {
    final tt = (clock * 3 + k / 6) % 1.0;
    _dc(c, (0.45 + tt * 0.45) * r, (1.3 - tt * 0.25) * r, 0.045 * r, 0xFFFFD08A);
  }
  if (fire > 0) glow(c, 3.0 * r, 0.95 * r, 0.8 * r, 0xFFFFD08A, alpha: 0.5 + 0.5 * fire);
  // storm swirls
  for (var i = 0; i < 3; i++) {
    _ac(c, 0, 0, 1.5 * r, clock * 2 + i * 2.094, 0.9, withAlpha(0xFFBFF0FF, 0.45), 0.05 * r);
  }
  _pilotCockpit(c, r, acc);
}

/// 3: Tsubame Missile Mech: swept swallow wings, shoulder missile pods with glowing noses and a beak canopy.
void _pilotMissile(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  final flap = math.sin(clock * 5) * 0.12 * r + step * 0.18 * r;
  for (final sy in [-1.0, 1.0]) {
    final wing = [-0.1 * r, sy * 0.7 * r, -1.7 * r, sy * (2.0 * r + flap), -1.2 * r, sy * 0.9 * r];
    _pg(c, wing, _lt(col, 0.2));
    _pgs(c, wing, acc, 0.06 * r);
    for (var i = 1; i <= 3; i++) {
      _ln(c, -0.2 * r - 0.35 * r * i, sy * (0.8 * r + 0.3 * r * i), -0.6 * r - 0.35 * r * i, sy * (0.95 * r + 0.1 * r * i), _dk(col, 0.35), 0.04 * r);
    }
    glow(c, -1.2 * r, sy * 0.5 * r, 0.6 * r, acc, alpha: 0.5 + 0.3 * math.sin(clock * 12 + sy));
  }
  _pilotLegs(c, r, col, step);
  _pilotTorso(c, r, col);
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 0.5 * r, sy * 1.15 * r, 1.5 * r, 0.62 * r, 0.1 * r, 0xFF3A3A44);
    _rrs(c, 0.5 * r, sy * 1.15 * r, 1.5 * r, 0.62 * r, 0.1 * r, acc, 0.04 * r);
    for (var i = 0; i < 3; i++) {
      final ty = sy * 1.15 * r + (i - 1) * 0.18 * r;
      _pg(c, [1.25 * r, ty - 0.06 * r, 1.55 * r, ty, 1.25 * r, ty + 0.06 * r], acc);
      glow(c, 1.55 * r, ty, 0.16 * r, acc, alpha: fire > 0 ? 0.9 : 0.4);
    }
  }
  final beak = [0.85 * r, -0.35 * r, 1.7 * r, 0.0, 0.85 * r, 0.35 * r];
  _pg(c, beak, mixColor(col, acc, 0.45));
  _pgs(c, beak, 0xFF14141A, 0.05 * r);
  _ln(c, 0.9 * r, 0.0, 1.6 * r, 0.0, withAlpha(acc, 0.9), 0.05 * r);
  _pilotCockpit(c, r, acc);
}

/// 4: Hotaru Rocket Mech: twin rocket tubes and a pulsing firefly lantern with orbiting sparks.
void _pilotRocket(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  final pulse = _pl(clock, 4);
  glow(c, -1.1 * r, 0, 1.0 * r, acc, alpha: 0.4 + 0.4 * pulse);
  _oval(c, -1.05 * r, 0, 1.0 * r, 1.15 * r, _dk(col, 0.3));
  for (var i = 0; i < 3; i++) {
    _ln(c, (-1.35 + i * 0.28) * r, -0.45 * r, (-1.35 + i * 0.28) * r, 0.45 * r, _dk(col, 0.55), 0.04 * r);
  }
  _dc(c, -1.15 * r, 0, 0.35 * r, withAlpha(0xFFFFE08A, 0.6 + 0.4 * pulse));
  _pilotLegs(c, r, col, step);
  _pilotTorso(c, r, col);
  for (final sy in [-1.0, 1.0]) {
    _pg(c, [-0.3 * r, sy * 0.75 * r, -0.8 * r, sy * 0.5 * r, -0.3 * r, sy * 1.25 * r], _dk(col, 0.3));
    _rr(c, 1.0 * r, sy * 1.0 * r, 2.6 * r, 0.55 * r, 0.12 * r, 0xFF4A4A54);
    for (var i = 0; i < 3; i++) {
      _rr(c, (0.1 + 0.8 * i) * r, sy * 1.0 * r, 0.12 * r, 0.62 * r, 0.03 * r, acc);
    }
    _dc(c, 2.3 * r, sy * 1.0 * r, 0.24 * r, 0xFF14141A);
    _rg(c, 2.3 * r, sy * 1.0 * r, 0.24 * r, 0xFF6A6A74, 0.04 * r);
    if (fire > 0) glow(c, 2.45 * r, sy * 1.0 * r, 0.7 * r, acc, alpha: 0.5 + 0.5 * fire);
  }
  for (var i = 0; i < 5; i++) {
    final a = clock * 0.8 + i * 1.26;
    final rr = (1.6 + 0.2 * math.sin(clock * 1.5 + i)) * r;
    final fx = math.cos(a) * rr, fy = math.sin(a) * rr * 0.85;
    glow(c, fx, fy, 0.22 * r, 0xFFFFE08A, alpha: 0.5 + 0.4 * _pl(clock, 6, i * 1.3));
    _dc(c, fx, fy, 0.05 * r, 0xFFFFF4C0);
  }
  _pilotCockpit(c, r, acc);
}

/// 5: Gouka Napalm Mech: oni horns, red fuel tanks with vent flames, a flared nozzle with a pilot flame and glowing heat fins.
void _pilotNapalm(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  _pilotLegs(c, r, col, step);
  for (final sy in [-1.0, 1.0]) {
    _rr(c, -0.95 * r, sy * 0.55 * r, 0.95 * r, 0.6 * r, 0.22 * r, 0xFFC8442A);
    _rr(c, -0.95 * r, sy * 0.55 * r, 0.14 * r, 0.66 * r, 0.03 * r, 0xFF5A1A12);
    _dc(c, -0.65 * r, sy * 0.55 * r, 0.12 * r, 0xFF3A3A44);
    final vf = 0.6 + 0.4 * math.sin(clock * 13 + sy);
    _pg(c, [-1.4 * r, sy * 0.55 * r - 0.08 * r, (-1.4 - 0.3 * vf) * r, sy * 0.55 * r, -1.4 * r, sy * 0.55 * r + 0.08 * r], withAlpha(acc, 0.85));
  }
  _ln(c, -0.6 * r, 0.55 * r, 0.5 * r, 0.85 * r, 0xFF3A3A44, 0.08 * r);
  _pilotTorso(c, r, col);
  // heat-sink fins on the left arm
  _rr(c, 0.2 * r, -1.05 * r, 1.1 * r, 0.6 * r, 0.14 * r, _dk(col, 0.25));
  for (var i = 0; i < 4; i++) {
    _ln(c, (-0.15 + i * 0.25) * r, -1.25 * r, (-0.15 + i * 0.25) * r, -0.85 * r, withAlpha(acc, 0.4 + 0.5 * _pl(clock, 3, i * 0.8)), 0.06 * r);
  }
  // nozzle on the right arm
  _rr(c, 1.2 * r, 0.85 * r, 1.6 * r, 0.34 * r, 0.08 * r, 0xFF3A3A44);
  _pg(c, [1.95 * r, 0.85 * r - 0.17 * r, 2.45 * r, 0.85 * r - 0.38 * r, 2.45 * r, 0.85 * r + 0.38 * r, 1.95 * r, 0.85 * r + 0.17 * r], 0xFF5A3A2A);
  final ff = 0.55 + 0.45 * math.sin(clock * 14);
  final fs = fire > 0 ? 1.0 : 0.45;
  final tip = 2.45 * r + (0.6 + 0.8 * fs) * r * ff;
  _pg(c, [2.45 * r, 0.85 * r - 0.28 * r, tip, 0.85 * r, 2.45 * r, 0.85 * r + 0.28 * r], withAlpha(acc, 0.9));
  _pg(c, [2.45 * r, 0.85 * r - 0.14 * r, 2.45 * r + (tip - 2.45 * r) * 0.6, 0.85 * r, 2.45 * r, 0.85 * r + 0.14 * r], withAlpha(0xFFFFE08A, 0.95));
  glow(c, 2.6 * r, 0.85 * r, (0.5 + 0.4 * fs) * r, acc, alpha: 0.5 + 0.4 * fs);
  // oni horns and glowing eyes
  for (final sy in [-1.0, 1.0]) {
    _wire(c, [0.7 * r, sy * 0.3 * r, 1.2 * r, sy * 0.6 * r, 1.6 * r, sy * 0.5 * r], 0xFFEDE0C8, 0.13 * r);
  }
  _pilotCockpit(c, r, acc);
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 0.85 * r, sy * 0.2 * r, 0.2 * r, 0.07 * r, 0.02 * r, withAlpha(0xFFFFE08A, 0.85));
  }
}

/// 6: Doku-Iki Toxic Mech: a plague-doctor beak mask, bubbling toxin tanks, a wide spray nozzle and trailing green fumes.
void _pilotToxic(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  // trailing fumes
  for (var k = 0; k < 5; k++) {
    final tt = (clock * 0.5 + k * 0.2) % 1.0;
    _dc(c, -0.9 * r - tt * 1.8 * r, math.sin(k * 2.0 + clock) * 0.4 * r * tt, (0.25 + 0.45 * tt) * r, withAlpha(acc, 0.3 * (1 - tt)));
  }
  _pilotLegs(c, r, col, step);
  // bubbling toxin tanks
  for (final sy in [-1.0, 1.0]) {
    _rr(c, -0.95 * r, sy * 0.55 * r, 0.95 * r, 0.6 * r, 0.22 * r, 0xFF6AB83A);
    _rrs(c, -0.95 * r, sy * 0.55 * r, 0.95 * r, 0.6 * r, 0.22 * r, 0xFF14141A, 0.05 * r);
    for (var k = 0; k < 4; k++) {
      final tt = (clock * 0.9 + k * 0.27 + (sy > 0 ? 0.0 : 0.13)) % 1.0;
      _dc(c, (-1.3 + tt * 0.6) * r, sy * (0.55 + math.sin(k * 3.0 + clock * 2) * 0.12) * r, 0.07 * r, withAlpha(0xFFE0FFA0, 0.8));
    }
  }
  _pilotTorso(c, r, col);
  // hazard stripes on the torso
  for (var i = 0; i < 4; i++) {
    final x0 = -0.6 * r + i * 0.3 * r;
    _pg(c, [x0, 0.55 * r, x0 + 0.15 * r, 0.55 * r, x0 + 0.3 * r, 0.8 * r, x0 + 0.15 * r, 0.8 * r], i.isEven ? 0xFFFFC21A : 0xFF1A1A1A);
  }
  // wide spray nozzle on the right arm
  _rr(c, 1.1 * r, 0.85 * r, 1.4 * r, 0.34 * r, 0.08 * r, 0xFF3A5A2A);
  _pg(c, [1.8 * r, 0.85 * r - 0.17 * r, 2.4 * r, 0.85 * r - 0.5 * r, 2.4 * r, 0.85 * r + 0.5 * r, 1.8 * r, 0.85 * r + 0.17 * r], 0xFF3A5A2A);
  glow(c, 2.5 * r, 0.85 * r, 0.75 * r, acc, alpha: 0.4 + 0.3 * math.sin(clock * 10) * 0.5 + (fire > 0 ? 0.3 * fire : 0.0));
  for (var k = 0; k < 3; k++) {
    final tt = (clock * 1.5 + k / 3) % 1.0;
    _dc(c, (2.4 + tt * 0.9) * r, 0.85 * r + (k - 1) * 0.3 * r * tt, (0.1 + 0.2 * tt) * r, withAlpha(acc, 0.5 * (1 - tt)));
  }
  _dc(c, 0.1 * r, 0, 0.42 * r, 0xFF14141A);
  _dc(c, 0.1 * r, 0, 0.34 * r, withAlpha(acc, 0.45));
  // plague-doctor beak mask
  final beak = [0.7 * r, -0.25 * r, 1.9 * r, 0.0, 0.7 * r, 0.25 * r];
  _pg(c, beak, 0xFFD8C8A8);
  _pgs(c, beak, 0xFF14141A, 0.05 * r);
  _ln(c, 0.8 * r, 0.0, 1.7 * r, 0.0, 0xFFB8A888, 0.04 * r);
  for (final sy in [-1.0, 1.0]) {
    _dc(c, 0.8 * r, sy * 0.28 * r, 0.14 * r, 0xFF14141A);
    _dc(c, 0.8 * r, sy * 0.28 * r, 0.1 * r, withAlpha(acc, 0.7 + 0.3 * _pl(clock, 5, sy)));
  }
}

// ───────────────────────── Mecha Onslaught: three small-map bosses (design 11..13) ─────────────────────────

/// 11: Kani-Tetsu Crab Walker. Eight jointed legs, two snapping pincers, stalk eyes and a glowing furnace core.
void _bossCrab(Canvas c, double u, double t, double walk, int ph) {
  const shell = 0xFFD0603A, dark = 0xFF2A1A1A, steel = 0xFF8A8A94, fire = 0xFFFFC04A;
  final step = math.sin(walk * 1.1);
  final pul = _pl(t, 2.4);
  // eight legs (four per side), alternating steps
  for (final sy in [-1.0, 1.0]) {
    for (var k = 0; k < 4; k++) {
      final sw = math.sin(walk * 1.1 + k * 1.6 + (sy > 0 ? 0.0 : 3.1)) * 0.16 * u;
      final bx = (0.55 - k * 0.38) * u, by = sy * 0.62 * u;
      final kx = bx + (k < 2 ? 0.25 : -0.25) * u + sw, ky = by + sy * 0.55 * u;
      final fx = kx + (k < 2 ? 0.3 : -0.3) * u + sw, fy = ky + sy * 0.4 * u;
      _ln(c, bx, by, kx, ky, dark, 0.2 * u);
      _ln(c, kx, ky, fx, fy, steel, 0.15 * u);
      _dc(c, kx, ky, 0.12 * u, shell);
      _dc(c, fx, fy, 0.08 * u, dark);
    }
  }
  // two big pincers: upper arm, forearm, snapping claw
  final snap = (math.sin(t * 2.6) * 0.5 + 0.5) * 0.45;
  for (final sy in [-1.0, 1.0]) {
    final ax = 0.8 * u, ay = sy * 0.6 * u;
    final ex = 1.45 * u + step * 0.05 * u, ey = sy * 0.95 * u;
    _ln(c, ax, ay, ex, ey, dark, 0.26 * u);
    _ln(c, ax, ay, ex, ey, shell, 0.18 * u);
    _dc(c, ex, ey, 0.17 * u, steel);
    for (final sg in [-1.0, 1.0]) {
      final a = -sy * 0.3 + sg * (0.2 + snap) * sy.sign;
      final tx = ex + math.cos(a) * 0.75 * u, ty = ey + math.sin(a) * 0.75 * u + sg * 0.08 * u;
      _pg(c, [ex, ey - 0.12 * u * sg, tx, ty, ex + 0.2 * u, ey + 0.12 * u * sg], sg > 0 ? shell : _dk(shell, 0.2));
    }
  }
  // shell
  _oval(c, 0, 0, 2.0 * u, 1.55 * u, dark);
  _oval(c, 0, 0, 1.88 * u, 1.43 * u, shell);
  for (var i = 0; i < 5; i++) {
    final x = (-0.6 + i * 0.3) * u;
    _rr(c, x, 0, 0.18 * u, 1.0 * u, 0.06 * u, _dk(shell, 0.18));
  }
  _rg(c, 0, 0, 0.6 * u, dark, 0.05 * u);
  // furnace core and top cannon
  _dc(c, -0.1 * u, 0, 0.36 * u, dark);
  _dc(c, -0.1 * u, 0, 0.28 * u, withAlpha(fire, 0.7 + 0.3 * pul));
  glow(c, -0.1 * u, 0, 0.7 * u, fire, alpha: 0.35 + 0.25 * pul);
  _rr(c, 0.55 * u, 0, 0.7 * u, 0.22 * u, 0.06 * u, steel);
  _dc(c, 0.95 * u, 0, 0.09 * u, withAlpha(fire, 0.6 + 0.4 * pul));
  // stalk eyes
  for (final sy in [-1.0, 1.0]) {
    _ln(c, 0.85 * u, sy * 0.28 * u, 1.05 * u, sy * 0.36 * u, dark, 0.07 * u);
    _dc(c, 1.07 * u, sy * 0.37 * u, 0.1 * u, 0xFFFF4A3A);
    glow(c, 1.07 * u, sy * 0.37 * u, 0.22 * u, 0xFFFF6A4A, alpha: 0.7);
  }
}

/// 12: Jorogumo Spider Walker. Eight long legs, a lantern-lit abdomen with a web pattern, six eyes and glowing fangs.
void _bossSpider(Canvas c, double u, double t, double walk, int ph) {
  const body = 0xFF7A3AA8, dark = 0xFF1E1426, lantern = 0xFFFFB84A, eye = 0xFFFF4AC8;
  final pul = _pl(t, 2.0);
  for (final sy in [-1.0, 1.0]) {
    for (var k = 0; k < 4; k++) {
      final sw = math.sin(walk * 1.3 + k * 1.2 + (sy > 0 ? 0.0 : 1.6)) * 0.14 * u;
      final fan = (k - 1.5) * 0.52;
      final bx = (0.5 - k * 0.22) * u, by = sy * 0.3 * u;
      final kx = bx + math.sin(fan) * 0.9 * u + sw, ky = by + sy * (0.75 + 0.15 * math.cos(fan)) * u;
      final fx = kx + math.sin(fan) * 0.7 * u + sw, fy = ky + sy * 0.9 * u;
      _ln(c, bx, by, kx, ky, dark, 0.14 * u);
      _ln(c, kx, ky, fx, fy, dark, 0.1 * u);
      _ln(c, bx, by, kx, ky, _lt(body, 0.1), 0.07 * u);
      _dc(c, kx, ky, 0.09 * u, body);
      _dc(c, fx, fy, 0.05 * u, lantern);
    }
  }
  // abdomen with web pattern and lantern spots
  _oval(c, -0.85 * u, 0, 1.5 * u, 1.3 * u, dark);
  _oval(c, -0.85 * u, 0, 1.38 * u, 1.18 * u, body);
  for (var i = 0; i < 6; i++) {
    final a = i * kTau / 6;
    _ln(c, -0.85 * u, 0, -0.85 * u + math.cos(a) * 0.62 * u, math.sin(a) * 0.54 * u, withAlpha(0xFFE8D0FF, 0.45), 0.02 * u);
  }
  _rg(c, -0.85 * u, 0, 0.3 * u, withAlpha(0xFFE8D0FF, 0.45), 0.02 * u);
  _rg(c, -0.85 * u, 0, 0.5 * u, withAlpha(0xFFE8D0FF, 0.35), 0.02 * u);
  for (var i = 0; i < 5; i++) {
    final a = i * kTau / 5 + 0.4;
    final px = -0.85 * u + math.cos(a) * 0.45 * u, py = math.sin(a) * 0.4 * u;
    _dc(c, px, py, 0.07 * u, lantern);
    glow(c, px, py, 0.2 * u, lantern, alpha: 0.35 + 0.3 * pul);
  }
  // head, eyes, fangs, front plasma pod
  _oval(c, 0.4 * u, 0, 0.95 * u, 0.85 * u, dark);
  _oval(c, 0.4 * u, 0, 0.85 * u, 0.75 * u, _lt(body, 0.08));
  for (var i = 0; i < 6; i++) {
    final ex = (0.62 + (i % 2) * 0.1) * u, ey = (-0.22 + (i ~/ 2) * 0.22) * u + (i % 2 == 0 ? -0.04 : 0.04) * u;
    _dc(c, ex, ey, 0.06 * u, eye);
    glow(c, ex, ey, 0.13 * u, eye, alpha: 0.7);
  }
  for (final sy in [-1.0, 1.0]) {
    _pg(c, [0.82 * u, sy * 0.14 * u, 1.4 * u, sy * 0.1 * u, 0.86 * u, sy * 0.3 * u], 0xFFE8E0F0);
    glow(c, 1.38 * u, sy * 0.1 * u, 0.16 * u, eye, alpha: 0.5 + 0.3 * pul);
  }
}

/// 13: Mogura Drill Behemoth. A treaded body, side shovels and a huge spinning drill, with headlamps and flying rock.
void _bossMole(Canvas c, double u, double t, double walk, int ph) {
  const hull = 0xFF9A8A6A, dark = 0xFF3A3024, steel = 0xFFB8B8C4, lamp = 0xFFFFD35A;
  final pul = _pl(t, 3.0);
  // treads
  for (final sy in [-1.0, 1.0]) {
    _rr(c, -0.1 * u, sy * 0.72 * u, 2.2 * u, 0.55 * u, 0.14 * u, dark);
    for (var i = 0; i < 11; i++) {
      final x = ((-1.0 + i * 0.2) * u + (walk * 0.35 * u) % (0.2 * u));
      if (x > 1.0 * u) continue;
      _ln(c, x, sy * 0.72 * u - 0.22 * u, x, sy * 0.72 * u + 0.22 * u, withAlpha(0xFF8A7A5A, 0.8), 0.035 * u);
    }
  }
  // exhaust smoke
  for (var k = 0; k < 4; k++) {
    final tt = (t * 0.6 + k * 0.25) % 1.0;
    _dc(c, -1.0 * u - tt * 0.9 * u, (k - 1.5) * 0.12 * u * tt, (0.1 + 0.25 * tt) * u, withAlpha(0xFF3A3A3A, 0.45 * (1 - tt)));
  }
  // hull and plating
  _rr(c, 0, 0, 2.0 * u, 1.25 * u, 0.3 * u, dark);
  _rr(c, 0, 0, 1.9 * u, 1.15 * u, 0.26 * u, hull);
  for (var i = 0; i < 4; i++) {
    _rr(c, (-0.6 + i * 0.4) * u, 0, 0.3 * u, 0.9 * u, 0.06 * u, _dk(hull, 0.15));
  }
  _rrs(c, 0, 0, 1.9 * u, 1.15 * u, 0.26 * u, dark, 0.04 * u);
  _dc(c, -0.3 * u, 0, 0.3 * u, dark);
  _dc(c, -0.3 * u, 0, 0.22 * u, withAlpha(lamp, 0.6 + 0.3 * pul));
  // side shovels
  for (final sy in [-1.0, 1.0]) {
    _pg(c, [0.5 * u, sy * 0.55 * u, 1.3 * u, sy * 0.95 * u, 1.25 * u, sy * 0.55 * u], steel);
    _pgs(c, [0.5 * u, sy * 0.55 * u, 1.3 * u, sy * 0.95 * u, 1.25 * u, sy * 0.55 * u], dark, 0.03 * u);
  }
  // drill: cone with spinning spiral bands
  final cone = [0.95 * u, -0.5 * u, 2.5 * u, 0.0, 0.95 * u, 0.5 * u];
  _pg(c, cone, _dk(steel, 0.1));
  for (var i = 0; i < 6; i++) {
    final f = ((i / 6.0) + t * 1.4) % 1.0;
    final x = (0.95 + f * 1.45) * u;
    final hw = (0.5 * (1 - f)) * u;
    _ln(c, x, -hw, x + 0.12 * u, hw, withAlpha(0xFF3A3A44, 0.85), 0.07 * u);
  }
  _pgs(c, cone, dark, 0.05 * u);
  glow(c, 2.5 * u, 0, 0.35 * u, lamp, alpha: 0.4 + 0.3 * pul);
  // headlamps
  for (final sy in [-1.0, 1.0]) {
    _dc(c, 0.9 * u, sy * 0.52 * u, 0.09 * u, lamp);
    glow(c, 0.9 * u, sy * 0.52 * u, 0.3 * u, lamp, alpha: 0.5);
  }
  // flying rock chips
  for (var k = 0; k < 5; k++) {
    final tt = (t * 1.8 + k * 0.2) % 1.0;
    _dc(c, (2.2 + tt * 0.7) * u, math.sin(k * 2.3 + t * 3) * 0.5 * u * tt, 0.06 * u, withAlpha(0xFF8A7A5A, 1 - tt));
  }
}

// ───────────────────────── Mecha Onslaught: six heavier pilot mechs (index 7..12 of kMechaLoadouts) ─────────────────────────

/// 7: Kongo Heavy MG Mech: twin heavy machine guns with muzzle brakes and ammo belts.
void _pilotHeavyMg(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  _pilotLegs(c, r, col, step);
  _pilotTorso(c, r, col);
  for (final sy in [-1.0, 1.0]) {
    // ammo belt from a box on the back to the gun
    _rr(c, -0.9 * r, sy * 0.8 * r, 0.7 * r, 0.5 * r, 0.1 * r, 0xFF3A3A42);
    for (var k = 0; k < 6; k++) {
      _rr(c, (-0.6 + k * 0.28) * r, sy * (0.8 + 0.02 * k) * r, 0.16 * r, 0.1 * r, 0.02 * r, acc);
    }
    final kick = fire * 0.12 * r * (math.sin(clock * 40) > 0 ? 1 : 0.4);
    _rr(c, 1.2 * r - kick, sy * 0.85 * r, 1.9 * r, 0.3 * r, 0.06 * r, 0xFF5A5A64);
    _rr(c, 1.0 * r - kick, sy * 0.85 * r, 0.8 * r, 0.44 * r, 0.08 * r, _dk(col, 0.2));
    _rr(c, 2.18 * r - kick, sy * 0.85 * r, 0.3 * r, 0.5 * r, 0.04 * r, 0xFF2A2A30);
    if (fire > 0.2) glow(c, 2.5 * r - kick, sy * 0.85 * r, (0.5 + 0.4 * fire) * r, 0xFFFFD08A, alpha: 0.8);
  }
  _pilotCockpit(c, r, acc);
}

/// 8: Tengoku Gatling Mech: one huge six-barrel rotary cannon with crackling arcs.
void _pilotGatlingHeavy(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  _pilotLegs(c, r, col, step);
  _pilotTorso(c, r, col);
  final spin = clock * (6 + fire * 26);
  _rr(c, 1.05 * r, 0.0, 1.0 * r, 1.1 * r, 0.2 * r, 0xFF3A3A46);
  for (var k = 0; k < 6; k++) {
    final a = spin + k * kTau / 6;
    final by = math.sin(a) * 0.42 * r;
    _rr(c, 2.0 * r, by, 1.9 * r, 0.16 * r, 0.04 * r, k.isEven ? 0xFF6A6A78 : 0xFF4A4A58);
  }
  _rg(c, 2.9 * r, 0, 0.5 * r, 0xFF2A2A34, 0.07 * r);
  if (fire > 0.1) glow(c, 3.0 * r, 0, (0.5 + 0.5 * fire) * r, acc, alpha: 0.85);
  for (var k = 0; k < 3; k++) {
    final a = clock * 14 + k * 2.1;
    _ln(c, 0.6 * r, 0, 0.6 * r + math.cos(a) * 0.8 * r, math.sin(a) * 0.8 * r, withAlpha(acc, 0.7), 0.05 * r);
  }
  _pilotCockpit(c, r, acc);
}

/// 9: Amaterasu Wrath Mech: twin flame nozzles, fuel tanks and a sun emblem.
void _pilotFlame(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  _pilotLegs(c, r, col, step);
  for (final sy in [-1.0, 1.0]) {
    _rr(c, -0.95 * r, sy * 0.55 * r, 1.0 * r, 0.6 * r, 0.24 * r, 0xFFB8432A);
    _rrs(c, -0.95 * r, sy * 0.55 * r, 1.0 * r, 0.6 * r, 0.24 * r, 0xFF14141A, 0.05 * r);
    glow(c, -1.45 * r, sy * 0.55 * r, 0.35 * r, acc, alpha: 0.4 + 0.2 * math.sin(clock * 5 + sy));
  }
  _pilotTorso(c, r, col);
  // sun emblem
  _dc(c, -0.3 * r, 0, 0.3 * r, 0xFFFFE08A);
  for (var k = 0; k < 8; k++) {
    final a = k * kTau / 8 + clock * 0.6;
    _ln(c, -0.3 * r + math.cos(a) * 0.36 * r, math.sin(a) * 0.36 * r, -0.3 * r + math.cos(a) * 0.52 * r, math.sin(a) * 0.52 * r, 0xFFFFE08A, 0.06 * r);
  }
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 1.3 * r, sy * 0.85 * r, 1.3 * r, 0.3 * r, 0.08 * r, 0xFF5A3A2A);
    _pg(c, [1.9 * r, sy * 0.85 * r - 0.16 * r, 2.3 * r, sy * 0.85 * r - 0.3 * r, 2.3 * r, sy * 0.85 * r + 0.3 * r, 1.9 * r, sy * 0.85 * r + 0.16 * r], 0xFF3A2A22);
    final len = 0.6 + 1.5 * fire;
    for (var k = 0; k < 4; k++) {
      final tt = (clock * 3 + k * 0.25 + sy * 0.1) % 1.0;
      _dc(c, 2.4 * r + tt * len * r, sy * 0.85 * r + math.sin(k * 3.0 + clock * 9) * 0.12 * r * tt, (0.12 + 0.3 * tt) * r, withAlpha(tt < 0.5 ? 0xFFFFD35A : 0xFFFF6A1A, 0.85 * (1 - tt)));
    }
    glow(c, 2.4 * r, sy * 0.85 * r, 0.4 * r + 0.4 * r * fire, acc, alpha: 0.6);
  }
  _pilotCockpit(c, r, acc);
}

/// 10: Yamata Pestilence Mech: four hissing toxic serpent-nozzles fanned out in front.
void _pilotYamata(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  for (var k = 0; k < 4; k++) {
    final tt = (clock * 0.5 + k * 0.25) % 1.0;
    _dc(c, -0.9 * r - tt * 1.6 * r, math.sin(k * 2.0 + clock) * 0.4 * r * tt, (0.2 + 0.4 * tt) * r, withAlpha(acc, 0.28 * (1 - tt)));
  }
  _pilotLegs(c, r, col, step);
  _rr(c, -0.95 * r, 0, 0.9 * r, 1.5 * r, 0.25 * r, 0xFF5AA83A);
  _rrs(c, -0.95 * r, 0, 0.9 * r, 1.5 * r, 0.25 * r, 0xFF14141A, 0.05 * r);
  _pilotTorso(c, r, col);
  for (var k = 0; k < 4; k++) {
    final fan = (k - 1.5) * 0.5;
    final sway = math.sin(clock * 2.2 + k * 1.3) * 0.12;
    var px = 0.7 * r, py = (k - 1.5) * 0.4 * r;
    for (var j = 0; j < 5; j++) {
      final nx = px + math.cos(fan * 0.6 + sway) * 0.42 * r, ny = py + math.sin(fan * 0.9 + sway) * 0.42 * r;
      _ln(c, px, py, nx, ny, 0xFF2E5A24, 0.2 * r - j * 0.02 * r);
      _ln(c, px, py, nx, ny, 0xFF6AB83A, 0.12 * r - j * 0.012 * r);
      px = nx;
      py = ny;
    }
    _dc(c, px, py, 0.17 * r, 0xFF2E5A24);
    _dc(c, px + 0.07 * r, py, 0.08 * r, acc);
    glow(c, px + 0.1 * r, py, (0.3 + 0.35 * fire) * r, acc, alpha: 0.55 + 0.3 * fire);
    if (fire > 0.1) {
      for (var j = 0; j < 3; j++) {
        final tt = (clock * 2 + j / 3 + k * 0.1) % 1.0;
        _dc(c, px + tt * 1.1 * r, py + math.sin(j * 3.0 + clock * 6) * 0.2 * r * tt, (0.08 + 0.2 * tt) * r, withAlpha(acc, 0.55 * (1 - tt)));
      }
    }
  }
  _pilotCockpit(c, r, acc);
}

/// 11 (index 11): Kaminari Rail Mech: long twin rails wrapped in glowing coils, charging between shots.
void _pilotRail(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  _pilotLegs(c, r, col, step);
  _rr(c, -0.9 * r, 0, 0.8 * r, 1.4 * r, 0.2 * r, 0xFF3A2A5A);
  for (var k = 0; k < 3; k++) {
    _dc(c, -0.9 * r, (k - 1) * 0.42 * r, 0.14 * r, withAlpha(acc, 0.6 + 0.3 * math.sin(clock * 6 + k)));
  }
  _pilotTorso(c, r, col);
  final charge = 0.5 + 0.5 * math.sin(clock * 4);
  for (final sy in [-1.0, 1.0]) {
    _rr(c, 1.9 * r, sy * 0.45 * r, 3.2 * r, 0.14 * r, 0.03 * r, 0xFFB8B0D0);
    for (var k = 0; k < 6; k++) {
      final x = (0.7 + k * 0.5) * r;
      _rr(c, x, sy * 0.45 * r, 0.12 * r, 0.42 * r, 0.04 * r, 0xFF2A2040);
      glow(c, x, sy * 0.45 * r, 0.18 * r, acc, alpha: 0.35 + 0.4 * charge * (k / 6.0 + 0.3));
    }
  }
  if (fire > 0.1) {
    _ln(c, 0.8 * r, 0, 4.6 * r, 0, withAlpha(0xFFFFFFFF, fire), 0.16 * r);
    _ln(c, 0.8 * r, 0, 4.6 * r, 0, withAlpha(acc, fire), 0.34 * r);
    glow(c, 3.6 * r, 0, 0.9 * r, acc, alpha: 0.8 * fire);
  }
  _pilotCockpit(c, r, acc);
}

/// 12 (index 12): Ozutsu Siege Mech: a fat siege cannon with a muzzle brake, thick armor and a shell rack.
void _pilotSiege(Canvas c, double r, int col, int acc, double clock, double step, double fire) {
  for (final sy in [-1.0, 1.0]) {
    final off = step * r * 0.2 * sy;
    _rr(c, off, sy * 0.72 * r, 1.8 * r, 0.8 * r, 0.22 * r, _dk(col, 0.45));
    _rr(c, off + 0.7 * r, sy * 0.72 * r, 0.6 * r, 0.9 * r, 0.14 * r, 0xFF2A2A30);
  }
  _rr(c, -0.95 * r, 0, 0.9 * r, 1.6 * r, 0.12 * r, 0xFF3A3028);
  for (var k = 0; k < 4; k++) {
    _rr(c, -0.95 * r, (-0.54 + k * 0.36) * r, 0.7 * r, 0.24 * r, 0.06 * r, acc);
  }
  _pilotTorso(c, r, col);
  _rr(c, 0.2 * r, 0, 1.9 * r, 2.1 * r, 0.3 * r, _lt(col, 0.05));
  _rrs(c, 0.2 * r, 0, 1.9 * r, 2.1 * r, 0.3 * r, 0xFF14141A, 0.07 * r);
  final recoil = fire * 0.35 * r;
  _rr(c, 1.7 * r - recoil, 0, 1.9 * r, 0.62 * r, 0.1 * r, 0xFF4A4A54);
  _rr(c, 0.95 * r - recoil, 0, 0.8 * r, 0.8 * r, 0.12 * r, _dk(col, 0.2));
  _rr(c, 2.7 * r - recoil, 0, 0.5 * r, 0.9 * r, 0.06 * r, 0xFF2A2A30);
  for (var k = 0; k < 3; k++) {
    _ln(c, 2.55 * r - recoil + k * 0.12 * r, -0.4 * r, 2.55 * r - recoil + k * 0.12 * r, 0.4 * r, 0xFF14141A, 0.04 * r);
  }
  if (fire > 0.2) glow(c, 3.3 * r - recoil, 0, (0.7 + 0.7 * fire) * r, 0xFFFFA040, alpha: 0.9);
  _pilotCockpit(c, r, acc);
}
