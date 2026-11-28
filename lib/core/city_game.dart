import 'dart:math' as math;
import 'dart:typed_data';

import 'autoplay.dart';
import 'city_data.dart';
import 'data.dart';
import 'math.dart';
import 'particles.dart';

// ───────────────────────── World ─────────────────────────
part 'city_net.dart';

class Box {
  final double x, y, w, h;
  final int color, roof, floors;
  const Box(this.x, this.y, this.w, this.h, this.color, this.roof, this.floors);
  bool contains(double px, double py) => px >= x && px <= x + w && py >= y && py <= y + h;
}

class Tree {
  final double x, y, r;
  final bool fountain;
  const Tree(this.x, this.y, this.r, {this.fountain = false});
}

/// A grid city: streets between blocks, blocks hold buildings, parks or plazas.
class CityWorld {
  final CityMapDef def;
  late final double w, h;
  final List<Box> buildings = [];
  final List<Box> parks = [];
  final List<Box> plazas = [];
  final List<Tree> trees = [];
  final math.Random rng;

  static const double sc = 20; // solid grid cell
  late final int sw, sh;
  late final Uint8List solid;

  static const double nc = 40; // navigation cell
  late final int nw, nh;
  late final Uint8List navBlocked;
  late final Int32List dist;
  final List<int> _queue = [];
  int _goal = -2;

  CityWorld(this.def) : rng = math.Random(def.seed * 7919) {
    final pitch = def.block + def.street;
    w = def.street + def.cols * pitch;
    h = def.street + def.rows * pitch;
    _generate();
    _buildSolid();
    _buildNav();
  }

  void _generate() {
    final pitch = def.block + def.street;
    const sidewalk = 26.0;
    for (var r = 0; r < def.rows; r++) {
      for (var c = 0; c < def.cols; c++) {
        final bx = def.street + c * pitch, by = def.street + r * pitch;
        final area = Box(bx + sidewalk, by + sidewalk, def.block - sidewalk * 2, def.block - sidewalk * 2, 0, 0, 0);
        final roll = rng.nextDouble();
        if (roll < def.park) {
          parks.add(area);
          final n = 6 + rng.nextInt(9);
          for (var i = 0; i < n; i++) {
            final tx = area.x + 30 + rng.nextDouble() * (area.w - 60), ty = area.y + 30 + rng.nextDouble() * (area.h - 60);
            trees.add(Tree(tx, ty, 15 + rng.nextDouble() * 8));
          }
        } else if (roll < def.park + 0.06) {
          plazas.add(area);
          trees.add(Tree(area.x + area.w / 2, area.y + area.h / 2, 34, fountain: true));
        } else {
          _split(area, 1 + rng.nextInt(def.lotsMax));
        }
      }
    }
  }

  void _split(Box a, int depth) {
    if (depth <= 0 || (a.w < 190 && a.h < 190)) {
      final color = def.buildings[rng.nextInt(def.buildings.length)];
      final roof = mixColor(color, 0xFFFFFFFF, 0.22);
      buildings.add(Box(a.x, a.y, a.w, a.h, color, roof, 2 + rng.nextInt(10)));
      return;
    }
    final gap = rng.nextDouble() < 0.4 ? 48.0 : 10.0; // some alleys are wide enough to walk through
    final vertical = a.w >= a.h;
    final ratio = 0.35 + rng.nextDouble() * 0.3;
    if (vertical) {
      final w1 = a.w * ratio - gap / 2, w2 = a.w - a.w * ratio - gap / 2;
      if (w1 < 80 || w2 < 80) return _split(Box(a.x, a.y, a.w, a.h, 0, 0, 0), 0);
      _split(Box(a.x, a.y, w1, a.h, 0, 0, 0), depth - 1);
      _split(Box(a.x + w1 + gap, a.y, w2, a.h, 0, 0, 0), depth - 1);
    } else {
      final h1 = a.h * ratio - gap / 2, h2 = a.h - a.h * ratio - gap / 2;
      if (h1 < 80 || h2 < 80) return _split(Box(a.x, a.y, a.w, a.h, 0, 0, 0), 0);
      _split(Box(a.x, a.y, a.w, h1, 0, 0, 0), depth - 1);
      _split(Box(a.x, a.y + h1 + gap, a.w, h2, 0, 0, 0), depth - 1);
    }
  }

  void _buildSolid() {
    sw = (w / sc).ceil() + 1;
    sh = (h / sc).ceil() + 1;
    solid = Uint8List(sw * sh);
    for (final b in buildings) {
      final x0 = (b.x / sc).floor(), x1 = ((b.x + b.w) / sc).floor(), y0 = (b.y / sc).floor(), y1 = ((b.y + b.h) / sc).floor();
      for (var y = y0; y <= y1; y++) {
        for (var x = x0; x <= x1; x++) {
          if (x >= 0 && y >= 0 && x < sw && y < sh) solid[y * sw + x] = 1;
        }
      }
    }
    for (final t in trees) {
      final x0 = ((t.x - t.r) / sc).floor(), x1 = ((t.x + t.r) / sc).floor(), y0 = ((t.y - t.r) / sc).floor(), y1 = ((t.y + t.r) / sc).floor();
      for (var y = y0; y <= y1; y++) {
        for (var x = x0; x <= x1; x++) {
          if (x < 0 || y < 0 || x >= sw || y >= sh) continue;
          final cx = (x + 0.5) * sc, cy = (y + 0.5) * sc;
          if (dist2(cx, cy, t.x, t.y) < (t.r + 6) * (t.r + 6)) solid[y * sw + x] = 1;
        }
      }
    }
  }

  bool solidAt(double x, double y) {
    if (x < 0 || y < 0 || x >= w || y >= h) return true;
    return solid[(y / sc).floor() * sw + (x / sc).floor()] != 0;
  }

  /// Rough line of sight: sampled along the segment against the solid grid.
  bool segmentBlocked(double x0, double y0, double x1, double y1) {
    final d = distD(x0, y0, x1, y1);
    final n = (d / 18).ceil();
    for (var i = 1; i < n; i++) {
      final t = i / n;
      if (solidAt(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t)) return true;
    }
    return false;
  }

