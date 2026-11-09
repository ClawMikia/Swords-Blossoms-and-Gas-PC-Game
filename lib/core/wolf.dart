part of 'game.dart';

// ───────────────────────── Lone Wolf 独狼 ─────────────────────────
// The solo mode: no allies. All ten sub-modes live here; Game calls into this part file from a handful of hooks
// (constructor, update, kill, wave clear, game over, zombie AI). It shares Game's private members.

const int kBarricadeCost = 30;
const double kBarricadeHp = 260;
const double kBannerHp = 700;
const double kGateHp = 500;

class WolfFlag {
  final double homeX, homeY;
  double x, y, hold = 1;
  int state = 0; // 0 at its home spot, 1 carried, 2 planted
  int slot = -1;
  WolfFlag(this.homeX, this.homeY)
      : x = homeX,
        y = homeY;
}

class WolfScroll {
  final double x, y;
  bool taken = false;
  WolfScroll(this.x, this.y);
}

class WolfProp {
  final int kind; // 0 gate, 1 banner
  final double x, y, maxHp;
  double hp;
  WolfProp(this.kind, this.x, this.y, this.maxHp) : hp = maxHp;
  bool get alive => hp > 0;
}

/// What the HUD shows for the current sub-mode.
class WolfHud {
  final String title, line1, line2, bar, alert;
  final double frac;
  final bool danger;
  const WolfHud(this.title, this.line1, this.line2, this.bar, this.frac, {this.alert = '', this.danger = false});
}

class WolfState {
  final WolfModeDef def;
  double t = 0, timeLeft = 0, scale = 1, spawnAcc = 0, raidT = 0, raidX = 0, raidY = 0, speedBoost = 1;
  bool hasRaid = false, damaged = false, finished = false;
  // dojo
  final List<WolfProp> props = [];
  final List<int> barricades = [];
  int barricadesPlaced = 0;
  // flags
  final List<WolfFlag> flags = [];
  WolfFlag? carried;
  double holdAll = 0, nextRaid = 20;
  int stolen = 0;
  // scrolls / checkpoints
  final List<WolfScroll> scrolls = [];
  int scrollsGot = 0;
  final List<bool> checkpoints = [];
  // gas
  double ringR = 1500, gasTick = 0;
  // dawn
  double oil = 100;
  int oilCollected = 0;
  // rush
  int combo = 0, bestCombo = 0;
  double comboT = 0;
  // shadow
  double alarm = 0;
  int alarms = 0;
  bool alarmed = false;
  // results
  final List<(String, String)> rows = [];
  String headline = '', sub = '', rank = '';
  bool win = false;
  int honorGained = 0;
  bool newBest = false;
  WolfState(this.def);

  bool get usesWaves => def.waves > 0;
  bool get stealth => def.kind == WolfKind.shadow;
  int get plantedCount => flags.where((f) => f.state == 2).length;
  WolfProp? get banner {
    for (final p in props) {
      if (p.kind == 1) return p;
    }
    return null;
  }
}

const List<(double, double)> _ringPlan = [(40, 1500), (50, 1000), (30, 1000), (50, 600), (20, 600), (40, 300), (40, 300)];
const double kGasTotal = 270;

String _mmss(double s) {
  final v = s < 0 ? 0 : s.ceil();
  return '${(v ~/ 60).toString().padLeft(2, '0')}:${(v % 60).toString().padLeft(2, '0')}';
}

extension WolfGame on Game {
  WolfState get _w => wolf!;
  bool get wolfStealth => wolf?.stealth ?? false;

  // ───────────── setup ─────────────
  void _initWolf() {
    final d = kWolfModes[cfg.wolf];
    final w = WolfState(d);
    wolf = w;
    wave = 1;
    final wd = world;
    w.timeLeft = d.kind == WolfKind.torii || d.kind == WolfKind.flags || d.kind == WolfKind.scroll || d.kind == WolfKind.rush ? d.time : 0;
    w.scale = _wolfScaleFor(1);
    switch (d.kind) {
      case WolfKind.stand:
      case WolfKind.duel:
        break;
      case WolfKind.dojo:
        for (final g in wd.gates) {
          w.props.add(WolfProp(0, g.$1, g.$2, kGateHp));
        }
        w.props.add(WolfProp(1, wd.bannerX, wd.bannerY, kBannerHp));
        break;
      case WolfKind.torii:
        for (var i = 0; i < wd.spots.length; i++) {
          w.checkpoints.add(false);
        }
        _wolfPopulate(125, minDist: 700, fromX: 900);
        break;
      case WolfKind.flags:
        for (final s in wd.spots) {
          w.flags.add(WolfFlag(s.$1, s.$2));
          _wolfPopulateAround(s.$1, s.$2, 220, 8);
        }
        _wolfPopulate(26, minDist: 900);
        break;
      case WolfKind.gas:
        w.ringR = _ringAt(0);
        break;
      case WolfKind.dawn:
        break;
      case WolfKind.scroll:
        for (final s in wd.spots) {
          w.scrolls.add(WolfScroll(s.$1, s.$2));
          _wolfPopulateAround(s.$1, s.$2, 240, 4);
        }
        _wolfPopulate(40, minDist: 800);
        break;
      case WolfKind.shadow:
        _wolfPopulate(115, minDist: 650, fromX: 700);
        break;
      case WolfKind.rush:
        break;
    }
    bannerT = 3.6;
    bannerBoss = false;
    bannerTitle = d.kanji;
    bannerSub = d.name.toUpperCase();
    _toast('${d.kanji}  ${d.name}', d.tagline, d.kanji, life: 5);
    if (w.usesWaves) _wolfStartWave(1);
    world.navPlayer.build(player.x, player.y, force: true);
  }

