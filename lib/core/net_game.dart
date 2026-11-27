part of 'game.dart';

// ───────────────────────── co-op multiplayer (Campaign + Survival) ─────────────────────────
// The host runs the real simulation. Every guest is a human-controlled Ally on the host (it moves where the guest says,
// fires where the guest aims, and is hunted, hurt, downed and revived like any ally). Each guest runs a "mirror" Game
// that never simulates: it only predicts its own movement and draws the snapshots the host sends.
// Lone Wolf never reaches this code: its games are always created without a session.

double _nd(dynamic v, [double d = 0]) => v is num ? v.toDouble() : d;
int _ni(dynamic v, [int d = 0]) => v is num ? v.toInt() : d;
List<dynamic> _nl(dynamic v) => v is List ? v : const [];
double _r1(double v) => (v * 10).round() / 10;

/// Guest-side smoothing state.
class NetMirror {
  final Map<int, Zombie> zById = {};
  final Map<int, (double, double)> zTarget = {};
  final Map<int, Ally> peerAllies = {}; // pid -> ally (host player and other guests)
  final List<Ally> aiAllies = [];
  final Map<Ally, (double, double)> allyTarget = {};
  int myPid = 0;
  int bash = 0, reload = 0;
  int sCall = 0, sNext = 0, sDoc = 0; // Air Support commands (counters, like bash)
  bool gotFirst = false;
  double sinceSnap = 0;
}

extension NetGame on Game {
  // ───────────────────────── host: remote players ─────────────────────────

  /// Adds a human guest as an ally controlled over the network.
  Ally addRemotePlayer(int pid, String name, int avatarIdx) {
    final av = avatarIdx.clamp(0, kAvatars.length - 1).toInt();
    final def = kAvatars[av];
    final ang = pid * 1.3;
    final a = Ally(player.x + math.cos(ang) * 70, player.y + math.sin(ang) * 70, av, 0, ang, def.hp.toDouble());
    a.weapons
      ..clear()
      ..add(0);
    if (def.startWeapon != 0) a.weapons.add(def.startWeapon);
    a.cur = a.weapons.length - 1;
    for (final wi in a.weapons) {
      a.mag[wi] = kWeapons[wi].mag;
    }
    a.pid = pid;
    a.name = name;
    a.rin = RemoteIn();
    world.resolveCircle(a);
    allies.add(a);
    return a;
  }

  /// The guest left or timed out: their character is removed from the game.
  void netRemovePeer(int pid) {
    for (var i = allies.length - 1; i >= 0; i--) {
      final a = allies[i];
      if (a.pid != pid) continue;
      allies.removeAt(i);
      for (final o in allies) {
        if (identical(o.reviveTarget, a)) o.reviveTarget = null;
      }
      particles.petalBurst(a.x, a.y, 12, 0xFFFFC2D1);
      _toast('${a.name.isEmpty ? 'A player' : a.name} left', 'Their character left the battle.', '去', life: 2.8);
    }
  }

  /// Latest input packet of a guest (position is client-side predicted, everything else is a command).
  void netFeed(int pid, Map<String, dynamic> m) {
    for (final a in allies) {
      final r = a.rin;
      if (a.pid != pid || r == null) continue;
      r.age = 0;
      r.x = _nd(m['x'], r.x);
      r.y = _nd(m['y'], r.y);
      r.aimX = _nd(m['ax'], r.aimX);
      r.aimY = _nd(m['ay'], r.aimY);
      r.fire = _ni(m['f']) == 1;
      r.interact = _ni(m['i']) == 1;
      final rl = _ni(m['rl'], r.lastReload);
      if (rl != r.lastReload) {
        r.lastReload = rl;
        r.reload = true;
      }
      r.cur = _ni(m['c'], r.cur);
      final b = _ni(m['b'], r.lastBash);
      if (b != r.lastBash) {
        r.lastBash = b;
        r.bash = true;
      }
      final sc = _ni(m['sc'], r.lastSCall), sn = _ni(m['sn'], r.lastSNext), sd = _ni(m['sd'], r.lastSDoc);
      if (sc != r.lastSCall) {
        r.lastSCall = sc;
        r.sCall = true;
      }
      if (sn != r.lastSNext) {
        r.lastSNext = sn;
        r.sNext = true;
      }
      if (sd != r.lastSDoc) {
        r.lastSDoc = sd;
        r.sDoc = true;
      }
      r.hasPos = true;
    }
  }

