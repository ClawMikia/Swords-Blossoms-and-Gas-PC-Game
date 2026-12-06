part of 'game.dart';

// ───────────────────────── Special Ops: Panel Siege, Turret Zone, Air Support ─────────────────────────
// All three modes run inside the normal Game (so allies, loot, level-ups, weapons and co-op multiplayer keep working).
// The host simulates; guests receive this state inside every snapshot under the key 'sp'.

class SpPanel {
  final double x, y;
  double prog = 0;
  bool on = false;
  SpPanel(this.x, this.y);
}

class SpTurret {
  final double x, y;
  final int type, side; // type: index in kTurretTypes, side: -1 west, +1 east
  double heat = 0, cd = 0, ang = 0, flash = 0, retarget = 0;
  bool over = false;
  Zombie? target;
  SpTurret(this.x, this.y, this.type, this.side) {
    ang = side < 0 ? 0 : kPi;
  }
  TurretDef get def => kTurretTypes[type];
}

class SpStrike {
  final double x, y, dx, dy;
  final int kind;
  double t; // seconds until impact
  int fired = 0; // blasts already dropped
  double seqT = 0;
  SpStrike(this.x, this.y, this.dx, this.dy, this.kind, this.t);
  StrikeDef get def => kStrikes[kind];
}

class SpTracer {
  final double x1, y1, x2, y2;
  double ttl;
  final int color;
  SpTracer(this.x1, this.y1, this.x2, this.y2, this.ttl, this.color);
}

/// Per-tank state (Tank Escort / Iron Escort): auto machine guns and an auto cannon on every survivor's tank.
class TankSt {
  final int type; // index in kTanks
  double mgCd = 0, cannonCd = 0, retarget = 0, flash = 0, bodyAng = 0;
  int mgAlt = 0;
  Zombie? target;
  // Iron Escort: player-designated focus target (zombie id, or -1 for an area point)
  double focusX = 0, focusY = 0, focusT = 0, focusCd = 0;
  int focusZid = -1;
  TankSt(this.type);
}

class SpecialState {
  final int kind; // 0 siege, 1 turret, 2 air, 3 riot, 4 road, 5 mech, 6 tank, 7 escort, 8 mecha
  final bool airCpu;
  final int loadout; // shield / vehicle / suit / tank / mecha loadout chosen on the setup screen
  final int smap; // map index inside the mode (Castle Defense: also tells the type and the castle)
  // Castle Defense state (the castle itself is an Ally in tankAlly)
  double castleDmgRed = 0, towerMul = 1; // castle damage reduction (0..0.6) and tower damage multiplier from the supply cache
  int castleBuilt = 0; // extra garrison towers built
  // Mecha Onslaught: damage taken on the small survivor maps is scaled down (the bosses are tuned for mechs)
  double mechaDmgMul = 1;
  // round 8 state
  double shieldHp = 0, shieldMax = 0, shieldBroken = 0; // Riot Wall (the player's shield)
  double vDist = 0, vX = 0, vY = 0, vAng = 0, vHp = 0, vMax = 0, timeLeft = 0, explodeT = -1, vHit = 0, rSpawn = 2; // Road Rage
  double vSpeedMul = 1, vArmorBonus = 0, vRamMul = 1; // Road Rage vehicle upgrades
  double progress = 0, nextBoss = 0.45, dirX = 1, startDist = 0; // goal modes: 0..1 towards the destination
  double regenMul = 1, arcBonus = 0; // Riot Wall blessings
  Ally? tankAlly; // Iron Escort: the escorted tank is an ally entity with a huge body
  int tankIdx = -1; // its index in Game.allies (synced to guests)
  Nav? goalNav; // flow field towards the destination for the escorted tank
  final Map<Fighter, (double, double)> fly = {}; // thrown survivors (not synced)
  final Map<Fighter, TankSt> tanks = {};
  final Set<Fighter> ready = {}; // fighters whose loadout is already applied
  final Map<Fighter, double> bodyAng = {}; // drawing helper for tanks
  final List<SpPanel> panels = [];
  final List<SpTurret> turrets = [];
  final List<SpStrike> strikes = [];
  final List<SpTracer> tracers = [];
  final List<double> cd = List<double>.filled(kStrikes.length, 0);
  bool finalOpen = false, finished = false, won = false;
  double t = 0, spawnAcc = 0, alarmT = 0, finalHold = 0, scale = 1, cpuT = 4, gapT = 0, msgT = 0, flashT = 0;
  int crowd = 0, sel = 0, doctrine = 1, turretKills = 0, airKills = 0, strikesCalled = 0, friendly = 0, kills = 0;
  String msg = '';
  // Mecha Onslaught state
  Zombie? mechaBoss;
  int mechaPhase = 0; // 0=inferno, 1=frost, 2=toxic, 3=volt, 4=plasma
  double mechaBreathCd = 0;
  double mechaRoarT = 0;
  double mechaScale = 1.0;
  List<int> mechaBreathOrder = [];
  int mechaBreathIndex = 0;
  double mechaStageStartHp = 0;
  SpecialState(this.kind, {this.airCpu = false, this.loadout = 0, this.smap = 0}) {
    if (kind == 2 && airCpu) doctrine = 1;
    if (kind == 8 && mechaMapIsSmall(smap)) mechaDmgMul = 0.55;
  }
  bool get endless => kind == 1 || kind == 2 || kind == 5 || kind == 8 || kind == 9;
  int get castleType => kind == 9 ? castleTypeOfMap(smap) : 0;
  int get castleIdx => smap.clamp(0, kCastles.length - 1).toInt();
  /// Mech-suit modes: Mech Rampage and the third Castle Defense type (the survivors fight from Mech Rampage suits).
  bool get suitMode => kind == 5 || (kind == 9 && castleType == 2);
  int get activated {
    var n = 0;
    for (final p in panels) {
      if (p.on) n++;
    }
    return n;
  }