  double _wolfScaleFor(int n) {
    final w = wolf!;
    switch (w.def.kind) {
      case WolfKind.stand:
        return n.toDouble();
      case WolfKind.dojo:
        return 0.5 + n * 0.95;
      case WolfKind.duel:
        return 3 + n * 2.2;
      case WolfKind.torii:
        return 6;
      case WolfKind.shadow:
        return 6;
      case WolfKind.flags:
        return 4 + w.t / 110;
      case WolfKind.gas:
        return 4 + w.t / 45;
      case WolfKind.dawn:
        return 4 + w.t / 40;
      case WolfKind.scroll:
        return 4 + w.t / 80;
      case WolfKind.rush:
        return 3 + w.t / 45;
    }
  }

  void _wolfStartWave(int n) {
    final w = _w;
    startWave(n);
    w.scale = _wolfScaleFor(n);
    if (w.def.kind == WolfKind.duel) {
      _queue.clear();
      const bosses = [16, 18, 17];
      final retainers = 5 + n * 4;
      for (var i = 0; i < retainers; i++) {
        _queue.add(_pickZombie(w.scale));
      }
      _queue.add(bosses[(n - 1).clamp(0, 2)]);
      waveTotal = _queue.length;
      bossWave = true;
      bannerBoss = true;
      bannerTitle = '第$n戦';
      bannerSub = 'ONI DUEL  ROUND $n / ${w.def.waves}';
    } else if (w.def.kind == WolfKind.dojo && n > 1) {
      _wolfRepairFraction(0.2);
    }
  }

  /// Called by Game._waveClear before the shop opens. Returns true when the run is over.
  bool _wolfWaveCleared() {
    final w = _w;
    if (wave >= w.def.waves) {
      _wolfFinish(true);
      return true;
    }
    return false;
  }

  void _wolfTagZombie(Zombie z) {
    if (wolf!.def.kind == WolfKind.dojo) z.wolfRole = (z.d.boss || rng.nextDouble() < 0.5) ? 1 : 0;
  }

  bool _wolfSpawnAt(int def, double x, double y, {bool dormant = false, int role = 0}) {
    if (zombies.length >= Game.maxZombies - 6) return false;
    _spawnZombie(def, x: x, y: y, dormant: dormant);
    zombies.last.wolfRole = role;
    return true;
  }

  void _wolfPopulate(int count, {double minDist = 650, double fromX = 0}) {
    var spawned = 0, tries = 0;
    while (spawned < count && tries++ < count * 6) {
      final pt = world.randomFreePoint(rng, px: world.spawnX, py: world.spawnY, minDist: minDist, r: 16);
      if (pt.$1 < fromX) continue;
      if (_wolfSpawnAt(_pickZombie(scaleWave), pt.$1, pt.$2, dormant: true)) spawned++;
    }
  }

  void _wolfPopulateAround(double cx, double cy, double r, int count) {
    var spawned = 0, tries = 0;
    while (spawned < count && tries++ < count * 8) {
      final a = rng.nextDouble() * kTau, d = 60 + rng.nextDouble() * r;
      final x = cx + math.cos(a) * d, y = cy + math.sin(a) * d;
      if (world.circleBlocked(x, y, 20)) continue;
      if (_wolfSpawnAt(_pickZombie(scaleWave), x, y, dormant: true)) spawned++;
    }
  }

  // ───────────── per frame ─────────────
  void _updateWolf(double dt) {
    final w = _w;
    if (w.finished) return;
    final d = w.def;
    w.t += dt;
    if (!w.usesWaves) w.scale = _wolfScaleFor(1);
    w.speedBoost = 1;
    if (w.comboT > 0) {
      w.comboT -= dt;
      if (w.comboT <= 0) w.combo = 0;
    }
    final p = player;
    switch (d.kind) {
      case WolfKind.stand:
      case WolfKind.duel:
        break;
      case WolfKind.dojo:
        _wolfTickDojo(dt);
        break;
      case WolfKind.torii:
        _wolfTimer(dt);
        _wolfTickCheckpoints();
        _wolfCheckGoal();
        break;
      case WolfKind.flags:
        _wolfTimer(dt);
        _wolfTickFlags(dt);
        break;
      case WolfKind.gas:
        _wolfTickGas(dt);
        _wolfSpawnTick(dt, (14 + w.t / 6).round().clamp(14, 58));
        break;
      case WolfKind.dawn:
        w.oil = math.max(0, w.oil - 0.55 * dt);
        w.speedBoost = w.oil < 25 ? 1.3 : 1.0;
        _wolfSpawnTick(dt, (14 + w.t / 240 * 40).round());
        if (w.t >= d.time) _wolfFinish(true);
        break;
      case WolfKind.scroll:
        _wolfTimer(dt);
        _wolfTickScrolls();
        _wolfSpawnTick(dt, (14 + w.t / 300 * 20).round());
        break;
      case WolfKind.shadow:
        _wolfTickShadow(dt);
        _wolfCheckGoal();
        break;
      case WolfKind.rush:
        _wolfTimer(dt);
        _wolfSpawnTick(dt, (38 + w.t / 150 * 42).round());
        if (kills >= d.goal) _wolfFinish(true);
        break;
    }
    if (p.downed && !w.finished) _wolfFinish(false, 'You fell in battle.');
  }

  void _wolfTimer(double dt) {
    final w = _w;
    w.timeLeft -= dt;
    if (w.timeLeft <= 0 && !w.finished) _wolfFinish(false, 'Time ran out.');
  }

