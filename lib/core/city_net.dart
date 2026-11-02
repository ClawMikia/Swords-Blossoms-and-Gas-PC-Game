part of 'city_game.dart';

// ───────────────────────── Zombie City multiplayer (PvP) ─────────────────────────
// Same idea as the co-op engine: the host simulates the city, every guest is a human-controlled zombie on the host and
// runs a mirror CityGame that only predicts its own movement and draws snapshots. In a multiplayer city the human
// zombies are rivals: breath and burst hurt other humans too, fallen zombies respawn, and the match ends on a timer.
// Lone Wolf has no multiplayer; this file only serves Zombie City.

double _cd(dynamic v, [double d = 0]) => v is num ? v.toDouble() : d;
int _ci(dynamic v, [int d = 0]) => v is num ? v.toInt() : d;
List<dynamic> _cl(dynamic v) => v is List ? v : const [];
double _c1(double v) => (v * 10).round() / 10;

/// A human guest on the host.
class CPeer {
  final int pid;
  final String name;
  final CZ z;
  double age = 0;
  double tx = 0, ty = 0, ax = 0, ay = 0;
  double respawn = 0;
  bool fire = false, hasPos = false, burstReq = false;
  int lastBurst = 0;
  CPeer(this.pid, this.name, this.z);
}

class PvpStat {
  int frags = 0, deaths = 0;
}

/// One line of the scoreboard.
class PvpRow {
  final int pid;
  final String name;
  final int frags, deaths, zombie;
  final bool me;
  const PvpRow(this.pid, this.name, this.frags, this.deaths, this.zombie, this.me);
}

class NetCityMirror {
  final Map<int, CBody> byId = {}; // civs, enforcers and allies by host identity id
  final Map<CBody, (double, double)> target = {};
  final Map<int, CZ> peers = {}; // human zombies by pid
  final Map<int, CZ> allyById = {};
  final Map<int, Civ> civById = {};
  final Map<int, Enf> enfById = {};
  int myPid = 0;
  int burst = 0;
  bool gotFirst = false;
}

extension NetCity on CityGame {
  bool _isPeer(CZ z) {
    for (final p in peers) {
      if (identical(p.z, z)) return true;
    }
    return false;
  }

  PvpStat _stat(CZ z) => pvpStats.putIfAbsent(z, () => PvpStat());

  // ───────────────────────── host ─────────────────────────

  CPeer addPeer(int pid, String name, int zombieIdx) {
    final zi = zombieIdx.clamp(0, kCityZombies.length - 1).toInt();
    final d = kCityZombies[zi];
    final spot = _findSpot(player.x, player.y, 150, 700) ?? (player.x + 60.0 * pid, player.y);
    final z = CZ(spot.$1, spot.$2, zi, d.style, false, d.hp, d.speed, d.breath, d.breathRange, d.burstRadius, d.burstDmg, d.burstCd, d.regen, r: 14 * d.style.size);
    final p = CPeer(pid, name, z);
    p.tx = z.x;
    p.ty = z.y;
    peers.add(p);
    allies.add(z);
    pvpStats[z] = PvpStat();
    if (matchT <= 0) matchT = CityGame.matchSeconds;
    return p;
  }

  void removePeer(int pid) {
    for (final p in peers.toList()) {
      if (p.pid != pid) continue;
      peers.remove(p);
      allies.remove(p.z);
      _text(p.z.x, p.z.y - 24, '${p.name} left', 0xFFB0B0B0, size: 13, life: 1.5);
    }
  }

  void netFeed(int pid, Map<String, dynamic> m) {
    for (final p in peers) {
      if (p.pid != pid) continue;
      p.age = 0;
      p.tx = _cd(m['x'], p.tx);
      p.ty = _cd(m['y'], p.ty);
      p.ax = _cd(m['ax'], p.ax);
      p.ay = _cd(m['ay'], p.ay);
      p.fire = _ci(m['f']) == 1;
      final b = _ci(m['bu'], p.lastBurst);
      if (b != p.lastBurst) {
        p.lastBurst = b;
        p.burstReq = true;
      }
      p.hasPos = true;
    }
  }