  void say(String m, [double secs = 3.2]) {
    msg = m;
    msgT = secs;
  }
}

extension SpecialGame on Game {
  // ───────────────────────── setup ─────────────────────────
  void _initSpecial() {
    final s = sp!;
    final w = world;
    if (s.kind == 0) {
      final cand = <(double, double)>[];
      for (final p in w.spots) {
        if (!w.circleBlocked(p.$1, p.$2, 24) && w.reachableFromCenter(p.$1, p.$2)) cand.add(p);
      }
      cand.shuffle(rng);
      final n = math.min(cand.length, 6 + rng.nextInt(5)); // 6..10 panels
      for (var i = 0; i < n; i++) {
        s.panels.add(SpPanel(cand[i].$1, cand[i].$2));
      }
      wave = 1;
      s.scale = 1;
      bannerT = 3.6;
      bannerBoss = false;
      bannerTitle = '制御盤作戦';
      bannerSub = 'ACTIVATE ${s.panels.length} CONTROL PANELS';
      s.say('Hold interact (E) next to a control panel to switch it on', 6);
      s.crowd = 10;
      for (var i = 0; i < 8; i++) {
        _specialSpawnOne();
      }
      _sfx('wave_start', gap: 0.2);
    } else if (s.kind >= 3) {
      if (s.kind == 9) {
        _initCastle();
      } else if (s.kind == 8) {
        _initMecha();
      } else {
        _initSpecial2();
      }
    } else {
      if (s.kind == 1) {
        var wi = 0, ei = 0;
        for (final sp0 in w.turretSpots) {
          final idx = sp0.$3 < 0 ? wi++ : 3 + ei++;
          s.turrets.add(SpTurret(sp0.$1, sp0.$2, idx % kTurretTypes.length, sp0.$3));
        }
      }
      startWave(1);
    }
  }

  void _specialWaveStarted(int n) {
    final s = sp!;
    s.scale = n.toDouble();
    save.setSpecBest(cfg.special, cfg.smap, n);
    needsSave = true;
    for (var i = 0; i < s.cd.length; i++) {
      s.cd[i] *= 0.5;
    }
    for (final t in s.turrets) {
      t.heat *= 0.4;
      t.over = false;
    }
    if (s.kind == 1) {
      bannerSub = bossWave ? 'BOSS WAVE $n  ·  TURRET ZONE' : 'WAVE $n  ·  TURRET ZONE';
    } else if (s.kind == 2) {
      bannerSub = bossWave ? 'BOSS WAVE $n  ·  AIR SUPPORT' : 'WAVE $n  ·  AIR SUPPORT';
    } else if (s.kind == 5) {
      bannerSub = bossWave ? 'BOSS WAVE $n  ·  MECH RAMPAGE' : 'WAVE $n  ·  MECH RAMPAGE';
    } else if (s.kind == 8) {
      bannerSub = bossWave ? 'BOSS WAVE $n  ·  MECHA ONSLAUGHT' : 'WAVE $n  ·  MECHA ONSLAUGHT';
    } else if (s.kind == 9) {
      final of = s.castleType == 0 ? ' / $kCastleWaves' : '';
      bannerSub = bossWave ? 'BOSS WAVE $n$of  ·  CASTLE DEFENSE' : 'WAVE $n$of  ·  CASTLE DEFENSE';
    }
  }

  void _specialOnKill(Zombie z) {
    sp!.kills++;
  }

  // ───────────────────────── per frame ─────────────────────────
  void _updateSpecial(double dt) {
    final s = sp!;
    if (s.finished) return;
    s.t += dt;
    if (s.msgT > 0) s.msgT -= dt;
    if (s.flashT > 0) s.flashT -= dt;
    for (var i = s.tracers.length - 1; i >= 0; i--) {
      s.tracers[i].ttl -= dt;
      if (s.tracers[i].ttl <= 0) s.tracers.removeAt(i);
    }
    for (var i = 0; i < s.cd.length; i++) {
      if (s.cd[i] > 0) s.cd[i] = math.max(0, s.cd[i] - dt);
    }
    s.gapT = math.max(0, s.gapT - dt);
    switch (s.kind) {
      case 0:
        _updateSiege(dt);
        break;
      case 1:
        _updateTurrets(dt);
        break;
      case 2:
        _updateAir(dt);
        break;
      case 8:
        _updateMecha(dt);
        break;
      case 9:
        _updateCastle(dt);
        break;
      default:
        _updateSpecial2(dt);
        break;
    }
  }

