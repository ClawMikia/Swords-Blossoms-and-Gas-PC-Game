part of 'game.dart';

// ───────────────────────── Special Ops round 8: Riot Wall (3), Road Rage Escape (4), Mech Rampage (5), Tank Escort (6) ─────────────────────────
// Same engine as the other special modes (host simulates, guests mirror the snapshot).

const List<(double, double)> _kSeatSlots = [(0.18, -0.2), (0.18, 0.2), (-0.12, -0.2), (-0.12, 0.2), (-0.38, -0.2), (-0.38, 0.2), (0.4, 0.0)];
const List<double> _kRoadWidth = [760, 900, 640, 760];

/// Suit used by a fighter in Mech Rampage (humans use the chosen suit, CPU allies cycle through the others).
int suitIndexFor(Game g, Fighter f) {
  final s = g.sp;
  final base = s?.loadout ?? 0;
  if (f is Ally && f.pid < 0) {
    final at = g.allies.indexOf(f);
    final idx = at < 0 ? 0 : at;
    return (base + 1 + idx) % kSuits.length;
  }
  return base.clamp(0, kSuits.length - 1).toInt();
}

/// Suit used by a fighter in Mecha Onslaught (humans use the chosen suit, CPU allies cycle through other mechs).
int mechaSuitIndexFor(Game g, Fighter f) {
  final s = g.sp;
  final base = s?.loadout ?? 0;
  if (f is Ally && f.pid < 0) {
    final at = g.allies.indexOf(f);
    final idx = at < 0 ? 0 : at;
    return (base + 1 + idx) % kMechaLoadouts.length;
  }
  return base.clamp(0, kMechaLoadouts.length - 1).toInt();
}

/// Tank used by a fighter in Tank Escort.
int tankIndexFor(Game g, Fighter f) {
  final s = g.sp;
  final base = s?.loadout ?? 0;
  if (f is Ally && f.pid < 0) {
    final at = g.allies.indexOf(f);
    final idx = at < 0 ? 0 : at;
    return (base + 1 + idx) % kTanks.length;
  }
  return base.clamp(0, kTanks.length - 1).toInt();
}

/// Iron Escort: the escorted tank is an ally entity; its index is kept in the special state (and synced to guests).
Ally? escortTankOf(Game g) {
  final s = g.sp;
  if (s == null || s.kind != 7 || s.tankIdx < 0 || s.tankIdx >= g.allies.length) return null;
  return g.allies[s.tankIdx];
}

bool isEscortTank(Game g, Fighter f) {
  final t = escortTankOf(g) ?? castleOf(g);
  return t != null && identical(t, f);
}

extension SpecialGame2 on Game {
  // ───────────────────────── shared helpers ─────────────────────────
  Ability _zAbility(Zombie z) {
    final s = sp;
    if (s != null && s.kind == 3 && !z.d.boss && z.d.ab == Ability.none) return Ability.spit;
    // Road Rage: the bikes and the tricycle breathe bad breath on the vehicle, cars and trucks ram it
    if (s != null && s.kind == 4 && z.d.ab == Ability.none && (z.def == kRaiderBase || z.def >= kRaiderBase + 4)) return Ability.spit;
    return z.d.ab;
  }

  bool _isShieldBroken() => isSpecial && sp!.kind == 3 && sp!.shieldBroken > 0;

  double _shieldArcNow() => (isSpecial && sp!.kind == 3) ? kShields[sp!.loadout.clamp(0, kShields.length - 1).toInt()].arc + sp!.arcBonus : 1.35;

  /// A parried hit wears the riot shield down; at zero it breaks for a few seconds.
  void _riotDrain(double dmg) {
    final s = sp!;
    s.shieldHp -= (6 + dmg * 1.3) * (player.blocking ? 0.5 : 1.0); // a raised shield wears down slower
    _sfx('shield_hit', x: player.x, y: player.y, gap: 0.07, vol: 0.8);
    if (s.shieldHp <= 0) {
      s.shieldHp = 0;
      s.shieldBroken = 3.5;
      player.blocking = false;
      _sfx('shield_break', gap: 0.3);
      s.say('SHIELD BROKEN!  Lower it and wait', 2);
    }
  }

  void _riotBounceBullet(Bullet b, Fighter f) {
    final a = math.atan2(b.y - f.y, b.x - f.x);
    particles.impact(f.x + math.cos(a) * (f.r + 6), f.y + math.sin(a) * (f.r + 6), a, 0xFFFFE08A);
    _sfx('shield_hit', x: f.x, y: f.y, gap: 0.07, vol: 0.6);
    b.hostile = false;
    b.fromPlayer = true;
    b.vx = -b.vx * 1.15;
    b.vy = -b.vy * 1.15;
    b.life = 1.2;
    b.pierce = 0;
    b.dmg *= 2.2;
    b.hit.clear();
  }

  void _riotBounceZombie(Zombie z, Fighter f) {
    final a = angleTo(f.x, f.y, z.x, z.y);
    particles.impact(f.x + math.cos(a) * (f.r + 6), f.y + math.sin(a) * (f.r + 6), a, 0xFFFFE08A);
    _sfx('shield_hit', x: f.x, y: f.y, gap: 0.08, vol: 0.6);
    z.kbx += math.cos(a) * 260;
    z.kby += math.sin(a) * 260;
    z.atkCd = math.max(z.atkCd, 0.9);
    if (!z.d.boss) z.stunT = math.max(z.stunT, 0.5);
  }

  List<Fighter> _crewList() {
    // Castle Defense: the castle is an ally entity but never a crew member (no suit, no weapon, no seat)
    final castle = sp != null && sp!.kind == 9 ? sp!.tankAlly : null;
    return <Fighter>[player, ...allies.where((a) => castle == null || !identical(a, castle))];
  }

  /// Blessings offered on level-up. Riot Wall has no ranged weapons and no coins, so those blessings never show there.
  bool _upgradeAllowed(String id) {
    if (isWolf && (id == 'ally' || id == 'allyregen')) return false;
    final k = isSpecial ? this.sp!.kind : -1;
    // round 9 blessings
    if (id.startsWith('sn_')) return sentryEnabled;
    if (id.startsWith('al_')) return !isWolf && k != 4;
    if (id.startsWith('wc_')) {
      if (k == 3) return false;
      final fam = id.startsWith('wc_mg_') ? kFamMg : (id.startsWith('wc_fl_') ? kFamFlame : kFamToxic);
      return ownsFamily(fam) || (stacks[id] ?? 0) > 0; // no dead picks: only offered once you carry that kind of weapon
    }
    if (id == 'ec_haggle' && isSpecial) return false;
    if (k == 3 && const {'ec_purse', 'ec_wind', 'ec_steel', 'ec_focus', 'ec_critdmg', 'ec_drill', 'ec_lastbreath'}.contains(id)) return false;
    if (k == 4 && const {'ec_purse', 'ec_wind'}.contains(id)) return false;
    if (id.startsWith('rt_')) return k == 3;
    if (id.startsWith('rd_')) return k == 4;
    if (k == 3 && const {'dmg', 'rate', 'reload', 'pierce', 'crit', 'coin', 'magnet'}.contains(id)) return false;
    if (k == 4 && const {'ally', 'allyregen', 'coin', 'magnet'}.contains(id)) return false;
    return true;
  }