  void _wolfSpawnTick(double dt, int want) {
    final w = _w;
    w.spawnAcc -= dt;
    if (w.spawnAcc > 0) return;
    w.spawnAcc = 0.22;
    if (zombies.length >= want || zombies.length >= Game.maxZombies - 8) return;
    double x, y;
    if (w.def.kind == WolfKind.gas) {
      final a = rng.nextDouble() * kTau, r = 500 + rng.nextDouble() * 520;
      x = clampD(player.x + math.cos(a) * r, 80, world.w - 80);
      y = clampD(player.y + math.sin(a) * r, 80, world.h - 80);
      if (distD(x, y, world.cx, world.cy) > w.ringR - 40 || world.circleBlocked(x, y, 18)) return;
    } else {
      final pt = world.randomFreePoint(rng, px: player.x, py: player.y, minDist: 650, maxDist: 1400, r: 16);
      x = pt.$1;
      y = pt.$2;
    }
    _wolfSpawnAt(_pickZombie(scaleWave), x, y);
  }

  // ───────────── Hold the Dojo ─────────────
  void _wolfTickDojo(double dt) {
    final w = _w;
    final b = w.banner;
    if (b != null && !b.alive) {
      _wolfFinish(false, 'The banner has fallen.');
      return;
    }
    w.raidT -= dt;
    if (w.raidT <= 0) {
      w.raidT = 7;
      final alive = [for (final pr in w.props) if (pr.alive) pr];
      if (alive.isNotEmpty) {
        // gates first while any stands, the banner once the gates are down
        final gates = alive.where((pr) => pr.kind == 0).toList();
        final pick = gates.isNotEmpty && rng.nextDouble() < 0.7 ? gates[rng.nextInt(gates.length)] : (b ?? alive.first);
        w.raidX = pick.x;
        w.raidY = pick.y;
        w.hasRaid = true;
        world.navPing.build(w.raidX, w.raidY, force: true);
      }
    }
    for (final z in zombies) {
      if (z.dead || !z.awake || z.spawnT > 0) continue;
      for (final pr in w.props) {
        if (!pr.alive) continue;
        final reach = z.r + (pr.kind == 1 ? 40.0 : 52.0);
        if (dist2(z.x, z.y, pr.x, pr.y) < reach * reach) {
          pr.hp -= z.dmg * 0.14 * dt;
          if (rng.nextDouble() < dt * 2) particles.impact(pr.x, pr.y, rng.nextDouble() * kTau, 0xFFE8B070);
          if (pr.hp <= 0) {
            particles.explosion(pr.x, pr.y, 60);
            _sfx('explosion', x: pr.x, y: pr.y, gap: 0.2, vol: 0.7);
            _toast(pr.kind == 1 ? 'The banner is down!' : 'A gate is broken!', pr.kind == 1 ? 'Your dojo has fallen.' : 'Raiders now head for the banner.', pr.kind == 1 ? '旗' : '門');
            if (pr.kind == 0) w.raidT = 0;
          }
        }
      }
    }
    _wolfBiteBarricades(dt);
  }

  void _wolfBiteBarricades(double dt) {
    final w = _w;
    if (w.barricades.isEmpty) return;
    for (final i in w.barricades) {
      final o = world.obstacles[i];
      if (o.dead) continue;
      for (final z in zombies) {
        if (z.dead || !z.awake || z.spawnT > 0) continue;
        final reach = z.r + o.r + 8;
        if (dist2(z.x, z.y, o.x, o.y) < reach * reach) {
          _damageObstacle(i, z.dmg * 0.3 * dt);
          if (o.dead) break;
        }
      }
    }
  }

  void _wolfBuild() {
    final w = wolf;
    if (w == null || phase != Phase.playing) return;
    if (w.def.kind != WolfKind.dojo && w.def.kind != WolfKind.flags) {
      _toast('No barricades here', 'Barricades work in Hold the Dojo and Flag Raid.', '壁', life: 2.4);
      return;
    }
    if (coins < kBarricadeCost) {
      _text(player.x, player.y - 30, 'Need $kBarricadeCost coins', 0xFFFF9A6A, size: 14, life: 1);
      return;
    }
    final alive = w.barricades.where((i) => !world.obstacles[i].dead).length;
    if (alive >= 24) {
      _text(player.x, player.y - 30, 'Barricade limit', 0xFFFF9A6A, size: 14, life: 1);
      return;
    }
    final ang = angleTo(player.x, player.y, aimX, aimY);
    final dist = clampD(distD(player.x, player.y, aimX, aimY), 64, 260);
    final x = player.x + math.cos(ang) * dist, y = player.y + math.sin(ang) * dist;
    var blocked = world.circleBlocked(x, y, 26);
    for (final z in zombies) {
      if (!z.dead && dist2(z.x, z.y, x, y) < (z.r + 24) * (z.r + 24)) blocked = true;
    }
    if (blocked) {
      _text(player.x, player.y - 30, 'Blocked', 0xFFFF9A6A, size: 14, life: 0.8);
      return;
    }
    coins -= kBarricadeCost;
    w.barricades.add(world.addObstacle(x, y, 12 + (w.barricadesPlaced % 4), hp: kBarricadeHp));
    w.barricadesPlaced++;
    particles.petalBurst(x, y, 8, 0xFFE8B070);
    _sfx('buy', gap: 0.05);
    if (w.barricadesPlaced >= 10) _ach('wolf_walls10');
  }