  // ───────────────────────── Panel Siege ─────────────────────────
  void _updateSiege(double dt) {
    final s = sp!;
    waveTime = 0; // no wave timer: the crowd is driven by the panels
    final n = s.activated;
    final total = s.panels.length;
    s.scale = 1 + n * 1.35 + s.t / 170;
    if (s.alarmT > 0) s.alarmT -= dt;
    // hold interact next to a panel to hack it (player and human guests)
    for (final pnl in s.panels) {
      if (pnl.on) continue;
      var holders = 0;
      if (!player.downed && input.interact && distD(pnl.x, pnl.y, player.x, player.y) < 90) holders++;
      for (final a in allies) {
        final r = a.rin;
        if (r != null && !a.downed && r.interact && distD(pnl.x, pnl.y, a.x, a.y) < 90) holders++;
      }
      if (holders > 0) {
        pnl.prog += dt / 3.2 * panelMul * (holders > 1 ? 1.6 : 1.0);
        if (rng.nextDouble() < dt * 20) particles.add(1, pnl.x + (rng.nextDouble() - .5) * 30, pnl.y - 10, (rng.nextDouble() - .5) * 90, -80, 0.4, 5, 24, 0xFFFFE08A, 0x00FF9A3A);
        if (pnl.prog >= 1) _panelOn(pnl);
      } else if (pnl.prog > 0) {
        pnl.prog = math.max(0, pnl.prog - dt * 0.45);
      }
    }
    // the more panels are on, the bigger the standing crowd
    s.crowd = (12 + n * 15 + (s.finalOpen ? 36 : 0)).clamp(10, 170).toInt();
    s.spawnAcc -= dt;
    if (s.spawnAcc <= 0) {
      s.spawnAcc = math.max(0.1, 0.7 - n * 0.055) * (s.alarmT > 0 ? 0.45 : 1.0);
      if (zombies.length < s.crowd && zombies.length < Game.maxZombies - 8) {
        _specialSpawnOne();
        if (n >= 4 && zombies.length < s.crowd - 6) _specialSpawnOne();
      }
    }
    // final point: every survivor must get there
    if (s.finalOpen) {
      final gx = world.goalX, gy = world.goalY;
      final playerIn = !player.downed && distD(gx, gy, player.x, player.y) < 175;
      var humansIn = true, cpuIn = true;
      for (final a in allies) {
        if (a.downed) continue;
        final d = distD(gx, gy, a.x, a.y);
        if (a.rin != null) {
          if (d > 260) humansIn = false;
        } else if (d > 430) {
          cpuIn = false;
        }
      }
      if (playerIn) {
        s.finalHold += dt;
      } else {
        s.finalHold = math.max(0, s.finalHold - dt * 2);
      }
      if (playerIn && humansIn && (cpuIn || s.finalHold >= 6) && s.finalHold >= 1.5) {
        _specialFinish(true);
      } else if (playerIn && s.finalHold > 0.5 && s.msgT <= 0) {
        s.say(humansIn ? 'Hold the point until your allies arrive' : 'Wait for your teammates to reach the point', 1.2);
      }
    } else if (total > 0 && s.msgT <= 0 && n == 0 && s.t > 25 && s.t % 40 < dt) {
      s.say('Find a control panel (see the map) and hold interact', 4);
    }
  }

  void _panelOn(SpPanel p) {
    final s = sp!;
    p.on = true;
    p.prog = 1;
    final n = s.activated, total = s.panels.length;
    s.alarmT = 22;
    shake = 1;
    s.flashT = 0.5;
    _sfx('panel_on', x: p.x, y: p.y, gap: 0);
    _sfx('panel_alarm', x: p.x, y: p.y, gap: 0);
    score += 250;
    _toast('Panel $n / $total online', 'ALARM! The horde is coming', '警', life: 3.4);
    s.say(n >= total ? 'ALL PANELS ONLINE  ·  GET TO THE FINAL POINT!' : 'ALARM!  The noise draws a horde  ($n / $total)', 3.6);
    // the horde answers the alarm: bigger for every panel already on
    _specialBurst(8 + 5 * n, p.x, p.y);
    if (n >= 5 && rng.nextDouble() < 0.5) {
      final bi = kFirstBoss + ((n + wave) % 4);
      _spawnZombie(bi);
    }
    _noise(p.x, p.y, 2600);
    if (n >= total) _openFinal();
  }

  void _openFinal() {
    final s = sp!;
    s.finalOpen = true;
    bannerT = 3.4;
    bannerBoss = true;
    bannerTitle = '脱出';
    bannerSub = 'REACH THE FINAL POINT';
    _sfx('final_open', gap: 0);
    _specialBurst(26, world.goalX, world.goalY);
    _toast('Extraction point open', 'Every survivor must reach it', '門', life: 4);
  }

