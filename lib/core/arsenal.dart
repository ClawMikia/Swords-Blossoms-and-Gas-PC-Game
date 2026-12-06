part of 'game.dart';

// ───────────────────────── round 7: Plague Bell, homing launchers, mines, flashbangs ─────────────────────────

const double kBellFuse = 3.5; // seconds a survivor must stay close before the bell bursts
const double kBellBlastR = 240;
const double kBellCloseR = 150;
const double kBellBreathRange = 380;
const int kMarkedHorde = 22;
const double kMarkedSeconds = 35;
const double kFlashRadius = 300;

extension ArsenalGame on Game {
  /// Mines and flashbangs belong to Survival and Lone Wolf; campaigns do not have them.
  bool weaponAllowed(int wi) {
    if (wi >= kRiotWeapon && wi <= kTankCannon) return false; // loadout weapons are never sold or dropped
    if (isSpecial) {
      final k = this.sp?.kind ?? -1;
      if (k == 3 || k == 4 || k == 5 || k == 6) return false; // each of these modes carries one fixed weapon
      if (k == 8 && !mechaOnFoot) return false; // mech pilots carry one weapon; survivors on foot buy and find weapons
      if (k == 9 && sp!.suitMode) return false;
    }
    return !(kWeapons[wi].limited && isCampaign);
  }

  bool get ownsLimited {
    for (final wi in player.weapons) {
      if (kWeapons[wi].limited) return true;
    }
    return false;
  }

  // ───────────── per frame ─────────────
  void _updateArsenal(double dt) {
    flashT = math.max(0, flashT - dt * 1.4);
    // mines
    for (var i = mines.length - 1; i >= 0; i--) {
      final m = mines[i];
      m.armT -= dt;
      m.ttl -= dt;
      if (m.ttl <= 0) {
        mines.removeAt(i);
        continue;
      }
      if (!m.armed) continue;
      var hit = false;
      for (final z in zombies) {
        if (z.dead || z.spawnT > 0) continue;
        final rr = z.r + 26;
        if (dist2(z.x, z.y, m.x, m.y) < rr * rr) {
          hit = true;
          break;
        }
      }
      if (hit) {
        mines.removeAt(i);
        final k0 = kills;
        _explode(m.x, m.y, 130, zDmg: 260 + scaleWave * 12, sDmg: 50 + scaleWave * 2, byPlayer: true, byWeapon: true);
        if (kills - k0 >= 5) _ach('mine5');
      }
    }
    // marked-horde groups that are over
    _markSweepT -= dt;
    if (_markSweepT <= 0) {
      _markSweepT = 2;
      markGroups.removeWhere((id, _) => !zombies.any((z) => !z.dead && z.markGroup == id));
    }
    // campaign: late stages keep sending Plague Bells
    if (isCampaign && !finalStand && !stageDone && phase == Phase.playing) {
      _bellT -= dt;
      if (_bellT <= 0) {
        _bellT = 45;
        final g = globalStageIndex(cfg.campaign, cfg.stage);
        final target = g >= 8 ? math.min(6, ((g - 1) * 0.28).round()) : 0;
        var alive = 0;
        for (final z in zombies) {
          if (!z.dead && z.def == kBellDef) alive++;
        }
        if (alive < target && zombies.length < Game.maxZombies - 20) {
          final pt = world.randomFreePoint(rng, px: player.x, py: player.y, minDist: 900, maxDist: 1500, r: 20);
          if (!world.inSafeRoom(pt.$1, pt.$2)) _spawnZombie(kBellDef, x: pt.$1, y: pt.$2);
        }
      }
    }
  }

  // ───────────── Plague Bell ─────────────
  /// Campaign stages: rare in the early ones, plenty in the late ones.
  void _populateBells(int g) {
    final count = g < 2 ? 0 : ((g - 1) * 0.28 + rng.nextDouble()).floor().clamp(0, 6);
    for (var i = 0; i < count; i++) {
      for (var tries = 0; tries < 30; tries++) {
        final pt = world.randomFreePoint(rng, px: world.spawnX, py: world.spawnY, minDist: 1100, r: 24);
        if (world.inSafeRoom(pt.$1, pt.$2) || !world.reachableFromCenter(pt.$1, pt.$2) || world.circleBlocked(pt.$1, pt.$2, 30)) continue;
        _spawnZombie(kBellDef, x: pt.$1, y: pt.$2, dormant: true);
        break;
      }
    }
  }

