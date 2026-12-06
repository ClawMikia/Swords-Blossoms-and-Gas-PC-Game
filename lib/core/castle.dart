part of 'game.dart';

// ───────────────────────── Castle Defense ─────────────────────────
// A huge castle stands at the center of the map. It is an Ally entity (like the Iron Escort tank) so the zombies bite it and every
// existing system keeps working; it never moves and never shoots by itself. Castle towers are SpTurret entries (Turret Zone machinery).
// Type 0: 20 waves, type 1: endless, type 2: endless with the survivors in Mech Rampage suits.

/// The castle ally (host and guests: the index is synced inside the special snapshot).
Ally? castleOf(Game g) {
  final s = g.sp;
  if (s == null || s.kind != 9 || s.tankIdx < 0 || s.tankIdx >= g.allies.length) return null;
  return g.allies[s.tankIdx];
}

/// Tower mounts around the castle wall: four corners first, then the four wall centers (garrison towers).
List<(double, double)> castleMounts(CastleDef cd, double cx, double cy) {
  const off = 36.0;
  return [
    (cx - cd.hw - off, cy - cd.hh - off),
    (cx + cd.hw + off, cy - cd.hh - off),
    (cx - cd.hw - off, cy + cd.hh + off),
    (cx + cd.hw + off, cy + cd.hh + off),
    (cx, cy - cd.hh - off),
    (cx, cy + cd.hh + off),
    (cx - cd.hw - off, cy),
    (cx + cd.hw + off, cy),
  ];
}

extension CastleGame on Game {
  /// Dash is off in the vehicle-like modes; on foot (Castle types 1 and 2, Mecha Onslaught survivors) it works as usual.
  bool get dashBlocked {
    if (!isSpecial) return false;
    final s = sp!;
    if (s.kind < 4) return false;
    if (s.kind == 9) return s.suitMode;
    if (s.kind == 8) return !mechaOnFoot;
    return true;
  }

  void _initCastle() {
    final s = sp!;
    final cd = kCastles[s.castleIdx];
    final type = s.castleType;
    final c = Ally(world.cx, world.cy, 0, 0, 0, cd.hp);
    c.maxHp = cd.hp;
    c.hp = cd.hp;
    c.r = cd.reach;
    c.name = 'CASTLE';
    allies.add(c);
    s.tankAlly = c;
    s.tankIdx = allies.length - 1;
    final mounts = castleMounts(cd, world.cx, world.cy);
    for (var i = 0; i < 4; i++) {
      s.turrets.add(SpTurret(mounts[i].$1, mounts[i].$2, i % kTurretTypes.length, mounts[i].$1 < world.cx ? -1 : 1));
    }
    if (s.suitMode) _ensureCrew();
    bannerBoss = false;
    bannerT = 4.2;
    bannerTitle = cd.kanji;
    bannerSub = '${cd.name.toUpperCase()}  ·  ${kCastleTypeNames[type].toUpperCase()}';
    s.say(
        type == 0
            ? 'Hold ${cd.name} through $kCastleWaves waves. If the castle falls, the mission is lost!'
            : (type == 1 ? 'The waves never stop. Keep ${cd.name} standing as long as you can!' : 'Climb into your mech and hold the grand citadel for as long as you can!'),
        7);
    // pre-wave supply cache: repairs, walls and towers can be bought before the first wave
    coins += 300;
    wave = 0;
    phase = Phase.shop;
    _sfx('wave_start', gap: 0.2);
  }

  void _updateCastle(double dt) {
    final s = sp!;
    final c = s.tankAlly;
    if (c == null) return;
    s.tankIdx = allies.indexOf(c);
    c.x = world.cx;
    c.y = world.cy;
    c.vx = 0;
    c.vy = 0;
    c.hitFlash = math.max(0.0, c.hitFlash - dt);
    if (c.hp <= 0 || c.downed) {
      c.hp = 0;
      particles.explosion(c.x, c.y, 520);
      shake = math.max(shake, 1.0);
      _specialFinish(false);
      return;
    }
    _updateTurrets(dt);
    if (s.suitMode) _updateMech(dt);
  }

  /// Zombies go for the castle, unless a survivor stands close enough to draw them away.
  Fighter? _castleTargetFor(Fighter? cur, double curD2) {
    final c = sp!.tankAlly;
    if (c == null || c.downed) return null;
    if (cur != null && !identical(cur, c) && curD2 < 240.0 * 240.0) return null;
    return c;
  }

  /// Zombies appear in a wide ring around the castle (never right on top of the survivors).
  (double, double) _castleSpawnPoint(double r) {
    final cd = kCastles[sp!.castleIdx];
    final base = cd.reach;
    for (var i = 0; i < 40; i++) {
      final a = rng.nextDouble() * kTau;
      final d = base + 650 + rng.nextDouble() * 1300;
      final x = world.cx + math.cos(a) * d, y = world.cy + math.sin(a) * d * 0.9;
      if (x < 140 || y < 140 || x > world.w - 140 || y > world.h - 140) continue;
      if (world.circleBlocked(x, y, r + 8)) continue;
      if (distD(x, y, player.x, player.y) < 420) continue;
      return (x, y);
    }
    return world.randomFreePoint(rng, px: world.cx, py: world.cy, minDist: base + 500, maxDist: base + 1700, r: r);
  }

  /// Called when a wave is cleared. Type 0 is won by clearing wave 20.
  bool _castleWaveCleared() {
    final s = sp!;
    if (s.castleType == 0 && wave >= kCastleWaves) {
      _toast('Castle held', 'All $kCastleWaves waves defeated', '勝');
      _specialFinish(true);
      return true;
    }
    return false;
  }

  bool castleCanBuy(String id) {
    if (!isSpecial || sp!.kind != 9) return false;
    final s = sp!;
    final c = s.tankAlly;
    if (c == null) return false;
    switch (id) {
      case 'c_repair':
        return c.hp < c.maxHp - 1;
      case 'c_plate':
        return s.castleDmgRed < 0.6 - 0.0001;
      case 'c_garrison':
        return s.turrets.length < 8;
      default:
        return true;
    }
  }

  void _applyCastleSupply(String id) {
    final s = sp!;
    final c = s.tankAlly;
    if (c == null) return;
    switch (id) {
      case 'castle_repair':
        c.hp = math.min(c.maxHp, c.hp + c.maxHp * 0.35);
        break;
      case 'castle_wall':
        final add = c.maxHp * 0.10;
        c.maxHp += add;
        c.hp += add;
        break;
      case 'castle_plate':
        s.castleDmgRed = math.min(0.6, s.castleDmgRed + 0.03);
        break;
      case 'castle_tower':
        s.towerMul += 0.08;
        break;
      case 'castle_cool':
        turretCoolMul *= 1.10;
        break;
      case 'castle_garrison':
        final mounts = castleMounts(kCastles[s.castleIdx], world.cx, world.cy);
        final at = s.turrets.length;
        if (at < mounts.length) {
          s.turrets.add(SpTurret(mounts[at].$1, mounts[at].$2, at % kTurretTypes.length, mounts[at].$1 < world.cx ? -1 : 1));
          s.castleBuilt++;
        }
        break;
    }
    particles.petalBurst(c.x, c.y - c.r * 0.4, 18, 0xFFFFD35A);
  }
}