  void _updatePeers(double dt) {
    for (final p in peers.toList()) {
      final z = p.z;
      p.age += dt;
      z.hitFlash = math.max(0, z.hitFlash - dt);
      z.burstFlash = math.max(0, z.burstFlash - dt);
      z.burstT = math.max(0, z.burstT - dt);
      z.breathing = false;
      z.x += z.kx * dt;
      z.y += z.ky * dt;
      z.kx *= math.max(0, 1 - 9 * dt);
      z.ky *= math.max(0, 1 - 9 * dt);
      if (p.age > 10) {
        removePeer(p.pid);
        continue;
      }
      if (z.downed) {
        p.burstReq = false;
        p.respawn += dt;
        if (p.respawn > 4) {
          p.respawn = 0;
          _respawnZ(z);
        }
        continue;
      }
      z.hp = math.min(z.maxHp, z.hp + z.regen * dt);
      if (p.hasPos) {
        final tx = p.tx.clamp(30.0, world.w - 30.0).toDouble(), ty = p.ty.clamp(30.0, world.h - 30.0).toDouble();
        final k = math.min(1.0, dt * 16);
        final nx = z.x + (tx - z.x) * k, ny = z.y + (ty - z.y) * k;
        if ((nx - z.x).abs() + (ny - z.y).abs() > 0.4) z.walkT += dt * 9;
        z.x = nx;
        z.y = ny;
        world.resolve(z);
      }
      z.face = angleTo(z.x, z.y, p.ax, p.ay);
      if (p.fire) _breath(z, dt);
      if (p.burstReq) {
        p.burstReq = false;
        if (z.burstT <= 0) _burst(z);
      }
    }
  }

  /// A fallen human zombie comes back at full health somewhere else in the city.
  void _respawnZ(CZ z) {
    final spot = _findSpot(world.w / 2, world.h / 2, 0, math.min(world.w, world.h) * 0.45) ?? (world.w / 2, world.h / 2);
    z.x = spot.$1;
    z.y = spot.$2;
    z.kx = 0;
    z.ky = 0;
    z.hp = z.maxHp;
    z.downed = false;
    z.reviveProg = 0;
    z.burstT = 2;
    _stat(z).deaths++;
    if (identical(z, player)) _downT = 0;
    particles.petalBurst(z.x, z.y, 10, 0xFF9AE04A);
    _snd('revive', z.x, z.y, gap: 0.1);
  }

  void _updateMatch(double dt) {
    if (peers.isEmpty || phase != CityPhase.playing) return;
    matchT -= dt;
    if (matchT <= 0) {
      matchT = 0;
      phase = CityPhase.gameOver;
      _snd('gameover', player.x, player.y, gap: 0);
    }
  }

  Iterable<CZ> get _humans sync* {
    yield player;
    for (final p in peers) {
      yield p.z;
    }
  }

  void _pvpHit(CZ victim, CZ attacker, double dmg, double ang, double knock) {
    if (victim.downed || victim.dead) return;
    _hurtZ(victim, dmg, ang, knock);
    if (victim.downed) {
      _stat(attacker).frags++;
      _text(victim.x, victim.y - 30, 'DOWN!', 0xFFFF6A6A, size: 15, life: 1.0);
    }
  }

  /// Bad breath is a cone: humans standing in it are hurt too (never the breather itself).
  void _pvpBreath(CZ z, double ang, double dps, double range, double dt) {
    if (peers.isEmpty || (!identical(z, player) && !_isPeer(z))) return;
    for (final t in _humans) {
      if (identical(t, z) || t.downed) continue;
      final d = distD(z.x, z.y, t.x, t.y);
      if (d > range + t.r) continue;
      if (angleDiff(ang, angleTo(z.x, z.y, t.x, t.y)).abs() > 0.5) continue;
      if (world.segmentBlocked(z.x, z.y, t.x, t.y)) continue;
      _pvpHit(t, z, dps * dt, ang, 0);
    }
  }

  void _pvpBurst(CZ z, double rad, double dmg) {
    if (peers.isEmpty || (!identical(z, player) && !_isPeer(z))) return;
    for (final t in _humans) {
      if (identical(t, z) || t.downed) continue;
      final d = distD(z.x, z.y, t.x, t.y);
      if (d > rad + t.r) continue;
      _pvpHit(t, z, dmg * (1 - 0.35 * d / rad) * 0.8, angleTo(z.x, z.y, t.x, t.y), 260);
    }
  }

  List<PvpRow> pvpBoard() {
    final rows = <PvpRow>[];
    if (mirror) return board;
    rows.add(PvpRow(0, hostName, _stat(player).frags, _stat(player).deaths, cfg.zombie, true));
    for (final p in peers) {
      rows.add(PvpRow(p.pid, p.name, _stat(p.z).frags, _stat(p.z).deaths, p.z.def, false));
    }
    rows.sort((a, b) => b.frags != a.frags ? b.frags.compareTo(a.frags) : a.deaths.compareTo(b.deaths));
    return rows;
  }