  /// Returns true when the bell burst this frame (the zombie is gone and must not be updated further).
  bool _bellTick(Zombie z, double dt, double dist, double dir) {
    z.bellCd = math.max(0, z.bellCd - dt);
    var close = false;
    if (!player.downed && distD(z.x, z.y, player.x, player.y) < kBellCloseR + player.r) close = true;
    for (final a in allies) {
      if (!a.downed && distD(z.x, z.y, a.x, a.y) < kBellCloseR + a.r) close = true;
    }
    final before = z.fuse;
    if (close) {
      z.fuse += dt;
    } else {
      z.fuse = math.max(0, z.fuse - dt * 1.5);
    }
    if (z.fuse > 0 && (before * 2).floor() != (z.fuse * 2).floor()) _sfx('click', x: z.x, y: z.y, gap: 0, vol: 0.6);
    if (z.fuse >= kBellFuse) {
      z.bellSpent = true;
      _bellBlast(z);
      _killZombie(z);
      return true;
    }
    if (z.windT > 0) {
      z.windT -= dt;
      z.slowT = 0.2;
      if (z.windT <= 0) _bellBreath(z, dir);
    } else if (z.abCd <= 0 && dist < kBellBreathRange && z.hasLos) {
      z.abCd = 7;
      z.windT = 0.55;
      z.face = dir;
      _sfx('spit', x: z.x, y: z.y, gap: 0.2, vol: 0.8);
    }
    return false;
  }

  void _bellBreath(Zombie z, double ang) {
    for (var i = 0; i < 9; i++) {
      final a = ang + (rng.nextDouble() - 0.5) * 0.9;
      particles.gasBurst(z.x + math.cos(a) * 22, z.y + math.sin(a) * 22, a, 0.35, 4, speed: 260 + rng.nextDouble() * 160);
    }
    _sfx('melee', x: z.x, y: z.y, gap: 0.1, vol: 0.9);
    final hit = <Fighter>[];
    for (final f in <Fighter>[player, ...allies]) {
      if (f.downed) continue;
      final d = distD(z.x, z.y, f.x, f.y);
      if (d > kBellBreathRange + f.r) continue;
      final slack = d > 1 ? math.atan(f.r / d) : kPi;
      if (angleDiff(ang, angleTo(z.x, z.y, f.x, f.y)).abs() > 0.5 + slack) continue;
      if (world.segmentBlocked(z.x, z.y, f.x, f.y)) continue;
      _hurtSurvivor(f, z.dmg * 0.7, poison: true);
      hit.add(f);
    }
    if (hit.isNotEmpty) _bellSummon(z, hit);
  }

  void _bellBlast(Zombie z) {
    particles.explosion(z.x, z.y, kBellBlastR);
    for (var i = 0; i < 3; i++) {
      particles.gasBurst(z.x, z.y, 0, kPi, 14, speed: 160 + i * 60);
    }
    _explode(z.x, z.y, kBellBlastR, zDmg: 0, sDmg: 30 + scaleWave * 1.5, byPlayer: false);
    final hit = <Fighter>[];
    for (final f in <Fighter>[player, ...allies]) {
      if (f.downed) continue;
      if (distD(z.x, z.y, f.x, f.y) < kBellBlastR + f.r) {
        _hurtSurvivor(f, 8 + scaleWave, poison: true);
        hit.add(f);
      }
    }
    if (hit.isNotEmpty) _bellSummon(z, hit);
  }