  void _updateRemoteAlly(Ally a, double dt) {
    final r = a.rin!;
    a.hitFlash = math.max(0, a.hitFlash - dt);
    a.fireCd -= dt;
    a.swingT = math.max(0, a.swingT - dt);
    a.bashCd -= dt;
    r.age += dt;
    if (a.downed) {
      a.reviverT = math.max(0, a.reviverT - dt);
      return;
    }
    _tickPoison(a, dt);
    if (a.downed) return;
    a.hp = math.min(a.maxHp, a.hp + allyRegen * dt);
    if (r.age > 8) return; // connection lost: stand still until the session removes this player
    // movement: the guest predicts it locally, the host follows with light smoothing and a map-bounds clamp
    if (r.hasPos) {
      final tx = r.x.clamp(20.0, world.w - 20.0).toDouble(), ty = r.y.clamp(20.0, world.h - 20.0).toDouble();
      final k = math.min(1.0, dt * 16);
      final nx = a.x + (tx - a.x) * k, ny = a.y + (ty - a.y) * k;
      if ((nx - a.x).abs() + (ny - a.y).abs() > 0.4) a.walkT += dt * 8;
      a.x = nx;
      a.y = ny;
      world.resolveCircle(a);
    }
    // weapon + aim
    if (a.weapons.isNotEmpty) a.cur = r.cur.clamp(0, a.weapons.length - 1).toInt();
    if (r.lastCur != a.cur) {
      r.lastCur = a.cur;
      a.reloadT = 0; // switching weapons cancels a reload
    }
    final w = kWeapons[a.weapon];
    final face = math.atan2(r.aimY - a.y, r.aimX - a.x);
    a.face = face;
    final power = (1 + 0.07 * (scaleWave - 1)) * player.allyMul * a.def.dmg * (a.rageT > 0 ? 1.7 : 1.0);
    // real ammo: human players have magazines and must reload, just like the host
    if (a.reloadT > 0) {
      a.reloadT -= dt;
      if (a.reloadT <= 0) {
        a.mag[a.weapon] = w.mag;
        _sfx('reload_done', x: a.x, y: a.y, gap: 0.1);
      }
    }
    if (r.reload) {
      r.reload = false;
      if (!w.infiniteAmmo && a.reloadT <= 0 && (a.mag[a.weapon] ?? w.mag) < w.mag) a.reloadT = w.reload;
    }
    if (r.fire && a.fireCd <= 0 && a.reloadT <= 0) {
      if (!w.infiniteAmmo && (a.mag[a.weapon] ?? w.mag) <= 0) {
        a.reloadT = w.reload;
      } else {
        if (!w.infiniteAmmo) a.mag[a.weapon] = (a.mag[a.weapon] ?? w.mag) - 1;
        _fire(a, w, face, player: true, dmgScale: power, tx: r.aimX, ty: r.aimY, wid: a.weapon, crit: 0.05);
        a.fireCd = 1 / (w.rate * a.def.rate * (a.hasteT > 0 ? 1.25 : 1.0) * (w.special == 5 ? 0.6 : 1.0));
        if (!w.infiniteAmmo && (a.mag[a.weapon] ?? w.mag) <= 0) a.reloadT = w.reload;
      }
    }
    if (r.bash) {
      r.bash = false;
      if (a.bashCd <= 0 && !w.isMelee) {
        a.bashCd = 0.55;
        _meleeSwing(a, 74, 1.7, 26 * power, face, 0.05, true, knock: 260, color: 0xFFFFE3EA);
      }
    }
    a.rageT = math.max(0, a.rageT - dt);
    a.hasteT = math.max(0, a.hasteT - dt);
    a.shieldT = math.max(0, a.shieldT - dt);
    // every human player collects loot by walking over it: coins, health, power-ups, bombs and weapon crates
    for (var i = pickups.length - 1; i >= 0; i--) {
      final k = pickups[i];
      if (k.kind > 6) continue;
      final d = distD(a.x, a.y, k.x, k.y);
      final mag = k.kind == 0 ? 130.0 : 65.0;
      if (d < mag && d > 1 && !_humanCloser(k, d, except: a)) {
        final s = (380 + (mag - d) * 3) * dt;
        k.x += (a.x - k.x) / d * s;
        k.y += (a.y - k.y) / d * s;
      }
      if (d > 30) continue;
      _collectForAlly(a, k);
      pickups.remove(k); // always consumed, so nothing can stay stuck to a player
    }
    // hold interact to revive a downed teammate
    if (r.interact) {
      for (final o in allies) {
        if (identical(o, a) || !o.downed) continue;
        if (distD(a.x, a.y, o.x, o.y) < 90) {
          o.reviveProg += dt / 2.5;
          o.reviverT = 0.25;
          if (rng.nextDouble() < dt * 10) particles.heal(o.x, o.y);
          if (o.reviveProg >= 1) {
            _reviveAlly(o);
            _text(a.x, a.y - 36, 'RESCUED!', 0xFF9CFFB0, size: 14, life: 1.2);
          }
          break;
        }
      }
    }
  }