  void _specialBurst(int count, double ax, double ay) {
    var spawned = 0, tries = 0;
    while (spawned < count && tries++ < count * 3) {
      if (zombies.length >= Game.maxZombies - 6) return;
      final pt = world.randomFreePoint(rng, px: ax, py: ay, minDist: 560, maxDist: 1500, r: 20);
      _spawnZombie(_pickZombie(scaleWave), x: pt.$1, y: pt.$2);
      zombies.last.huntT = 10;
      spawned++;
    }
  }

  void _specialSpawnOne() {
    if (zombies.length >= Game.maxZombies - 6) return;
    _spawnZombie(_pickZombie(scaleWave));
  }

  // ───────────────────────── Turret Zone ─────────────────────────
  void _updateTurrets(double dt) {
    final s = sp!;
    for (final t in s.turrets) {
      final d = t.def;
      t.flash = math.max(0, t.flash - dt * 7);
      t.cd -= dt;
      t.retarget -= dt;
      if (t.over) {
        t.heat -= d.coolRate * 1.5 * turretCoolMul * dt;
        if (t.heat <= d.lockout) {
          t.over = false;
          t.heat = d.lockout;
          _sfx('turret_cool', x: t.x, y: t.y, gap: 0.3, vol: 0.7);
        }
        continue;
      }
      // idle cooling
      t.heat = math.max(0, t.heat - d.coolRate * 0.5 * turretCoolMul * dt);
      var tz = t.target;
      if (tz != null && (tz.dead || distD(t.x, t.y, tz.x, tz.y) > d.range)) tz = null;
      if (tz == null && t.retarget <= 0) {
        t.retarget = 0.22;
        final cand = <Zombie>[];
        final r2 = d.range * d.range;
        for (final z in zombies) {
          if (z.dead || z.spawnT > 0) continue;
          if (dist2(t.x, t.y, z.x, z.y) < r2) cand.add(z);
        }
        cand.sort((a, b) => dist2(t.x, t.y, a.x, a.y).compareTo(dist2(t.x, t.y, b.x, b.y)));
        for (var i = 0; i < cand.length && i < 4; i++) {
          if (!world.segmentBlocked(t.x, t.y, cand[i].x, cand[i].y)) {
            tz = cand[i];
            break;
          }
        }
      }
      t.target = tz;
      if (tz == null) continue;
      final want = math.atan2(tz.y - t.y, tz.x - t.x);
      var da = want - t.ang;
      while (da > kPi) {
        da -= kTau;
      }
      while (da < -kPi) {
        da += kTau;
      }
      t.ang += da * math.min(1.0, dt * 14);
      var shots = 0;
      while (t.cd <= 0 && !t.over && shots < 3) {
        shots++;
        t.cd += 1 / d.rate;
        _turretShoot(t, tz);
        if (tz.dead) {
          t.target = null;
          break;
        }
      }
    }
  }

  void _turretShoot(SpTurret t, Zombie z) {
    final s = sp!;
    final d = t.def;
    final ang = math.atan2(z.y - t.y, z.x - t.x) + (rng.nextDouble() - .5) * 2 * d.spread;
    final dmg = d.dmg * (1 + 0.07 * (scaleWave - 1)) * s.towerMul;
    final mx = t.x + math.cos(ang) * 26, my = t.y + math.sin(ang) * 26;
    final ex = z.x, ey = z.y;
    t.flash = 1;
    t.heat += d.heatPerShot;
    final hitKilled = _hurtZombie(z, dmg, ang, shownByPlayer: false, src: 0);
    if (hitKilled) s.turretKills++;
    if (t.type == 5) {
      // piercing needles: also hit the nearest zombie behind the target
      Zombie? other;
      var best = 130.0 * 130.0;
      for (final o in zombies) {
        if (o.dead || identical(o, z)) continue;
        final d2 = dist2(o.x, o.y, ex, ey);
        if (d2 < best) {
          best = d2;
          other = o;
        }
      }
      if (other != null && _hurtZombie(other, dmg * 0.7, ang, shownByPlayer: false, src: 0)) s.turretKills++;
    }
    if (s.tracers.length < 36) s.tracers.add(SpTracer(mx, my, ex, ey, 0.07, d.color));
    final snd = (t.type == 0 || t.type == 2) ? 'turret_heavy' : ((t.type == 1 || t.type == 4) ? 'turret_rapid' : 'turret_light');
    _sfx(snd, x: t.x, y: t.y, gap: 0.05, vol: 0.55);
    if (t.heat >= 100) {
      t.heat = 100;
      t.over = true;
      t.target = null;
      _sfx('turret_overheat', x: t.x, y: t.y, gap: 0.2);
      particles.gasBurst(t.x, t.y, 0, kPi, 6, speed: 70);
    }
  }