  void _riotUpgrade(String id) {
    final s = sp!;
    switch (id) {
      case 'rt_bulwark':
        s.shieldMax *= 1.2;
        s.shieldHp = math.min(s.shieldMax, s.shieldHp + s.shieldMax * 0.2);
        break;
      case 'rt_mend':
        s.regenMul += 0.35;
        break;
      case 'rt_wide':
        s.arcBonus += 0.12;
        break;
    }
  }

  void _roadUpgrade(String id) {
    final s = sp!;
    switch (id) {
      case 'rd_plating':
        s.vMax += 80;
        s.vHp = math.min(s.vMax, s.vHp + 80);
        _text(s.vX, s.vY - 50, '+PLATING', 0xFF9AE04A, size: 16, life: 1.0);
        break;
      case 'rd_repair':
        _vehicleRepair(0.12);
        break;
      case 'rd_armor':
        s.vArmorBonus = math.min(0.55, s.vArmorBonus + 0.10);
        _text(s.vX, s.vY - 50, '+ARMOR', 0xFF6AC8FF, size: 16, life: 1.0);
        break;
      case 'rd_turbo':
        s.vSpeedMul += 0.08;
        _text(s.vX, s.vY - 50, '+TURBO', 0xFFFFE08A, size: 16, life: 1.0);
        break;
      case 'rd_ram':
        s.vRamMul += 0.25;
        _text(s.vX, s.vY - 50, '+RAM', 0xFFFF9A4A, size: 16, life: 1.0);
        break;
    }
  }

  /// Tanks, suits, shields and the road-rage gun are fixed loadouts: no weapon crates, no ammo crates.
  bool _noWeaponLoot() {
    if (!isSpecial) return false;
    final k = this.sp!.kind;
    if (k == 9) return this.sp!.suitMode;
    if (k == 8) return kMechaLoadouts[this.sp!.loadout.clamp(0, kMechaLoadouts.length - 1).toInt()].isMech;
    return k == 3 || k == 4 || k == 5 || k == 6;
  }

  /// Mecha Onslaught on a small map: the player fights on foot (Survivor) with the normal weapon shop and weapon drops.
  bool get mechaOnFoot => sp != null && sp!.kind == 8 && !kMechaLoadouts[sp!.loadout.clamp(0, kMechaLoadouts.length - 1).toInt()].isMech;

  /// Riot Wall: CPU allies never attack. They stay close to the player and keep their shields facing the nearest zombie.
  void _riotAllyMove(Ally a, int i, double dt) {
    final ang = a.slot + time * 0.15;
    final gx = player.x + math.cos(ang) * (95 + i * 14), gy = player.y + math.sin(ang) * (95 + i * 14);
    final dg = distD(a.x, a.y, gx, gy);
    var mx = 0.0, my = 0.0;
    if (dg > 24) {
      var mv = angleTo(a.x, a.y, gx, gy);
      if (world.segmentBlocked(a.x, a.y, gx, gy)) {
        final n = world.navPlayer.dirAt(a.x, a.y);
        if (n != null) mv = n;
      }
      final boost = dg > 220 ? 1.3 : 1.0;
      mx = math.cos(mv) * boost;
      my = math.sin(mv) * boost;
    }
    final spd = 175 * a.def.speed;
    a.x += mx * spd * dt;
    a.y += my * spd * dt;
    world.resolveCircle(a);
    if (mx != 0 || my != 0) a.walkT += dt * 8;
    Zombie? nz;
    var nd = 900.0 * 900.0;
    for (final z in zombies) {
      if (z.dead || !z.active) continue;
      final d2 = dist2(a.x, a.y, z.x, z.y);
      if (d2 < nd) {
        nd = d2;
        nz = z;
      }
    }
    a.face = nz != null ? angleTo(a.x, a.y, nz.x, nz.y) : (world.goalX >= a.x ? 0.0 : kPi);
    a.target = null;
    a.fireCd = 1;
  }

  List<int> _wlist(Fighter f) => f is Player ? f.weapons : (f as Ally).weapons;

  void _setCur0(Fighter f) {
    if (f is Player) {
      f.cur = 0;
    } else if (f is Ally) {
      f.cur = 0;
    }
  }

  /// Applies the loadout to every fighter that does not have it yet (also covers guests who join after the start).
  void _ensureCrew() {
    final s = sp!;
    final crew = _crewList();
    for (var i = 0; i < crew.length; i++) {
      final f = crew[i];
      if (s.ready.contains(f)) continue;
      s.ready.add(f);
      if (s.kind == 3) {
        _wlist(f)
          ..clear()
          ..add(kRiotWeapon);
        _setCur0(f);
      } else if (s.kind == 4) {
        final human = f is Player || (f is Ally && f.pid >= 0);
        final gun = cfg.gun.clamp(0, kRiotWeapon - 1).toInt();
        final w = (human || !kWeapons[gun].playerOnly) ? gun : 4;
        _wlist(f)
          ..clear()
          ..add(w);
        _setCur0(f);
        if (f is Player) {
          f.mag[w] = kWeapons[w].mag;
        } else if (f is Ally) {
          f.mag[w] = kWeapons[w].mag;
        }
      } else if (s.suitMode) {
        final sd = kSuits[suitIndexFor(this, f)];
        final human = f is Player || (f is Ally && f.pid >= 0);
        final w = human ? sd.weapon : sd.allyWeapon;
        _wlist(f)
          ..clear()
          ..add(w);
        _setCur0(f);
        if (f is Player) {
          f.maxHp = f.maxHp - kAvatars[f.avatar].hp + sd.hp;
          f.hp = f.maxHp;
          f.r = 11 * sd.scale;
          f.speedMul *= sd.speed;
          f.armor = math.min(0.7, f.armor + 0.15);
          f.mag[w] = kWeapons[w].mag;
        } else if (f is Ally) {
          f.maxHp = sd.hp * 0.8;
          f.hp = f.maxHp;
          f.r = 11 * sd.scale;
          f.mag[w] = kWeapons[w].mag;
        }
      } else if (s.kind == 6) {
        final ti = tankIndexFor(this, f);
        final td = kTanks[ti];
        s.tanks[f] = TankSt(ti);
        final human = f is Player || (f is Ally && f.pid >= 0);
        final w = human ? kTankCannon : 16;
        _wlist(f)
          ..clear()
          ..add(w);
        _setCur0(f);
        if (f is Player) {
          f.maxHp = f.maxHp - kAvatars[f.avatar].hp + td.hp;
          f.hp = f.maxHp;
          f.r = td.radius;
          f.speedMul *= td.speed / (190 * kAvatars[f.avatar].speed);
          f.armor = math.max(f.armor, td.armor);
          f.mag[w] = kWeapons[w].mag;
        } else if (f is Ally) {
          f.maxHp = td.hp * 0.85;
          f.hp = f.maxHp;
          f.r = td.radius * 0.9;
          f.mag[w] = kWeapons[w].mag;
        }
      }
    }
  }