  /// Pushes a circle out of buildings, trees and the world edge.
  void resolve(CBody b) {
    b.x = clampD(b.x, b.r + 4, w - b.r - 4);
    b.y = clampD(b.y, b.r + 4, h - b.r - 4);
    for (final bd in buildings) {
      if (b.x < bd.x - b.r || b.x > bd.x + bd.w + b.r || b.y < bd.y - b.r || b.y > bd.y + bd.h + b.r) continue;
      final cx = clampD(b.x, bd.x, bd.x + bd.w), cy = clampD(b.y, bd.y, bd.y + bd.h);
      final dx = b.x - cx, dy = b.y - cy;
      final d2 = dx * dx + dy * dy;
      if (d2 >= b.r * b.r) continue;
      if (d2 < 0.0001) {
        // centre inside: push out through the nearest side
        final l = b.x - bd.x, r = bd.x + bd.w - b.x, t = b.y - bd.y, bt = bd.y + bd.h - b.y;
        final m = math.min(math.min(l, r), math.min(t, bt));
        if (m == l) {
          b.x = bd.x - b.r;
        } else if (m == r) {
          b.x = bd.x + bd.w + b.r;
        } else if (m == t) {
          b.y = bd.y - b.r;
        } else {
          b.y = bd.y + bd.h + b.r;
        }
      } else {
        final d = math.sqrt(d2);
        b.x = cx + dx / d * b.r;
        b.y = cy + dy / d * b.r;
      }
    }
    for (final t in trees) {
      final dx = b.x - t.x, dy = b.y - t.y;
      final rr = b.r + t.r * 0.8;
      final d2 = dx * dx + dy * dy;
      if (d2 >= rr * rr || d2 < 0.0001) continue;
      final d = math.sqrt(d2);
      b.x = t.x + dx / d * rr;
      b.y = t.y + dy / d * rr;
    }
  }

  // ───────── navigation (one flow field, aimed at the player) ─────────
  void _buildNav() {
    nw = (w / nc).ceil();
    nh = (h / nc).ceil();
    navBlocked = Uint8List(nw * nh);
    dist = Int32List(nw * nh)..fillRange(0, nw * nh, -1);
    const pad = 24.0;
    for (var y = 0; y < nh; y++) {
      for (var x = 0; x < nw; x++) {
        final cx = (x + 0.5) * nc, cy = (y + 0.5) * nc;
        var blocked = cx < 30 || cy < 30 || cx > w - 30 || cy > h - 30;
        if (!blocked) {
          for (final b in buildings) {
            if (cx > b.x - pad && cx < b.x + b.w + pad && cy > b.y - pad && cy < b.y + b.h + pad) {
              blocked = true;
              break;
            }
          }
        }
        if (!blocked) {
          for (final t in trees) {
            if (dist2(cx, cy, t.x, t.y) < (t.r + pad) * (t.r + pad)) {
              blocked = true;
              break;
            }
          }
        }
        navBlocked[y * nw + x] = blocked ? 1 : 0;
      }
    }
  }

  int _cell(double x, double y) => (y / nc).floor().clamp(0, nh - 1) * nw + (x / nc).floor().clamp(0, nw - 1);

  void buildFlow(double tx, double ty, {bool force = false}) {
    var g = _cell(tx, ty);
    if (!force && g == _goal) return;
    _goal = g;
    dist.fillRange(0, dist.length, -1);
    if (navBlocked[g] != 0) {
      // aim at the nearest open cell
      var best = -1, bd = 1 << 30;
      final gx = g % nw, gy = g ~/ nw;
      for (var dy = -3; dy <= 3; dy++) {
        for (var dx = -3; dx <= 3; dx++) {
          final x = gx + dx, y = gy + dy;
          if (x < 0 || y < 0 || x >= nw || y >= nh) continue;
          final c = y * nw + x;
          if (navBlocked[c] == 0 && dx * dx + dy * dy < bd) {
            bd = dx * dx + dy * dy;
            best = c;
          }
        }
      }
      if (best < 0) return;
      g = best;
    }
    _queue
      ..clear()
      ..add(g);
    dist[g] = 0;
    var head = 0;
    while (head < _queue.length) {
      final c = _queue[head++];
      final cx = c % nw, cy = c ~/ nw;
      for (var d = 0; d < 4; d++) {
        final x = cx + (d == 0 ? 1 : d == 1 ? -1 : 0), y = cy + (d == 2 ? 1 : d == 3 ? -1 : 0);
        if (x < 0 || y < 0 || x >= nw || y >= nh) continue;
        final n = y * nw + x;
        if (navBlocked[n] != 0 || dist[n] >= 0) continue;
        dist[n] = dist[c] + 1;
        _queue.add(n);
      }
    }
  }

  /// Direction (radians) to walk from here toward the flow-field goal, or null.
  double? flowDir(double x, double y) {
    final c = _cell(x, y);
    final cx = c % nw, cy = c ~/ nw;
    var best = -1;
    var bd = 1 << 30;
    if (dist[c] >= 0) bd = dist[c];
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (dx == 0 && dy == 0) continue;
        final nx = cx + dx, ny = cy + dy;
        if (nx < 0 || ny < 0 || nx >= nw || ny >= nh) continue;
        final n = ny * nw + nx;
        if (dist[n] < 0 || navBlocked[n] != 0) continue;
        if (dx != 0 && dy != 0 && (navBlocked[cy * nw + nx] != 0 || navBlocked[ny * nw + cx] != 0)) continue;
        if (dist[n] < bd) {
          bd = dist[n];
          best = n;
        }
      }
    }
    if (best < 0) return null;
    return angleTo(x, y, ((best % nw) + 0.5) * nc, ((best ~/ nw) + 0.5) * nc);
  }
}

// ───────────────────────── Entities ─────────────────────────
class CBody {
  double x, y, r;
  double face = 0, hitFlash = 0, walkT = 0, kx = 0, ky = 0;
  CBody(this.x, this.y, this.r);
}

/// A zombie: the player, a chosen ally, or an infected civilian follower.
class CZ extends CBody {
  final int def; // index into kCityZombies, or -1 for an infected follower
  final PersonStyle style;
  final bool isConvert;
  double hp, maxHp, speed, breath, breathRange, burstRadius, burstDmg, burstCd, regen;
  double burstT = 0, breathT = 0, puffT = 0, burstFlash = 0, reviveProg = 0, retarget = 0, wander = 0;
  bool breathing = false, downed = false, dead = false;
  CBody? target;
  CZ(double x, double y, this.def, this.style, this.isConvert, this.hp, this.speed, this.breath, this.breathRange, this.burstRadius, this.burstDmg,
      this.burstCd, this.regen,
      {double r = 14})
      : maxHp = hp,
        super(x, y, r);
}

class Civ extends CBody {
  final int type;
  double hp, maxHp;
  bool aware = false, dead = false;
  double wanderAng = 0, wanderT = 0, pauseT = 0, panicT = 0, hurtCd = 0, scareAng = 0, stuckT = 0;
  Civ(double x, double y, this.type, this.hp, double r)
      : maxHp = hp,
        super(x, y, r);
  CivilianDef get def => kCivilians[type];
}