  void _collectForAlly(Ally a, Pickup k) {
    switch (k.kind) {
      case 0:
        // coins go into the shared team purse
        final v = math.max(1, (k.value * player.coinMul * diff.coin).round());
        coins += v;
        coinsCollected += v;
        score += v;
        particles.pickup(k.x, k.y, 0xFFFFD35A);
        _sfx('coin', x: a.x, y: a.y, gap: 0.04, vol: 0.6);
        break;
      case 1:
        a.hp = math.min(a.maxHp, a.hp + math.max(25.0, a.maxHp * 0.3));
        particles.heal(a.x, a.y);
        _text(a.x, a.y - 26, '+HP', 0xFF9CFFB0, size: 15, life: 1);
        _sfx('pickup', x: a.x, y: a.y, gap: 0.05);
        break;
      case 2:
        a.rageT = 12;
        _text(a.x, a.y - 26, 'RAGE 怒', 0xFFFF6A4A, size: 16, life: 1.2);
        particles.pickup(a.x, a.y, 0xFFFF6A4A);
        _sfx('pickup', x: a.x, y: a.y, gap: 0.05);
        break;
      case 3:
        a.hasteT = 12;
        _text(a.x, a.y - 26, 'HASTE 風', 0xFF9FD3FF, size: 16, life: 1.2);
        particles.pickup(a.x, a.y, 0xFF9FD3FF);
        _sfx('pickup', x: a.x, y: a.y, gap: 0.05);
        break;
      case 4:
        a.shieldT = 8;
        _text(a.x, a.y - 26, 'SHIELD 盾', 0xFFFFE08A, size: 16, life: 1.2);
        particles.pickup(a.x, a.y, 0xFFFFE08A);
        _sfx('pickup', x: a.x, y: a.y, gap: 0.05);
        break;
      case 5:
        _text(a.x, a.y - 26, 'BOOM!', 0xFFFFA040, size: 18, life: 1.2);
        _explode(a.x, a.y, 280, zDmg: 200 + scaleWave * 30.0, sDmg: 0);
        break;
      case 6:
        _allyCollectCrate(a, k);
        if (pickups.contains(k)) {
          // nothing new to give: turn the crate into coins instead of leaving it stuck
          coins += 100;
          _text(a.x, a.y - 26, '+100 coins', 0xFFFFD35A, size: 16, life: 1.2);
        }
        break;
    }
  }