  // ───────────────────────── setup ─────────────────────────
  void _initSpecial2() {
    final s = sp!;
    final md = specialDef!;
    bannerBoss = false;
    bannerT = 3.6;
    bannerTitle = md.kanji;
    switch (s.kind) {
      case 3:
        final sd = kShields[s.loadout.clamp(0, kShields.length - 1).toInt()];
        s.shieldMax = sd.hp;
        s.shieldHp = sd.hp;
        s.finalOpen = true;
        bannerSub = 'REACH THE FAR POINT';
        s.say('Hold right mouse to raise your shield. Keep it facing the breath!', 6);
        _ensureCrew();
        for (var i = 0; i < 14; i++) {
          _spawnAhead(const [0, 1, 3, 4][rng.nextInt(4)]);
        }
        break;
      case 4:
        final vd = kVehicles[s.loadout.clamp(0, kVehicles.length - 1).toInt()];
        s.vMax = vd.hp;
        s.vHp = vd.hp;
        s.timeLeft = vd.time;
        s.vDist = 0;
        final pos = world.loopAt(0);
        s.vX = pos.$1;
        s.vY = pos.$2;
        s.vAng = pos.$3;
        bannerSub = 'DEFEND THE ${vd.name.toUpperCase()}';
        s.say('Shoot the raiders before they wreck your ride. Survive until time runs out!', 6);
        coins += 120;
        _ensureCrew();
        _pinCrew();
        break;
      case 5:
        bannerSub = 'MECH RAMPAGE';
        _ensureCrew();
        startWave(1);
        break;
      case 7:
        final etd = kTanks[s.loadout.clamp(0, kTanks.length - 1).toInt()];
        final tk = Ally(world.spawnX + 150, world.spawnY, 0, kTankCannon, 0, etd.hp);
        tk.maxHp = etd.hp;
        tk.hp = etd.hp;
        tk.r = etd.radius * 1.25;
        tk.name = 'TANK';
        allies.add(tk);
        s.tankAlly = tk;
        s.tankIdx = allies.length - 1;
        s.tanks[tk] = TankSt(s.loadout.clamp(0, kTanks.length - 1).toInt());
        s.finalOpen = true;
        s.goalNav = Nav(world)..build(world.goalX, world.goalY, force: true);
        s.startDist = math.max(1.0, distD(tk.x, tk.y, world.goalX, world.goalY));
        bannerSub = 'ESCORT THE ${etd.name.toUpperCase()}';
        s.say('Stay close: the tank only rolls while you are near it. Protect it all the way to the destination!', 6);
        for (var i = 0; i < 40 + cfg.diff * 15; i++) {
          _spawnAhead(_pickZombie(1.0), center: tk, massive: true);
        }
        break;
      default:
        final td = kTanks[s.loadout.clamp(0, kTanks.length - 1).toInt()];
        s.finalOpen = true;
        bannerSub = 'ESCORT THE ${td.name.toUpperCase()}';
        s.say('Your tank fires on its own. Drive to the final point and do not let it be destroyed!', 6);
        _ensureCrew();
        for (var i = 0; i < 40 + cfg.diff * 15; i++) {
          _spawnAhead(_pickZombie(1.0), massive: true);
        }
        break;
    }
    _sfx('wave_start', gap: 0.2);
  }

  void _updateSpecial2(double dt) {
    final s = sp!;
    switch (s.kind) {
      case 3:
        _updateRiot(dt);
        break;
      case 4:
        _updateRoad(dt);
        break;
      case 5:
        _updateMech(dt);
        break;
      case 7:
        _updateEscort(dt);
        break;
      default:
        _updateTank(dt);
        break;
    }
  }

  // ───────────────────────── goal modes (Riot Wall, Tank Escort, Iron Escort) ─────────────────────────
  void _spawnAhead(int def, {Fighter? center, bool massive = false}) {
    final c = center ?? player;
    final base = world.goalX - c.x >= 0 ? 0.0 : kPi;
    for (var i = 0; i < 14; i++) {
      final back = rng.nextDouble() < 0.18;
      final a = base + (back ? kPi : 0.0) + (rng.nextDouble() - 0.5) * 1.8;
      final d = 650 + rng.nextDouble() * 650;
      final x = c.x + math.cos(a) * d, y = c.y + math.sin(a) * d;
      if (x < 80 || y < 80 || x > world.w - 80 || y > world.h - 80) continue;
      if (world.circleBlocked(x, y, 26) || !world.reachableFromCenter(x, y)) continue;
      _spawnZombie(def, x: x, y: y, massive: massive);
      return;
    }
  }

  void _goalDirector(double dt, bool riot, {bool massive = false, int extraCount = 0}) {
    final s = sp!;
    waveTime = 0;
    final gx = world.goalX, gy = world.goalY;
    if (s.startDist <= 0) s.startDist = math.max(1.0, distD(world.spawnX, world.spawnY, gx, gy));
    s.progress = clampD(1 - distD(player.x, player.y, gx, gy) / s.startDist, 0, 1); // 100 % only when you stand on the destination
    s.scale = (riot ? 1 + s.progress * 5 : 1 + s.progress * 8) + s.t / 220;
    s.crowd = massive
        ? (120 + s.progress * 450).round().clamp(150, 600).toInt()
        : ((riot ? 45 : 36) + s.progress * (riot ? 130 : 110)).round().clamp(20, 190).toInt();
    s.spawnAcc -= dt;
    if (s.spawnAcc <= 0) {
      s.spawnAcc = massive
          ? math.max(0.04, 0.35 - s.progress * 0.2)
          : math.max(0.12, (riot ? 0.5 : 0.65) - s.progress * 0.3);
      var n = 0;
      final perTick = massive ? 6 + extraCount * 6 : 2 + extraCount;
      while (n < perTick && zombies.length < s.crowd && zombies.length < Game.maxZombies - 6) {
        _spawnAhead(riot ? const [0, 1, 3, 4][rng.nextInt(4)] : _pickZombie(scaleWave), massive: massive);
        n++;
        if (!massive && rng.nextDouble() < 0.5) break;
      }
    }
    if (!riot && s.progress >= s.nextBoss && s.nextBoss <= 0.9 && zombies.length < Game.maxZombies - 6) {
      s.nextBoss += 0.35;
      _spawnAhead(kFirstBoss + rng.nextInt(4));
      _toast('A boss blocks the road', 'Blast it!', '鬼', life: 3);
    }
    _goalCheck(dt);
  }

  void _goalCheck(double dt) {
    final s = sp!;
    final gx = world.goalX, gy = world.goalY;
    final playerIn = !player.downed && distD(gx, gy, player.x, player.y) < 260;
    var humansIn = true, cpuIn = true;
    for (final a in allies) {
      if (a.downed) continue;
      final d = distD(gx, gy, a.x, a.y);
      if (a.rin != null) {
        if (d > 360) humansIn = false;
      } else if (d > 560) {
        cpuIn = false;
      }
    }
    if (playerIn) {
      s.finalHold += dt;
    } else {
      s.finalHold = math.max(0, s.finalHold - dt * 2);
    }
    if (playerIn && humansIn && (cpuIn || s.finalHold >= 5) && s.finalHold >= 1.5) {
      _specialFinish(true);
    }
  }

  // ───────────────────────── Riot Wall ─────────────────────────
  void _updateRiot(double dt) {
    final s = sp!;
    _ensureCrew();
    final sd = kShields[s.loadout.clamp(0, kShields.length - 1).toInt()];
    if (s.shieldBroken > 0) {
      s.shieldBroken -= dt;
      if (s.shieldBroken <= 0) s.shieldHp = s.shieldMax * 0.5;
    } else if (!player.blocking && s.shieldHp < s.shieldMax) {
      s.shieldHp = math.min(s.shieldMax, s.shieldHp + sd.regen * s.regenMul * dt);
    }
    _goalDirector(dt, true);
  }