class Enf extends CBody {
  final int type;
  double atkCd = 0, sightMem = 0, leaveT = -1, retarget = 0, atkAnim = 0, wander = 0, wanderT = 0, stuckT = 0, flash = 0;
  bool seen = false, gone = false;
  // retaliation: an enforcer can be hurt only after it has attacked a zombie (fired at one or struck one)
  bool aggro = false;
  double hp = 0, maxHp = 0;
  CZ? target, victim;
  Enf(double x, double y, this.type, double r) : super(x, y, r) {
    maxHp = kEnforcers[type].hp;
    hp = maxHp;
  }
  EnforcerDef get def => kEnforcers[type];
}

class EBullet {
  double x, y, vx, vy, dmg, life, size;
  final int kind, color;
  double blast;
  EBullet(this.x, this.y, this.vx, this.vy, this.dmg, this.life, this.kind, this.color, this.size, this.blast);
}

class CFloat {
  double x, y, life, maxLife;
  final String text;
  final int color;
  final double size;
  CFloat(this.x, this.y, this.text, this.color, this.size, this.life) : maxLife = life;
}

class CSfx {
  final String name;
  final double x, y, vol;
  CSfx(this.name, this.x, this.y, this.vol);
}

class CityConfig {
  final int zombie, allies, city, diff;
  const CityConfig(this.zombie, this.allies, this.city, this.diff);
}

class CityInput {
  bool up = false, down = false, left = false, right = false, fire = false, burst = false, interact = false;
}

enum CityPhase { playing, levelUp, paused, gameOver }

// ───────────────────────── Game ─────────────────────────
class CityGame {
  final CityConfig cfg;
  final bool mirror; // multiplayer guest: only draws the host's snapshots
  NetCityMirror? mirrorState;
  final List<CPeer> peers = []; // human rivals (host side)
  final Map<CZ, PvpStat> pvpStats = {};
  List<PvpRow> board = const [];
  String hostName = 'Host';
  double matchT = 0;
  static const double matchSeconds = 360;
  final CityWorld world;
  final math.Random rng = math.Random();
  late final ParticleSystem particles;
  final CityInput input = CityInput();
  CityPhase phase = CityPhase.playing;
  late final CZ player;
  final List<CZ> allies = [];
  final List<Civ> civs = [];
  final List<Enf> enfs = [];
  final List<EBullet> bullets = [];
  final List<CFloat> floats = [];
  final List<CSfx> sfx = [];

  double viewW = 0, viewH = 0; // visible world size, set by the screen so the camera never shows beyond the map
  double aimX = 0, aimY = 0, camX = 0, camY = 0, shake = 0, shakeX = 0, shakeY = 0, clock = 0, time = 0, hurtFlash = 0;
  double heat = 0, sinceAction = 99, xp = 0;
  int maxWanted = 0, infected = 0, converted = 0, level = 1, enfDowned = 0;
  final Map<String, int> ups = {};
  List<CityUpgrade> choices = [];
  bool quitHonor = false;
  double _spawnT = 0, _civT = 0, _flowT = 0, _downT = 0;
  final Map<String, double> _sfxAt = {};

  DiffDef get diff => kDiffs[cfg.diff];
  CityZombieDef get zdef => kCityZombies[cfg.zombie];
  int u(String id) => ups[id] ?? 0;

  CityGame(this.cfg, {int particleCap = ParticleSystem.defaultCap, this.mirror = false}) : world = CityWorld(kCities[cfg.city]) {
    particles = ParticleSystem(rng, cap: particleCap);
    final d = kCityZombies[cfg.zombie];
    final start = _findSpot(world.w / 2, world.h / 2, 0, 900) ?? (world.w / 2, world.h / 2);
    player = CZ(start.$1, start.$2, cfg.zombie, d.style, false, d.hp, d.speed, d.breath, d.breathRange, d.burstRadius, d.burstDmg, d.burstCd, d.regen,
        r: 14 * d.style.size);
    // allies: random distinct zombie types
    final pool = [for (var i = 0; i < kCityZombies.length; i++) if (i != cfg.zombie) i]..shuffle(rng);
    for (var i = 0; i < (mirror ? 0 : cfg.allies) && i < pool.length; i++) {
      final ad = kCityZombies[pool[i]];
      final a = _findSpot(player.x, player.y, 60, 160) ?? (player.x + 40.0 * (i + 1), player.y);
      allies.add(CZ(a.$1, a.$2, pool[i], ad.style, false, ad.hp, ad.speed, ad.breath, ad.breathRange, ad.burstRadius, ad.burstDmg, ad.burstCd, ad.regen,
          r: 14 * ad.style.size));
    }
    camX = player.x;
    camY = player.y;
    final n = (world.def.crowd * (0.85 + 0.15 * cfg.diff)).round();
    for (var i = 0; i < (mirror ? 0 : n); i++) {
      _spawnCivilian(initial: true);
    }
    if (!mirror) world.buildFlow(player.x, player.y, force: true);
  }

  // ───────── helpers ─────────
  (double, double)? _findSpot(double cx, double cy, double minD, double maxD) {
    for (var i = 0; i < 60; i++) {
      final a = rng.nextDouble() * kTau, d = minD + rng.nextDouble() * (maxD - minD);
      final x = cx + math.cos(a) * d, y = cy + math.sin(a) * d;
      if (x < 60 || y < 60 || x > world.w - 60 || y > world.h - 60) continue;
      if (_clear(x, y)) return (x, y);
    }
    return null;
  }

  bool _clear(double x, double y) {
    for (final o in const [(0.0, 0.0), (18.0, 0.0), (-18.0, 0.0), (0.0, 18.0), (0.0, -18.0)]) {
      if (world.solidAt(x + o.$1, y + o.$2)) return false;
    }
    return true;
  }

  void _snd(String name, double x, double y, {double vol = 1, double gap = 0.06}) {
    final last = _sfxAt[name] ?? -9;
    if (clock - last < gap) return;
    _sfxAt[name] = clock;
    if (sfx.length < 40) sfx.add(CSfx(name, x, y, vol));
  }

  void _text(double x, double y, String t, int color, {double size = 14, double life = 0.9}) {
    if (floats.length < 60) floats.add(CFloat(x, y, t, color, size, life));
  }

  Iterable<CZ> get friends sync* {
    if (!player.downed) yield player;
    for (final a in allies) {
      if (!a.downed && !a.dead) yield a;
    }
  }

  int get wantedLevel => heat <= 0 ? 0 : math.min(7, (heat / 100).ceil());
  double get allyMul => 1 + 0.2 * u('allies') + 0.12 * u('convert');
  int get convertCap => 4 + 2 * u('convert');
  int get convertCount => allies.where((a) => a.isConvert && !a.dead).length;
  double get burstFrac => player.burstT <= 0 ? 1.0 : 1 - player.burstT / _burstCdFor(player);
  double get xpNeed => 70.0 + 55.0 * (level - 1);
  int get honor => ((infected * 2 + enfDowned * 14 + time * 0.5 + maxWanted * 60) * diff.honor * 2).round();