  void _wolfRepairFraction(double f) {
    final w = _w;
    for (final pr in w.props) {
      if (pr.alive) pr.hp = math.min(pr.maxHp, pr.hp + pr.maxHp * f);
    }
    for (final i in w.barricades) {
      final o = world.obstacles[i];
      if (!o.dead) o.hp = math.min(kBarricadeHp, o.hp + kBarricadeHp * f);
    }
    for (final fl in w.flags) {
      if (fl.state == 2) fl.hold = math.min(1, fl.hold + f);
    }
  }

  bool get wolfCanRepair {
    final w = wolf;
    if (w == null) return false;
    if (w.def.kind != WolfKind.dojo && w.def.kind != WolfKind.flags) return false;
    for (final pr in w.props) {
      if (pr.alive && pr.hp < pr.maxHp - 1) return true;
    }
    for (final i in w.barricades) {
      final o = world.obstacles[i];
      if (!o.dead && o.hp < kBarricadeHp - 1) return true;
    }
    for (final fl in w.flags) {
      if (fl.state == 2 && fl.hold < 0.99) return true;
    }
    return false;
  }

  void _wolfRepair() => _wolfRepairFraction(0.45);

  // ───────────── Flag Raid ─────────────
  void _wolfTickFlags(double dt) {
    final w = _w;
    final p = player;
    // pick up
    if (w.carried == null) {
      for (final f in w.flags) {
        if (f.state == 0 && dist2(p.x, p.y, f.x, f.y) < 56 * 56) {
          f.state = 1;
          w.carried = f;
          _text(p.x, p.y - 34, 'FLAG TAKEN', 0xFFFFE08A, size: 16, life: 1.2);
          _sfx('pickup', gap: 0.1);
          break;
        }
      }
    }
    final c = w.carried;
    if (c != null) {
      c.x = p.x;
      c.y = p.y;
      if (world.inTerritory(p.x, p.y)) {
        final used = {for (final f in w.flags) if (f.state == 2) f.slot};
        var slot = -1;
        for (var i = 0; i < world.slots.length; i++) {
          if (!used.contains(i)) {
            slot = i;
            break;
          }
        }
        if (slot >= 0) {
          c.slot = slot;
          c.x = world.slots[slot].$1;
          c.y = world.slots[slot].$2;
          c.state = 2;
          c.hold = 1;
          w.carried = null;
          particles.petalBurst(c.x, c.y, 14, 0xFFFFC2D1);
          _toast('Flag planted', '${w.plantedCount} / ${w.def.goal} flags hold your territory.', '旗', life: 2.6);
          _sfx('wave_clear', gap: 0.2);
          score += 300;
        }
      }
    }
    // zombies recapture planted flags
    for (final f in w.flags) {
      if (f.state != 2) continue;
      var near = 0;
      for (final z in zombies) {
        if (!z.dead && z.awake && z.spawnT <= 0 && dist2(z.x, z.y, f.x, f.y) < 110 * 110) near++;
      }
      if (near > 0) {
        f.hold -= math.min(0.5, 0.045 * near) * dt;
      } else {
        f.hold = math.min(1, f.hold + 0.02 * dt);
      }
      if (f.hold <= 0) {
        f.state = 0;
        f.x = f.homeX;
        f.y = f.homeY;
        f.hold = 1;
        f.slot = -1;
        w.stolen++;
        _toast('Flag stolen!', 'Take it back from the dead.', '旗');
        _sfx('boss_roar', gap: 0.3, vol: 0.6);
      }
    }
    // raid parties
    w.nextRaid -= dt;
    if (w.nextRaid <= 0) {
      w.nextRaid = 26;
      final planted = w.plantedCount;
      final n = 6 + planted * 4;
      var spawned = 0, tries = 0;
      while (spawned < n && tries++ < n * 5) {
        final pt = world.randomFreePoint(rng, px: world.spawnX, py: world.spawnY, minDist: 1400, r: 16);
        if (_wolfSpawnAt(_pickZombie(scaleWave), pt.$1, pt.$2, role: 1)) spawned++;
      }
      if (spawned > 0) {
        _toast('Raiders!', planted > 0 ? 'The dead march on your flags.' : 'A pack hunts you.', '襲', life: 2.6);
        _sfx('wave_start', gap: 0.3);
      }
    }
    w.raidT -= dt;
    if (w.raidT <= 0) {
      w.raidT = 5;
      final planted = [for (final f in w.flags) if (f.state == 2) f];
      if (planted.isEmpty) {
        w.hasRaid = false;
      } else {
        final f = planted[rng.nextInt(planted.length)];
        w.raidX = f.x;
        w.raidY = f.y;
        w.hasRaid = true;
        world.navPing.build(f.x, f.y, force: true);
      }
    }
    _wolfBiteBarricades(dt);
    if (w.plantedCount >= w.def.goal) {
      w.holdAll += dt;
      if (w.holdAll >= 3) _wolfFinish(true);
    } else {
      w.holdAll = 0;
    }
  }

  // ───────────── Race / Shadow: goal, checkpoints ─────────────
  void _wolfCheckGoal() {
    final w = _w;
    if (!world.hasGoal || w.finished) return;
    if (dist2(player.x, player.y, world.goalX, world.goalY) < 110 * 110) _wolfFinish(true);
  }