  // ───────────────────────── Air Support ─────────────────────────
  void _updateAir(double dt) {
    final s = sp!;
    // local player input
    if (input.supportNext) {
      input.supportNext = false;
      _airNext();
    }
    if (input.supportDoc) {
      input.supportDoc = false;
      _airDoctrine();
    }
    if (input.supportPressed) {
      input.supportPressed = false;
      _airCall(aimX, aimY, player.x, player.y);
    }
    // human guests
    for (final a in allies) {
      final r = a.rin;
      if (r == null) continue;
      if (r.sNext) {
        r.sNext = false;
        _airNext();
      }
      if (r.sDoc) {
        r.sDoc = false;
        _airDoctrine();
      }
      if (r.sCall) {
        r.sCall = false;
        _airCall(r.aimX, r.aimY, a.x, a.y);
      }
    }
    // free hunt: the CPU pilot fires on its own
    if (s.airCpu && s.doctrine == 0) {
      s.cpuT -= dt;
      if (s.cpuT <= 0) {
        s.cpuT = 1.0;
        if (s.cd[s.sel] <= 0 && s.gapT <= 0) {
          final tg = _airPickTarget(kStrikes[s.sel], 0, player.x, player.y, minCrowd: s.sel >= 3 ? 16 : 7);
          if (tg != null) _airLaunch(tg.$1, tg.$2, player.x, player.y, 0.5);
        }
      }
    }
    // incoming strikes
    for (var i = s.strikes.length - 1; i >= 0; i--) {
      final k = s.strikes[i];
      final d = k.def;
      if (k.t > 0) {
        k.t -= dt;
        if (k.t > 0) continue;
        k.seqT = 0;
      }
      k.seqT -= dt;
      while (k.seqT <= 0 && k.fired < d.count) {
        final u = d.count <= 1 ? 0.0 : (k.fired / (d.count - 1)) - 0.5;
        final bx = k.x + k.dx * d.length * u, by = k.y + k.dy * d.length * u;
        _airBlast(bx, by, d);
        k.fired++;
        k.seqT += d.interval;
      }
      if (k.fired >= d.count) s.strikes.removeAt(i);
    }
  }

  void _airNext() {
    final s = sp!;
    s.sel = (s.sel + 1) % kStrikes.length;
    _sfx('click', gap: 0.05);
    s.say('${kStrikes[s.sel].name}  ·  ${kStrikes[s.sel].desc}', 2.4);
  }

  void _airDoctrine() {
    final s = sp!;
    if (!s.airCpu) return;
    s.doctrine = (s.doctrine + 1) % kDoctrineNames.length;
    _sfx('click', gap: 0.05);
    s.say(kDoctrineNames[s.doctrine], 2.4);
  }

  /// Calls the selected strike. Player-flown: hits where the caller aims. CPU-flown: the doctrine decides the target.
  void _airCall(double ax, double ay, double fromX, double fromY) {
    final s = sp!;
    final def = kStrikes[s.sel];
    if (s.cd[s.sel] > 0) {
      s.say('${def.name} is cooling down  (${s.cd[s.sel].ceil()} s)', 1.6);
      _sfx('hurt', gap: 0.3, vol: 0.4);
      return;
    }
    if (s.gapT > 0) return;
    if (!s.airCpu) {
      _airLaunch(ax, ay, fromX, fromY, 0);
      return;
    }
    if (s.doctrine == 0) {
      s.say('The CPU pilot is already hunting on its own', 1.8);
      return;
    }
    final tg = _airPickTarget(def, s.doctrine, fromX, fromY);
    if (tg == null) {
      s.say(s.doctrine == 2 ? 'No ping marker set  (right click / tap the map)' : 'No suitable target in sight', 2);
      _sfx('hurt', gap: 0.3, vol: 0.4);
      return;
    }
    _airLaunch(tg.$1, tg.$2, fromX, fromY, 0.6);
  }