  double _breathDps(CZ z) => z.breath * (z == player ? 1 + 0.22 * u('breath') : (z.isConvert ? allyMul : 1.0));
  double _breathRange(CZ z) => z.breathRange * (z == player ? 1 + 0.12 * u('range') : 1.0);
  double _burstRadiusFor(CZ z) => z.burstRadius * (z == player ? 1 + 0.14 * u('radius') : 1.0);
  double _burstDmgFor(CZ z) => z.burstDmg * (z == player ? 1 + 0.25 * u('burstdmg') : (z.isConvert ? allyMul : 1.0));
  double _burstCdFor(CZ z) => z.burstCd * (z == player ? math.max(0.35, 1 - 0.12 * u('burstcd')) : 1.0);
  double get _stealth => zdef.stealth * (1 + 0.5 * u('stealth'));

  // ───────── spawning ─────────
  void _spawnCivilian({bool initial = false}) {
    (double, double)? p;
    if (initial) {
      for (var i = 0; i < 40 && p == null; i++) {
        final x = 60 + rng.nextDouble() * (world.w - 120), y = 60 + rng.nextDouble() * (world.h - 120);
        if (_clear(x, y) && dist2(x, y, player.x, player.y) > 260 * 260) p = (x, y);
      }
    } else {
      p = _findSpot(player.x, player.y, 760, 1300);
    }
    if (p == null) return;
    final t = rng.nextInt(kCivilians.length);
    final d = kCivilians[t];
    final c = Civ(p.$1, p.$2, t, d.hp * (0.9 + rng.nextDouble() * 0.2), 12 * d.style.size);
    c.aware = rng.nextDouble() < 0.12;
    c.wanderAng = rng.nextDouble() * kTau;
    c.face = c.wanderAng;
    civs.add(c);
  }

  void _spawnEnforcer() {
    final lvl = wantedLevel;
    final maxN = (kWantedForce[lvl] * diff.count).round();
    if (enfs.where((e) => !e.gone).length >= maxN) return;
    final weights = <double>[];
    var total = 0.0;
    for (final d in kEnforcers) {
      var wgt = d.minLevel <= lvl ? d.weight : 0.0;
      if (d.minLevel == lvl) wgt *= 1.8;
      weights.add(wgt);
      total += wgt;
    }
    if (total <= 0) return;
    var roll = rng.nextDouble() * total;
    var pick = 0;
    for (var i = 0; i < weights.length; i++) {
      roll -= weights[i];
      if (roll <= 0) {
        pick = i;
        break;
      }
    }
    final p = _findSpot(player.x, player.y, 640, 980);
    if (p == null) return;
    final e = Enf(p.$1, p.$2, pick, 13 * kEnforcers[pick].style.size);
    e.sightMem = 6;
    e.atkCd = 1.0; // no instant hits on arrival
    e.face = angleTo(p.$1, p.$2, player.x, player.y);
    enfs.add(e);
  }

  // ───────── damage ─────────
  void _hurtCiv(Civ c, double dmg, CZ src, {bool burst = false}) {
    if (c.dead) return;
    final sneak = !c.aware;
    c.hp -= dmg * (sneak ? (burst ? 1.6 : 1.3) : 1.0);
    c.hitFlash = 0.12;
    c.panicT = 4;
    if (sneak) _alarm(c);
    c.aware = true;
    sinceAction = 0;
    if (c.hurtCd <= 0) {
      c.hurtCd = 0.8;
      heat = math.min(700, heat + 3);
    }
    if (rng.nextDouble() < 0.25) particles.damage(c.x, c.y, angleTo(src.x, src.y, c.x, c.y));
    if (c.hp <= 0) _killCiv(c, src);
  }

  /// Retaliation: zombies (the player and the allies) may hurt an enforcer once it has attacked them.
  void _hurtEnf(Enf e, double dmg, CZ src, {double knock = 0}) {
    if (e.gone || !e.aggro) return;
    e.hp -= dmg * 0.55;
    e.hitFlash = 0.12;
    e.flash = 0.12;
    e.sightMem = 7;
    sinceAction = 0;
    final ang = angleTo(src.x, src.y, e.x, e.y);
    if (knock > 0) {
      e.kx += math.cos(ang) * knock;
      e.ky += math.sin(ang) * knock;
    }
    if (rng.nextDouble() < 0.3) particles.damage(e.x, e.y, ang);
    if (e.hp <= 0) _downEnf(e);
  }

  void _downEnf(Enf e) {
    if (e.gone) return;
    e.gone = true;
    e.hp = 0;
    enfDowned++;
    heat = math.min(700, heat + 12);
    sinceAction = 0;
    xp += 8 + e.def.hp * 0.12;
    particles.death(e.x, e.y, 0xFFB8C0D0, false);
    _snd('zdie', e.x, e.y, vol: 0.8, gap: 0.05);
    _text(e.x, e.y - 20, 'FOUGHT BACK!', 0xFFFFC2D1, size: 13, life: 1.1);
    while (xp >= xpNeed && phase == CityPhase.playing) {
      xp -= xpNeed;
      level++;
      _levelUp();
    }
  }

  /// A scream: neighbours become aware and panic.
  void _alarm(Civ c) {
    for (final o in civs) {
      if (o == c || o.dead) continue;
      if (dist2(o.x, o.y, c.x, c.y) < 260 * 260) {
        o.aware = true;
        o.panicT = math.max(o.panicT, 3);
        o.scareAng = angleTo(c.x, c.y, o.x, o.y);
      }
    }
  }

  void _killCiv(Civ c, CZ src) {
    c.dead = true;
    infected++;
    heat = math.min(700, heat + 9);
    sinceAction = 0;
    xp += 12;
    particles.death(c.x, c.y, 0xFF8AD94A, false);
    _snd('zdie', c.x, c.y, vol: 0.7, gap: 0.05);
    _text(c.x, c.y - 18, '+1', 0xFF9CFFB0, size: 15);
    if (convertCount < convertCap) {
      final d = c.def;
      final mul = allyMul;
      final z = CZ(c.x, c.y, -1, d.style, true, 55 * mul, 105 + rng.nextDouble() * 25, 13 * mul, 150, 110, 40 * mul, 9.0, 0, r: c.r);
      z.burstT = 3 + rng.nextDouble() * 3;
      allies.add(z);
      converted++;
      particles.petalBurst(c.x, c.y, 8, 0xFF9AE04A);
      _text(c.x, c.y - 34, 'INFECTED!', 0xFF8AD94A, size: 13, life: 1.1);
    }
    while (xp >= xpNeed && phase == CityPhase.playing) {
      xp -= xpNeed;
      level++;
      _levelUp();
    }
  }