  // ───────────────────────── Road Rage Escape ─────────────────────────
  void _pinCrew() {
    final s = sp!;
    final vd = kVehicles[s.loadout.clamp(0, kVehicles.length - 1).toInt()];
    final ca = math.cos(s.vAng), sa = math.sin(s.vAng);
    final crew = _crewList();
    for (var i = 0; i < crew.length; i++) {
      final slot = _kSeatSlots[i % _kSeatSlots.length];
      final lx = slot.$1 * vd.len, ly = slot.$2 * vd.wid;
      final f = crew[i];
      f.x = s.vX + ca * lx - sa * ly;
      f.y = s.vY + sa * lx + ca * ly;
      f.vx = 0;
      f.vy = 0;
    }
  }

  int _pickRaider(double t) {
    final r = rng.nextDouble();
    if (t < 50) return kRaiderBase + const [0, 6, 4][rng.nextInt(3)];
    if (t < 110) return kRaiderBase + const [0, 6, 4, 5, 1, 2][rng.nextInt(6)];
    if (r < 0.14) return kRaiderBase + 3; // truck
    return kRaiderBase + const [0, 1, 2, 4, 5, 6][rng.nextInt(6)];
  }

  void _updateRoad(double dt) {
    final s = sp!;
    waveTime = 0;
    if (s.vHit > 0) s.vHit -= dt;
    final vd = kVehicles[s.loadout.clamp(0, kVehicles.length - 1).toInt()];
    if (s.explodeT >= 0) {
      _roadExplode(dt);
      return;
    }
    final vSpeed = vd.speed * s.vSpeedMul;
    s.vDist += vSpeed * dt;
    final finish = vd.speed * vd.time; // fixed escape gate distance along the looping road
    s.timeLeft = math.max(0, (finish - s.vDist) / vSpeed);
    if (s.vDist >= finish) {
      _specialFinish(true);
      return;
    }
    final pos = world.loopAt(s.vDist);
    s.vX = pos.$1;
    s.vY = pos.$2;
    s.vAng = pos.$3;
    _pinCrew();
    player.iframes = math.max(player.iframes, 0); // crew cannot be hurt directly, the vehicle takes the hits
    // raiders arrive from behind (massive; more on higher difficulty)
    s.rSpawn -= dt;
    if (s.rSpawn <= 0) {
      s.rSpawn = math.max(0.3, 2.3 - s.t / 110 - cfg.diff * 0.15);
      final cap = (12 + s.t / 18 + cfg.diff * 6).round().clamp(12, 70).toInt();
      final want = 1 + cfg.diff; // lowest difficulty has massive raiders, higher difficulties have more
      for (var n = 0; n < want && zombies.length < cap && zombies.length < Game.maxZombies - 4; n++) {
        final off = -(800 + rng.nextDouble() * 700 - n * 120); // raiders only ever come from behind the vehicle
        final lane = world.loopAt(s.vDist + off);
        final rw = _kRoadWidth[cfg.smap.clamp(0, 3).toInt()];
        final lat = (rng.nextDouble() - 0.5) * rw * 0.6;
        final x = lane.$1 - math.sin(lane.$3) * lat, y = lane.$2 + math.cos(lane.$3) * lat;
        _spawnZombie(_pickRaider(s.t), x: x, y: y, massive: true);
      }
    }
  }

  void _vehicleHit(double dmg) {
    final s = sp!;
    if (s.explodeT >= 0) return;
    final vd = kVehicles[s.loadout.clamp(0, kVehicles.length - 1).toInt()];
    final d = dmg * (1 - vd.armor) * (1 - s.vArmorBonus).clamp(0.2, 1.0) * 1.1;
    s.vHp -= d;
    s.vHit = 0.2;
    shake = math.max(shake, 0.35 * s.vRamMul);
    _sfx('veh_hit', x: s.vX, y: s.vY, gap: 0.1, vol: 0.8);
    _text(s.vX + (rng.nextDouble() - .5) * 60, s.vY - 30, d.round().toString(), 0xFFFF6A6A, size: 14, life: 0.6);
    if (s.vHp <= 0) {
      s.vHp = 0;
      _roadBlow();
    }
  }

  void _vehicleRepair(double frac) {
    final s = sp!;
    s.vHp = math.min(s.vMax, s.vHp + s.vMax * frac);
    _text(s.vX, s.vY - 40, 'REPAIR', 0xFF9CFFB0, size: 16, life: 1.0);
  }

  void _roadBlow() {
    final s = sp!;
    s.explodeT = 0;
    shake = 1;
    s.flashT = 0.5;
    _sfx('veh_explode', x: s.vX, y: s.vY, gap: 0);
    _sfx('air_boom', x: s.vX, y: s.vY, gap: 0);
    for (var i = 0; i < 6; i++) {
      final a = rng.nextDouble() * kTau, d = rng.nextDouble() * 90;
      particles.explosion(s.vX + math.cos(a) * d, s.vY + math.sin(a) * d, 120 + rng.nextDouble() * 80);
    }
    _explode(s.vX, s.vY, 300, zDmg: 700, sDmg: 0);
    for (final f in _crewList()) {
      final a = rng.nextDouble() * kTau;
      s.fly[f] = (math.cos(a) * (500 + rng.nextDouble() * 300), math.sin(a) * (500 + rng.nextDouble() * 300));
      f.hitFlash = 0.5;
    }
    s.say('THE VEHICLE EXPLODED!', 3);
  }

  void _roadExplode(double dt) {
    final s = sp!;
    s.explodeT += dt;
    for (final f in _crewList()) {
      final v = s.fly[f];
      if (v == null) continue;
      f.x += v.$1 * dt;
      f.y += v.$2 * dt;
      f.face += dt * 14;
      s.fly[f] = (v.$1 * 0.97, v.$2 * 0.97);
    }
    if (s.explodeT > 2.4) _specialFinish(false);
  }

  // ───────────────────────── Mech Rampage ─────────────────────────
  void _updateMech(double dt) {
    _ensureCrew();
    for (final f in _crewList()) {
      if (f.downed) continue;
      if (f is Player) {
        final wi = f.weapons[0];
        f.mag[wi] = kWeapons[wi].mag;
        f.reloadT = 0;
      } else if (f is Ally && f.pid >= 0) {
        final wi = f.weapons[0];
        f.mag[wi] = kWeapons[wi].mag;
        f.reloadT = 0;
      }
      _crush(f, 90, dt);
    }
  }

  /// Heavy machines trample zombies they walk over.
  void _crush(Fighter f, double dps, double dt) {
    if (f.vx * f.vx + f.vy * f.vy < 300) return;
    for (final z in zombies) {
      if (z.dead || z.spawnT > 0) continue;
      final rr = f.r + z.r;
      if (dist2(f.x, f.y, z.x, z.y) < rr * rr) {
        _hurtZombie(z, dps * dt * (1 + 0.04 * (scaleWave - 1)), math.atan2(z.y - f.y, z.x - f.x), shownByPlayer: f is Player, src: 1);
      }
    }
  }

