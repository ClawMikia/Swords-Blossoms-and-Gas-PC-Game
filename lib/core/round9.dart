part of 'game.dart';

// ───────────────────────── round 9: blessing/supply effects and Survival sentries ─────────────────────────

/// Sentry weapons with the range blessing baked in (cached per type and range bonus).
final Map<int, WeaponDef> _sentryWeaponCache = {};

WeaponDef _sentryWeapon(int type, double rangeMul) {
  if ((rangeMul - 1).abs() < 0.001) return kSentryWeapons[type];
  final key = type * 1000 + (rangeMul * 100).round();
  return _sentryWeaponCache.putIfAbsent(key, () => kSentryDefs[type].toWeapon(rangeMul: rangeMul));
}

extension Round9Game on Game {
  double fxv(String k) => fx[k] ?? 0.0;

  // ───────────── weapon-class helpers ─────────────
  String _famKey(WeaponDef w) {
    switch (w.fam) {
      case kFamMg:
        return 'mg_';
      case kFamFlame:
        return 'fl_';
      case kFamToxic:
        return 'tx_';
    }
    return '';
  }

  /// Total of a weapon-class effect ("dmg", "rate", "reload", "spread", "range", "burn", "pierce") for this weapon's family.
  double famFx(WeaponDef w, String suffix) {
    final k = _famKey(w);
    return k.isEmpty ? 0.0 : fxv('$k$suffix');
  }

  /// Last Breath blessing: more damage while badly hurt.
  double lowHpMul() {
    final b = fxv('lowhp_dmg');
    if (b <= 0) return 1.0;
    final p = player;
    return p.hp < p.maxHp * 0.35 ? 1 + b : 1.0;
  }

  bool ownsFamily(int fam) {
    for (final wi in player.weapons) {
      if (kWeapons[wi].fam == fam) return true;
    }
    return false;
  }

  // ───────────── effects ─────────────
  /// Applies "key=amount;key=amount" (blessings and supplies).
  void applyFx(String spec) {
    if (spec.isEmpty) return;
    for (final part in spec.split(';')) {
      final kv = part.split('=');
      if (kv.length != 2) continue;
      _applyFxKey(kv[0].trim(), double.tryParse(kv[1].trim()) ?? 0.0);
    }
  }

  void _applyFxKey(String k, double v) {
    final p = player;
    switch (k) {
      case 'maxhp':
        p.maxHp += v;
        p.hp = math.min(p.maxHp, p.hp + v);
        return;
      case 'armor':
        p.armor = math.min(0.6, p.armor + v);
        return;
      case 'regen':
        p.regen += v;
        return;
      case 'speed':
        p.speedMul += v;
        return;
      case 'coin':
        p.coinMul += v;
        return;
      case 'xp':
        p.xpMul += v;
        return;
      case 'magnet':
        p.magnet += v;
        return;
      case 'crit':
        p.critChance = math.min(0.9, p.critChance + v);
        return;
      case 'dmg':
        p.dmgMul += v;
        return;
      case 'rate':
        p.rateMul += v;
        return;
      case 'reload':
        p.reloadMul = math.max(0.3, p.reloadMul * (1 - v));
        return;
      case 'charm':
        p.charms = math.min(9, p.charms + v.round());
        return;
      case 'allydmg':
        p.allyMul += v;
        return;
      case 'allyhp':
        final m = 1 + v;
        allyHpMul *= m;
        for (final a in allies) {
          a.maxHp *= m;
          if (!a.downed) a.hp = math.min(a.maxHp, a.hp * m);
        }
        return;
      case 'allyflat':
        for (final a in allies) {
          a.maxHp += v;
          if (!a.downed) a.hp = math.min(a.maxHp, a.hp + v);
        }
        return;
      case 'allyregen':
        allyRegen += v;
        return;
      case 'sn_hp':
        final ratio = (1 + fxv('sn_hp') + v) / (1 + fxv('sn_hp'));
        for (final s in sentries) {
          s.maxHp *= ratio;
          s.hp *= ratio;
        }
        break;
    }
    fx[k] = fxv(k) + v; // everything else is read where it is used
  }