  void _levelUp() {
    final opts = kCityUpgrades.where((x) => u(x.id) < x.max).toList()..shuffle(rng);
    choices = opts.take(3).toList();
    if (choices.isEmpty) return;
    phase = CityPhase.levelUp;
    _snd('levelup', player.x, player.y, gap: 0);
    if (AutoPlay.blessing) {
      // Settings > Automation: pick one of the offered blessings at random
      final k = rng.nextInt(choices.length);
      final name = choices[k].name;
      chooseUpgrade(k);
      _text(player.x, player.y - 46, 'Random blessing: $name', 0xFFFFC2D1, size: 14, life: 1.6);
    }
  }

  void chooseUpgrade(int i) {
    if (phase != CityPhase.levelUp || i < 0 || i >= choices.length) return;
    final id = choices[i].id;
    ups[id] = u(id) + 1;
    if (id == 'maxhp') {
      player.maxHp *= 1.2;
      player.hp = math.min(player.maxHp, player.hp + player.maxHp * 0.3);
    } else if (id == 'speed') {
      player.speed *= 1.07;
    } else if (id == 'regen') {
      player.regen += 1.5;
    } else if (id == 'allies') {
      for (final a in allies) {
        if (a.dead) continue;
        a.maxHp *= 1.2;
        a.hp *= 1.2;
      }
    }
    phase = CityPhase.playing;
    _snd('buy', player.x, player.y, gap: 0);
  }

  void togglePause() {
    if (phase == CityPhase.playing) {
      phase = CityPhase.paused;
    } else if (phase == CityPhase.paused) {
      phase = CityPhase.playing;
    }
  }

  void abandon() {
    if (phase == CityPhase.gameOver) return;
    phase = CityPhase.gameOver;
    quitHonor = true;
  }

  void _hurtZ(CZ z, double dmg, double ang, double knock) {
    if (z.downed || z.dead) return;
    final k = 1 + 0.1 * wantedLevel;
    z.hp -= dmg * diff.dmg * k * 0.65;
    z.hitFlash = 0.14;
    z.kx += math.cos(ang) * knock;
    z.ky += math.sin(ang) * knock;
    particles.damage(z.x, z.y, ang);
    if (z == player) {
      hurtFlash = 0.35;
      shake = math.max(shake, 0.25);
      _snd('hurt', z.x, z.y, gap: 0.1);
    }
    if (z.hp <= 0) {
      z.hp = 0;
      if (z.isConvert) {
        z.dead = true;
        particles.death(z.x, z.y, 0xFF8AD94A, false);
        _text(z.x, z.y - 16, 'lost', 0xFFB0B0B0, size: 12);
      } else {
        z.downed = true;
        z.reviveProg = 0;
        _snd('ally_down', z.x, z.y, gap: 0.1);
        if (z == player) _downT = 0;
      }
    }
  }

  // ───────── attacks ─────────
  void _breath(CZ z, double dt) {
    final ang = z.face;
    final dps = _breathDps(z), range = _breathRange(z);
    z.breathing = true;
    z.puffT -= dt;
    if (z.puffT <= 0) {
      z.puffT = 0.045;
      particles.gasBurst(z.x + math.cos(ang) * 14, z.y + math.sin(ang) * 14, ang, 0.38, 2, speed: range * 1.6);
      _snd('spit', z.x, z.y, vol: 0.55, gap: 0.2);
    }
    const half = 0.5;
    for (final c in civs) {
      if (c.dead) continue;
      final d = distD(z.x, z.y, c.x, c.y);
      if (d > range + c.r) continue;
      if (angleDiff(ang, angleTo(z.x, z.y, c.x, c.y)).abs() > half) continue;
      if (world.segmentBlocked(z.x, z.y, c.x, c.y)) continue;
      _hurtCiv(c, dps * dt, z);
    }
    for (final e in enfs) {
      if (e.gone || !e.aggro) continue;
      final d = distD(z.x, z.y, e.x, e.y);
      if (d > range + e.r) continue;
      if (angleDiff(ang, angleTo(z.x, z.y, e.x, e.y)).abs() > half) continue;
      if (world.segmentBlocked(z.x, z.y, e.x, e.y)) continue;
      _hurtEnf(e, dps * dt, z);
    }
    _pvpBreath(z, ang, dps, range, dt);
  }

  void _burst(CZ z) {
    z.burstT = _burstCdFor(z);
    z.burstFlash = 0.35;
    final rad = _burstRadiusFor(z), dmg = _burstDmgFor(z);
    particles.gasRing(z.x, z.y, rad);
    particles.explosion(z.x, z.y, rad * 0.35);
    _snd('gas_burst', z.x, z.y, gap: 0.1);
    if (z == player) shake = math.max(shake, 0.35);
    var hit = 0;
    for (final c in civs) {
      if (c.dead) continue;
      final d = distD(z.x, z.y, c.x, c.y);
      if (d > rad + c.r) continue;
      hit++;
      _hurtCiv(c, dmg * (1 - 0.35 * d / rad), z, burst: true);
    }
    for (final e in enfs) {
      if (e.gone || !e.aggro) continue;
      final d = distD(z.x, z.y, e.x, e.y);
      if (d > rad + e.r) continue;
      _hurtEnf(e, dmg * (1 - 0.35 * d / rad) * 0.9, z, knock: 220);
    }
    if (hit > 0) heat = math.min(700, heat + 4);
    _pvpBurst(z, rad, dmg);
  }