  void _wolfTickCheckpoints() {
    final w = _w;
    for (var i = 0; i < w.checkpoints.length; i++) {
      if (w.checkpoints[i]) continue;
      final s = world.spots[i];
      if (dist2(player.x, player.y, s.$1, s.$2) < 110 * 110) {
        w.checkpoints[i] = true;
        w.timeLeft += 15;
        _toast('Checkpoint torii', '+15 seconds. Something stirs ahead…', '鳥居', life: 2.8);
        _sfx('wave_clear', gap: 0.2);
        particles.petalBurst(s.$1, s.$2, 18, 0xFFFFC2D1);
        var n = 0, tries = 0;
        while (n < 7 && tries++ < 40) {
          final x = s.$1 + 520 + rng.nextDouble() * 500, y = 120 + rng.nextDouble() * (world.h - 240);
          if (x > world.w - 500 || world.circleBlocked(x, y, 20)) continue;
          if (_wolfSpawnAt(_pickZombie(scaleWave), x, y)) n++;
        }
      }
    }
  }

  // ───────────── Scroll Hunt ─────────────
  void _wolfTickScrolls() {
    final w = _w;
    for (final s in w.scrolls) {
      if (s.taken) continue;
      if (dist2(player.x, player.y, s.x, s.y) < 52 * 52) {
        s.taken = true;
        w.scrollsGot++;
        w.timeLeft += 15;
        score += 250;
        particles.petalBurst(s.x, s.y, 16, 0xFFFFE08A);
        _toast('Scroll recovered', '${w.scrollsGot} / ${w.def.goal}  ·  +15 seconds', '巻', life: 2.6);
        _sfx('wave_clear', gap: 0.2);
        if (w.scrollsGot >= w.def.goal) _wolfFinish(true);
      }
    }
  }

  // ───────────── Gas Lockdown ─────────────
  double _ringAt(double t) {
    var from = _ringPlan.first.$2;
    var tt = t;
    for (final seg in _ringPlan) {
      if (tt <= seg.$1) return from + (seg.$2 - from) * (tt / seg.$1);
      tt -= seg.$1;
      from = seg.$2;
    }
    return from;
  }

  void _wolfTickGas(double dt) {
    final w = _w;
    w.ringR = _ringAt(w.t);
    final p = player;
    if (distD(p.x, p.y, world.cx, world.cy) > w.ringR) {
      final dps = 3 + 9 * (w.t / kGasTotal);
      p.poisonT = math.max(p.poisonT, 0.35);
      p.poisonDps = math.max(p.poisonDps, dps);
    }
    w.gasTick -= dt;
    if (w.gasTick <= 0) {
      w.gasTick = 0.5;
      for (final z in zombies) {
        if (!z.dead && distD(z.x, z.y, world.cx, world.cy) > w.ringR + 20) _hurtZombie(z, 8 + w.t / 12, 0, shownByPlayer: false, src: 2);
      }
    }
    if (w.t >= kGasTotal) _wolfFinish(true);
  }

  // ───────────── Shadow Infiltration ─────────────
  void _wolfNotice(Zombie z) {
    final w = wolf;
    if (w == null || !w.stealth) return;
    w.alarm = math.min(110, w.alarm + 14);
  }

  void _wolfNoiseWake(int woken) {
    final w = wolf;
    if (w == null || !w.stealth) return;
    w.alarm = math.min(110, w.alarm + 5.0 * woken);
  }

  void _wolfTickShadow(double dt) {
    final w = _w;
    var hunting = 0;
    for (final z in zombies) {
      if (!z.dead && z.awake && z.sees) hunting++;
    }
    if (hunting == 0) w.alarm = math.max(0, w.alarm - 7 * dt);
    if (!w.alarmed && w.alarm >= 100) {
      w.alarmed = true;
      w.alarms++;
      for (final z in zombies) {
        if (!z.dead) {
          z.awake = true;
          z.huntT = 8;
        }
      }
      var n = 0, tries = 0;
      while (n < 14 && tries++ < 60) {
        final pt = world.randomFreePoint(rng, px: player.x, py: player.y, minDist: 600, maxDist: 1100, r: 16);
        if (_wolfSpawnAt(_pickZombie(scaleWave), pt.$1, pt.$2)) n++;
      }
      _toast('ALARM!', 'The keep is awake. Reinforcements are coming.', '警', life: 3.2);
      _sfx('boss_roar', gap: 0.3, vol: 0.7);
      shake = math.max(shake, 0.6);
    }
    if (w.alarmed && w.alarm < 15) w.alarmed = false;
  }

  // ───────────── kills, pickups, hooks ─────────────
  void _wolfOnKill(Zombie z) {
    final w = wolf;
    if (w == null) return;
    if (w.def.kind == WolfKind.rush) {
      w.combo++;
      w.comboT = 3.2;
      if (w.combo > w.bestCombo) w.bestCombo = w.combo;
      score += z.d.xp * w.combo;
      if (w.combo % 10 == 0) {
        w.timeLeft += 3;
        _text(player.x, player.y - 40, 'COMBO ${w.combo}  +3s', 0xFFFFE08A, size: 17, life: 1.1);
      }
      if (w.combo >= 30) _ach('wolf_combo30');
    } else if (w.def.kind == WolfKind.dawn) {
      if (z.d.boss) {
        pickups.add(Pickup(7, z.x - 20, z.y, 0, 40, 0));
        pickups.add(Pickup(7, z.x + 20, z.y, 0, 40, 1));
      } else if (rng.nextDouble() < 0.09) {
        pickups.add(Pickup(7, z.x, z.y, 0, 30, 0));
      }
    }
  }

  void _wolfCollectOil() {
    final w = _w;
    w.oil = math.min(100, w.oil + 28);
    w.oilCollected++;
    _text(player.x, player.y - 28, 'OIL +28', 0xFFFFC060, size: 16, life: 1.1);
    particles.pickup(player.x, player.y, 0xFFFFB84A);
    _sfx('pickup', gap: 0.05);
    if (w.oilCollected >= 10) _ach('wolf_oil');
  }