  bool get _needsAmmo {
    final p = player;
    for (final wi in p.weapons) {
      final w = kWeapons[wi];
      if (w.infiniteAmmo) continue;
      if ((p.mag[wi] ?? 0) < (w.limited ? w.limitedCap : w.mag)) return true;
    }
    return false;
  }

  void _applySpecialSupply(String s) {
    final p = player;
    switch (s) {
      case 'sentryrepair':
        for (final x in sentries) {
          if (!x.downed) x.hp = x.maxHp;
        }
        break;
      case 'ammo':
        for (final wi in p.weapons) {
          final w = kWeapons[wi];
          if (w.infiniteAmmo) continue;
          p.mag[wi] = w.limited ? math.min(w.limitedCap, (p.mag[wi] ?? 0) + w.mag) : w.mag;
        }
        p.reloadT = 0;
        break;
      case 'levelup':
        pendingLevel++;
        break;
      case 'healfrac':
        p.hp = math.min(p.maxHp, p.hp + p.maxHp * 0.4 * healMul);
        break;
    }
  }

  /// Settings > Automation > random supplies: as soon as the shop opens, keep buying random affordable supplies until
  /// no supply is affordable. Weapons are never bought automatically.
  void autoBuySupplies() {
    final start = coins;
    var n = 0;
    for (var guard = 0; guard < 600; guard++) {
      final opts = [for (final it in shopItems) if (canBuy(it.id)) it.id];
      if (opts.isEmpty) break;
      if (!buy(opts[rng.nextInt(opts.length)])) break;
      n++;
    }
    if (n > 0) _toast('Random supplies', 'Bought $n for ${start - coins} coins', '品', life: 3.0);
  }

  // ───────────── supply list cursor (Left/Right + V on the keyboard) ─────────────
  void supplyMove(int d) {
    final n = shopItems.length;
    if (n == 0) return;
    supplyCursor = (supplyCursor + d + n) % n;
    _sfx('hover', gap: 0.02, vol: 0.5);
  }

  void supplyActivate() {
    final items = shopItems;
    if (phase != Phase.shop || supplyCursor < 0 || supplyCursor >= items.length) return;
    buy(items[supplyCursor].id);
  }

  // ───────────── sentries ─────────────
  /// Survival only (never Campaign, Lone Wolf or Special Ops). Guests only see the host's sentries.
  bool get isSurvival => !isCampaign && !isWolf && !isSpecial;
  List<int> get sentryTypes => isSurvival ? save.sentryPick : const <int>[];
  bool get sentryEnabled => isSurvival && !mirror && sentryTypes.length == kSentrySlots;

  double get _sentryPower => (1 + 0.05 * math.max(0.0, scaleWave - 1)) * (1 + fxv('sn_dmg'));

  Sentry? sentryAt(int slot) {
    for (final s in sentries) {
      if (s.slot == slot && !s.downed) return s;
    }
    return null;
  }

  void sentrySelect(int slot) {
    if (!sentryEnabled || slot < 0 || slot >= kSentrySlots) return;
    sentrySel = slot;
    sentryMode = true;
    _sfx('click', gap: 0.05, vol: 0.6);
  }

  void sentryToggleMode() {
    if (!sentryEnabled) return;
    sentryMode = !sentryMode;
    _sfx('click', gap: 0.05, vol: 0.6);
  }

  /// Is the aim point a legal spot for a new sentry?
  bool sentrySpotOk(double x, double y) {
    if (x < 40 || y < 40 || x > world.w - 40 || y > world.h - 40) return false;
    if (world.circleBlocked(x, y, 26)) return false;
    for (final z in zombies) {
      if (!z.dead && dist2(z.x, z.y, x, y) < 46 * 46) return false;
    }
    for (final s in sentries) {
      if (!s.downed && dist2(s.x, s.y, x, y) < 54 * 54) return false;
    }
    return true;
  }