  /// The bell tolls: a large horde appears and chases only the marked survivors for a while.
  void _bellSummon(Zombie bell, List<Fighter> hit) {
    if (bell.bellCd > 0 || zombies.length > Game.maxZombies - kMarkedHorde - 4) return;
    var active = 0;
    for (final id in markGroups.keys) {
      if (zombies.any((z) => !z.dead && z.markGroup == id)) active++;
    }
    if (active >= 3) return;
    bell.bellCd = 12;
    final id = _nextMark++;
    markGroups[id] = List<Fighter>.of(hit);
    final tgt = hit.first;
    // hex-packed slots around an anchor ahead of the marked survivor, not on walls and not on top of any survivor
    const spacing = 46.0;
    var slots = <(double, double)>[];
    var ax = tgt.x, ay = tgt.y;
    for (var attempt = 0; attempt < 8 && slots.length < kMarkedHorde; attempt++) {
      final pt = world.randomFreePoint(rng, px: tgt.x, py: tgt.y, minDist: 520, maxDist: 780, r: 60);
      final sl = <(double, double)>[];
      for (var ring = 0; ring <= 6; ring++) {
        final n = ring == 0 ? 1 : 6 * ring;
        for (var j = 0; j < n; j++) {
          final a = j * kTau / n + ring * 0.4;
          final x = pt.$1 + math.cos(a) * ring * spacing, y = pt.$2 + math.sin(a) * ring * spacing;
          if (world.circleBlocked(x, y, 24) || world.inSafeRoom(x, y)) continue;
          var tooClose = false;
          for (final f in <Fighter>[player, ...allies]) {
            if (distD(x, y, f.x, f.y) < 300) tooClose = true;
          }
          if (!tooClose) sl.add((x, y));
        }
      }
      if (sl.length > slots.length) {
        slots = sl;
        ax = pt.$1;
        ay = pt.$2;
      }
    }
    final towards = angleTo(ax, ay, tgt.x, tgt.y);
    var placed = 0;
    for (final s in slots) {
      if (placed >= kMarkedHorde) break;
      _spawnZombie(_pickZombie(scaleWave), x: s.$1, y: s.$2, massive: true);
      final z = zombies.last;
      z.massive = false; // marked hordes follow their own targets, not the shared pack
      z.markGroup = id;
      z.markUntil = clock + kMarkedSeconds;
      z.awake = true;
      z.horde = true;
      z.face = towards;
      placed++;
    }
    _toast('The bell tolls!', '$placed zombies hunt the marked survivors.', '鐘', life: 4.5);
    _sfx('horde_siren', gap: 0.3, vol: 0.9);
    shake = math.max(shake, 0.5);
  }

  bool isMarked(Fighter f) {
    for (final e in markGroups.entries) {
      if (e.value.contains(f) && zombies.any((z) => !z.dead && z.markGroup == e.key && clock < z.markUntil)) return true;
    }
    return false;
  }

  /// Restricts a marked-horde zombie to its marked survivors. Returns null to fall back to normal targeting.
  Fighter? _markedTarget(Zombie z) {
    if (z.markGroup == 0) return null;
    if (clock > z.markUntil) {
      z.markGroup = 0;
      return null;
    }
    final lst = markGroups[z.markGroup];
    Fighter? best;
    var bd = double.infinity;
    if (lst != null) {
      for (final f in lst) {
        if (f.downed) continue;
        if (f is! Player && !allies.contains(f)) continue;
        final d2 = dist2(z.x, z.y, f.x, f.y);
        if (d2 < bd) {
          bd = d2;
          best = f;
        }
      }
    }
    if (best == null) z.markGroup = 0; // everyone marked is down: the horde hunts normally again
    return best;
  }

  // ───────────── homing missiles and rockets ─────────────
  Zombie? _pickLock(double ox, double oy, double ang, double? tx, double? ty, Set<Zombie> taken) {
    final ax = tx ?? ox + math.cos(ang) * 500, ay = ty ?? oy + math.sin(ang) * 500;
    Zombie? best;
    var bd = double.infinity;
    for (final z in zombies) {
      if (z.dead || z.spawnT > 0 || taken.contains(z)) continue;
      final d2 = dist2(z.x, z.y, ax, ay);
      if (d2 > 420 * 420) continue;
      if (angleDiff(ang, angleTo(ox, oy, z.x, z.y)).abs() > 1.6) continue;
      if (d2 < bd) {
        bd = d2;
        best = z;
      }
    }
    if (best != null) taken.add(best);
    return best;
  }

  void _steerHoming(Bullet b, double dt) {
    var t = b.lock;
    if (t == null || t.dead) {
      b.lock = null;
      t = null;
      if (rng.nextDouble() < dt * 12) {
        final heading = math.atan2(b.vy, b.vx);
        var bd = 650.0 * 650.0;
        for (final z in zombies) {
          if (z.dead || z.spawnT > 0) continue;
          final d2 = dist2(z.x, z.y, b.x, b.y);
          if (d2 >= bd) continue;
          if (angleDiff(heading, angleTo(b.x, b.y, z.x, z.y)).abs() > 1.3) continue;
          bd = d2;
          t = z;
        }
        b.lock = t;
      }
    }
    if (t == null) return;
    final cur = math.atan2(b.vy, b.vx);
    var da = angleTo(b.x, b.y, t.x, t.y) - cur;
    while (da > kPi) {
      da -= kTau;
    }
    while (da < -kPi) {
      da += kTau;
    }
    final turn = b.homing * dt;
    da = da.clamp(-turn, turn).toDouble();
    final sp = math.sqrt(b.vx * b.vx + b.vy * b.vy);
    b.vx = math.cos(cur + da) * sp;
    b.vy = math.sin(cur + da) * sp;
  }