  // ───────── update ─────────
  void update(double dt) {
    if (mirror) {
      _mirrorUpdate(dt);
      return;
    }
    if (phase == CityPhase.paused || phase == CityPhase.gameOver) return;
    clock += dt;
    particles.update(dt);
    for (var i = floats.length - 1; i >= 0; i--) {
      final f = floats[i];
      f.life -= dt;
      f.y -= 22 * dt;
      if (f.life <= 0) floats.removeAt(i);
    }
    if (phase == CityPhase.levelUp) return;
    time += dt;
    hurtFlash = math.max(0, hurtFlash - dt);
    shake = math.max(0, shake - dt * 1.4);
    shakeX = (rng.nextDouble() - .5) * shake * 18;
    shakeY = (rng.nextDouble() - .5) * shake * 18;
    sinceAction += dt;

    _updatePlayer(dt);
    _updatePeers(dt);
    // index loop: infected civilians are added to this list while it is being updated
    for (var i = 0; i < allies.length; i++) {
      final a = allies[i];
      if (!a.dead && !_isPeer(a)) _updateAlly(a, dt);
    }
    allies.removeWhere((a) => a.dead);
    _updateCivs(dt);
    _updateEnforcers(dt);
    _updateBullets(dt);
    _updateWanted(dt);
    _updateMatch(dt);

    _flowT -= dt;
    if (_flowT <= 0) {
      _flowT = 0.3;
      world.buildFlow(player.x, player.y);
    }
    camX += (player.x - camX) * math.min(1, dt * 6);
    camY += (player.y - camY) * math.min(1, dt * 6);
    if (viewW > 0) {
      final hw = viewW / 2 + 10, hh = viewH / 2 + 10;
      camX = world.w <= hw * 2 ? world.w / 2 : camX.clamp(hw, world.w - hw).toDouble();
      camY = world.h <= hh * 2 ? world.h / 2 : camY.clamp(hh, world.h - hh).toDouble();
    }

    if (player.downed) {
      _downT += dt;
      if (peers.isNotEmpty) {
        // PvP match: a fallen zombie respawns after a short wait instead of ending the run
        if (_downT > 4) _respawnZ(player);
      } else {
        final healthy = allies.any((a) => !a.downed && !a.dead && !a.isConvert);
        if (!healthy || _downT > 14) {
          phase = CityPhase.gameOver;
          _snd('gameover', player.x, player.y, gap: 0);
        }
      }
    }
  }

  void _updatePlayer(double dt) {
    final p = player;
    p.hitFlash = math.max(0, p.hitFlash - dt);
    p.burstFlash = math.max(0, p.burstFlash - dt);
    p.burstT = math.max(0, p.burstT - dt);
    p.breathing = false;
    p.x += p.kx * dt;
    p.y += p.ky * dt;
    p.kx *= math.max(0, 1 - 9 * dt);
    p.ky *= math.max(0, 1 - 9 * dt);
    if (p.downed) {
      input.burst = false;
      // downed: allies revive you
      return;
    }
    p.hp = math.min(p.maxHp, p.hp + p.regen * dt);
    var mx = 0.0, my = 0.0;
    if (input.up) my -= 1;
    if (input.down) my += 1;
    if (input.left) mx -= 1;
    if (input.right) mx += 1;
    final l = math.sqrt(mx * mx + my * my);
    if (l > 0) {
      mx /= l;
      my /= l;
      final sp = p.speed * (input.fire ? 0.85 : 1.0);
      p.x += mx * sp * dt;
      p.y += my * sp * dt;
      p.walkT += dt * 9;
    }
    world.resolve(p);
    p.face = angleTo(p.x, p.y, aimX, aimY);
    if (input.fire) _breath(p, dt);
    if (input.burst) {
      input.burst = false;
      if (p.burstT <= 0) _burst(p);
    }
    // revive downed allies by holding the interact key next to them
    for (final a in allies) {
      if (a.downed && !a.dead && input.interact && dist2(a.x, a.y, p.x, p.y) < 80 * 80) {
        a.reviveProg += dt / 2.5;
        if (a.reviveProg >= 1) _reviveZ(a);
      }
    }
  }

  void _reviveZ(CZ z) {
    z.downed = false;
    z.reviveProg = 0;
    z.hp = z.maxHp * 0.5;
    particles.heal(z.x, z.y);
    _snd('revive', z.x, z.y, gap: 0.1);
    _text(z.x, z.y - 24, 'REVIVED', 0xFF9CFFB0, size: 14, life: 1.2);
  }

  /// Walk toward an angle but go around obstacles by probing ahead.
  double _steer(CBody b, double ang, {double probe = 34}) {
    for (final dv in const [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4]) {
      final a = ang + dv;
      if (_clear(b.x + math.cos(a) * probe, b.y + math.sin(a) * probe)) return a;
    }
    return ang + kPi;
  }

  void _updateAlly(CZ a, double dt) {
    a.hitFlash = math.max(0, a.hitFlash - dt);
    a.burstFlash = math.max(0, a.burstFlash - dt);
    a.burstT = math.max(0, a.burstT - dt);
    a.breathing = false;
    a.x += a.kx * dt;
    a.y += a.ky * dt;
    a.kx *= math.max(0, 1 - 9 * dt);
    a.ky *= math.max(0, 1 - 9 * dt);
    if (a.downed) return;
    if (!a.isConvert) a.hp = math.min(a.maxHp, a.hp + a.regen * dt);
    // the player is down: named allies run over and revive
    if (player.downed && !a.isConvert) {
      final d = distD(a.x, a.y, player.x, player.y);
      if (d > 46) {
        final ang = _steer(a, angleTo(a.x, a.y, player.x, player.y));
        a.face = ang;
        a.x += math.cos(ang) * a.speed * 1.1 * dt;
        a.y += math.sin(ang) * a.speed * 1.1 * dt;
        a.walkT += dt * 9;
        world.resolve(a);
      } else {
        player.reviveProg += dt / 2.5;
        if (player.reviveProg >= 1) {
          _reviveZ(player);
          _downT = 0;
        }
      }
      return;
    }
    a.retarget -= dt;
    if (a.retarget <= 0) {
      a.retarget = 0.3 + rng.nextDouble() * 0.2;
      CBody? best;
      var bd = 650.0 * 650.0;
      for (final c in civs) {
        if (c.dead) continue;
        final d2 = dist2(a.x, a.y, c.x, c.y);
        if (d2 < bd) {
          bd = d2;
          best = c;
        }
      }
      // retaliation first: an enforcer that has attacked us (or the player) and is in sight beats any civilian
      Enf? foe;
      var fd = 560.0 * 560.0;
      for (final e in enfs) {
        if (e.gone || !e.aggro) continue;
        final d2 = dist2(a.x, a.y, e.x, e.y);
        if (d2 < fd && !world.segmentBlocked(a.x, a.y, e.x, e.y)) {
          fd = d2;
          foe = e;
        }
      }
      a.target = foe ?? best;
    }
    final t = a.target;
    if (t is Civ && t.dead) a.target = null;
    if (t is Enf && t.gone) a.target = null;
    final range = _breathRange(a);
    var mx = 0.0, my = 0.0;
    final tgt = a.target;
    var moved = false;
    if (tgt != null) {
      final d = distD(a.x, a.y, tgt.x, tgt.y);
      a.face = angleTo(a.x, a.y, tgt.x, tgt.y);
      final los = !world.segmentBlocked(a.x, a.y, tgt.x, tgt.y);
      if (d < range * 0.85 && los) {
        _breath(a, dt);
      } else {
        var ang = a.face;
        if (!los) {
          // no direct line: stay with the player instead of getting stuck on walls
          final f = world.flowDir(a.x, a.y);
          if (f != null && dist2(a.x, a.y, player.x, player.y) > 200 * 200) ang = f;
        }
        ang = _steer(a, ang);
        mx = math.cos(ang);
        my = math.sin(ang);
        moved = true;
      }
      if (a.burstT <= 0) {
        var near = 0;
        final rad = _burstRadiusFor(a) * 0.85;
        for (final c in civs) {
          if (!c.dead && dist2(a.x, a.y, c.x, c.y) < rad * rad) near += c.aware ? 1 : 2;
        }
        for (final e in enfs) {
          if (!e.gone && e.aggro && dist2(a.x, a.y, e.x, e.y) < rad * rad) near += 2;
        }
        if (near >= 3) _burst(a);
      }
    } else {
      final d = distD(a.x, a.y, player.x, player.y);
      if (d > 150) {
        var ang = angleTo(a.x, a.y, player.x, player.y);
        if (world.segmentBlocked(a.x, a.y, player.x, player.y)) ang = world.flowDir(a.x, a.y) ?? ang;
        ang = _steer(a, ang);
        mx = math.cos(ang);
        my = math.sin(ang);
        a.face = ang;
        moved = true;
      }
    }
    // keep away from nearby law enforcers
    for (final e in enfs) {
      if (e.gone || identical(e, a.target)) continue;
      final d2 = dist2(a.x, a.y, e.x, e.y);
      if (d2 < 240 * 240 && d2 > 1) {
        final d = math.sqrt(d2);
        final k = (1 - d / 240) * 1.6;
        mx += (a.x - e.x) / d * k;
        my += (a.y - e.y) / d * k;
        moved = true;
      }
    }
    if (moved) {
      final l = math.sqrt(mx * mx + my * my);
      if (l > 0.01) {
        final sp = a.speed * (a.breathing ? 0.85 : 1.0);
        a.x += mx / l * sp * dt;
        a.y += my / l * sp * dt;
        a.walkT += dt * 9;
      }
    }
    world.resolve(a);
  }