  /// Zombies sent to raid the banner, gates or flags. Returns true when it moved the zombie this frame.
  bool _wolfZombieHook(Zombie z, double dt) {
    final w = wolf;
    if (w == null || z.wolfRole == 0 || !w.hasRaid || !z.awake) return false;
    if (!player.downed && dist2(z.x, z.y, player.x, player.y) < 230 * 230) return false;
    final tx = w.raidX, ty = w.raidY;
    final dist = distD(z.x, z.y, tx, ty);
    var ang = angleTo(z.x, z.y, tx, ty);
    if (dist > 62) {
      z.losT -= dt;
      if (z.losT <= 0) {
        z.losT = 0.3 + rng.nextDouble() * 0.2;
        z.hasLos = dist < 900 && !world.segmentBlocked(z.x, z.y, tx, ty);
      }
      if (!z.hasLos) {
        final a = world.navPing.dirAt(z.x, z.y);
        if (a != null) ang = a;
      }
      z.stuckT += dt;
      if (z.stuckT >= 0.3) {
        if (dist2(z.x, z.y, z.lastX, z.lastY) < math.pow(z.speed * 0.3 * 0.2, 2)) {
          z.detourT = 0.7;
          z.detourDir = rng.nextBool() ? 1 : -1;
        }
        z.lastX = z.x;
        z.lastY = z.y;
        z.stuckT = 0;
      }
      if (z.detourT > 0) {
        z.detourT -= dt;
        ang += z.detourDir * 1.3;
      }
      final sp = z.speed * (z.slowT > 0 ? 0.6 : 1.0) * w.speedBoost;
      z.vx = math.cos(ang) * sp;
      z.vy = math.sin(ang) * sp;
      z.x += z.vx * dt;
      z.y += z.vy * dt;
      _separate(z);
      world.resolveCircle(z);
      z.face = ang;
      z.walkT += dt * (0.05 + math.sqrt(z.vx * z.vx + z.vy * z.vy) / 22);
    } else {
      z.face = ang;
      z.walkT += dt * 0.5;
      if (z.atkCd <= 0) {
        z.atkCd = 0.9;
        z.swing = 1;
      }
    }
    return true;
  }

  // ───────────── bokken guard ─────────────
  /// True when the guarding player absorbs a hit coming from (sx, sy).
  bool _blockCheck(double sx, double sy) {
    final p = player;
    if (isSpecial && this.sp!.kind == 3) return !_isShieldBroken(); // Riot Wall: every attack bounces off, from any side, while the shield holds
    if (!p.blocking) return false;
    return angleDiff(p.face, angleTo(p.x, p.y, sx, sy)).abs() < _shieldArcNow();
  }

  void _guardParry(double sx, double sy, {Zombie? z, double dmg = 10}) {
    final p = player;
    if (isSpecial && this.sp!.kind == 3) _riotDrain(dmg);
    final a = angleTo(p.x, p.y, sx, sy);
    particles.impact(p.x + math.cos(a) * 22, p.y + math.sin(a) * 22, a, 0xFFFFE08A);
    _sfx('impact', x: p.x, y: p.y, gap: 0.08, vol: 0.8);
    save.guards++;
    needsSave = true;
    if (save.guards >= 30) _ach('wolf_guard30');
    if (z != null) {
      z.kbx += math.cos(a + kPi) * 260;
      z.kby += math.sin(a + kPi) * 260;
      z.atkCd = math.max(z.atkCd, 0.9);
      if (!z.d.boss) z.stunT = math.max(z.stunT, 0.5);
    }
  }

  // ───────────── iaido ─────────────
  void _updateIaido(double dt, WeaponDef w, double dmgScale) {
    final p = player;
    p.iaiCd -= dt;
    p.iaiFlash = math.max(0, p.iaiFlash - dt);
    if (input.fire && p.iaiCd <= 0 && p.reloadT <= 0) {
      if (p.iaiCharge == 0) _sfx('charge', gap: 0.2, vol: 0.5);
      p.iaiCharge = math.min(1.2, p.iaiCharge + dt);
    } else if (p.iaiCharge > 0) {
      final c = p.iaiCharge;
      p.iaiCharge = 0;
      if (p.iaiCd > 0) return;
      // release: dash forward and cut everything in a wide arc. A quick tap is a short, light draw.
      final power = 0.45 + clampD(c / 0.6, 0, 1) * 1.1;
      final ang = p.face;
      final dashDist = 90 + 190 * clampD(c / 0.6, 0, 1);
      final k0 = kills;
      var tx = p.x, ty = p.y;
      final steps = (dashDist / 12).ceil();
      for (var i = 0; i < steps; i++) {
        final nx = tx + math.cos(ang) * 12, ny = ty + math.sin(ang) * 12;
        if (world.circleBlocked(nx, ny, p.r)) break;
        tx = nx;
        ty = ny;
      }
      particles.dashTrail(p.x, p.y, 0xFFBFE9FF);
      p.x = tx;
      p.y = ty;
      p.iframes = math.max(p.iframes, 0.2);
      p.iaiFlash = 0.3;
      p.iaiCd = 1.0 + 0.5 * power;
      p.fireCd = 0.35;
      p.swingDir = -p.swingDir;
      _sfx('dash', gap: 0.05);
      _meleeSwing(p, w.reach * (0.9 + 0.5 * power), w.arc + 0.5, w.damage * dmgScale * power * 2.1, ang, p.critChance + 0.25, true, knock: w.knock * (0.7 + power), color: 0xFFBFE9FF);
      shake = math.max(shake, 0.25 + 0.2 * power);
      if (kills - k0 >= 5) _ach('wolf_iai5');
    }
  }