  /// Places the selected sentry type at the aim point (free; one copy per chosen type; destroyed ones need the cooldown).
  bool sentryPlace() {
    if (!sentryEnabled || phase != Phase.playing || player.downed) return false;
    final slot = sentrySel.clamp(0, kSentrySlots - 1).toInt();
    final type = sentryTypes[slot];
    final def = kSentryDefs[type];
    if (sentryAt(slot) != null) {
      _text(player.x, player.y - 34, '${def.name} is already out', 0xFFFFE08A, size: 13, life: 1.0);
      return false;
    }
    if (sentryCd[slot] > 0) {
      _text(player.x, player.y - 34, 'REBUILDING ${sentryCd[slot].ceil()}s', 0xFFFF9A6A, size: 14, life: 1.0);
      _sfx('click', gap: 0.2);
      return false;
    }
    final x = aimX, y = aimY;
    if (!sentrySpotOk(x, y)) {
      _text(player.x, player.y - 34, 'CAN\'T PLACE THERE', 0xFFFF6A6A, size: 14, life: 1.0);
      _sfx('click', gap: 0.2);
      return false;
    }
    final hp = def.hp * (1 + 0.05 * math.max(0.0, scaleWave - 1)) * (1 + fxv('sn_hp'));
    final s = Sentry(x, y, type, slot, hp)..face = angleTo(x, y, player.x, player.y) + kPi;
    sentries.add(s);
    particles.petalBurst(x, y, 12, 0xFFFFE08A);
    _sfx('buy', x: x, y: y, gap: 0.05);
    _text(x, y - 30, def.name, 0xFFFFE08A, size: 14, life: 1.2);
    return true;
  }

  int sentryRepairCost(Sentry s) {
    final missing = s.maxHp - s.hp;
    if (missing <= 0.5) return 0;
    return math.max(1, (missing * s.def.repairPerHp * (1 - math.min(0.8, fxv('sn_repair')))).ceil());
  }

  /// Repairs the sentry of this slot to full for coins.
  bool sentryRepair(int slot) {
    final s = sentryAt(slot);
    if (!sentryEnabled || s == null) return false;
    final cost = sentryRepairCost(s);
    if (cost <= 0) {
      _text(s.x, s.y - 30, 'FULL HEALTH', 0xFF9CFFB0, size: 13, life: 0.8);
      return false;
    }
    if (coins < cost) {
      _text(s.x, s.y - 30, 'NEED $cost COINS', 0xFFFF6A6A, size: 13, life: 1.0);
      return false;
    }
    coins -= cost;
    s.hp = s.maxHp;
    particles.heal(s.x, s.y);
    _sfx('buy', x: s.x, y: s.y, gap: 0.05);
    _text(s.x, s.y - 30, 'REPAIRED', 0xFF9CFFB0, size: 14, life: 1.0);
    return true;
  }

  void _hurtSentry(Sentry s, double dmg) {
    if (s.downed) return;
    s.hp -= dmg;
    s.hitFlash = 0.15;
    _text(s.x, s.y - 26, dmg.round().toString(), 0xFFFFB04A, size: 12, life: 0.5);
    if (s.hp <= 0) _destroySentry(s);
  }

  void _destroySentry(Sentry s) {
    s.downed = true;
    s.hp = 0;
    particles.explosion(s.x, s.y, 70);
    _sfx('explosion', x: s.x, y: s.y, gap: 0.05, vol: 0.8);
    shake = math.max(shake, 0.3);
    final cd = s.def.cooldown * (1 - math.min(0.8, fxv('sn_cool')));
    if (s.slot >= 0 && s.slot < sentryCd.length) sentryCd[s.slot] = cd;
    _toast('${s.def.name} destroyed', 'It can be placed again in ${cd.ceil()}s.', s.def.kanji.substring(0, 1), life: 2.6);
    sentries.remove(s);
  }

  Zombie? _sentryPick(Sentry s, double range) {
    final d = s.def;
    final r2 = range * range;
    final minR = d.lob ? 100.0 : 0.0;
    final needLos = !d.lob && d.homing <= 0;
    Zombie? best;
    var bd = double.infinity;
    for (final z in zombies) {
      if (z.dead || z.spawnT > 0 || !z.active) continue;
      final d2 = dist2(z.x, z.y, s.x, s.y);
      if (d2 > r2 || d2 < minR * minR || d2 >= bd) continue;
      if (needLos && world.segmentBlocked(s.x, s.y, z.x, z.y)) continue;
      bd = d2;
      best = z;
    }
    return best;
  }