  /// True when another human is closer to a pickup than [d], so only the closest player pulls it.
  bool _humanCloser(Pickup k, double d, {Ally? except}) {
    if (except == null && distD(k.x, k.y, player.x, player.y) < d) return true;
    if (except != null && distD(k.x, k.y, player.x, player.y) < d) return true;
    for (final o in allies) {
      if (o.rin == null || o.downed || identical(o, except)) continue;
      if (distD(k.x, k.y, o.x, o.y) < d) return true;
    }
    return false;
  }

  // ───────────────────────── host: snapshot ─────────────────────────

  Map<String, dynamic> netSnapshot(List<List<dynamic>> events) {
    final humans = <Fighter>[player, for (final a in allies) if (a.pid >= 0 && a.rin != null) a];
    bool near(double x, double y) {
      for (final h in humans) {
        final dx = h.x - x, dy = h.y - y;
        if (dx * dx + dy * dy < 1500.0 * 1500.0) return true;
      }
      return false;
    }

    List<dynamic> fighter(int pid, Fighter f, int avatarIdx, int cur, List<int> weapons) => [
          pid,
          _r1(f.x),
          _r1(f.y),
          _r1(f.face),
          _r1(f.hp),
          _r1(f.maxHp),
          f.downed ? 1 : 0,
          avatarIdx,
          cur,
          _r1(f.swingT),
          weapons,
          _r1(f is Ally ? f.reviveProg : 0.0),
          f is Ally ? [for (final wi in weapons) f.mag[wi] ?? kWeapons[wi].mag].join(',') : '0',
          _r1(f is Ally ? f.reloadT : 0.0),
        ];

    final pl = <List<dynamic>>[fighter(0, player, player.avatar, player.cur, player.weapons)];
    final ai = <List<dynamic>>[];
    for (final a in allies) {
      if (a.pid >= 0 && a.rin != null) {
        pl.add(fighter(a.pid, a, a.avatar, a.cur, a.weapons));
      } else {
        ai.add([_r1(a.x), _r1(a.y), _r1(a.face), _r1(a.hp), _r1(a.maxHp), a.downed ? 1 : 0, a.avatar, a.weapon, _r1(a.swingT), _r1(a.reviveProg)]);
      }
    }
    final zs = <List<dynamic>>[];
    for (final z in zombies) {
      if (z.dead || !z.active || !near(z.x, z.y)) continue;
      var fl = 0;
      if (z.massive) fl |= 1;
      if (z.burnT > 0) fl |= 2;
      if (z.stunT > 0) fl |= 4;
      if (z.blindT > 0) fl |= 8;
      if (z.spawnT > 0) fl |= 16;
      if (z.awake) fl |= 32;
      zs.add([z.id, z.def, _r1(z.x), _r1(z.y), _r1(z.face), _r1(z.hp), _r1(z.maxHp), _r1(z.r), _r1(z.scale), fl]);
      if (zs.length >= 170) break;
    }
    final bs = <List<dynamic>>[];
    for (final b in bullets) {
      if (!near(b.x, b.y)) continue;
      bs.add([_r1(b.x), _r1(b.y), _r1(b.vx), _r1(b.vy), b.style, b.color, _r1(b.size), _r1(b.life), (b.hostile ? 1 : 0) | (b.crit ? 2 : 0) | (b.lob ? 4 : 0) | (b.landed ? 8 : 0), _r1(b.blast)]);
      if (bs.length >= 200) break;
    }
    final dead = <int>[];
    for (var i = 0; i < world.obstacles.length; i++) {
      if (world.obstacles[i].dead) dead.add(i);
    }
    return {
      'ph': phase.index,
      'w': wave,
      'wk': waveKilled,
      'wt': waveTotal,
      'ki': kills,
      'sc': score,
      'co': coins,
      'lv': level,
      'xp': xp,
      'bt': _r1(bannerT),
      'bn': bannerTitle,
      'bs': bannerSub,
      'bb': bannerBoss ? 1 : 0,
      'bw': bossWave ? 1 : 0,
      'ha': hordeActive ? 1 : 0,
      'ht': _r1(hordeTimer),
      'hw': _r1(hordeWarnT),
      'sd': stageDone ? 1 : 0,
      'zl': zombiesLeft,
      'fl': _r1(flashT),
      'tm': _r1(time),
      'pg': [_r1(pingX), _r1(pingY), _r1(pingT)],
      'p': pl,
      'a': ai,
      'z': zs,
      'b': bs,
      'pk': [for (final k in pickups) [k.kind, _r1(k.x), _r1(k.y), k.value, _r1(k.ttl)]],
      'cl': [for (final c in clouds) [_r1(c.x), _r1(c.y), _r1(c.r), _r1(c.ttl)]],
      'fi': [for (final f in fires) [_r1(f.x), _r1(f.y), _r1(f.r), _r1(f.ttl)]],
      'mi': [for (final m in mines) [_r1(m.x), _r1(m.y), m.armed ? 1 : 0]],
      'od': dead,
      'sn': netSentries(),
      'ev': events,
      if (sp != null) 'sp': specialSnapshot(),
    };
  }