  // ───────────── objective helpers for HUD / painter / minimap ─────────────
  double get wolfLightFrac => wolf == null ? 1 : clampD(wolf!.oil / 100, 0, 1);

  (double, double)? get wolfTarget {
    final w = wolf;
    if (w == null || w.finished) return null;
    final p = player;
    switch (w.def.kind) {
      case WolfKind.torii:
      case WolfKind.shadow:
        for (var i = 0; i < w.checkpoints.length; i++) {
          if (!w.checkpoints[i]) return world.spots[i];
        }
        return (world.goalX, world.goalY);
      case WolfKind.flags:
        if (w.carried != null) return ((world.terrX0 + world.terrX1) / 2, (world.terrY0 + world.terrY1) / 2);
        (double, double)? best;
        var bd = double.infinity;
        for (final f in w.flags) {
          if (f.state != 0) continue;
          final d = dist2(p.x, p.y, f.x, f.y);
          if (d < bd) {
            bd = d;
            best = (f.x, f.y);
          }
        }
        return best;
      case WolfKind.scroll:
        (double, double)? best;
        var bd = double.infinity;
        for (final s in w.scrolls) {
          if (s.taken) continue;
          final d = dist2(p.x, p.y, s.x, s.y);
          if (d < bd) {
            bd = d;
            best = (s.x, s.y);
          }
        }
        return best;
      case WolfKind.gas:
        if (distD(p.x, p.y, world.cx, world.cy) > w.ringR - 60) return (world.cx, world.cy);
        return null;
      default:
        return null;
    }
  }

  String get wolfTargetLabel {
    final w = wolf;
    final t = wolfTarget;
    if (w == null || t == null) return '';
    final m = (distD(player.x, player.y, t.$1, t.$2) / 10).round();
    switch (w.def.kind) {
      case WolfKind.torii:
      case WolfKind.shadow:
        return '鳥居 $m m';
      case WolfKind.flags:
        return (w.carried != null ? '家 ' : '旗 ') + '$m m';
      case WolfKind.scroll:
        return '巻 $m m';
      case WolfKind.gas:
        return '安全 $m m';
      default:
        return '$m m';
    }
  }

  WolfHud wolfHud() {
    final w = _w;
    final d = w.def;
    final title = '${d.kanji}  ${d.name}';
    final p = player;
    switch (d.kind) {
      case WolfKind.stand:
        return WolfHud(title, 'Wave $wave / ${d.waves}${bossWave ? '  ·  BOSS' : ''}', '', 'Foes left $zombiesLeft', waveTotal == 0 ? 0 : 1 - zombiesLeft / waveTotal, danger: bossWave);
      case WolfKind.duel:
        return WolfHud(title, 'Round $wave / ${d.waves}', 'Defeat the oni and his retainers', 'Foes left $zombiesLeft', waveTotal == 0 ? 0 : 1 - zombiesLeft / waveTotal, danger: true);
      case WolfKind.dojo:
        final b = w.banner;
        final gates = w.props.where((x) => x.kind == 0 && x.alive).length;
        final gateTotal = w.props.where((x) => x.kind == 0).length;
        final alive = w.barricades.where((i) => !world.obstacles[i].dead).length;
        return WolfHud(title, 'Wave $wave / ${d.waves}${bossWave ? '  ·  BOSS' : ''}', 'Gates $gates/$gateTotal  ·  Barricades $alive  ·  B = build ($kBarricadeCost coins)', 'Banner ${(b?.hp ?? 0).round()} / ${kBannerHp.round()}',
            b == null ? 0 : clampD(b.hp / b.maxHp, 0, 1),
            danger: b != null && b.hp < b.maxHp * 0.3);
      case WolfKind.torii:
        final done = w.checkpoints.where((c) => c).length;
        final prog = clampD((p.x - world.spawnX) / (world.goalX - world.spawnX), 0, 1).toDouble();
        return WolfHud(title, 'Time ${_mmss(w.timeLeft)}', 'Checkpoints $done/${w.checkpoints.length}', 'Road ${(prog * 100).round()}%', prog, danger: w.timeLeft < 20);
      case WolfKind.flags:
        final c = w.carried != null ? '  ·  carrying a flag, run home!' : '';
        return WolfHud(title, 'Time ${_mmss(w.timeLeft)}', 'Planted ${w.plantedCount}/${d.goal}  ·  stolen ${w.stolen}$c', w.holdAll > 0 ? 'Holding… ${(w.holdAll / 3 * 100).round()}%' : 'Flags planted ${w.plantedCount}/${d.goal}',
            w.holdAll > 0 ? w.holdAll / 3 : w.plantedCount / d.goal, danger: w.timeLeft < 40);
      case WolfKind.gas:
        final out = distD(p.x, p.y, world.cx, world.cy) > w.ringR;
        return WolfHud(title, 'Survive ${_mmss(kGasTotal - w.t)}', 'Safe radius ${(w.ringR / 10).round()} m', out ? 'OUTSIDE THE RING' : 'Inside the ring', clampD(w.t / kGasTotal, 0, 1), danger: out, alert: out ? 'POISON FOG! Get back inside!' : '');
      case WolfKind.dawn:
        return WolfHud(title, 'Dawn in ${_mmss(d.time - w.t)}', 'Oil ${(w.oil).round()}%  ·  flasks ${w.oilCollected}', 'Lantern', clampD(w.oil / 100, 0, 1), danger: w.oil < 25, alert: w.oil < 25 ? 'The dark makes them faster. Find oil!' : '');
      case WolfKind.scroll:
        return WolfHud(title, 'Time ${_mmss(w.timeLeft)}', 'Scrolls ${w.scrollsGot}/${d.goal}', 'Scrolls ${w.scrollsGot}/${d.goal}', w.scrollsGot / d.goal, danger: w.timeLeft < 30);
      case WolfKind.shadow:
        final m = (distD(p.x, p.y, world.goalX, world.goalY) / 10).round();
        return WolfHud(title, 'Exit $m m', 'Alarms raised ${w.alarms}  ·  blades are quiet, guns are loud', 'Alarm ${w.alarm.clamp(0, 100).round()}%', clampD(w.alarm / 100, 0, 1), danger: w.alarm > 60, alert: w.alarmed ? 'ALARM! The keep is awake.' : '');
      case WolfKind.rush:
        return WolfHud(title, 'Time ${_mmss(w.timeLeft)}', 'Kills $kills/${d.goal}  ·  combo x${w.combo}', 'Quota ${(kills / d.goal * 100).clamp(0, 100).round()}%', clampD(kills / d.goal, 0, 1), danger: w.timeLeft < 20);
    }
  }

