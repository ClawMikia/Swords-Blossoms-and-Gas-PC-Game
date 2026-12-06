part of 'game.dart';

// ───────────────────────── Sky Mechs (endless-wave supplies) ─────────────────────────
// Bought for 6500 coins in the supply shop of the endless survivor modes only (Survival, Turret Zone, Air Support and Castle Endless Defense
// on foot; never the Mech Rampage or Castle Endless Mech Defense modes). The survivor climbs into a floating metallic mech for 60 seconds
// of fighting time. Every click fires one salvo of 20 homing missiles (missile mech) or 15 homing rockets (rocket mech). Each projectile locks a
// different zombie, re-locks when its target dies, flies over obstacles and homes in hard, so it never misses.

const double kMechMissileCd = 2.0, kMechRocketCd = 2.4;

extension MechGame on Game {
  bool get mechActive => mechT > 0;
  bool get mechIsRocket => mechKind == 1;

  /// Mechs are sold only in endless survivor modes where the player fights on foot.
  bool get mechSupplyAllowed {
    if (mirror || isCampaign || isWolf) return false;
    if (!isSpecial) return true; // Survival: endless waves
    final s = sp!;
    if (s.kind == 1 || s.kind == 2) return true; // Turret Zone, Air Support
    if (s.kind == 9) return s.castleType == 1; // Castle Defense: endless defense on foot
    return false;
  }

  void _activateMech(int kind) {
    mechKind = kind;
    mechT = kMechSeconds;
    mechCd = 0.6;
    mechSalvos = 0;
    _toast(kind == 1 ? 'Sky Breaker Rocket Mech' : 'Sky Hunter Missile Mech', '60 seconds of flight. Click to fire ${kind == 1 ? '15 homing rockets' : '20 homing missiles'}.', kind == 1 ? '翔' : '空', life: 5);
    particles.petalBurst(player.x, player.y, 18, 0xFF9FD3FF);
  }

  void _endMech() {
    mechT = 0;
    mechCd = 0;
    _toast('Mech systems down', 'You are back on foot.', '降', life: 3);
    particles.explosion(player.x, player.y, 60);
    _sfx('explosion', gap: 0.2, vol: 0.6);
  }

  /// Per frame (only while the game is playing): the 60 second flight timer and the salvo cooldown.
  void _updateSkyMech(double dt) {
    if (mechT <= 0) return;
    mechCd = math.max(0, mechCd - dt);
    if (player.downed) {
      mechT = 0;
      return;
    }
    mechT -= dt;
    if (rng.nextDouble() < dt * 30) particles.fire(player.x + (rng.nextDouble() - .5) * 20, player.y + 14, spread: 4);
    if (mechT <= 0) _endMech();
  }

  /// One salvo: every projectile gets its own zombie (nearest first); with fewer zombies than projectiles the extra ones share targets.
  void _mechFire(Player p) {
    final rockets = mechKind == 1;
    final n = rockets ? 15 : 20;
    mechCd = rockets ? kMechRocketCd : kMechMissileCd;
    mechSalvos++;
    final cand = <Zombie>[];
    for (final z in zombies) {
      if (!z.dead && z.spawnT <= 0 && dist2(z.x, z.y, p.x, p.y) < 1800 * 1800) cand.add(z);
    }
    cand.sort((a, b) => dist2(a.x, a.y, p.x, p.y).compareTo(dist2(b.x, b.y, p.x, p.y)));
    // damage keeps up with zombie health growth (see Game._spawnZombie)
    final nw = math.max(0.0, scaleWave - 1);
    final grow = math.max(1.0, 0.45 * (1 + 0.10 * nw + 0.004 * nw * nw));
    final dmgScale = avatar.dmg * p.dmgMul * (p.rageT > 0 ? 1.7 : 1.0) * grow;
    final base = rockets ? 1000.0 : 650.0;
    final blast = rockets ? 120.0 : 85.0;
    final speed = rockets ? 560.0 : 760.0;
    final turn = rockets ? 10.0 : 14.0;
    for (var i = 0; i < n; i++) {
      final fan = (i - (n - 1) / 2) / n;
      final a = p.face + fan * 2.4 + (rng.nextDouble() - .5) * 0.15;
      final ox = p.x + math.cos(a) * 18, oy = p.y - 8 + math.sin(a) * 18;
      final b = Bullet(ox, oy, math.cos(a) * speed, math.sin(a) * speed, base * dmgScale, 7.0, 0, blast, false, rockets ? 7 : 11,
          rockets ? 0xFFFF8A4A : 0xFF9FE8FF, rockets ? 6.5 : 5.0, false, true);
      final Zombie? target = cand.isEmpty ? null : cand[i % cand.length];
      b.seek = true;
      b.homing = turn;
      b.lock = target;
      b.weaponId = -1;
      bullets.add(b);
    }
    shake = math.max(shake, 0.35);
    particles.muzzle(p.x, p.y, p.face, rockets ? 0xFFFF8A4A : 0xFF9FE8FF);
    _sfx(rockets ? 'shoot_mechrocket' : 'shoot_mechmissile', gap: 0.2);
    _noise(p.x, p.y, 900);
  }

  /// Steering for mech projectiles: re-lock the nearest zombie whenever the target is gone, and home in hard.
  void _steerSeek(Bullet b, double dt) {
    var t = b.lock;
    if (t == null || t.dead) {
      t = null;
      var bd = double.infinity;
      for (final z in zombies) {
        if (z.dead) continue;
        final d2 = dist2(z.x, z.y, b.x, b.y);
        if (d2 < bd) {
          bd = d2;
          t = z;
        }
      }
      b.lock = t;
    }
    if (t == null) return;
    final sp = math.sqrt(b.vx * b.vx + b.vy * b.vy);
    final want = angleTo(b.x, b.y, t.x, t.y);
    if (distD(b.x, b.y, t.x, t.y) < 150) {
      // last stretch: lock straight onto the target so it can never orbit past it
      b.vx = math.cos(want) * sp;
      b.vy = math.sin(want) * sp;
      return;
    }
    final cur = math.atan2(b.vy, b.vx);
    var da = want - cur;
    while (da > kPi) {
      da -= kTau;
    }
    while (da < -kPi) {
      da += kTau;
    }
    final turn = b.homing * dt;
    da = da.clamp(-turn, turn).toDouble();
    b.vx = math.cos(cur + da) * sp;
    b.vy = math.sin(cur + da) * sp;
  }
}