  // ───────────────────────── Iron Escort ─────────────────────────
  void _updateEscort(double dt) {
    final s = sp!;
    waveTime = 0;
    final t = s.tankAlly;
    if (t == null) return;
    s.tankIdx = allies.indexOf(t);
    if (t.downed || t.hp <= 0) {
      _specialFinish(false);
      return;
    }
    final ti = s.loadout.clamp(0, kTanks.length - 1).toInt();
    final td = kTanks[ti];
    final st = s.tanks[t] ?? (s.tanks[t] = TankSt(ti));
    final gx = world.goalX, gy = world.goalY;
    // the tank only rolls while a human survivor is near it
    var dn = player.downed ? 1e9 : distD(t.x, t.y, player.x, player.y);
    for (final a in allies) {
      if (identical(a, t) || a.downed || a.pid < 0) continue;
      dn = math.min(dn, distD(t.x, t.y, a.x, a.y));
    }
    final gate = clampD(1 - (dn - 420) / 480, 0, 1);
    final goalDist = distD(t.x, t.y, gx, gy);
    var spd = 0.0;
    if (goalDist > 70) {
      final dir = s.goalNav!.dirAt(t.x, t.y) ?? math.atan2(gy - t.y, gx - t.x);
      var da = dir - st.bodyAng;
      while (da > kPi) {
        da -= kTau;
      }
      while (da < -kPi) {
        da += kTau;
      }
      st.bodyAng += da * math.min(1.0, dt * 3);
      spd = td.speed * 0.8 * gate;
      if (gate < 0.2 && s.msgT <= 0) s.say('The tank waits for you. Stay close!', 1.4);
    }
    t.vx = math.cos(st.bodyAng) * spd;
    t.vy = math.sin(st.bodyAng) * spd;
    t.x += t.vx * dt;
    t.y += t.vy * dt;
    world.resolveCircle(t);
    // cannon and machine guns fire by themselves
    st.mgCd -= dt;
    st.cannonCd -= dt;
    st.retarget -= dt;
    st.flash = math.max(0, st.flash - dt * 5);
    if (st.focusCd > 0) st.focusCd -= dt;
    if (st.focusT > 0) st.focusT -= dt;
    Zombie? tz = st.target;
    if (tz != null && (tz.dead || distD(t.x, t.y, tz.x, tz.y) > td.mgRange + 40)) tz = null;
    double? fx, fy;
    var forceCannon = false;
    if (st.focusT > 0) {
      if (st.focusZid >= 0) {
        Zombie? fz;
        for (final z in zombies) {
          if (!z.dead && z.id == st.focusZid) {
            fz = z;
            break;
          }
        }
        if (fz != null) {
          st.focusX = fz.x;
          st.focusY = fz.y;
        } else {
          st.focusZid = -1;
        }
      }
      final fd = distD(t.x, t.y, st.focusX, st.focusY);
      if (fd > td.mgRange + 120 || world.segmentBlocked(t.x, t.y, st.focusX, st.focusY)) {
        st.focusT = 0;
        st.focusZid = -1;
        _toast('Tank focus lost', 'Target is blocked or out of range', '×', life: 1.4);
      } else {
        fx = st.focusX;
        fy = st.focusY;
        forceCannon = true;
        if (st.focusZid >= 0) {
          for (final z in zombies) {
            if (!z.dead && z.id == st.focusZid) {
              tz = z;
              break;
            }
          }
        } else {
          tz = null;
          Zombie? best;
          var bd = 140.0 * 140.0;
          for (final z in zombies) {
            if (z.dead || z.spawnT > 0) continue;
            final d2 = dist2(z.x, z.y, fx, fy);
            if (d2 < bd) {
              bd = d2;
              best = z;
            }
          }
          if (best != null && distD(t.x, t.y, best.x, best.y) <= td.mgRange + 40) tz = best;
        }
      }
    }
    if (fx == null && tz == null && st.retarget <= 0) {
      st.retarget = 0.2;
      Zombie? best;
      var bd = td.mgRange * td.mgRange;
      for (final z in zombies) {
        if (z.dead || z.spawnT > 0) continue;
        final d2 = dist2(t.x, t.y, z.x, z.y);
        if (d2 < bd && !world.segmentBlocked(t.x, t.y, z.x, z.y)) {
          bd = d2;
          best = z;
        }
      }
      tz = best;
    }
    st.target = tz;
    if (fx != null || tz != null) {
      final ax = fx ?? tz!.x, ay = fy ?? tz!.y;
      t.face = math.atan2(ay - t.y, ax - t.x);
      var shots = 0;
      final mgT = tz;
      while (mgT != null && st.mgCd <= 0 && shots < 3 && !mgT.dead) {
        shots++;
        st.mgCd += 1 / td.mgRate;
        _tankMg(t, st, td, mgT);
      }
      if (st.cannonCd <= 0 && (distD(t.x, t.y, ax, ay) < 720 || forceCannon)) {
        st.cannonCd = 1 / td.cannonRate;
        _tankShellAt(t, st, td, ax, ay);
      }
    } else if (spd > 1) {
      t.face = st.bodyAng;
    }
    _crush(t, 160, dt);
    // the horde gathers around the tank (Iron Escort: massive zombies, more on higher difficulty)
    s.progress = clampD(1 - goalDist / s.startDist, 0, 1);
    s.scale = 1 + s.progress * 8 + s.t / 220;
    s.crowd = (120 + s.progress * 450).round().clamp(150, 600).toInt();
    s.spawnAcc -= dt;
    if (s.spawnAcc <= 0) {
      s.spawnAcc = math.max(0.04, 0.35 - s.progress * 0.2);
      var n = 0;
      final perTick = 6 + cfg.diff * 6;
      while (n < perTick && zombies.length < s.crowd && zombies.length < Game.maxZombies - 6) {
        _spawnAhead(_pickZombie(scaleWave), center: t, massive: true);
        n++;
      }
    }
    if (s.progress >= s.nextBoss && s.nextBoss <= 0.9 && zombies.length < Game.maxZombies - 6) {
      s.nextBoss += 0.35;
      _spawnAhead(kFirstBoss + rng.nextInt(4), center: t, massive: true);
      _toast('A boss attacks the tank', 'Protect it!', '鬼', life: 3);
    }
    // mission accomplished: the tank is on the destination and its escort is with it
    final tankIn = goalDist < 260;
    final escortNear = !player.downed && distD(player.x, player.y, t.x, t.y) < 560;
    if (tankIn && escortNear) {
      s.finalHold += dt;
    } else {
      s.finalHold = math.max(0, s.finalHold - dt * 2);
    }
    if (s.finalHold >= 1.5) _specialFinish(true);
  }

  // ───────────────────────── Tank Escort ─────────────────────────
  void _updateTank(double dt) {
    final s = sp!;
    _ensureCrew();
    _goalDirector(dt, false, massive: true, extraCount: cfg.diff);
    for (final f in _crewList()) {
      if (f.downed) continue;
      final st = s.tanks[f];
      if (st == null) continue;
      final td = kTanks[st.type];
      final moving = f.vx * f.vx + f.vy * f.vy > 100;
      if (moving) {
        var da = math.atan2(f.vy, f.vx) - st.bodyAng;
        while (da > kPi) {
          da -= kTau;
        }
        while (da < -kPi) {
          da += kTau;
        }
        st.bodyAng += da * math.min(1.0, dt * 6);
      }
      s.bodyAng[f] = st.bodyAng;
      st.mgCd -= dt;
      st.cannonCd -= dt;
      st.retarget -= dt;
      st.flash = math.max(0, st.flash - dt * 5);
      if (f is Player) {
        f.mag[f.weapons[0]] = kWeapons[f.weapons[0]].mag;
        f.reloadT = 0;
      }
      var tz = st.target;
      if (tz != null && (tz.dead || distD(f.x, f.y, tz.x, tz.y) > td.mgRange + 40)) tz = null;
      if (tz == null && st.retarget <= 0) {
        st.retarget = 0.2;
        Zombie? best;
        var bd = td.mgRange * td.mgRange;
        for (final z in zombies) {
          if (z.dead || z.spawnT > 0) continue;
          final d2 = dist2(f.x, f.y, z.x, z.y);
          if (d2 < bd && !world.segmentBlocked(f.x, f.y, z.x, z.y)) {
            bd = d2;
            best = z;
          }
        }
        tz = best;
      }
      st.target = tz;
      if (tz != null) {
        var shots = 0;
        while (st.mgCd <= 0 && shots < 3 && !tz.dead) {
          shots++;
          st.mgCd += 1 / td.mgRate;
          _tankMg(f, st, td, tz);
        }
        if (st.cannonCd <= 0 && (f is! Player || !input.fire) && distD(f.x, f.y, tz.x, tz.y) < 720) {
          st.cannonCd = 1 / td.cannonRate;
          _tankShell(f, st, td, tz);
        }
      }
      _crush(f, 160, dt);
    }
  }