  void _updateSentries(double dt) {
    for (var i = 0; i < sentryCd.length; i++) {
      if (sentryCd[i] > 0) sentryCd[i] = math.max(0.0, sentryCd[i] - dt);
    }
    if (sentries.isEmpty) return;
    final regen = fxv('sn_regen');
    final rangeMul = 1 + fxv('sn_range');
    final rateMul = 1 + fxv('sn_rate');
    final blastMul = 1 + fxv('sn_blast');
    for (final s in List<Sentry>.of(sentries)) {
      if (s.downed) continue;
      final d = s.def;
      s.hitFlash = math.max(0.0, s.hitFlash - dt);
      s.flash = math.max(0.0, s.flash - dt * 6);
      s.fireCd -= dt;
      if (regen > 0 && s.hp < s.maxHp) s.hp = math.min(s.maxHp, s.hp + regen * dt);
      final range = d.range * rangeMul;
      var t = s.target;
      if (t != null && (t.dead || dist2(t.x, t.y, s.x, s.y) > range * range * 1.1)) t = null;
      s.retarget -= dt;
      if (t == null || s.retarget <= 0) {
        s.retarget = 0.18 + rng.nextDouble() * 0.1;
        t = _sentryPick(s, range);
      }
      s.target = t;
      if (t == null) {
        s.scan += dt; // idle: slow sweep
        s.face += math.sin(s.scan * 0.9) * dt * 0.6;
        continue;
      }
      final ang = angleTo(s.x, s.y, t.x, t.y);
      var da = ang - s.face;
      while (da > kPi) {
        da -= kTau;
      }
      while (da < -kPi) {
        da += kTau;
      }
      final turn = (d.homing > 0 || d.shots > 1 ? 5.0 : 8.0) * dt;
      s.face += da.clamp(-turn, turn).toDouble();
      if (s.fireCd > 0 || da.abs() > 0.4) continue;
      final w = _sentryWeapon(s.type, rangeMul);
      final scale = _sentryPower;
      final n0 = bullets.length;
      if (d.lob) {
        for (var k = 0; k < d.shots; k++) {
          final jit = d.shots > 1 ? 110.0 : 0.0;
          _fire(s, w, ang, player: false, dmgScale: scale, tx: t.x + (rng.nextDouble() - .5) * jit, ty: t.y + (rng.nextDouble() - .5) * jit, wid: -1);
        }
      } else {
        _fire(s, w, s.face, player: false, dmgScale: scale, tx: t.x, ty: t.y, wid: -1);
      }
      if (blastMul != 1) {
        for (var j = n0; j < bullets.length; j++) {
          if (bullets[j].blast > 0) bullets[j].blast *= blastMul;
        }
      }
      s.flash = 1;
      s.fireCd = 1 / (d.rate * rateMul);
    }
  }

  // ───────────── LAN: sentries ride along in the host's snapshot ─────────────
  List<List<dynamic>> netSentries() => [
        for (final s in sentries) [s.type, _r1(s.x), _r1(s.y), _r1(s.face), _r1(s.hp), _r1(s.maxHp), _r1(s.flash)]
      ];

  void netApplySentries(List<dynamic> lst) {
    while (sentries.length > lst.length) {
      sentries.removeLast();
    }
    for (var i = 0; i < lst.length; i++) {
      final e = _nl(lst[i]);
      if (e.length < 7) continue;
      final type = _ni(e[0]).clamp(0, kSentryDefs.length - 1).toInt();
      if (i >= sentries.length) {
        sentries.add(Sentry(_nd(e[1]), _nd(e[2]), type, -1, _nd(e[5])));
      } else if (sentries[i].type != type) {
        sentries[i] = Sentry(_nd(e[1]), _nd(e[2]), type, -1, _nd(e[5]));
      }
      final s = sentries[i];
      s.x = _nd(e[1]);
      s.y = _nd(e[2]);
      s.face = _nd(e[3]);
      s.hp = _nd(e[4]);
      s.maxHp = _nd(e[5]);
      s.flash = _nd(e[6]);
    }
  }
}