  void _airLaunch(double tx, double ty, double fromX, double fromY, double extraDelay) {
    final s = sp!;
    final def = kStrikes[s.sel];
    s.cd[s.sel] = def.cooldown * airCdMul;
    s.gapT = 2.2;
    var dx = tx - fromX, dy = ty - fromY;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1) {
      dx = 1;
      dy = 0;
    } else {
      dx /= len;
      dy /= len;
    }
    s.strikes.add(SpStrike(clampD(tx, 80, world.w - 80), clampD(ty, 80, world.h - 80), dx, dy, s.sel, def.delay + extraDelay));
    s.strikesCalled++;
    _sfx('air_call', gap: 0.2);
    _sfx('air_whistle', x: tx, y: ty, gap: 0.2);
    // danger close warning
    final r = def.radius * airRadMul;
    var close = false;
    for (final f in <Fighter>[player, ...allies]) {
      if (f.downed) continue;
      if (distD(tx, ty, f.x, f.y) < r * 1.1 + (def.length > 0 ? def.length * 0.5 : 0) && (def.length == 0 || _nearLine(f.x, f.y, tx, ty, dx, dy, def.length * 0.5, r * 1.1))) close = true;
    }
    if (close) {
      s.say('DANGER CLOSE!  Survivors are inside the blast', 3);
      _text(tx, ty - 40, 'DANGER CLOSE', 0xFFFF4A4A, size: 20, life: 1.6);
    } else {
      s.say('${def.name} inbound  ·  ${(def.delay + extraDelay).toStringAsFixed(1)} s', 2);
    }
  }

  bool _nearLine(double px, double py, double cx, double cy, double dx, double dy, double half, double width) {
    final rx = px - cx, ry = py - cy;
    final along = rx * dx + ry * dy;
    if (along.abs() > half + width) return false;
    final across = (rx * dy - ry * dx).abs();
    return across < width;
  }

  /// Picks a strike target for the CPU pilot. doctrine: 0 free hunt, 1 densest, 2 ping marker, 3 cover the caller.
  (double, double)? _airPickTarget(StrikeDef def, int doctrine, double cx, double cy, {int minCrowd = 1}) {
    final r = def.radius * airRadMul;
    if (doctrine == 2) {
      if (pingT <= 0) return null;
      return (pingX, pingY);
    }
    final reff = def.length > 0 ? math.max(r, def.length * 0.3) : r;
    (double, double)? best;
    var bestScore = -1e9;
    var step = 0;
    for (final z in zombies) {
      if (z.dead) continue;
      step++;
      if (zombies.length > 90 && step % 2 == 0) continue;
      if (doctrine == 3 && distD(z.x, z.y, cx, cy) > 950) continue;
      // crowd count around this zombie
      var cnt = 0;
      for (final o in zombies) {
        if (!o.dead && dist2(o.x, o.y, z.x, z.y) < reff * reff * 0.7) cnt++;
      }
      var pen = 0.0;
      for (final f in <Fighter>[player, ...allies]) {
        if (f.downed) continue;
        final d = distD(z.x, z.y, f.x, f.y);
        if (d < r * kDangerCloseFrac * 1.15) {
          pen += 9;
        } else if (d < r * 0.95) {
          pen += 2;
        }
      }
      var score = cnt - pen;
      if (doctrine == 3) score -= distD(z.x, z.y, cx, cy) / 220;
      if (cnt >= minCrowd && score > bestScore) {
        bestScore = score;
        best = (z.x, z.y);
      }
    }
    if (best == null) return null;
    // never choose a spot that is mostly a friendly-fire zone when the CPU can help it (free hunt / cover me)
    if (bestScore < 0 && (doctrine == 0 || doctrine == 3)) return null;
    return best;
  }

  void _airBlast(double x, double y, StrikeDef def) {
    final s = sp!;
    final r = def.radius * airRadMul;
    // visuals: a big fireball made of several explosions
    particles.explosion(x, y, r * 0.75);
    final extra = def.radius >= 300 ? 6 : (def.radius >= 160 ? 3 : 1);
    for (var i = 0; i < extra; i++) {
      final a = rng.nextDouble() * kTau, d = rng.nextDouble() * r * 0.6;
      particles.explosion(x + math.cos(a) * d, y + math.sin(a) * d, r * 0.4);
    }
    if (def.fire) {
      fires.add(FireZone(x, y, r * 0.85, 9, 24 + scaleWave * 2.0));
      for (var i = 0; i < 10; i++) {
        particles.fire(x, y, spread: r * 0.8, rise: 80);
      }
    }
    _sfx('air_boom', x: x, y: y, gap: 0.06);
    _sfx('explosion', x: x, y: y, gap: 0.09, vol: 0.8);
    shake = math.max(shake, math.min(1.0, r / 220));
    s.flashT = math.max(s.flashT, def.radius >= 500 ? 0.45 : 0.0);
    _noise(x, y, 1400);
    final dmg = def.dmg * (1 + 0.08 * (scaleWave - 1));
    for (var i = 0; i < zombies.length; i++) {
      final z = zombies[i];
      if (z.dead) continue;
      final d = distD(x, y, z.x, z.y);
      if (d < r + z.r) {
        final fall = 1 - 0.45 * d / (r + z.r);
        final ang = math.atan2(z.y - y, z.x - x);
        if (_hurtZombie(z, dmg * fall, ang, shownByPlayer: true, src: 3)) {
          s.airKills++;
        } else if (!z.dead) {
          final k = z.d.boss ? 70.0 : 520.0 * fall;
          z.kbx += math.cos(ang) * k;
          z.kby += math.sin(ang) * k;
          if (def.fire) z.burnT = math.max(z.burnT, 3.0);
        }
      }
    }
    // danger close: survivors inside the blast get hurt, much more so near the centre
    for (final f in <Fighter>[player, ...allies]) {
      if (f.downed) continue;
      final d = distD(x, y, f.x, f.y);
      if (d >= r + f.r) continue;
      final frac = d / r;
      final heavy = frac < kDangerCloseFrac;
      final hit = def.sDmg * (heavy ? 2.8 : 1.0) * (1 - 0.55 * frac.clamp(0.0, 1.0)) * dangerMul;
      _hurtSurvivor(f, hit);
      s.friendly++;
      if (heavy) _text(f.x, f.y - 40, 'DANGER CLOSE!', 0xFFFF4A4A, size: 16, life: 1.2);
    }
    for (var i = 0; i < world.obstacles.length; i++) {
      final o = world.obstacles[i];
      if (o.dead || o.d.hp <= 0) continue;
      if (distD(x, y, o.x, o.y) < r + o.r) {
        o.hp -= dmg;
        if (o.hp <= 0) _breakObstacleQueued(i);
      }
    }
    _flushBlasts();
  }

  // ───────────────────────── finish ─────────────────────────
  void _specialFinish(bool win) {
    final s = sp!;
    if (s.finished || phase == Phase.gameOver || phase == Phase.victory) return;
    s.finished = true;
    s.won = win;
    final def = specialDef!;
    final double base;
    final int shown;
    switch (s.kind) {
      case 0:
        base = s.activated * 26.0 + kills * 0.14;
        shown = s.activated;
        break;
      case 3:
      case 6:
      case 7:
        base = s.progress * 140 + kills * 0.1;
        shown = (s.progress * 100).round();
        break;
      case 4:
        base = s.t / 8 + kills * 0.1;
        shown = s.t.round();
        break;
      default:
        base = wave * 7.0 + kills * 0.12 + s.turretKills * 0.03 + s.airKills * 0.04;
        shown = wave;
        break;
    }
    final honor = ((base + (win ? def.honorBase * 0.35 : 0)) * diff.honor * 5 * honorMul).round();
    final newBest = (s.kind == 1 || s.kind == 2 || s.kind == 5 || s.kind == 9) && wave > prevBest;
    if (s.kind == 4) save.setSpecBest(cfg.special, cfg.smap, s.t.round());
    if ((s.kind == 6 || s.kind == 7) && !win) _tankWreck();
    if ((s.kind == 0 || s.kind == 3 || s.kind == 6 || s.kind == 7) && win) {
      // fastest clear per map is kept in the same record (seconds, lower is better)
      final key = 't${cfg.special}-${cfg.smap}';
      final cur = save.spec[key] ?? 0;
      final secs = s.t.round();
      if (cur == 0 || secs < cur) save.spec[key] = secs;
    }
    summary = RunSummary(shown, kills, score, honor, coinsCollected, newBest);
    phase = win ? Phase.victory : Phase.gameOver;
    save.honor += honor;
    save.honorEarned += honor;
    save.totalKills += kills;
    save.runs++;
    if (win) save.spec['wins'] = (save.spec['wins'] ?? 0) + 1;
    save.spec['runs'] = (save.spec['runs'] ?? 0) + 1;
    needsSave = true;
    _recordQuests(win: win);
    _sfx(win ? 'mission_complete' : 'gameover', gap: 0.5);
  }

  // ───────────────────────── multiplayer ─────────────────────────
  Map<String, dynamic>? specialSnapshot() {
    final s = sp;
    if (s == null) return null;
    return {
      'k': s.kind,
      'fo': s.finalOpen ? 1 : 0,
      'fh': _r1(s.finalHold),
      'al': _r1(s.alarmT),
      'cr': s.crowd,
      'sc': _r1(s.scale),
      'sel': s.sel,
      'dc': s.doctrine,
      'ac': s.airCpu ? 1 : 0,
      'cd': [for (final c in s.cd) _r1(c)],
      'pn': [for (final p in s.panels) [_r1(p.x), _r1(p.y), _r1(p.prog), p.on ? 1 : 0]],
      'tu': [for (final t in s.turrets) [_r1(t.x), _r1(t.y), t.type, t.side, _r1(t.heat), t.over ? 1 : 0, _r1(t.flash), _r1(t.ang)]],
      'st': [for (final k in s.strikes) [_r1(k.x), _r1(k.y), _r1(k.dx * 100), _r1(k.dy * 100), k.kind, _r1(k.t), k.fired]],
      'tr': [for (final t in s.tracers) [_r1(t.x1), _r1(t.y1), _r1(t.x2), _r1(t.y2), t.color]],
      'tk': s.turretKills,
      'ak': s.airKills,
      'sc2': s.strikesCalled,
      'fr': s.friendly,
      'ms': s.msg,
      'mt': _r1(s.msgT),
      'wn': s.won ? 1 : 0,
      'ft': _r1(s.flashT),
      'tt': _r1(s.t),
      'sh': [_r1(s.shieldHp), _r1(s.shieldMax), _r1(s.shieldBroken)],
      'vh': [_r1(s.vDist), _r1(s.vHp), _r1(s.vMax), _r1(s.timeLeft), _r1(s.explodeT), _r1(s.vHit)],
      'pg': _r1(s.progress * 1000),
      'ti': (s.kind == 7 || s.kind == 9) && s.tankAlly != null ? allies.indexOf(s.tankAlly!) : -1,
    };
  }

  void specialApply(dynamic raw) {
    final s = sp;
    if (s == null || raw is! Map) return;
    final m = Map<String, dynamic>.from(raw);
    s.finalOpen = _ni(m['fo']) == 1;
    s.finalHold = _nd(m['fh']);
    s.alarmT = _nd(m['al']);
    s.crowd = _ni(m['cr']);
    s.scale = _nd(m['sc'], 1);
    s.sel = _ni(m['sel']).clamp(0, kStrikes.length - 1).toInt();
    s.doctrine = _ni(m['dc']).clamp(0, kDoctrineNames.length - 1).toInt();
    final cds = _nl(m['cd']);
    for (var i = 0; i < s.cd.length && i < cds.length; i++) {
      s.cd[i] = _nd(cds[i]);
    }
    final pn = _nl(m['pn']);
    if (s.panels.length != pn.length) {
      s.panels
        ..clear()
        ..addAll([for (final e in pn) SpPanel(_nd(_nl(e)[0]), _nd(_nl(e)[1]))]);
    }
    for (var i = 0; i < pn.length && i < s.panels.length; i++) {
      final l = _nl(pn[i]);
      if (l.length < 4) continue;
      s.panels[i].prog = _nd(l[2]);
      s.panels[i].on = _ni(l[3]) == 1;
    }
    final tu = _nl(m['tu']);
    if (s.turrets.length != tu.length) {
      s.turrets
        ..clear()
        ..addAll([
          for (final e in tu)
            SpTurret(_nd(_nl(e)[0]), _nd(_nl(e)[1]), _ni(_nl(e)[2]).clamp(0, kTurretTypes.length - 1).toInt(), _ni(_nl(e)[3]))
        ]);
    }
    for (var i = 0; i < tu.length && i < s.turrets.length; i++) {
      final l = _nl(tu[i]);
      if (l.length < 8) continue;
      s.turrets[i].heat = _nd(l[4]);
      s.turrets[i].over = _ni(l[5]) == 1;
      s.turrets[i].flash = _nd(l[6]);
      s.turrets[i].ang = _nd(l[7]);
    }
    s.strikes.clear();
    for (final e in _nl(m['st'])) {
      final l = _nl(e);
      if (l.length < 7) continue;
      final k = SpStrike(_nd(l[0]), _nd(l[1]), _nd(l[2]) / 100, _nd(l[3]) / 100, _ni(l[4]).clamp(0, kStrikes.length - 1).toInt(), _nd(l[5]));
      k.fired = _ni(l[6]);
      s.strikes.add(k);
    }
    s.tracers.clear();
    for (final e in _nl(m['tr'])) {
      final l = _nl(e);
      if (l.length < 5) continue;
      s.tracers.add(SpTracer(_nd(l[0]), _nd(l[1]), _nd(l[2]), _nd(l[3]), 0.1, _ni(l[4])));
    }
    s.turretKills = _ni(m['tk']);
    s.airKills = _ni(m['ak']);
    s.strikesCalled = _ni(m['sc2']);
    s.friendly = _ni(m['fr']);
    final msg = (m['ms'] as String?) ?? '';
    if (msg != s.msg) s.msg = msg;
    s.msgT = _nd(m['mt']);
    s.won = _ni(m['wn']) == 1;
    s.flashT = _nd(m['ft']);
    s.t = _nd(m['tt']);
    final sh = _nl(m['sh']);
    if (sh.length >= 3) {
      s.shieldHp = _nd(sh[0]);
      s.shieldMax = _nd(sh[1]);
      s.shieldBroken = _nd(sh[2]);
    }
    final vh = _nl(m['vh']);
    if (vh.length >= 6) {
      s.vDist = _nd(vh[0]);
      s.vHp = _nd(vh[1]);
      s.vMax = _nd(vh[2]);
      s.timeLeft = _nd(vh[3]);
      s.explodeT = _nd(vh[4]);
      s.vHit = _nd(vh[5]);
    }
    s.progress = _nd(m['pg']) / 1000;
    s.tankIdx = _ni(m['ti'], -1);
    s.finished = phase == Phase.gameOver || phase == Phase.victory;
  }

  /// Guest-side smoothing between snapshots.
  void _specialMirrorTick(double dt) {
    final s = sp;
    if (s == null) return;
    for (final k in s.strikes) {
      if (k.t > 0) k.t -= dt;
    }
    for (final c in s.tracers) {
      c.ttl -= dt;
    }
    s.tracers.removeWhere((t) => t.ttl <= 0);
    for (var i = 0; i < s.cd.length; i++) {
      if (s.cd[i] > 0) s.cd[i] = math.max(0, s.cd[i] - dt);
    }
    if (s.msgT > 0) s.msgT -= dt;
    if (s.kind == 4 && s.explodeT < 0) {
      s.vDist += kVehicles[s.loadout.clamp(0, kVehicles.length - 1).toInt()].speed * dt;
      final pos = world.loopAt(s.vDist);
      s.vX = pos.$1;
      s.vY = pos.$2;
      s.vAng = pos.$3;
    }
    if (s.vHit > 0) s.vHit -= dt;
    if (s.shieldBroken > 0) s.shieldBroken -= dt;
  }

  // ───────────────────────── quests ─────────────────────────
  void _recordQuests({bool win = false}) {
    if (_qDone) return;
    _qDone = true;
    final s = sp;
    Quests.recordRun(save, {
      'kills': kills,
      'melee': meleeKillsRun,
      'burn': burnKillsRun,
      'boss': bossKillsRun,
      'revives': math.max(0, save.revives - _qBaseRevives),
      'hordes': math.max(0, save.hordes - _qBaseHordes),
      'waves': isCampaign ? cfg.stage + 1 : wave,
      'coins': coinsCollected,
      'runs': 1,
      'panels': s?.activated ?? 0,
      'turret': s?.turretKills ?? 0,
      'air': s?.airKills ?? 0,
      'strikes': s?.strikesCalled ?? 0,
      'wins': win ? 1 : 0,
    });
  }
}