  void _tankMg(Fighter f, TankSt st, TankDef td, Zombie z) {
    final s = sp!;
    final ang = math.atan2(z.y - f.y, z.x - f.x) + (rng.nextDouble() - .5) * 0.1;
    final side = (st.mgAlt++ % 2 == 0) ? 1.0 : -1.0;
    final mx = f.x + math.cos(ang) * f.r * 0.9 + math.cos(ang + kPi / 2) * side * 10;
    final my = f.y + math.sin(ang) * f.r * 0.9 + math.sin(ang + kPi / 2) * side * 10;
    final ex = z.x, ey = z.y;
    _hurtZombie(z, td.mgDmg * (1 + 0.07 * (scaleWave - 1)), ang, shownByPlayer: f is Player, src: 0);
    if (s.tracers.length < 36) s.tracers.add(SpTracer(mx, my, ex, ey, 0.06, 0xFFFFE08A));
    _sfx('shoot_mg', x: f.x, y: f.y, gap: 0.07, vol: f is Player ? 0.45 : 0.22);
  }

  void _tankShell(Fighter f, TankSt st, TankDef td, Zombie z) => _tankShellAt(f, st, td, z.x, z.y);

  void _tankShellAt(Fighter f, TankSt st, TankDef td, double tx, double ty) {
    final s = sp!;
    final ang = math.atan2(ty - f.y, tx - f.x);
    st.flash = 1;
    if (s.tracers.length < 36) s.tracers.add(SpTracer(f.x + math.cos(ang) * f.r, f.y + math.sin(ang) * f.r, tx, ty, 0.1, 0xFFFFA040));
    _explode(tx, ty, 105 + td.cannonDmg * 0.12, zDmg: td.cannonDmg * (1 + 0.07 * (scaleWave - 1)), sDmg: 0, byPlayer: f is Player, byWeapon: true);
    _sfx('tank_fire', x: f.x, y: f.y, gap: 0.1, vol: 0.8);
    shake = math.max(shake, 0.2);
  }

  void _tankWreck() {
    for (final f in _crewList()) {
      particles.explosion(f.x, f.y, 150);
    }
    shake = 1;
    _sfx('veh_explode', gap: 0);
  }

  // ───────────────────────── Mecha Onslaught ─────────────────────────
void _initMecha() {
    final s = sp!;
    final md = specialDef!;
    bannerBoss = true;
    bannerT = 4.0;
    bannerTitle = md.kanji;
    final loadout = kMechaLoadouts[s.loadout.clamp(0, kMechaLoadouts.length - 1).toInt()];
    final bd = cfg.smap.clamp(0, kMechaBossNames.length - 1).toInt();
    bannerTitle = kMechaBossKanji[bd];
    bannerSub = '${kMechaBossNames[bd].toUpperCase()} — ${loadout.isMech ? 'PILOT MODE' : 'SURVIVOR MODE'}';
    _ensureMechaCrew();
    // Spawn the giant mecha boss at the center of the map
    final cx = world.w / 2, cy = world.h / 2;
    s.mechaBoss = _spawnMechaBoss(cx, cy - 400);
    s.mechaPhase = 0;
    s.mechaBreathCd = 3.0; // initial delay before first breath
    s.say(loadout.isMech
        ? '${kMechaBossNames[bd]} awakens! Pilot your machine and destroy its core!'
        : '${kMechaBossNames[bd]} awakens! Fight on foot and target its weak points!', 6);
    _sfx('boss', gap: 0.2);
  }

  void _ensureMechaCrew() {
    final s = sp!;
    final crew = _crewList();
    for (var i = 0; i < crew.length; i++) {
      final f = crew[i];
      if (s.ready.contains(f)) continue;
      s.ready.add(f);
      final human = f is Player || (f is Ally && f.pid >= 0);
      final loadout = kMechaLoadouts[s.loadout.clamp(0, kMechaLoadouts.length - 1).toInt()];
      final w = human ? loadout.weapon : loadout.allyWeapon;
      final List<int> wlist = f is Player ? f.weapons : (f as Ally).weapons;
      if (loadout.isMech) {
        // pilots carry exactly one weapon; survivors on foot keep their own weapons like in the campaign
        wlist
          ..clear()
          ..add(w);
        if (f is Player) f.cur = 0;
      }
      if (loadout.isMech && human) {
        // Mech pilot stats (human player)
        if (f is Player) {
          f.maxHp = f.maxHp - kAvatars[f.avatar].hp + loadout.hp;
          f.hp = f.maxHp;
          f.r = 11 * loadout.scale;
          f.speedMul *= loadout.speed;
          f.armor = math.min(0.7, f.armor + loadout.armor);
          f.mag[w] = kWeapons[w].mag;
        }
      } else if (loadout.isMech && !human) {
        // CPU allies get different mech suits like in Mech Rampage
        final at = f is Ally ? allies.indexOf(f) : i;
        final allyIdx = (s.loadout + 1 + at) % kMechaLoadouts.length;
        final allySuit = kMechaLoadouts[allyIdx].isMech ? kMechaLoadouts[allyIdx] : kMechaLoadouts[1];
        if (f is Ally) {
          f.maxHp = allySuit.hp * 0.85;
          f.hp = f.maxHp;
          f.r = 11 * allySuit.scale * 0.9;
          f.mag[w] = kWeapons[w].mag;
        }
      } else {
        // On foot (campaign style) - keep normal stats but with loadout weapon
        if (f is Player) {
          f.mag[w] = kWeapons[w].mag;
          if (loadout.armor > 0) f.armor = math.min(0.7, f.armor + loadout.armor);
        } else if (f is Ally) {
          f.mag[w] = kWeapons[w].mag;
        }
      }
    }
  }

  Zombie _spawnMechaBoss(double x, double y) {
    // Use a dedicated mecha boss definition - not a scaled zombie
    final design = cfg.smap.clamp(0, kMechaBossNames.length - 1).toInt();
    final def = kMechaBossDefs[design]; // every map has its own boss mech
    final small = mechaMapIsSmall(design); // the three small survivor maps carry a smaller boss
    final big = design >= kMechaColossalFrom && !small;
    final zd = kZombies[def];
    final z = Zombie(nextZid++, def, x, y, zd.hp * diff.hp, zd.speed * diff.speed, zd.dmg * diff.dmg, zd.radius * (big ? 3.0 : (small ? 1.0 : 1.5)));
    z.maxHp = z.hp;
    z.scale = big ? 4.0 : (small ? 1.3 : 2.0); // the colossal bosses of maps 5+ are twice the size
    z.massive = true;
    z.active = true;
    z.awake = true;
    z.horde = false;
    zombies.add(z);
    particles.explosion(x, y, 300);
    _sfx('boss_roar', x: x, y: y, gap: 0);
    return z;
  }