  Map<String, dynamic> netSnapshot(List<List<dynamic>> events) {
    final humans = [for (final z in _humans) z];
    bool near(double x, double y) {
      for (final h in humans) {
        final dx = h.x - x, dy = h.y - y;
        if (dx * dx + dy * dy < 1400.0 * 1400.0) return true;
      }
      return false;
    }

    List<dynamic> zrow(int pid, String name, CZ z) => [
          pid,
          _c1(z.x),
          _c1(z.y),
          _c1(z.face),
          _c1(z.hp),
          _c1(z.maxHp),
          (z.downed ? 1 : 0) | (z.breathing ? 2 : 0),
          _c1(z.burstT),
          _c1(z.burstFlash),
          z.def,
          _stat(z).frags,
          _stat(z).deaths,
          name,
          _c1(z.reviveProg),
        ];
    final pl = <List<dynamic>>[zrow(0, hostName, player)];
    for (final p in peers) {
      pl.add(zrow(p.pid, p.name, p.z));
    }
    final al = <List<dynamic>>[];
    for (final a in allies) {
      if (a.dead || _isPeer(a)) continue;
      final civType = a.def >= 0 ? -1 : kCivilians.indexWhere((c) => identical(c.style, a.style));
      al.add([
        identityHashCode(a),
        a.def,
        civType,
        _c1(a.x),
        _c1(a.y),
        _c1(a.face),
        _c1(a.hp),
        _c1(a.maxHp),
        (a.downed ? 1 : 0) | (a.breathing ? 2 : 0),
        _c1(a.burstFlash),
        _c1(a.reviveProg),
        _c1(a.r),
      ]);
    }
    final cs = <List<dynamic>>[];
    for (final c in civs) {
      if (c.dead || !near(c.x, c.y)) continue;
      cs.add([identityHashCode(c), c.type, _c1(c.x), _c1(c.y), _c1(c.face), _c1(c.hp), _c1(c.maxHp), (c.aware ? 1 : 0) | (c.panicT > 0 ? 2 : 0), _c1(c.r)]);
      if (cs.length >= 220) break;
    }
    final es = <List<dynamic>>[];
    for (final e in enfs) {
      if (e.gone || !near(e.x, e.y)) continue;
      es.add([identityHashCode(e), e.type, _c1(e.x), _c1(e.y), _c1(e.face), e.aggro ? 1 : 0, _c1(e.atkAnim), _c1(e.hp), _c1(e.maxHp), _c1(e.r)]);
      if (es.length >= 80) break;
    }
    final bs = <List<dynamic>>[];
    for (final b in bullets) {
      if (!near(b.x, b.y)) continue;
      bs.add([b.kind, _c1(b.x), _c1(b.y), _c1(b.vx), _c1(b.vy), _c1(b.size), b.color, _c1(b.life), _c1(b.blast)]);
      if (bs.length >= 150) break;
    }
    return {
      'ph': phase.index,
      'tm': _c1(time),
      'mt': _c1(matchT),
      'he': _c1(heat),
      'in': infected,
      'cv': converted,
      'lv': level,
      'xp': _c1(xp),
      'ed': enfDowned,
      'mw': maxWanted,
      'p': pl,
      'a': al,
      'c': cs,
      'e': es,
      'b': bs,
      'ev': events,
    };
  }

  // ───────────────────────── guest ─────────────────────────

  Map<String, dynamic> netGuestInput() {
    final ms = mirrorState ??= NetCityMirror();
    return {
      'x': _c1(player.x),
      'y': _c1(player.y),
      'ax': _c1(aimX),
      'ay': _c1(aimY),
      'f': input.fire ? 1 : 0,
      'bu': ms.burst,
    };
  }

  CZ _makeZ(int def, PersonStyle? style, bool convert, double x, double y, double hp, double r) {
    if (def >= 0) {
      final d = kCityZombies[def.clamp(0, kCityZombies.length - 1).toInt()];
      return CZ(x, y, def, d.style, false, hp, d.speed, d.breath, d.breathRange, d.burstRadius, d.burstDmg, d.burstCd, d.regen, r: 14 * d.style.size);
    }
    return CZ(x, y, -1, style ?? kCivilians[0].style, true, hp, 105, 13, 150, 110, 40, 9.0, 0, r: r);
  }