  // ───────────────────────── guest: mirror ─────────────────────────

  Map<String, dynamic> netGuestInput() {
    final ms = mirrorState ??= NetMirror();
    return {
      'x': _r1(player.x),
      'y': _r1(player.y),
      'ax': _r1(aimX),
      'ay': _r1(aimY),
      'f': input.fire ? 1 : 0,
      'i': input.interact ? 1 : 0,
      'c': player.cur,
      'b': ms.bash,
      'rl': ms.reload,
      'sc': ms.sCall,
      'sn': ms.sNext,
      'sd': ms.sDoc,
    };
  }

  void netApplySnapshot(Map<String, dynamic> s, int myPid) {
    final ms = mirrorState ??= NetMirror();
    ms.myPid = myPid;
    ms.gotFirst = true;
    ms.sinceSnap = 0;
    phase = Phase.values[_ni(s['ph']).clamp(0, Phase.values.length - 1).toInt()];
    wave = _ni(s['w']);
    waveKilled = _ni(s['wk']);
    waveTotal = _ni(s['wt']);
    kills = _ni(s['ki']);
    score = _ni(s['sc']);
    coins = _ni(s['co']);
    level = _ni(s['lv'], 1);
    xp = _ni(s['xp']);
    final newBanner = _nd(s['bt']);
    if (newBanner > bannerT + 0.5) shake = math.max(shake, 0.0);
    bannerT = newBanner;
    bannerTitle = (s['bn'] as String?) ?? '';
    bannerSub = (s['bs'] as String?) ?? '';
    bannerBoss = _ni(s['bb']) == 1;
    bossWave = _ni(s['bw']) == 1;
    hordeActive = _ni(s['ha']) == 1;
    hordeTimer = _nd(s['ht']);
    hordeWarnT = _nd(s['hw']);
    stageDone = _ni(s['sd']) == 1;
    flashT = _nd(s['fl']);
    time = _nd(s['tm']);
    final pg = _nl(s['pg']);
    if (pg.length >= 3) {
      pingX = _nd(pg[0]);
      pingY = _nd(pg[1]);
      pingT = _nd(pg[2]);
    }
    if (phase == Phase.gameOver || phase == Phase.victory) {
      summary = RunSummary(isSpecial ? (cfg.special == 0 ? (sp?.activated ?? 0) : (cfg.special == 3 || cfg.special == 6 || cfg.special == 7 ? ((sp?.progress ?? 0) * 100).round() : (cfg.special == 4 ? (sp?.t ?? 0).round() : wave))) : wave, kills, score, 0, coins, false);
    }
    if (isSpecial) specialApply(s['sp']);

    // ── people ──
    final seenPeers = <int>{};
    final aiList = _nl(s['a']);
    for (final e in _nl(s['p'])) {
      final l = _nl(e);
      if (l.length < 11) continue;
      final pid = _ni(l[0]);
      final weapons = [for (final w in _nl(l[10])) _ni(w).clamp(0, kWeapons.length - 1).toInt()];
      if (weapons.isEmpty) weapons.add(0);
      final x = _nd(l[1]), y = _nd(l[2]);
      if (pid == myPid) {
        final p = player;
        p.hp = _nd(l[4]);
        p.maxHp = _nd(l[5]);
        p.downed = _ni(l[6]) == 1;
        p.weapons
          ..clear()
          ..addAll(weapons);
        if (p.cur >= p.weapons.length) p.cur = p.weapons.length - 1;
        if (l.length >= 14) {
          final ms2 = ((l[12] as String?) ?? '').split(',');
          for (var i = 0; i < weapons.length; i++) {
            p.mag[weapons[i]] = i < ms2.length ? (int.tryParse(ms2[i]) ?? kWeapons[weapons[i]].mag) : kWeapons[weapons[i]].mag;
          }
          p.reloadT = _nd(l[13]);
        } else {
          for (final wi in p.weapons) {
            p.mag[wi] = kWeapons[wi].mag;
          }
        }
        if (p.downed || distD(p.x, p.y, x, y) > 180) {
          p.x = x;
          p.y = y;
        }
        continue;
      }
      seenPeers.add(pid);
      var a = ms.peerAllies[pid];
      if (a == null) {
        a = Ally(x, y, _ni(l[7]).clamp(0, kAvatars.length - 1).toInt(), weapons.first, 0, _nd(l[5]));
        ms.peerAllies[pid] = a;
        ms.allyTarget[a] = (x, y);
      }
      a.weapons
        ..clear()
        ..addAll(weapons);
      a.cur = _ni(l[8]).clamp(0, weapons.length - 1).toInt();
      a.hp = _nd(l[4]);
      a.maxHp = _nd(l[5]);
      a.downed = _ni(l[6]) == 1;
      a.face = _nd(l[3]);
      a.swingT = _nd(l[9]);
      a.reviveProg = _nd(l[11]);
      ms.allyTarget[a] = (x, y);
    }
    ms.peerAllies.removeWhere((pid, a) {
      final gone = !seenPeers.contains(pid);
      if (gone) ms.allyTarget.remove(a);
      return gone;
    });
    while (ms.aiAllies.length > aiList.length) {
      ms.allyTarget.remove(ms.aiAllies.removeLast());
    }
    for (var i = 0; i < aiList.length; i++) {
      final l = _nl(aiList[i]);
      if (l.length < 10) continue;
      final x = _nd(l[0]), y = _nd(l[1]);
      if (i >= ms.aiAllies.length) {
        final a = Ally(x, y, _ni(l[6]).clamp(0, kAvatars.length - 1).toInt(), _ni(l[7]).clamp(0, kWeapons.length - 1).toInt(), 0, _nd(l[4]));
        ms.aiAllies.add(a);
        ms.allyTarget[a] = (x, y);
      }
      final a = ms.aiAllies[i];
      a.weapons[0] = _ni(l[7]).clamp(0, kWeapons.length - 1).toInt();
      a.cur = 0;
      a.face = _nd(l[2]);
      a.hp = _nd(l[3]);
      a.maxHp = _nd(l[4]);
      a.downed = _ni(l[5]) == 1;
      a.swingT = _nd(l[8]);
      a.reviveProg = _nd(l[9]);
      ms.allyTarget[a] = (x, y);
    }
    allies
      ..clear()
      ..addAll(ms.aiAllies)
      ..addAll(ms.peerAllies.values);

    // ── zombies ──
    final seenZ = <int>{};
    for (final e in _nl(s['z'])) {
      final l = _nl(e);
      if (l.length < 10) continue;
      final id = _ni(l[0]);
      seenZ.add(id);
      final x = _nd(l[2]), y = _nd(l[3]);
      var z = ms.zById[id];
      if (z == null) {
        z = Zombie(id, _ni(l[1]).clamp(0, kZombies.length - 1).toInt(), x, y, _nd(l[5]), 0, 0, _nd(l[7], 14));
        ms.zById[id] = z;
      }
      ms.zTarget[id] = (x, y);
      z.face = _nd(l[4]);
      z.hp = _nd(l[5]);
      z.maxHp = _nd(l[6]);
      z.r = _nd(l[7], 14);
      z.scale = _nd(l[8], 1);
      final fl = _ni(l[9]);
      z.massive = fl & 1 != 0;
      z.burnT = fl & 2 != 0 ? 1 : 0;
      z.stunT = fl & 4 != 0 ? 1 : 0;
      z.blindT = fl & 8 != 0 ? 1 : 0;
      z.spawnT = fl & 16 != 0 ? 0.3 : 0;
      z.awake = fl & 32 != 0;
    }
    ms.zById.removeWhere((id, z) {
      final gone = !seenZ.contains(id);
      if (gone) {
        ms.zTarget.remove(id);
        if (distD(z.x, z.y, player.x, player.y) < 800) particles.petalBurst(z.x, z.y, 5, 0xFFFFC2D1);
      }
      return gone;
    });
    zombies
      ..clear()
      ..addAll(ms.zById.values);
    _queue.clear();
    final left = math.min(500, math.max(0, _ni(s['zl']) - zombies.length));
    for (var i = 0; i < left; i++) {
      _queue.add(0);
    }

    // ── projectiles, pickups, hazards ──
    bullets.clear();
    for (final e in _nl(s['b'])) {
      final l = _nl(e);
      if (l.length < 10) continue;
      final fl = _ni(l[8]);
      final b = Bullet(_nd(l[0]), _nd(l[1]), _nd(l[2]), _nd(l[3]), 0, _nd(l[7]), 0, _nd(l[9]), fl & 1 != 0, _ni(l[4]), _ni(l[5]), _nd(l[6], 3), fl & 2 != 0, false);
      b.lob = fl & 4 != 0;
      b.landed = fl & 8 != 0;
      bullets.add(b);
    }
    pickups.clear();
    for (final e in _nl(s['pk'])) {
      final l = _nl(e);
      if (l.length < 5) continue;
      final x = _nd(l[1]), y = _nd(l[2]);
      pickups.add(Pickup(_ni(l[0]), x, y, _ni(l[3]), _nd(l[4]), x * 0.013 + y * 0.007));
    }
    clouds.clear();
    for (final e in _nl(s['cl'])) {
      final l = _nl(e);
      if (l.length < 4) continue;
      clouds.add(GasCloud(_nd(l[0]), _nd(l[1]), _nd(l[2]), _nd(l[3]), 0));
    }
    fires.clear();
    for (final e in _nl(s['fi'])) {
      final l = _nl(e);
      if (l.length < 4) continue;
      fires.add(FireZone(_nd(l[0]), _nd(l[1]), _nd(l[2]), _nd(l[3]), 0));
    }
    netApplySentries(_nl(s['sn']));
    mines.clear();
    for (final e in _nl(s['mi'])) {
      final l = _nl(e);
      if (l.length < 3) continue;
      final m = Mine(_nd(l[0]), _nd(l[1]));
      m.armT = _ni(l[2]) == 1 ? 0 : 1;
      mines.add(m);
    }
    for (final i in _nl(s['od'])) {
      final idx = _ni(i, -1);
      if (idx >= 0 && idx < world.obstacles.length) world.obstacles[idx].dead = true;
    }
  }