  void _updateCivs(double dt) {
    final all = friends.toList();
    for (final c in civs) {
      if (c.dead) continue;
      c.hitFlash = math.max(0, c.hitFlash - dt);
      c.hurtCd -= dt;
      c.panicT = math.max(0, c.panicT - dt);
      c.x += c.kx * dt;
      c.y += c.ky * dt;
      c.kx *= math.max(0, 1 - 9 * dt);
      c.ky *= math.max(0, 1 - 9 * dt);
      // nearest zombie
      CZ? nz;
      var nd = 1e12;
      for (final z in all) {
        final d2 = dist2(c.x, c.y, z.x, z.y);
        if (d2 < nd) {
          nd = d2;
          nz = z;
        }
      }
      final nerve = c.def.nerve / _stealth;
      if (!c.aware && nz != null && nd < nerve * nerve) {
        c.aware = true;
        c.panicT = 3;
        _text(c.x, c.y - 20, '!', 0xFFFFE08A, size: 18, life: 0.7);
        if (rng.nextDouble() < 0.5) _alarm(c);
      }
      final def = c.def;
      var ang = c.wanderAng;
      var speed = 0.0;
      if (c.aware && nz != null && (nd < 380 * 380 || c.panicT > 0)) {
        // run away from the zombie (or from the scream)
        ang = nd < 380 * 380 ? angleTo(nz.x, nz.y, c.x, c.y) : c.scareAng;
        speed = def.speed * 1.45;
        if (nd > 450 * 450 && c.panicT <= 0) c.aware = rng.nextDouble() < 0.5;
      } else {
        // calm: wander, stop now and then
        c.wanderT -= dt;
        if (c.pauseT > 0) {
          c.pauseT -= dt;
        } else {
          speed = def.speed * 0.45;
          if (c.wanderT <= 0) {
            c.wanderT = 1.5 + rng.nextDouble() * 3.5;
            c.wanderAng += (rng.nextDouble() - 0.5) * 2.2;
            if (rng.nextDouble() < 0.25) c.pauseT = 0.8 + rng.nextDouble() * 2;
          }
        }
        ang = c.wanderAng;
      }
      if (speed > 0) {
        final a = _steer(c, ang, probe: 28);
        if ((a - ang).abs() > 0.1 && !c.aware) c.wanderAng = a;
        c.x += math.cos(a) * speed * dt;
        c.y += math.sin(a) * speed * dt;
        c.face = a;
        c.walkT += dt * (speed / 12);
      }
      world.resolve(c);
    }
    civs.removeWhere((c) => c.dead);
    _civT -= dt;
    final want = (world.def.crowd * (0.85 + 0.15 * cfg.diff)).round();
    if (civs.length < want && _civT <= 0) {
      _civT = 0.5;
      _spawnCivilian();
    }
  }

  void _updateWanted(double dt) {
    final lvl = wantedLevel;
    if (lvl > maxWanted) {
      maxWanted = lvl;
      _text(player.x, player.y - 46, 'WANTED ${kWantedKanji[lvl - 1]}', 0xFFFFC2D1, size: 18, life: 1.6);
      _snd('wave_start', player.x, player.y, gap: 0);
    }
    var hunted = false;
    for (final e in enfs) {
      if (!e.gone && e.sightMem > 2) {
        hunted = true;
        break;
      }
    }
    if (lvl > 0 && sinceAction > 4 && !hunted) {
      heat = math.max(0, heat - (5 + 3 * u('stealth')) * dt);
    }
    // enforcers spawn while the player is making trouble
    if (lvl > 0) {
      _spawnT -= dt;
      if (_spawnT <= 0 && (sinceAction < 12 || hunted || lvl >= 4)) {
        _spawnT = math.max(0.45, 1.3 - 0.12 * lvl);
        _spawnEnforcer();
      }
    }
  }