  void netApplySnapshot(Map<String, dynamic> s, int myPid) {
    final ms = mirrorState ??= NetCityMirror();
    ms.myPid = myPid;
    ms.gotFirst = true;
    phase = CityPhase.values[_ci(s['ph']).clamp(0, CityPhase.values.length - 1).toInt()];
    time = _cd(s['tm']);
    matchT = _cd(s['mt']);
    heat = _cd(s['he']);
    infected = _ci(s['in']);
    converted = _ci(s['cv']);
    level = _ci(s['lv'], 1);
    xp = _cd(s['xp']);
    enfDowned = _ci(s['ed']);
    maxWanted = _ci(s['mw']);

    // ── humans ──
    final rows = <PvpRow>[];
    final seen = <int>{};
    for (final e in _cl(s['p'])) {
      final l = _cl(e);
      if (l.length < 14) continue;
      final pid = _ci(l[0]);
      final x = _cd(l[1]), y = _cd(l[2]);
      final fl = _ci(l[6]);
      rows.add(PvpRow(pid, (l[12] as String?) ?? '?', _ci(l[10]), _ci(l[11]), _ci(l[9]), pid == myPid));
      if (pid == myPid) {
        final p = player;
        p.hp = _cd(l[4]);
        p.maxHp = _cd(l[5]);
        p.downed = fl & 1 != 0;
        p.burstT = _cd(l[7]);
        p.burstFlash = _cd(l[8]);
        p.reviveProg = _cd(l[13]);
        if (p.downed || distD(p.x, p.y, x, y) > 180) {
          p.x = x;
          p.y = y;
        }
        continue;
      }
      seen.add(pid);
      var z = ms.peers[pid];
      if (z == null) {
        z = _makeZ(_ci(l[9]), null, false, x, y, _cd(l[5]), 14);
        ms.peers[pid] = z;
        ms.target[z] = (x, y);
      }
      z.hp = _cd(l[4]);
      z.maxHp = _cd(l[5]);
      z.face = _cd(l[3]);
      z.downed = fl & 1 != 0;
      z.breathing = fl & 2 != 0;
      z.burstT = _cd(l[7]);
      z.burstFlash = _cd(l[8]);
      z.reviveProg = _cd(l[13]);
      ms.target[z] = (x, y);
    }
    ms.peers.removeWhere((pid, z) {
      final gone = !seen.contains(pid);
      if (gone) ms.target.remove(z);
      return gone;
    });
    board = rows..sort((a, b) => b.frags != a.frags ? b.frags.compareTo(a.frags) : a.deaths.compareTo(b.deaths));

    // ── allies / converts ──
    final seenA = <int>{};
    for (final e in _cl(s['a'])) {
      final l = _cl(e);
      if (l.length < 12) continue;
      final id = _ci(l[0]);
      seenA.add(id);
      final x = _cd(l[3]), y = _cd(l[4]);
      final ct = _ci(l[2], -1);
      var z = ms.allyById[id];
      if (z == null) {
        z = _makeZ(_ci(l[1], -1), ct >= 0 && ct < kCivilians.length ? kCivilians[ct].style : null, _ci(l[1], -1) < 0, x, y, _cd(l[7]), _cd(l[11], 14));
        ms.allyById[id] = z;
        ms.target[z] = (x, y);
      }
      z.face = _cd(l[5]);
      z.hp = _cd(l[6]);
      z.maxHp = _cd(l[7]);
      final fl = _ci(l[8]);
      z.downed = fl & 1 != 0;
      z.breathing = fl & 2 != 0;
      z.burstFlash = _cd(l[9]);
      z.reviveProg = _cd(l[10]);
      ms.target[z] = (x, y);
    }
    ms.allyById.removeWhere((id, z) {
      final gone = !seenA.contains(id);
      if (gone) ms.target.remove(z);
      return gone;
    });
    allies
      ..clear()
      ..addAll(ms.allyById.values)
      ..addAll(ms.peers.values);

    // ── civilians ──
    final seenC = <int>{};
    for (final e in _cl(s['c'])) {
      final l = _cl(e);
      if (l.length < 9) continue;
      final id = _ci(l[0]);
      seenC.add(id);
      final x = _cd(l[2]), y = _cd(l[3]);
      var c = ms.civById[id];
      if (c == null) {
        c = Civ(x, y, _ci(l[1]).clamp(0, kCivilians.length - 1).toInt(), _cd(l[5]), _cd(l[8], 12));
        ms.civById[id] = c;
        ms.target[c] = (x, y);
      }
      c.face = _cd(l[4]);
      c.hp = _cd(l[5]);
      c.maxHp = _cd(l[6]);
      final fl = _ci(l[7]);
      c.aware = fl & 1 != 0;
      c.panicT = fl & 2 != 0 ? 1 : 0;
      ms.target[c] = (x, y);
    }
    ms.civById.removeWhere((id, c) {
      final gone = !seenC.contains(id);
      if (gone) ms.target.remove(c);
      return gone;
    });
    civs
      ..clear()
      ..addAll(ms.civById.values);

    // ── enforcers ──
    final seenE = <int>{};
    for (final e in _cl(s['e'])) {
      final l = _cl(e);
      if (l.length < 10) continue;
      final id = _ci(l[0]);
      seenE.add(id);
      final x = _cd(l[2]), y = _cd(l[3]);
      var en = ms.enfById[id];
      if (en == null) {
        en = Enf(x, y, _ci(l[1]).clamp(0, kEnforcers.length - 1).toInt(), _cd(l[9], 14));
        ms.enfById[id] = en;
        ms.target[en] = (x, y);
      }
      en.face = _cd(l[4]);
      en.aggro = _ci(l[5]) == 1;
      en.atkAnim = _cd(l[6]);
      en.hp = _cd(l[7]);
      en.maxHp = _cd(l[8]);
      ms.target[en] = (x, y);
    }
    ms.enfById.removeWhere((id, en) {
      final gone = !seenE.contains(id);
      if (gone) ms.target.remove(en);
      return gone;
    });
    enfs
      ..clear()
      ..addAll(ms.enfById.values);

    bullets.clear();
    for (final e in _cl(s['b'])) {
      final l = _cl(e);
      if (l.length < 9) continue;
      bullets.add(EBullet(_cd(l[1]), _cd(l[2]), _cd(l[3]), _cd(l[4]), 0, _cd(l[7]), _ci(l[0]), _ci(l[6]), _cd(l[5], 3), _cd(l[8])));
    }
  }