  // ───────────── mines and flashbangs ─────────────
  void _placeMine(Fighter f, double ang) {
    var x = f.x + math.cos(ang) * 36, y = f.y + math.sin(ang) * 36;
    if (world.hitStatic(x, y) != -1) {
      x = f.x;
      y = f.y;
    }
    if (mines.length >= 10) mines.removeAt(0);
    mines.add(Mine(x, y));
    particles.petalBurst(x, y, 3, 0xFFB0B8A0);
    _sfx('click', x: x, y: y, gap: 0.05, vol: 0.8);
  }

  void _lobDetonate(Bullet b) {
    if (b.weaponId >= 0 && kWeapons[b.weaponId].special == 7) {
      _flashBang(b.x, b.y);
    } else {
      _explode(b.x, b.y, b.blast, zDmg: b.dmg, sDmg: 0, byWeapon: true);
    }
  }

  void _flashBang(double x, double y) {
    particles.add(3, x, y, 0, 0, 0.55, 6, kFlashRadius * 1.1, 0xFFFFFFFF, 0x00FFFFFF);
    for (var i = 0; i < 14; i++) {
      final a = rng.nextDouble() * kTau;
      particles.add(2, x, y, math.cos(a) * 320, math.sin(a) * 320, 0.35, 5, 1, 0xFFFFFFFF, 0x00FFE08A, drag: 3, rot: a);
    }
    _sfx('flashbang', x: x, y: y, gap: 0.05, vol: 1);
    final dp = distD(x, y, player.x, player.y);
    if (dp < 650) flashT = math.max(flashT, 1 - dp / 750);
    var n = 0;
    for (final z in zombies) {
      if (z.dead || distD(z.x, z.y, x, y) > kFlashRadius + z.r) continue;
      z.stunT = math.max(z.stunT, z.d.boss ? 1.5 : 4);
      z.blindT = 4.5;
      z.huntT = 0;
      z.sees = false;
      z.senseT = 2;
      n++;
    }
    final w = wolf;
    if (w != null && w.stealth) w.alarm = math.max(0, w.alarm - 45);
    if (n >= 20) _ach('flash20');
  }

  // ───────────── limited ammo ─────────────
  void _limitedEmpty() {
    final p = player;
    p.fireCd = 0.45;
    _text(p.x, p.y - 30, 'OUT OF AMMO', 0xFFFF9A6A, size: 14, life: 0.9);
    _sfx('click', gap: 0.2);
    for (var i = 0; i < p.weapons.length; i++) {
      if (!kWeapons[p.weapons[i]].limited) {
        selectWeapon(i);
        break;
      }
    }
  }

  bool canRefill(int wi) {
    final w = kWeapons[wi];
    return w.limited && ownsWeapon(wi) && (player.mag[wi] ?? 0) < w.limitedCap;
  }

  bool refillWeapon(int wi) {
    if (phase != Phase.shop || !canRefill(wi)) return false;
    final w = kWeapons[wi];
    if (coins < w.refillCost) return false;
    coins -= w.refillCost;
    player.mag[wi] = math.min(w.limitedCap, (player.mag[wi] ?? 0) + w.mag);
    _sfx('buy', gap: 0.05);
    return true;
  }

  /// Ammo box pickup: tops up every owned limited-ammo weapon.
  void _collectAmmoBox() {
    final p = player;
    var any = false;
    for (final wi in p.weapons) {
      final w = kWeapons[wi];
      if (!w.limited) continue;
      final cur = p.mag[wi] ?? 0;
      final add = math.max(1, w.mag ~/ 2);
      p.mag[wi] = math.min(w.limitedCap, cur + add);
      any = true;
    }
    _text(p.x, p.y - 28, any ? 'AMMO +' : 'AMMO', 0xFFE8D090, size: 15, life: 1.1);
    particles.pickup(p.x, p.y, 0xFFE8D090);
    _sfx('pickup', gap: 0.05);
  }
}