  // ───────────── finish ─────────────
  void _wolfFinish(bool win, [String reason = '']) {
    final w = wolf;
    if (w == null || w.finished) return;
    w.finished = true;
    w.win = win;
    final d = w.def;
    final timed = d.timed;
    final elapsed = w.t;
    var bonus = 0;
    var quality = 0.0;
    if (win) {
      bonus += 2000;
      if (d.kind == WolfKind.torii || d.kind == WolfKind.flags || d.kind == WolfKind.scroll || d.kind == WolfKind.rush) {
        bonus += math.max(0, w.timeLeft).round() * 10;
        quality = clampD(w.timeLeft / d.time, 0, 1).toDouble();
      } else if (d.kind == WolfKind.shadow) {
        bonus += w.alarms == 0 ? 3000 : math.max(0, 2000 - w.alarms * 500);
        quality = w.alarms == 0 ? 1.0 : math.max(0.0, 1 - w.alarms * 0.3);
      } else if (d.kind == WolfKind.dojo) {
        final b = w.banner;
        quality = b == null ? 0.5 : clampD(b.hp / b.maxHp, 0, 1).toDouble();
        bonus += (quality * 1500).round();
      } else {
        quality = clampD(player.hp / player.maxHp, 0, 1).toDouble();
        bonus += (quality * 1000).round();
      }
      if (!w.damaged) {
        bonus += 1000;
        _ach('wolf_untouched');
      }
    }
    final total = score + bonus;
    final honor = (((d.honorBase * 1.5 + kills * 0.3) * (win ? 1.0 : 0.3)) * honorMul).round();
    _recordQuests(win: win);
    w.honorGained = honor;
    final prevBest = save.wolfBest[d.id] ?? 0;
    w.newBest = total > prevBest;
    if (w.newBest) save.wolfBest[d.id] = total;
    if (win) {
      save.wolfWins[d.id] = (save.wolfWins[d.id] ?? 0) + 1;
      if (timed) {
        final prev = save.wolfBestTime[d.id];
        if (prev == null || elapsed < prev) save.wolfBestTime[d.id] = elapsed.round();
      }
      _ach('wolf_first');
      _ach('wolf_${d.id}');
      if (d.kind == WolfKind.shadow && w.alarms == 0) _ach('wolf_ghost');
      if (kWolfModes.every((m) => (save.wolfWins[m.id] ?? 0) > 0)) _ach('wolf_all');
    }
    w.rank = win ? wolfRank(0.6 + 0.4 * quality) : '';
    w.headline = win ? '勝利  ${d.name} complete' : '敗北  ${d.name} failed';
    w.sub = win ? d.tagline : (reason.isEmpty ? 'The wolf falls.' : reason);
    w.rows
      ..clear()
      ..add(('Zombies defeated', '$kills'))
      ..add(('Score', '$total'))
      ..add(('Time', _mmss(elapsed)))
      ..add(('Honor', '+$honor'));
    if (win) w.rows.add(('Rank', w.rank));
    if (d.kind == WolfKind.shadow) w.rows.add(('Alarms raised', '${w.alarms}'));
    if (d.kind == WolfKind.rush) w.rows.add(('Best combo', 'x${w.bestCombo}'));
    if (d.kind == WolfKind.dojo) w.rows.add(('Barricades raised', '${w.barricadesPlaced}'));
    if (d.kind == WolfKind.flags) w.rows.add(('Flags stolen back from you', '${w.stolen}'));
    if (d.kind == WolfKind.dawn) w.rows.add(('Oil flasks', '${w.oilCollected}'));
    if (win && timed && save.wolfBestTime[d.id] != null) w.rows.add(('Best time', _mmss(save.wolfBestTime[d.id]!.toDouble())));
    score = total;
    save.honor += honor;
    save.honorEarned += honor;
    save.totalKills += kills;
    save.runs++;
    save.wolfRuns++;
    if (save.runs >= 10) _ach('veteran');
    summary = RunSummary(wave, kills, total, honor, coinsCollected, w.newBest);
    phase = win ? Phase.victory : Phase.gameOver;
    bullets.clear();
    needsSave = true;
    _sfx(win ? 'victory' : 'gameover', gap: 0.5);
  }
}