  void _mirrorUpdate(double dt) {
    final ms = mirrorState ??= NetCityMirror();
    dt = math.min(dt, 0.05);
    clock += dt;
    particles.update(dt);
    for (var i = floats.length - 1; i >= 0; i--) {
      final f = floats[i];
      f.life -= dt;
      f.y -= 22 * dt;
      if (f.life <= 0) floats.removeAt(i);
    }
    hurtFlash = math.max(0, hurtFlash - dt);
    shake = math.max(0, shake - dt * 1.4);
    shakeX = 0;
    shakeY = 0;
    final p = player;
    p.hitFlash = math.max(0, p.hitFlash - dt);
    p.burstFlash = math.max(0, p.burstFlash - dt);
    p.burstT = math.max(0, p.burstT - dt);
    p.breathing = false;
    if (input.burst) {
      input.burst = false;
      if (!p.downed && phase == CityPhase.playing) ms.burst++;
    }
    if (phase == CityPhase.playing && !p.downed) {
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
      if (input.fire) {
        p.breathing = true;
        p.puffT -= dt;
        if (p.puffT <= 0) {
          p.puffT = 0.045;
          particles.gasBurst(p.x + math.cos(p.face) * 14, p.y + math.sin(p.face) * 14, p.face, 0.38, 2, speed: p.breathRange * 1.6);
        }
      }
    }
    camX += (p.x - camX) * math.min(1, dt * 6);
    camY += (p.y - camY) * math.min(1, dt * 6);
    if (viewW > 0) {
      final hw = viewW / 2 + 10, hh = viewH / 2 + 10;
      camX = world.w <= hw * 2 ? world.w / 2 : camX.clamp(hw, world.w - hw).toDouble();
      camY = world.h <= hh * 2 ? world.h / 2 : camY.clamp(hh, world.h - hh).toDouble();
    }
    if (phase != CityPhase.playing) return;
    final k = math.min(1.0, dt * 12);
    void follow(CBody b) {
      final t = ms.target[b];
      if (t == null) return;
      final nx = b.x + (t.$1 - b.x) * k, ny = b.y + (t.$2 - b.y) * k;
      if ((nx - b.x).abs() + (ny - b.y).abs() > 0.3) b.walkT += dt * 8;
      b.x = nx;
      b.y = ny;
    }

    for (final z in allies) {
      follow(z);
      z.hitFlash = math.max(0, z.hitFlash - dt);
      z.burstFlash = math.max(0, z.burstFlash - dt);
      if (z.breathing) {
        z.puffT -= dt;
        if (z.puffT <= 0) {
          z.puffT = 0.06;
          particles.gasBurst(z.x + math.cos(z.face) * 14, z.y + math.sin(z.face) * 14, z.face, 0.38, 2, speed: z.breathRange * 1.6);
        }
      }
    }
    for (final c in civs) {
      follow(c);
    }
    for (final e in enfs) {
      follow(e);
    }
    for (var i = bullets.length - 1; i >= 0; i--) {
      final b = bullets[i];
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.life -= dt;
      if (b.life <= 0) bullets.removeAt(i);
    }
  }
}