  void _spawnMechaMinion({Body? center}) {
    final c = center ?? player;
    final base = world.goalX - c.x >= 0 ? 0.0 : kPi;
    for (var i = 0; i < 12; i++) {
      final back = rng.nextDouble() < 0.15;
      final a = base + (back ? kPi : 0.0) + (rng.nextDouble() - 0.5) * 2.0;
      final d = 500 + rng.nextDouble() * 800;
      final x = c.x + math.cos(a) * d, y = c.y + math.sin(a) * d;
      if (x < 100 || y < 100 || x > world.w - 100 || y > world.h - 100) continue;
      if (world.circleBlocked(x, y, 30) || !world.reachableFromCenter(x, y)) continue;
      final def = kMechaMassiveBase + rng.nextInt(6);
      _spawnZombie(def, x: x, y: y, massive: true);
      return;
    }
  }

  void _updateMecha(double dt) {
    final s = sp!;
    _ensureMechaCrew();
    final boss = s.mechaBoss;
    if (boss == null || boss.dead) {
      _specialFinish(true);
      return;
    }

    // Mecha boss behavior
    s.t += dt;

    // Phase transitions based on boss HP
    final hpRatio = boss.hp / boss.maxHp;
    int newPhase;
    if (hpRatio > 0.8) newPhase = 0; // Inferno
    else if (hpRatio > 0.6) newPhase = 1; // Frost
    else if (hpRatio > 0.4) newPhase = 2; // Toxic
    else if (hpRatio > 0.2) newPhase = 3; // Volt
    else newPhase = 4; // Plasma

    if (newPhase != s.mechaPhase) {
      s.mechaPhase = newPhase;
      final phaseNames = ['INFERNO', 'FROST', 'TOXIC', 'VOLT', 'PLASMA'];
      final phaseColors = [0xFF4AFF4A, 0xFF4AFF4A, 0xFF4AFF4A, 0xFF4AFF4A, 0xFF4AFF4A];
      s.say('MECHA PHASE ${newPhase + 1}: ${phaseNames[newPhase]} CORE ACTIVE!', 4);
      _text(boss.x, boss.y - 100, 'PHASE ${newPhase + 1}: ${phaseNames[newPhase]}', phaseColors[newPhase], size: 24, life: 3);
      shake = 1.5;
      _sfx('boss_roar', x: boss.x, y: boss.y, gap: 0);
    }

    // Mecha breath attacks
    s.mechaBreathCd -= dt;
    if (s.mechaBreathCd <= 0 && !boss.dead) {
      _mechaBreathAttack();
      // Cooldown based on phase and difficulty
      final baseCd = [4.0, 3.5, 3.0, 2.5, 2.0][s.mechaPhase];
      s.mechaBreathCd = baseCd / (1 + cfg.diff * 0.3);
    }

    // Mecha roar (periodic screen shake and fear)
    s.mechaRoarT -= dt;
    if (s.mechaRoarT <= 0) {
      s.mechaRoarT = 8 + rng.nextDouble() * 6;
      if (!boss.dead) {
        _sfx('horde_siren', x: boss.x, y: boss.y, gap: 0, vol: 0.6);
        shake = math.max(shake, 0.5);
        _text(boss.x, boss.y - 150, 'GROAAAR!', 0xFFFF6A6A, size: 20, life: 1.5);
        // Fear effect: increase cooldowns (hesitation)
        for (final f in _crewList()) {
          if (!f.downed && distD(f.x, f.y, boss.x, boss.y) < 800) {
            if (f is Player) {
              f.dashCd = math.max(f.dashCd, 1.5);
              f.fireCd = math.max(f.fireCd, 1.0);
            }
          }
        }
      }
    }

    // Update mecha boss position (slowly orbits center)
    if (!boss.dead) {
      final cx = world.w / 2, cy = world.h / 2;
      final orbitR = 300.0;
      final orbitSpeed = 0.03;
      final targetX = cx + math.cos(s.t * orbitSpeed) * orbitR;
      final targetY = cy + math.sin(s.t * orbitSpeed) * orbitR * 0.7;
      final dx = targetX - boss.x, dy = targetY - boss.y;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist > 20) {
        boss.vx = dx / dist * 60;
        boss.vy = dy / dist * 60;
      } else {
        boss.vx = 0;
        boss.vy = 0;
      }
    }

    // Check victory condition (boss defeated)
    if (boss.dead) {
      _specialFinish(true);
    }