  void _updateEnforcers(double dt) {
    final lvl = wantedLevel;
    final fr = friends.toList();
    final scale = 1 + 0.04 * lvl;
    for (final e in enfs) {
      if (e.gone) continue;
      final d = e.def;
      e.hitFlash = math.max(0, e.hitFlash - dt);
      e.atkCd -= dt;
      e.atkAnim = math.max(0, e.atkAnim - dt * 4);
      e.x += e.kx * dt;
      e.y += e.ky * dt;
      e.kx *= math.max(0, 1 - 9 * dt);
      e.ky *= math.max(0, 1 - 9 * dt);
      // retire when the heat is gone or this type is above the current level
      if (lvl == 0 || d.minLevel > lvl + 1) {
        if (e.leaveT < 0) e.leaveT = 3 + rng.nextDouble() * 4;
      } else if (e.leaveT >= 0 && lvl > 0 && d.minLevel <= lvl) {
        e.leaveT = -1;
      }
      if (e.leaveT >= 0) {
        e.leaveT -= dt;
        if (e.leaveT <= 0 && dist2(e.x, e.y, player.x, player.y) > 520 * 520) {
          e.gone = true;
          continue;
        }
      }
      // look for a zombie in sight
      e.retarget -= dt;
      if (e.retarget <= 0) {
        e.retarget = 0.25 + rng.nextDouble() * 0.15;
        CZ? best;
        var bd = 540.0 * 540.0;
        for (final z in fr) {
          final d2 = dist2(e.x, e.y, z.x, z.y);
          if (d2 < bd && !world.segmentBlocked(e.x, e.y, z.x, z.y)) {
            bd = d2;
            best = z;
          }
        }
        e.target = best;
        e.seen = best != null;
        if (best != null) e.sightMem = 7;
      }
      e.sightMem = math.max(0, e.sightMem - dt);
      final tg = e.target;
      final speed = d.speed * scale * diff.speed;
      var mx = 0.0, my = 0.0;
      var moving = false;
      if (tg != null && (tg.downed || tg.dead)) e.target = null;
      if (e.target != null) {
        final t = e.target!;
        final dist = distD(e.x, e.y, t.x, t.y);
        final ang = angleTo(e.x, e.y, t.x, t.y);
        e.face = ang;
        if (d.ranged) {
          if (dist > d.range * 0.8) {
            final a = _steer(e, ang);
            mx = math.cos(a);
            my = math.sin(a);
            moving = true;
          } else if (dist < d.range * 0.35) {
            mx = -math.cos(ang);
            my = -math.sin(ang);
            moving = true;
          }
          if (e.atkCd <= 0 && dist < d.range) {
            e.atkCd = 1 / (d.rate * (1 + 0.03 * lvl));
            e.atkAnim = 1;
            e.aggro = true;
            e.victim = t;
            final sp = 0.04 + (d.item9 ? 0.07 : 0.03);
            final a = ang + (rng.nextDouble() - 0.5) * sp * 2;
            bullets.add(EBullet(e.x + math.cos(a) * 16, e.y + math.sin(a) * 16, math.cos(a) * d.projSpeed, math.sin(a) * d.projSpeed,
                d.dmg * scale, d.range / d.projSpeed + 0.2, d.projKind, d.projColor, d.projKind == 2 ? 6 : 3.5, d.projKind == 2 && d.knock > 0 ? 70 : 0));
            particles.muzzle(e.x + math.cos(a) * 16, e.y + math.sin(a) * 16, a, d.projColor);
            _snd(d.projKind == 1 ? 'shoot_bow' : (d.rate > 5 ? 'shoot_smg' : 'shoot_pistol'), e.x, e.y, vol: 0.45, gap: 0.05);
          }
        } else {
          if (dist > d.range * 0.8 + t.r) {
            var a = ang;
            if (world.segmentBlocked(e.x, e.y, t.x, t.y)) a = world.flowDir(e.x, e.y) ?? ang;
            a = _steer(e, a);
            mx = math.cos(a);
            my = math.sin(a);
            moving = true;
          }
          if (e.atkCd <= 0 && dist < d.range + t.r + 6) {
            e.atkCd = 1 / (d.rate * (1 + 0.03 * lvl));
            e.atkAnim = 1;
            e.aggro = true;
            e.victim = t;
            _hurtZ(t, d.dmg * scale, ang, d.knock * 2.5);
            particles.slash(e.x, e.y, ang, d.range, d.cls == 2 ? 0xFFE8EEF4 : 0xFFFFE3EA);
            _snd('melee', e.x, e.y, vol: 0.5, gap: 0.05);
          }
        }
      } else if (e.sightMem > 0) {
        // alerted: head for the player
        final f = world.flowDir(e.x, e.y);
        if (f != null && dist2(e.x, e.y, player.x, player.y) > 90 * 90) {
          final a = _steer(e, f);
          mx = math.cos(a);
          my = math.sin(a);
          e.face = a;
          moving = true;
        }
      } else {
        // lost the trail: wander about
        e.wanderT -= dt;
        if (e.wanderT <= 0) {
          e.wanderT = 1.5 + rng.nextDouble() * 3;
          e.wander = rng.nextDouble() * kTau;
        }
        final a = _steer(e, e.wander);
        mx = math.cos(a) * 0.4;
        my = math.sin(a) * 0.4;
        e.face = a;
        moving = true;
      }
      // do not pile up on each other
      for (final o in enfs) {
        if (o == e || o.gone) continue;
        final d2 = dist2(e.x, e.y, o.x, o.y);
        if (d2 < 30 * 30 && d2 > 0.5) {
          final dd = math.sqrt(d2);
          mx += (e.x - o.x) / dd * 0.8;
          my += (e.y - o.y) / dd * 0.8;
          moving = true;
        }
      }
      if (moving) {
        final l = math.sqrt(mx * mx + my * my);
        if (l > 0.01) {
          final k = math.min(1.0, l);
          e.x += mx / l * speed * k * dt;
          e.y += my / l * speed * k * dt;
          e.walkT += dt * 10;
        }
      }
      world.resolve(e);
    }
    enfs.removeWhere((e) => e.gone);
  }

  void _updateBullets(double dt) {
    for (var i = bullets.length - 1; i >= 0; i--) {
      final b = bullets[i];
      b.life -= dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      var remove = b.life <= 0 || world.solidAt(b.x, b.y);
      if (!remove) {
        for (final z in friends) {
          if (dist2(b.x, b.y, z.x, z.y) < (z.r + b.size) * (z.r + b.size)) {
            final ang = math.atan2(b.vy, b.vx);
            _hurtZ(z, b.dmg, ang, b.blast > 0 ? 260 : 60);
            remove = true;
            if (b.blast > 0) {
              particles.explosion(b.x, b.y, b.blast);
              for (final o in friends.toList()) {
                if (o != z && dist2(o.x, o.y, b.x, b.y) < b.blast * b.blast) _hurtZ(o, b.dmg * 0.5, angleTo(b.x, b.y, o.x, o.y), 160);
              }
              _snd('explosion', b.x, b.y, vol: 0.6, gap: 0.1);
            }
            break;
          }
        }
      }
      if (remove) {
        if (b.blast > 0 && b.life > 0 && world.solidAt(b.x, b.y)) particles.explosion(b.x, b.y, b.blast * 0.6);
        bullets[i] = bullets.last;
        bullets.removeLast();
      }
    }
  }
}

extension _EnfItem on EnforcerDef {
  /// Rifles and miniguns are less accurate than pistols.
  bool get item9 => style.item == 9 || style.item == 16;
}