  /// Per-frame work of a mirror game: predict our own movement, smooth everything else, never simulate.
  void _mirrorUpdate(double dt) {
    final ms = mirrorState ??= NetMirror();
    dt = math.min(dt, 0.05);
    clock += dt;
    ms.sinceSnap += dt;
    particles.update(dt);
    if (bannerT > 0) bannerT -= dt;
    hurtFlash = math.max(0, hurtFlash - dt * 2.5);
    shake = math.max(0, shake - dt * 2.2);
    shakeX = 0;
    shakeY = 0;
    final p = player;
    p.hitFlash = math.max(0, p.hitFlash - dt);
    p.swingT = math.max(0, p.swingT - dt);
    p.dashCd -= dt;
    if (input.bashPressed) {
      input.bashPressed = false;
      ms.bash++;
    }
    if (input.reloadPressed) {
      input.reloadPressed = false;
      ms.reload++;
    }
    input.buildPressed = false;
    if (input.supportPressed) {
      input.supportPressed = false;
      ms.sCall++;
    }
    if (input.supportNext) {
      input.supportNext = false;
      ms.sNext++;
    }
    if (input.supportDoc) {
      input.supportDoc = false;
      ms.sDoc++;
    }
    if (isSpecial) _specialMirrorTick(dt);
    if (p.reloadT > 0) p.reloadT = math.max(0, p.reloadT - dt);
    if (phase == Phase.playing && !p.downed) {
      var mx = (input.right ? 1.0 : 0.0) - (input.left ? 1.0 : 0.0);
      var my = (input.down ? 1.0 : 0.0) - (input.up ? 1.0 : 0.0);
      final len = math.sqrt(mx * mx + my * my);
      if (len > 0) {
        mx /= len;
        my /= len;
      }
      p.face = math.atan2(aimY - p.y, aimX - p.x);
      if (input.dashPressed) {
        input.dashPressed = false;
        if (p.dashCd <= 0) {
          p.dashT = 0.18;
          p.dashCd = 1.3;
          p.dashDx = len > 0 ? mx : math.cos(p.face);
          p.dashDy = len > 0 ? my : math.sin(p.face);
          _sfx('dash', gap: 0.1);
        }
      }
      if (p.dashT > 0) {
        p.dashT -= dt;
        p.x += p.dashDx * 760 * dt;
        p.y += p.dashDy * 760 * dt;
        particles.dashTrail(p.x, p.y, avatar.accent);
      } else {
        final sp = 190 * avatar.speed;
        p.vx = mx * sp;
        p.vy = my * sp;
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        if (len > 0) p.walkT += dt * 9;
      }
      world.resolveCircle(p);
    } else {
      input.dashPressed = false;
    }
    // camera
    camX = lerpD(camX, p.x, math.min(1, dt * 7));
    camY = lerpD(camY, p.y, math.min(1, dt * 7));
    if (viewW > 0) {
      final hw = viewW / 2 + 10, hh = viewH / 2 + 10;
      camX = world.w <= hw * 2 ? world.w / 2 : camX.clamp(hw, world.w - hw).toDouble();
      camY = world.h <= hh * 2 ? world.h / 2 : camY.clamp(hh, world.h - hh).toDouble();
    }
    if (phase != Phase.playing) return;
    final k = math.min(1.0, dt * 12);
    for (final z in zombies) {
      final t = ms.zTarget[z.id];
      if (t == null) continue;
      final nx = z.x + (t.$1 - z.x) * k, ny = z.y + (t.$2 - z.y) * k;
      if ((nx - z.x).abs() + (ny - z.y).abs() > 0.3) z.walkT += dt * 8;
      z.x = nx;
      z.y = ny;
    }
    for (final a in allies) {
      final t = ms.allyTarget[a];
      if (t == null) continue;
      final nx = a.x + (t.$1 - a.x) * k, ny = a.y + (t.$2 - a.y) * k;
      if ((nx - a.x).abs() + (ny - a.y).abs() > 0.3) a.walkT += dt * 8;
      a.x = nx;
      a.y = ny;
      a.swingT = math.max(0, a.swingT - dt);
    }
    for (var i = bullets.length - 1; i >= 0; i--) {
      final b = bullets[i];
      b.px = b.x;
      b.py = b.y;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.life -= dt;
      if (b.life <= 0) bullets.removeAt(i);
    }
    for (final c in clouds) {
      c.ttl -= dt;
    }
    for (final f in fires) {
      f.ttl -= dt;
    }
  }
}