    // Infinite ammo for mech pilots (like Mech Rampage)
    final loadout = kMechaLoadouts[s.loadout.clamp(0, kMechaLoadouts.length - 1).toInt()];
    if (loadout.isMech) {
      for (final f in _crewList()) {
        if (f.downed) continue;
        if (f is Player) {
          final wi = f.weapons[0];
          f.mag[wi] = kWeapons[wi].mag;
          f.reloadT = 0;
        } else if (f is Ally && f.pid >= 0) {
          final wi = f.weapons[0];
          f.mag[wi] = kWeapons[wi].mag;
          f.reloadT = 0;
        }
        _crush(f, 120, dt);
      }
    }
  }

  void _mechaBreathAttack() {
    final s = sp!;
    final boss = s.mechaBoss!;
    if (boss.dead) return;

    // Cycle through breath types based on phase and order
    final breathTypes = [
      // Inferno: fire breath + napalm
      () => _mechaFireBreath(boss),
      // Frost: ice breath + freeze
      () => _mechaFrostBreath(boss),
      // Toxic: toxic breath + poison
      () => _mechaToxicBreath(boss),
      // Volt: lightning breath + stun
      () => _mechaVoltBreath(boss),
      // Plasma: plasma breath + high damage + burn
      () => _mechaPlasmaBreath(boss),
    ];

    // Use phase-specific breath, but also mix in others at higher phases
    final attacks = <void Function()>[];
    attacks.add(breathTypes[s.mechaPhase]);
    if (s.mechaPhase >= 1) attacks.add(breathTypes[0]); // always some fire
    if (s.mechaPhase >= 2) attacks.add(breathTypes[1]); // always some frost
    if (s.mechaPhase >= 3) attacks.add(breathTypes[2]); // always some toxic
    if (s.mechaPhase >= 4) attacks.add(breathTypes[3]); // always some volt

    // Pick a random attack from available ones for this phase
    final attack = attacks[rng.nextInt(attacks.length)];
    attack();
  }

  void _mechaFireBreath(Zombie boss) {
    _sfx('shoot_flame', x: boss.x, y: boss.y, gap: 0, vol: 1.0);
    _text(boss.x, boss.y - 80, 'TOXIC BREATH!', 0xFF4AFF4A, size: 20, life: 2);
    // Cone of toxic gas in front of boss
    final baseAng = math.atan2(player.y - boss.y, player.x - boss.x);
    for (var i = 0; i < 5; i++) {
      final ang = baseAng + (rng.nextDouble() - 0.5) * 1.2;
      for (var d = 50.0; d < 900; d += 60) {
        final x = boss.x + math.cos(ang) * d;
        final y = boss.y + math.sin(ang) * d;
        particles.gasBurst(x, y, ang, 0.5, 3, speed: 80);
        if (rng.nextDouble() < 0.3) {
          _explode(x, y, 80, zDmg: 120 * (1 + 0.08 * (scaleWave - 1)) * diff.dmg, sDmg: 30 * diff.dmg, byPlayer: false);
        }
      }
    }
    // Toxic zone at player position
    clouds.add(GasCloud(player.x, player.y, 180, 6, 40 + scaleWave * 5));
  }

  void _mechaFrostBreath(Zombie boss) {
    _sfx('shoot_gas', x: boss.x, y: boss.y, gap: 0, vol: 1.0);
    _text(boss.x, boss.y - 80, 'TOXIC BREATH!', 0xFF4AFF4A, size: 20, life: 2);
    // Cone of toxic shards
    final baseAng = math.atan2(player.y - boss.y, player.x - boss.x);
    for (var i = 0; i < 8; i++) {
      final ang = baseAng + (rng.nextDouble() - 0.5) * 1.0;
      final speed = 600 + rng.nextDouble() * 200;
      final b = Bullet(boss.x, boss.y, math.cos(ang) * speed, math.sin(ang) * speed,
          40 * diff.dmg, 2.0, 1, 60, true, 3, 0xFF4AFF4A, 5, false, false);
      b.homing = 1.5;
      b.lock = _findNearestZombieTarget(boss.x, boss.y);
      bullets.add(b);
    }
    // Toxic zone: chill survivors - increase cooldowns
    for (final f in _crewList()) {
      if (!f.downed && distD(f.x, f.y, boss.x, boss.y) < 600) {
        if (f is Player) {
          f.dashCd = math.max(f.dashCd, 2.0);
          f.fireCd = math.max(f.fireCd, 1.5);
        }
      }
    }
    particles.gasBurst(boss.x, boss.y, 0, kTau, 20, speed: 100);
  }

  void _mechaToxicBreath(Zombie boss) {
    _sfx('shoot_gas', x: boss.x, y: boss.y, gap: 0, vol: 1.0);
    _text(boss.x, boss.y - 80, 'TOXIC BREATH!', 0xFF4AFF4A, size: 20, life: 2);
    // Large toxic cloud at player
    final tx = player.x + (rng.nextDouble() - 0.5) * 200;
    final ty = player.y + (rng.nextDouble() - 0.5) * 200;
    clouds.add(GasCloud(tx, ty, 220, 8, 35 * diff.dmg));
    // Toxic projectiles in spiral
    for (var i = 0; i < 12; i++) {
      final ang = (i / 12) * kTau + (sp?.t ?? 0) * 2;
      final speed = 400;
      final b = Bullet(boss.x, boss.y, math.cos(ang) * speed, math.sin(ang) * speed,
          25 * diff.dmg, 3.0, 2, 0, true, 3, 0xFF4AFF4A, 4, false, false);
      b.burn = 15; // poison DPS
      bullets.add(b);
    }
    particles.gasBurst(boss.x, boss.y, 0, kTau, 30, speed: 80);
  }

  void _mechaVoltBreath(Zombie boss) {
    _sfx('shoot_rail', x: boss.x, y: boss.y, gap: 0, vol: 1.0);
    _text(boss.x, boss.y - 80, 'TOXIC BREATH!', 0xFF4AFF4A, size: 20, life: 2);
    // Chain toxic arcs between survivors
    final targets = <Fighter>[];
    for (final f in _crewList()) {
      if (!f.downed) targets.add(f);
    }
    if (targets.isNotEmpty) {
      var current = targets[rng.nextInt(targets.length)];
      for (var chain = 0; chain < 4 && targets.length > 1; chain++) {
        final nextTargets = targets.where((t) => !identical(t, current)).toList();
        if (nextTargets.isEmpty) break;
        final next = nextTargets[rng.nextInt(nextTargets.length)];
        _explode(current.x, current.y, 60, zDmg: 0, sDmg: 80 * diff.dmg, byPlayer: false);
        _lightningArc(current.x, current.y, next.x, next.y, 0xFF4AFF4A);
        current = next;
      }
    }
    // Toxic bolts from sky
    for (var i = 0; i < 6; i++) {
      final x = boss.x + (rng.nextDouble() - 0.5) * 800;
      final y = boss.y + (rng.nextDouble() - 0.5) * 800;
      _explode(x, y, 100, zDmg: 150 * diff.dmg, sDmg: 40 * diff.dmg, byPlayer: false);
      _lightningArc(x, y - 300, x, y, 0xFF4AFF4A);
    }
    // Toxic stun: massively increase cooldowns
    for (final f in _crewList()) {
      if (!f.downed && distD(f.x, f.y, boss.x, boss.y) < 500) {
        if (f is Player) {
          f.dashCd = math.max(f.dashCd, 3.0);
          f.fireCd = math.max(f.fireCd, 2.0);
        }
      }
    }
  }

  void _mechaPlasmaBreath(Zombie boss) {
    _sfx('air_boom', x: boss.x, y: boss.y, gap: 0, vol: 1.0);
    _text(boss.x, boss.y - 80, 'TOXIC BREATH!', 0xFF4AFF4A, size: 22, life: 2.5);
    // Massive toxic explosion at boss position
    _explode(boss.x, boss.y, 400, zDmg: 500 * (1 + 0.1 * (scaleWave - 1)) * diff.dmg, sDmg: 120 * diff.dmg, byPlayer: false);
    shake = math.max(shake, 1.0);
    // Toxic orbs that track survivors
    for (final f in _crewList()) {
      if (f.downed) continue;
      final ang = math.atan2(f.y - boss.y, f.x - boss.x);
      final b = Bullet(boss.x, boss.y, math.cos(ang) * 300, math.sin(ang) * 300,
          200 * diff.dmg, 4.0, 3, 150, true, 5, 0xFF4AFF4A, 8, false, false);
      b.homing = 3.0;
      b.lock = _findNearestZombieTarget(f.x, f.y);
      b.burn = 30;
      bullets.add(b);
    }
    // Toxic field around boss
    for (var i = 0; i < 16; i++) {
      final ang = (i / 16) * kTau;
      final x = boss.x + math.cos(ang) * 200;
      final y = boss.y + math.sin(ang) * 200;
      clouds.add(GasCloud(x, y, 100, 3, 60 * diff.dmg));
    }
    particles.explosion(boss.x, boss.y, 500);
  }

  void _lightningArc(double x1, double y1, double x2, double y2, int color) {
    final dx = x2 - x1, dy = y2 - y1;
    final dist = math.sqrt(dx * dx + dy * dy);
    final segs = (dist / 40).clamp(3, 20).toInt();
    for (var i = 0; i < segs; i++) {
      final t = i / segs;
      final jitter = 30.0;
      final sx = x1 + dx * t + (rng.nextDouble() - 0.5) * jitter * (1 - t * 0.5);
      final sy = y1 + dy * t + (rng.nextDouble() - 0.5) * jitter * (1 - t * 0.5);
      particles.add(2, sx, sy, 0, 0, 0.15, 8, 1, color, 0x00FFFFFF, drag: 8, rot: rng.nextDouble() * kTau);
      particles.add(0, sx, sy, 0, 0, 0.1, 4, 0.5, color, 0x00FFFFFF);
    }
  }

  Zombie? _findNearestZombieTarget(double x, double y) {
    Zombie? best;
    var bestD = double.infinity;
    for (final z in zombies) {
      if (z.dead || z.spawnT > 0) continue;
      final d2 = dist2(z.x, z.y, x, y);
      if (d2 < bestD) {
        bestD = d2;
        best = z;
      }
    }
    return best;
  }
}
