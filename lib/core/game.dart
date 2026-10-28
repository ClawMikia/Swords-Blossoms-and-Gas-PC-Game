import 'dart:math' as math;

import 'campaign.dart';
import 'data.dart';
import 'entities.dart';
import 'math.dart';
import 'particles.dart';
import 'save.dart';
import 'world.dart';

enum Phase { playing, levelUp, shop, paused, gameOver, stageClear, victory }

class GameConfig {
  final int diff, avatar, map;
  final int campaign, stage; // campaign < 0 = survival mode
  const GameConfig(this.diff, this.avatar, this.map, {this.campaign = -1, this.stage = 0});
}

class RunSummary {
  final int wave, kills, score, honor, coins;
  final bool newBest;
  const RunSummary(this.wave, this.kills, this.score, this.honor, this.coins, this.newBest);
}

class Game {
  static const int maxZombies = 220;
  static const double zcell = 96;

  final GameConfig cfg;
  final SaveData save;
  final math.Random rng;
  final World world;
  late final ParticleSystem particles = ParticleSystem(rng);
  final InputState input = InputState();

  late final Player player;
  final List<Ally> allies = [];
  final List<Zombie> zombies = [];
  final List<Bullet> bullets = [];
  final List<Pickup> pickups = [];
  final List<GasCloud> clouds = [];
  final List<FireZone> fires = [];
  final List<FloatText> floats = [];
  final List<Toast> toasts = [];
  final List<SfxEvent> sfx = [];

  Phase phase = Phase.playing;
  double time = 0, clock = 0;
  double camX = 0, camY = 0, shake = 0, shakeX = 0, shakeY = 0, hurtFlash = 0;
  double aimX = 0, aimY = 0;
  double pingX = 0, pingY = 0, pingT = 0;

  // run state
  int wave = 0, waveKilled = 0, waveTotal = 0;
  double waveTime = 0, bannerT = 0, _spawnT = 0;
  bool bossWave = false, damagedThisWave = false, needsSave = false;
  final List<int> _queue = [];
  int kills = 0, score = 0, coins = 0, coinsCollected = 0, nextZid = 1;
  int level = 1, xp = 0, pendingLevel = 0;
  final Map<String, int> stacks = {};
  final Map<String, int> bought = {};
  List<String> upgradeChoices = [];
  double allyHpMul = 1;
  RunSummary? summary;
  // banner shown by the HUD
  String bannerTitle = '', bannerSub = '';
  bool bannerBoss = false;
  // campaign state
  double hordeTimer = 330, hordeWarnT = 0, hordeClock = 0, roomTimer = 0, _allyPullT = 0;
  bool hordeActive = false, stageDone = false, nextStageRequested = false;
  int hordesSurvived = 0;
  static const double roomHold = 1.5;
  double _lastNoise = -9;
  int burnKillsRun = 0, meleeKillsRun = 0;
  late final int prevBest;

  // zombie spatial grid
  late final int _zcols, _zrows;
  late final List<List<Zombie>> _zg;
  final List<List<double>> _blasts = [];
  bool _flushing = false;
  final Map<String, double> _sfxLast = {};

  DiffDef get diff => kDiffs[cfg.diff];
  AvatarDef get avatar => kAvatars[cfg.avatar];
  int get xpNeed => _xpNeed(level);
  int _xpNeed(int lvl) => 26 + 18 * lvl + 2 * lvl * lvl;
  bool get isCampaign => cfg.campaign >= 0;
  bool get finalStand => isCampaign && isFinalStage(cfg.campaign, cfg.stage);
  CampaignDef? get campDef => isCampaign ? kCampaigns[cfg.campaign] : null;
  StageDef? get stageDef => isCampaign ? kCampaigns[cfg.campaign].stages[cfg.stage] : null;
  double get scaleWave => isCampaign ? stageScaleWave(cfg.campaign, cfg.stage) + (finalStand ? (wave - 1) * 1.5 : 0) : wave.toDouble();
  double get allyPower => (1 + 0.07 * (scaleWave - 1)) * player.allyMul;
  int get zombiesLeft => zombies.length + _queue.length;

  Game(this.cfg, this.save, {int? seed, CarryState? carry})
      : rng = math.Random(seed),
        world = World(cfg.campaign >= 0 ? stageMap(cfg.campaign, cfg.stage) : kMaps[cfg.map]) {
    _zcols = (world.w / zcell).ceil() + 1;
    _zrows = (world.h / zcell).ceil() + 1;
    _zg = List.generate(_zcols * _zrows, (_) => <Zombie>[]);

    final a = avatar;
    final p = Player(world.spawnX, world.spawnY, cfg.avatar, a.hp + save.dojoLevel('vit') * 10.0);
    player = p;
    p.dmgMul = 1 + save.dojoLevel('pow') * 0.04;
    p.speedMul = 1 + save.dojoLevel('swf') * 0.03;
    p.coinMul = 1 + save.dojoLevel('for') * 0.05;
    p.xpMul = 1 + save.dojoLevel('sch') * 0.06;
    p.allyMul = 1 + save.dojoLevel('ald') * 0.08;
    p.charms = math.min(2, save.dojoLevel('chm'));
    coins = save.dojoLevel('pur') * 60;
    p.weapons.add(0);
    if (a.startWeapon != 0) p.weapons.add(a.startWeapon);
    p.cur = p.weapons.length - 1;
    for (final w in p.weapons) {
      p.mag[w] = kWeapons[w].mag;
    }
    // four randomly selected CPU allies (distinct avatars, never the player's)
    final pool = [for (var i = 0; i < kAvatars.length; i++) if (i != cfg.avatar) i]..shuffle(rng);
    final allyAv = (carry != null && carry.allyAvatars.length == 4) ? carry.allyAvatars : pool.take(4).toList();
    final allyWp = (carry != null && carry.allyWeapons.length == 4) ? carry.allyWeapons : [for (final av in allyAv) _pickAllyWeapon(av)];
    for (var i = 0; i < 4; i++) {
      final ang = i * kPi / 2 + 0.6;
      final av = allyAv[i];
      allies.add(Ally(world.spawnX + math.cos(ang) * 90, world.spawnY + math.sin(ang) * 90, av, allyWp[i], ang, kAvatars[av].hp * 0.9));
    }
    prevBest = save.bestWave[cfg.map];
    camX = p.x;
    camY = p.y;
    aimX = p.x + 100;
    aimY = p.y;
    if (carry != null) {
      _applyCarry(carry);
    } else if (isCampaign) {
      _applyCatchUp();
    }
    world.navPlayer.build(p.x, p.y, force: true);
    if (isCampaign) {
      _initCampaign();
    } else {
      startWave(1);
    }
  }

  int _pickAllyWeapon(int av) {
    final pool = kAllyWeaponPool[av] ?? const [0];
    return rng.nextDouble() < 0.65 ? pool[0] : pool[rng.nextInt(pool.length)];
  }

  // ───────────────────────── campaign carry-over ─────────────────────────
  CarryState exportCarry() {
    final p = player;
    final c = CarryState()
      ..weapons = [...p.weapons]
      ..cur = p.cur
      ..mag = {...p.mag}
      ..maxHp = p.maxHp
      ..dmgMul = p.dmgMul
      ..rateMul = p.rateMul
      ..speedMul = p.speedMul
      ..reloadMul = p.reloadMul
      ..critChance = p.critChance
      ..regen = p.regen
      ..magnet = p.magnet
      ..coinMul = p.coinMul
      ..allyMul = p.allyMul
      ..armor = p.armor
      ..xpMul = p.xpMul
      ..allyHpMul = allyHpMul
      ..pierceBonus = p.pierceBonus
      ..charms = p.charms
      ..level = level
      ..xp = xp
      ..coins = coins
      ..score = score
      ..stacks = {...stacks}
      ..bought = {...bought}
      ..allyAvatars = [for (final a in allies) a.avatar]
      ..allyWeapons = [for (final a in allies) a.weapon]
      ..allyMaxHp = [for (final a in allies) a.maxHp];
    return c;
  }

  void _applyCarry(CarryState c) {
    final p = player;
    p.weapons
      ..clear()
      ..addAll(c.weapons);
    p.cur = c.cur.clamp(0, p.weapons.length - 1);
    p.mag
      ..clear()
      ..addAll(c.mag);
    for (final w in p.weapons) {
      p.mag.putIfAbsent(w, () => kWeapons[w].mag);
    }
    p.maxHp = c.maxHp;
    p.hp = math.max(p.hp, c.maxHp * 0.8);
    p.dmgMul = c.dmgMul;
    p.rateMul = c.rateMul;
    p.speedMul = c.speedMul;
    p.reloadMul = c.reloadMul;
    p.critChance = c.critChance;
    p.regen = c.regen;
    p.magnet = c.magnet;
    p.coinMul = c.coinMul;
    p.allyMul = c.allyMul;
    p.armor = c.armor;
    p.xpMul = c.xpMul;
    p.pierceBonus = c.pierceBonus;
    p.charms = c.charms;
    allyHpMul = c.allyHpMul;
    level = c.level;
    xp = c.xp;
    coins = c.coins;
    score = c.score;
    stacks
      ..clear()
      ..addAll(c.stacks);
    bought
      ..clear()
      ..addAll(c.bought);
    for (var i = 0; i < allies.length && i < c.allyMaxHp.length; i++) {
      allies[i].maxHp = c.allyMaxHp[i];
      allies[i].hp = allies[i].maxHp * 0.8;
    }
  }

  /// Gear for a player who starts a later stage without having played the earlier ones.
  void _applyCatchUp() {
    final g = globalStageIndex(cfg.campaign, cfg.stage);
    if (g == 0) return;
    final p = player;
    for (final w in catchUpWeapons(g)) {
      if (!p.weapons.contains(w)) {
        p.weapons.add(w);
        p.mag[w] = kWeapons[w].mag;
      }
    }
    coins += 120 * g;
    p.dmgMul += 0.03 * g;
    p.maxHp += 5.0 * g;
    p.hp = p.maxHp;
    p.allyMul += 0.04 * g;
    level = 1 + g ~/ 2;
  }

  // ───────────────────────── helpers ─────────────────────────
  void _sfx(String name, {double? x, double? y, double vol = 1, double gap = 0.03}) {
    final last = _sfxLast[name] ?? -9.0;
    if (clock - last < gap) return;
    _sfxLast[name] = clock;
    if (sfx.length > 40) return;
    sfx.add(SfxEvent(name, x ?? player.x, y ?? player.y, vol));
  }

  void _text(double x, double y, String t, int color, {double size = 14, double life = 0.8}) {
    if (floats.length > 90) return;
    floats.add(FloatText(x, y, t, color, size, life));
  }

  void _toast(String title, String sub, String kanji, {double life = 3.2}) {
    toasts.add(Toast(title, sub, kanji, life));
    if (toasts.length > 4) toasts.removeAt(0);
  }

  void _ach(String id) {
    if (save.ach.contains(id)) return;
    save.ach.add(id);
    needsSave = true;
    for (final a in kAchievements) {
      if (a.id == id) {
        _toast('Achievement: ${a.name}', a.desc, a.kanji, life: 4);
        break;
      }
    }
    _sfx('achievement', gap: 0.5);
  }

  // ───────────────────────── waves ─────────────────────────
  void startWave(int n) {
    wave = n;
    waveKilled = 0;
    waveTime = 0;
    damagedThisWave = false;
    _queue.clear();
    final budget = (8 + n * 4.0 + n * n * 0.18) * diff.count;
    final elig = <int>[for (var i = 0; i < kFirstBoss; i++) if (kZombies[i].minWave <= n) i];
    var spent = 0.0;
    while (spent < budget) {
      // weighted by 1/cost so weak zombies are common
      var total = 0.0;
      for (final i in elig) {
        total += 1 / kZombies[i].cost;
      }
      var roll = rng.nextDouble() * total;
      var pick = elig.first;
      for (final i in elig) {
        roll -= 1 / kZombies[i].cost;
        if (roll <= 0) {
          pick = i;
          break;
        }
      }
      _queue.add(pick);
      spent += kZombies[pick].cost;
    }
    _queue.shuffle(rng);
    bossWave = n % 5 == 0;
    if (bossWave) {
      final bi = kFirstBoss + ((n ~/ 5 - 1) % 4);
      final count = n % 10 == 0 ? 2 : 1;
      for (var i = 0; i < count; i++) {
        _queue.insert((_queue.length * 0.3).floor() + i, bi);
      }
    }
    waveTotal = _queue.length;
    bannerT = 3.2;
    bannerBoss = bossWave;
    bannerTitle = bossWave ? '鬼 将 来 襲' : '第$n波';
    bannerSub = bossWave ? 'BOSS WAVE $n' : 'WAVE $n';
    _spawnT = 1.2;
    _sfx(bossWave ? 'boss' : 'wave_start', gap: 0.2);
    if (n > save.bestWave[cfg.map]) {
      save.bestWave[cfg.map] = n;
      needsSave = true;
    }
    if (n > save.bestWaveAll) save.bestWaveAll = n;
    if (n >= 5) _ach('wave5');
    if (n >= 10) _ach('wave10');
    if (n >= 20) _ach('wave20');
    if (n >= 30) _ach('wave30');
    if (n >= 10 && cfg.diff == 2) _ach('ri10');
    if (save.unlockedMaps >= 10) _ach('maps10');
  }

  int _pickZombie(double sw) {
    final elig = <int>[for (var i = 0; i < kFirstBoss; i++) if (kZombies[i].minWave <= sw) i];
    var total = 0.0;
    for (final i in elig) {
      total += 1 / kZombies[i].cost;
    }
    var roll = rng.nextDouble() * total;
    for (final i in elig) {
      roll -= 1 / kZombies[i].cost;
      if (roll <= 0) return i;
    }
    return elig.first;
  }

  void _fillQueue(int count, {int bosses = 0}) {
    _queue.clear();
    final sw = scaleWave;
    for (var i = 0; i < count; i++) {
      _queue.add(_pickZombie(sw));
    }
    for (var i = 0; i < bosses; i++) {
      final bi = kFirstBoss + ((cfg.stage + cfg.campaign + i + wave) % 4);
      _queue.insert((_queue.length * 0.3).floor().clamp(0, _queue.length), bi);
    }
    waveTotal = _queue.length;
  }

  void _spawnZombie(int def, {double? x, double? y, bool dormant = false}) {
    final d = kZombies[def];
    double sx, sy;
    if (x != null && y != null) {
      sx = x;
      sy = y;
    } else {
      final pt = world.randomFreePoint(rng, px: player.x, py: player.y, minDist: 650, maxDist: 1500, r: d.radius);
      sx = pt.$1;
      sy = pt.$2;
    }
    final n = scaleWave - 1;
    final hpMul = diff.hp * (1 + 0.10 * n + 0.004 * n * n);
    final dmgMul = diff.dmg * (1 + 0.04 * n);
    final spdMul = diff.speed * math.min(1.5, 1 + 0.012 * n) * (0.92 + rng.nextDouble() * 0.16);
    final z = Zombie(nextZid++, def, sx, sy, d.hp * hpMul, d.speed * spdMul, d.dmg * dmgMul, d.radius);
    z.abCd = 1 + rng.nextDouble() * 3;
    z.breathT = rng.nextDouble();
    z.face = rng.nextDouble() * kTau;
    if (dormant) {
      z.awake = false;
      z.horde = false;
      z.spawnT = 0;
    } else {
      particles.petalBurst(sx, sy, 4, 0xFFFFC2D1);
      particles.gasBurst(sx, sy, 0, kPi, 4, speed: 60);
    }
    zombies.add(z);
  }

  // ───────────────────────── campaign director ─────────────────────────
  void _initCampaign() {
    wave = 1;
    bossWave = false;
    final sd = stageDef!;
    bannerT = 3.6;
    bannerBoss = false;
    bannerTitle = sd.kanji;
    bannerSub = sd.name;
    _toast('${campDef!.kanji}  ${campDef!.name}', 'Stage ${cfg.stage + 1}: ${sd.name} — ${sd.sub}', sd.kanji, life: 5);
    hordeTimer = 300 + rng.nextDouble() * 120; // first horde after 5-7 minutes
    if (finalStand) {
      _populateAmbient(small: true);
      _startFinalWave(1);
    } else {
      _populateAmbient();
      _populateLoot();
    }
  }

  void _populateAmbient({bool small = false}) {
    final g = globalStageIndex(cfg.campaign, cfg.stage);
    final total = small ? 90 : math.min(520, 190 + 22 * cfg.stage + 6 * g);
    final sw = scaleWave;
    var spawned = 0;
    var guard = 0;
    while (spawned < total && guard++ < total * 4) {
      final pt = world.randomFreePoint(rng, px: world.spawnX, py: world.spawnY, minDist: small ? 1500 : 1100, r: 24);
      if (world.inSafeRoom(pt.$1, pt.$2)) continue;
      final pack = 1 + rng.nextInt(7);
      for (var k = 0; k < pack && spawned < total; k++) {
        final x = pt.$1 + (rng.nextDouble() - .5) * 280, y = pt.$2 + (rng.nextDouble() - .5) * 280;
        if (world.circleBlocked(x, y, 26) || !world.reachableFromCenter(x, y) || world.inSafeRoom(x, y)) continue;
        _spawnZombie(_pickZombie(sw), x: x, y: y, dormant: true);
        spawned++;
      }
    }
    // guardians near the safe room
    if (!small && world.hasSafeRoom && g >= 1) {
      final n = g >= 6 ? 2 : 1;
      for (var i = 0; i < n; i++) {
        final bi = kFirstBoss + ((g + i) % 4);
        final x = world.safeX0 - 520 - i * 260, y = world.safeDoorY + (i.isEven ? -170 : 170);
        if (!world.circleBlocked(x, y, 40)) _spawnZombie(bi, x: x, y: y, dormant: true);
      }
    }
  }

  void _populateLoot() {
    final g = globalStageIndex(cfg.campaign, cfg.stage);
    Pickup add(int kind, int value) {
      final pt = world.randomFreePoint(rng, px: world.spawnX, py: world.spawnY, minDist: 500, r: 20);
      final k = Pickup(kind, pt.$1, pt.$2, value, 1e7, rng.nextDouble() * 6);
      pickups.add(k);
      return k;
    }

    for (var i = 0; i < 70; i++) {
      add(0, 4 + g ~/ 2 + rng.nextInt(4));
    }
    for (var i = 0; i < 14; i++) {
      add(1, 25);
    }
    for (var i = 0; i < 6; i++) {
      add(2 + rng.nextInt(4), 0);
    }
    for (var i = 0; i < 3; i++) {
      add(6, 0);
    }
  }

  void _startFinalWave(int n) {
    wave = n;
    waveKilled = 0;
    waveTime = 0;
    damagedThisWave = false;
    final count = ((55 + n * 40) * diff.count).round();
    _fillQueue(count, bosses: n == 3 ? 2 : (n == 2 ? 1 : 0));
    bossWave = n >= 2;
    bannerT = 3.4;
    bannerBoss = bossWave;
    bannerTitle = n == 3 ? '最終波' : '第$n波';
    bannerSub = n == 3 ? 'FINAL WAVE 3 / 3' : 'WAVE $n / 3';
    _spawnT = 2.0;
    _sfx(bossWave ? 'boss' : 'horde_siren', gap: 0.2);
  }

  void _startHorde() {
    hordeActive = true;
    hordeWarnT = 4.0;
    hordeClock = 0;
    bannerT = 3.4;
    bannerBoss = true;
    bannerTitle = '屍 の 群 れ';
    bannerSub = 'HORDE INCOMING';
    _toast('Horde incoming!', 'Hold your ground — they come from every side.', '群', life: 5);
    _sfx('horde_siren', gap: 0.5);
  }

  void _releaseHorde() {
    final g = globalStageIndex(cfg.campaign, cfg.stage);
    final size = ((38 + 8 * g) * diff.count).round().clamp(36, 280);
    _fillQueue(size, bosses: (hordesSurvived % 3 == 2 && g >= 2) ? 1 : 0);
    _spawnT = 0;
  }

  bool _hordeAlive() {
    for (final z in zombies) {
      if (!z.dead && z.horde) return true;
    }
    return false;
  }

  void _updateCampaign(double dt) {
    if (stageDone) return;
    if (!finalStand) {
      if (!hordeActive) {
        hordeTimer -= dt;
        if (hordeTimer <= 0) _startHorde();
      } else {
        hordeClock += dt;
        if (hordeWarnT > 0) {
          hordeWarnT -= dt;
          if (hordeWarnT <= 0) _releaseHorde();
        } else if (_queue.isEmpty && (!_hordeAlive() || hordeClock > 150)) {
          hordeActive = false;
          hordesSurvived++;
          hordeTimer = 300 + rng.nextDouble() * 120;
          _ach('horde1');
          final bonus = ((20 + 6 * globalStageIndex(cfg.campaign, cfg.stage)) * player.coinMul * diff.coin).round();
          coins += bonus;
          coinsCollected += bonus;
          _toast('Horde survived!', '+$bonus coins', '勝');
          _sfx('wave_clear', gap: 0.3);
        }
      }
      // reach the safe room together
      if (world.hasSafeRoom && world.inSafeRoom(player.x, player.y)) {
        var allIn = true;
        for (final a in allies) {
          if (!a.downed && !world.inSafeRoom(a.x, a.y)) allIn = false;
        }
        if (allIn) {
          roomTimer += dt;
          _allyPullT = 0;
        } else {
          roomTimer = math.max(0, roomTimer - dt);
          _allyPullT += dt;
          if (_allyPullT > 4) {
            _allyPullT = 0;
            for (final a in allies) {
              if (!a.downed && !world.inSafeRoom(a.x, a.y)) {
                a.x = clampD(player.x + (rng.nextDouble() - .5) * 160, world.safeX0 + 40, world.safeX1 - 40);
                a.y = clampD(player.y + (rng.nextDouble() - .5) * 160, world.safeY0 + 40, world.safeY1 - 40);
                particles.petalBurst(a.x, a.y, 8, 0xFFFFC2D1);
              }
            }
          }
        }
        if (roomTimer >= roomHold) _stageComplete();
      } else {
        roomTimer = 0;
        _allyPullT = 0;
      }
    }
  }

  /// Distance to the safe room door for the HUD compass.
  double get safeRoomDistance => world.hasSafeRoom ? distD(player.x, player.y, world.safeCx, world.safeCy) : 0;

  void _stageComplete() {
    if (stageDone) return;
    stageDone = true;
    final c = cfg.campaign, s = cfg.stage;
    for (final a in allies) {
      if (a.downed) _reviveAlly(a);
      a.hp = math.min(a.maxHp, a.hp + a.maxHp * 0.4);
    }
    player.hp = math.min(player.maxHp, player.hp + player.maxHp * 0.4);
    bullets.clear();
    clouds.clear();
    fires.clear();
    final fin = finalStand;
    final g = globalStageIndex(c, s);
    final honor = (((g + 1) * 12 + kills * 0.1) * diff.honor * (fin ? 2 : 1)).round();
    save.honor += honor;
    save.totalKills += kills;
    if (s + 1 > save.campCleared[c]) save.campCleared[c] = s + 1;
    if (fin) {
      save.runs++;
      _ach('camp1');
      var all = true;
      for (var i = 0; i < kCampaigns.length; i++) {
        if (!save.campaignDone(i)) all = false;
      }
      if (all) _ach('camp_all');
    }
    summary = RunSummary(s + 1, kills, score, honor, coinsCollected, false);
    phase = fin ? Phase.victory : Phase.stageClear;
    needsSave = true;
    _sfx(fin ? 'victory' : 'stage_clear', gap: 0.5);
  }

  void requestNextStage() {
    if (stageDone && phase == Phase.stageClear) nextStageRequested = true;
  }

  /// From the stage-clear card: open the supply shop before the next stage.
  void openStageShop() {
    if (phase == Phase.stageClear) {
      phase = Phase.shop;
      _sfx('click');
    }
  }

  void _waveClear() {
    if (finalStand && wave >= 3) {
      _stageComplete();
      return;
    }
    final bonus = ((10 + scaleWave * 5) * player.coinMul * diff.coin).round();
    coins += bonus;
    coinsCollected += bonus;
    if (coinsCollected >= 500) _ach('rich');
    if (!damagedThisWave && wave >= 5) _ach('untouched');
    player.hp = math.min(player.maxHp, player.hp + player.maxHp * 0.25);
    for (final a in allies) {
      if (!a.downed) a.hp = math.min(a.maxHp, a.hp + a.maxHp * 0.35);
    }
    bullets.clear();
    clouds.clear();
    fires.clear();
    _toast('Wave $wave cleared', '+$bonus coins', '勝');
    _sfx('wave_clear', gap: 0.2);
    phase = Phase.shop;
    needsSave = true;
  }

  void nextWave() {
    if (phase != Phase.shop) return;
    if (isCampaign && stageDone) {
      nextStageRequested = true;
      _sfx('click');
      return;
    }
    phase = Phase.playing;
    if (finalStand) {
      _startFinalWave(wave + 1);
    } else {
      startWave(wave + 1);
    }
    _sfx('click');
  }

  // ───────────────────────── XP / upgrades ─────────────────────────
  void _gainXp(double v) {
    xp += (v * player.xpMul).round();
    while (xp >= xpNeed) {
      xp -= xpNeed;
      level++;
      pendingLevel++;
    }
  }

  void _openLevelUp() {
    final opts = [for (final u in kUpgrades) if ((stacks[u.id] ?? 0) < u.max) u.id]..shuffle(rng);
    upgradeChoices = opts.take(3).toList();
    if (upgradeChoices.isEmpty) {
      pendingLevel = 0;
      return;
    }
    phase = Phase.levelUp;
    _sfx('levelup', gap: 0.2);
  }

  void chooseUpgrade(int slot) {
    if (phase != Phase.levelUp || slot < 0 || slot >= upgradeChoices.length) return;
    final id = upgradeChoices[slot];
    stacks[id] = (stacks[id] ?? 0) + 1;
    final p = player;
    switch (id) {
      case 'dmg':
        p.dmgMul += 0.15;
        break;
      case 'rate':
        p.rateMul += 0.12;
        break;
      case 'hp':
        p.maxHp += 25;
        p.hp = math.min(p.maxHp, p.hp + 25);
        break;
      case 'speed':
        p.speedMul += 0.08;
        break;
      case 'reload':
        p.reloadMul *= 0.85;
        break;
      case 'pierce':
        p.pierceBonus += 1;
        break;
      case 'crit':
        p.critChance += 0.08;
        break;
      case 'regen':
        p.regen += 1;
        break;
      case 'magnet':
        p.magnet += 60;
        break;
      case 'coin':
        p.coinMul += 0.15;
        break;
      case 'ally':
        p.allyMul += 0.15;
        for (final a in allies) {
          a.maxHp *= 1.15;
          if (!a.downed) a.hp = math.min(a.maxHp, a.hp + a.maxHp * 0.15);
        }
        break;
      case 'armor':
        p.armor = math.min(0.6, p.armor + 0.06);
        break;
    }
    particles.petalBurst(p.x, p.y, 14, 0xFFFFC2D1);
    _sfx('buy', gap: 0.05);
    pendingLevel--;
    if (pendingLevel > 0) {
      _openLevelUp();
    } else {
      phase = Phase.playing;
    }
  }

  // ───────────────────────── shop ─────────────────────────
  int priceOf(String id) {
    for (final s in kShopItems) {
      if (s.id == id) return (s.cost * (1 + 0.35 * (bought[id] ?? 0))).round();
    }
    return 999999;
  }

  bool canBuy(String id) {
    ShopItem? item;
    for (final s in kShopItems) {
      if (s.id == id) item = s;
    }
    if (item == null) return false;
    if (item.max > 0 && (bought[id] ?? 0) >= item.max) return false;
    if (coins < priceOf(id)) return false;
    if (id == 'heal' && player.hp >= player.maxHp - 0.5) return false;
    if (id == 'revive' && !allies.any((a) => a.downed)) return false;
    return true;
  }

  bool buy(String id) {
    if (phase != Phase.shop || !canBuy(id)) return false;
    final price = priceOf(id);
    final p = player;
    switch (id) {
      case 'heal':
        p.hp = p.maxHp;
        break;
      case 'maxhp':
        p.maxHp += 25;
        p.hp += 25;
        break;
      case 'tonic':
        p.dmgMul += 0.08;
        break;
      case 'revive':
        for (final a in allies) {
          if (a.downed) _reviveAlly(a);
        }
        break;
      case 'charm':
        p.charms++;
        break;
      case 'allyhp':
        allyHpMul *= 1.2;
        for (final a in allies) {
          a.maxHp *= 1.2;
          if (!a.downed) a.hp = math.min(a.maxHp, a.hp + a.maxHp * 0.2);
        }
        break;
    }
    coins -= price;
    bought[id] = (bought[id] ?? 0) + 1;
    _sfx('buy', gap: 0.05);
    return true;
  }

  bool ownsWeapon(int wi) => player.weapons.contains(wi);

  bool buyWeapon(int wi) {
    if (phase != Phase.shop || ownsWeapon(wi) || coins < kWeapons[wi].cost) return false;
    coins -= kWeapons[wi].cost;
    _giveWeapon(wi);
    _sfx('buy', gap: 0.05);
    return true;
  }

  void _giveWeapon(int wi) {
    final p = player;
    p.weapons.add(wi);
    p.mag[wi] = kWeapons[wi].mag;
    p.cur = p.weapons.length - 1;
    p.reloadT = 0;
    if (p.weapons.length >= 5) _ach('arsenal');
  }

  void selectWeapon(int slot) {
    if (slot < 0 || slot >= player.weapons.length || slot == player.cur) return;
    player.cur = slot;
    player.reloadT = 0;
    _sfx('click', gap: 0.05);
  }

  void cycleWeapon(int dir) {
    final n = player.weapons.length;
    if (n < 2) return;
    selectWeapon((player.cur + dir + n) % n);
  }

  // ───────────────────────── ping ─────────────────────────
  void setPing(double x, double y) {
    pingX = clampD(x, 60, world.w - 60);
    pingY = clampD(y, 60, world.h - 60);
    pingT = 10;
    world.navPing.build(pingX, pingY, force: true);
    particles.add(3, pingX, pingY, 0, 0, 0.8, 10, 70, 0xFFFFE08A, 0x00FFB050);
    _sfx('ping', x: pingX, y: pingY, gap: 0.2);
  }

  void togglePause() {
    if (phase == Phase.playing) {
      phase = Phase.paused;
    } else if (phase == Phase.paused) {
      phase = Phase.playing;
    }
  }

  // ───────────────────────── main update ─────────────────────────
  void update(double dt) {
    if (phase == Phase.paused) return;
    dt = math.min(dt, 0.05);
    clock += dt;
    particles.update(dt);
    for (var i = floats.length - 1; i >= 0; i--) {
      final f = floats[i];
      f.life -= dt;
      f.y -= 38 * dt;
      if (f.life <= 0) floats.removeAt(i);
    }
    for (var i = toasts.length - 1; i >= 0; i--) {
      toasts[i].life -= dt;
      if (toasts[i].life <= 0) toasts.removeAt(i);
    }
    if (bannerT > 0) bannerT -= dt;
    hurtFlash = math.max(0, hurtFlash - dt * 2.5);
    shake = math.max(0, shake - dt * 2.2);
    shakeX = (rng.nextDouble() - .5) * 18 * shake * shake;
    shakeY = (rng.nextDouble() - .5) * 18 * shake * shake;
    camX = lerpD(camX, player.x, math.min(1, dt * 7));
    camY = lerpD(camY, player.y, math.min(1, dt * 7));
    if (phase != Phase.playing) return;

    time += dt;
    waveTime += dt;
    if (pendingLevel > 0) {
      _openLevelUp();
      if (phase != Phase.playing) return;
    }
    if (pingT > 0) pingT -= dt;
    world.navPlayer.build(player.x, player.y);

    _buildZGrid();
    if (isCampaign) _updateCampaign(dt);
    _updateWaveSpawns(dt);
    _updatePlayer(dt);
    if (phase != Phase.playing) return;
    _updateAllies(dt);
    for (var i = 0; i < zombies.length; i++) {
      final z = zombies[i];
      if (!z.dead && z.active) _updateZombie(z, dt);
    }
    _updateBullets(dt);
    _updateClouds(dt);
    _updateFires(dt);
    _updatePickups(dt);
    zombies.removeWhere((z) => z.dead);

    if (phase == Phase.playing && !stageDone && _queue.isEmpty && !_hordeAlive() && (!isCampaign || finalStand)) _waveClear();
  }

  void _buildZGrid() {
    for (final l in _zg) {
      l.clear();
    }
    _hordeCount = 0;
    const activeR2 = 1600.0 * 1600.0;
    for (final z in zombies) {
      if (z.dead) continue;
      if (z.horde) _hordeCount++;
      z.active = z.horde || dist2(z.x, z.y, player.x, player.y) < activeR2;
      if (!z.active) continue;
      final cx = (z.x / zcell).floor().clamp(0, _zcols - 1), cy = (z.y / zcell).floor().clamp(0, _zrows - 1);
      _zg[cy * _zcols + cx].add(z);
    }
  }

  int _hordeCount = 0;

  /// Wakes sleeping zombies near a noise (gunfire, explosions).
  void _noise(double x, double y, double r) {
    final r2 = r * r;
    for (final z in zombies) {
      if (!z.dead && !z.awake && dist2(z.x, z.y, x, y) < r2) z.awake = true;
    }
  }

  double _stragglerT = 0;

  void _updateWaveSpawns(double dt) {
    // Safety net: long after the last spawn, pull far-away stragglers closer so a wave can never stall.
    _stragglerT -= dt;
    if (_stragglerT <= 0) {
      _stragglerT = 5;
      if (_queue.isEmpty && waveTime > 50) {
        for (final z in zombies) {
          if (!z.dead && z.horde && dist2(z.x, z.y, player.x, player.y) > 1000 * 1000) {
            final pt = world.randomFreePoint(rng, px: player.x, py: player.y, minDist: 650, maxDist: 850, r: z.r);
            z.x = pt.$1;
            z.y = pt.$2;
            particles.petalBurst(z.x, z.y, 4, 0xFFFFC2D1);
          }
        }
      }
    }
    _spawnT -= dt;
    if (_queue.isNotEmpty && _spawnT <= 0 && _hordeCount < maxZombies) {
      _spawnZombie(_queue.removeLast());
      _spawnT = isCampaign ? 0.09 : math.max(0.07, 0.8 - wave * 0.018) * (diff.count > 1.2 ? 0.85 : 1.0);
    }
  }

  // ───────────────────────── player ─────────────────────────
  void _tickPoison(Fighter f, double dt, {bool isPlayer = false}) {
    if (f.poisonT <= 0) return;
    f.poisonT -= dt;
    if (isPlayer && (player.shieldT > 0 || player.dashT > 0)) return;
    final k = isPlayer ? (1 - player.armor) : 1.0;
    f.hp -= f.poisonDps * dt * k;
    if (rng.nextDouble() < dt * 6) particles.poisonDrip(f.x, f.y);
    if (f.poisonT <= 0) f.poisonDps = 0;
    if (f.hp <= 0) _fighterDown(f);
  }

  void _updatePlayer(double dt) {
    final p = player;
    p.hitFlash = math.max(0, p.hitFlash - dt);
    p.fireCd -= dt;
    p.swingT = math.max(0, p.swingT - dt);
    p.bashCd -= dt;
    p.dashCd -= dt;
    p.iframes -= dt;
    p.rageT = math.max(0, p.rageT - dt);
    p.hasteT = math.max(0, p.hasteT - dt);
    p.shieldT = math.max(0, p.shieldT - dt);
    _tickPoison(p, dt, isPlayer: true);
    if (phase != Phase.playing) return;
    if (p.regen > 0) p.hp = math.min(p.maxHp, p.hp + p.regen * dt);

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
        p.iframes = 0.25;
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
      final sp = 190 * avatar.speed * p.speedMul * (p.hasteT > 0 ? 1.35 : 1.0);
      p.vx = mx * sp;
      p.vy = my * sp;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (len > 0) p.walkT += dt * 9;
    }
    world.resolveCircle(p);

    // reload
    if (input.reloadPressed) {
      input.reloadPressed = false;
      _startReload();
    }
    final w = p.weapon;
    if (p.reloadT > 0) {
      p.reloadT -= dt;
      if (p.reloadT <= 0) {
        p.mag[p.weaponId] = w.mag;
        _sfx('reload_done', gap: 0.1);
      }
    }
    // quick melee strike (works with any weapon)
    final dmgScale = avatar.dmg * p.dmgMul * (p.rageT > 0 ? 1.7 : 1.0);
    if (input.bashPressed) {
      input.bashPressed = false;
      if (p.bashCd <= 0 && !w.isMelee) {
        p.bashCd = 0.55;
        _meleeSwing(p, 74, 1.7, 26 * dmgScale, p.face, p.critChance, true, knock: 260, color: 0xFFFFE3EA);
      }
    }
    // fire
    if (input.fire && p.fireCd <= 0 && p.reloadT <= 0) {
      if (!w.infiniteAmmo && (p.mag[p.weaponId] ?? 0) <= 0) {
        _startReload();
      } else {
        if (!w.infiniteAmmo) p.mag[p.weaponId] = (p.mag[p.weaponId] ?? 0) - 1;
        _fire(p, w, p.face, player: true, dmgScale: dmgScale, pierceBonus: p.pierceBonus, crit: p.critChance, tx: aimX, ty: aimY, wid: p.weaponId);
        p.fireCd = 1 / (w.rate * avatar.rate * p.rateMul * (p.hasteT > 0 ? 1.25 : 1.0));
        if (!w.infiniteAmmo && (p.mag[p.weaponId] ?? 0) <= 0) _startReload();
      }
    }
    // revive downed allies by holding interact nearby
    Ally? target;
    for (final a in allies) {
      if (a.downed && dist2(a.x, a.y, p.x, p.y) < 90 * 90) target = a;
    }
    for (final a in allies) {
      if (!a.downed) continue;
      if (identical(a, target) && input.interact) {
        a.reviveProg += dt / 2.5;
        if (rng.nextDouble() < dt * 10) particles.heal(a.x, a.y);
        if (a.reviveProg >= 1) {
          _reviveAlly(a);
          _ach('healer');
        }
      } else {
        a.reviveProg = math.max(0, a.reviveProg - dt * 0.8);
      }
    }
  }

  void _startReload() {
    final p = player;
    if (p.reloadT > 0 || p.weapon.infiniteAmmo) return;
    if ((p.mag[p.weaponId] ?? 0) >= p.weapon.mag) return;
    p.reloadT = p.weapon.reload * p.reloadMul;
    _sfx('reload', gap: 0.2);
  }

  void _reviveAlly(Ally a) {
    a.downed = false;
    a.hp = a.maxHp * 0.6;
    a.reviveProg = 0;
    a.poisonT = 0;
    particles.heal(a.x, a.y);
    particles.petalBurst(a.x, a.y, 14, 0xFFFFC2D1);
    _sfx('revive', x: a.x, y: a.y, gap: 0.1);
    _text(a.x, a.y - 24, 'REVIVED', 0xFF9CFFB0, size: 16, life: 1.2);
  }

  void _fighterDown(Fighter f) {
    if (f is Player) {
      if (f.charms > 0) {
        f.charms--;
        f.hp = f.maxHp * 0.6;
        f.shieldT = 3;
        f.poisonT = 0;
        _explode(f.x, f.y, 230, zDmg: 160 + scaleWave * 20.0, sDmg: 0, byPlayer: false);
        _text(f.x, f.y - 30, 'KITSUNE CHARM!', 0xFFFFE08A, size: 20, life: 1.6);
        _sfx('revive', gap: 0.1);
      } else {
        f.hp = 0;
        _gameOver();
      }
    } else if (f is Ally) {
      if (f.downed) return;
      f.hp = 0;
      f.downed = true;
      f.reviveProg = 0;
      f.target = null;
      _sfx('ally_down', x: f.x, y: f.y, gap: 0.1);
      _text(f.x, f.y - 24, 'DOWN!', 0xFFFF6A6A, size: 16, life: 1.2);
    }
  }

  void _gameOver() {
    if (phase == Phase.gameOver) return;
    phase = Phase.gameOver;
    final honor = isCampaign
        ? (((globalStageIndex(cfg.campaign, cfg.stage) + 1) * 4 + kills * 0.1) * diff.honor).round()
        : ((wave * 6 + kills * 0.12) * diff.honor).round();
    final newBest = !isCampaign && wave > prevBest;
    summary = RunSummary(isCampaign ? cfg.stage + 1 : wave, kills, score, honor, coinsCollected, newBest);
    save.honor += honor;
    save.totalKills += kills;
    save.runs++;
    if (save.runs >= 10) _ach('veteran');
    needsSave = true;
    _sfx('gameover', gap: 0.5);
  }

  /// Ends the run from the pause menu (counts as a finished run).
  void abandon() {
    if (phase == Phase.gameOver) return;
    phase = Phase.playing;
    _gameOver();
  }

  // ───────────────────────── shooting ─────────────────────────
  void _fire(Fighter f, WeaponDef w, double ang,
      {required bool player, required double dmgScale, int pierceBonus = 0, double crit = 0, double? tx, double? ty, int wid = -1}) {
    if (w.isMelee) {
      f.swingDir = -f.swingDir;
      _meleeSwing(f, w.reach, w.arc, w.damage * dmgScale, ang, crit, player, knock: w.damage > 100 ? 330 : 170, color: w.color);
      return;
    }
    if (clock - _lastNoise > 0.3) {
      _lastNoise = clock;
      _noise(f.x, f.y, w.isFlame ? 520 : 900);
    }
    final mx = f.x + math.cos(ang) * 24, my = f.y + math.sin(ang) * 24;
    final free = world.hitStatic(mx, my) == -1;
    final sx = free ? mx : f.x, sy = free ? my : f.y;
    if (w.isLob) {
      final dx = (tx ?? f.x + math.cos(ang) * w.range) - f.x, dy = (ty ?? f.y + math.sin(ang) * w.range) - f.y;
      var dist = math.sqrt(dx * dx + dy * dy).clamp(90.0, w.range).toDouble();
      final a = ang + (rng.nextDouble() * 2 - 1) * w.spread;
      dist *= 0.96 + rng.nextDouble() * 0.08;
      final life = dist / w.speed;
      final b = Bullet(f.x + math.cos(ang) * 18, f.y + math.sin(ang) * 18, math.cos(a) * w.speed, math.sin(a) * w.speed, w.damage * dmgScale, life, 0,
          w.blast, false, w.style, w.color, w.size, false, player);
      b
        ..lob = true
        ..fuse = w.fuse
        ..weaponId = wid;
      bullets.add(b);
      _sfx('shoot_${w.sfx}', x: f.x, y: f.y, gap: 0.08, vol: player ? 1 : 0.6);
      return;
    }
    for (var i = 0; i < w.pellets; i++) {
      final a = ang + (rng.nextDouble() * 2 - 1) * w.spread;
      final isCrit = rng.nextDouble() < crit;
      final dmg = w.damage * dmgScale * (isCrit ? 2 : 1);
      final spd = w.speed * (w.pellets > 1 || w.isFlame ? 0.9 + rng.nextDouble() * 0.2 : 1.0);
      final b = Bullet(sx, sy, math.cos(a) * spd, math.sin(a) * spd, dmg, w.range / spd, w.pierce + pierceBonus, w.blast, false, w.style,
          w.color, w.size, isCrit, player);
      b.weaponId = wid;
      if (w.isFlame) b.burn = w.burn * dmgScale;
      if (w.style == 7) {
        b.accel = 1.8;
        b.maxSpeed = w.speed * 2.4;
      }
      bullets.add(b);
    }
    if (w.isFlame) {
      particles.fire(sx, sy, spread: 6);
    } else {
      particles.muzzle(sx, sy, ang, w.color);
    }
    _sfx('shoot_${w.sfx}', x: f.x, y: f.y, gap: w.isFlame ? 0.32 : (player ? 0.03 : 0.06), vol: player ? 1 : 0.6);
  }

  /// Melee arc attack: damages every zombie inside the cone, knocks them back and swats away spit.
  void _meleeSwing(Fighter f, double reach, double arc, double dmg, double ang, double crit, bool player,
      {double knock = 200, int color = 0xFFE8EEF4}) {
    f.swingT = 0.22;
    particles.slash(f.x, f.y, ang, reach, color);
    _sfx('shoot_melee', x: f.x, y: f.y, gap: 0.05, vol: player ? 1 : 0.6);
    if (clock - _lastNoise > 0.3) {
      _lastNoise = clock;
      _noise(f.x, f.y, 260);
    }
    var hits = 0;
    final r = reach + 40;
    final gx0 = ((f.x - r) / zcell).floor().clamp(0, _zcols - 1), gx1 = ((f.x + r) / zcell).floor().clamp(0, _zcols - 1);
    final gy0 = ((f.y - r) / zcell).floor().clamp(0, _zrows - 1), gy1 = ((f.y + r) / zcell).floor().clamp(0, _zrows - 1);
    for (var yy = gy0; yy <= gy1; yy++) {
      for (var xx = gx0; xx <= gx1; xx++) {
        for (final z in List<Zombie>.of(_zg[yy * _zcols + xx])) {
          if (z.dead) continue;
          final dx = z.x - f.x, dy = z.y - f.y;
          final d = math.sqrt(dx * dx + dy * dy);
          if (d > reach + z.r) continue;
          final a = math.atan2(dy, dx);
          final slack = d > 1 ? math.atan(z.r / d) : kPi;
          if (angleDiff(ang, a).abs() > arc / 2 + slack) continue;
          final isCrit = rng.nextDouble() < crit;
          _hurtZombie(z, dmg * (isCrit ? 2 : 1), a, crit: isCrit, shownByPlayer: player, src: 1);
          if (!z.dead) {
            final k = (z.d.boss ? knock * 0.2 : knock * (13 / z.r).clamp(0.4, 1.4)) * 2.2;
            z.kbx += math.cos(a) * k;
            z.kby += math.sin(a) * k;
            z.atkCd = math.max(z.atkCd, 0.35);
          }
          hits++;
        }
      }
    }
    for (final b in bullets) {
      if (b.hostile && distD(b.x, b.y, f.x, f.y) < reach + 24 && angleDiff(ang, angleTo(f.x, f.y, b.x, b.y)).abs() < arc / 2 + 0.3) {
        b.life = 0;
        b.hostile = false;
        b.blast = 0;
        particles.impact(b.x, b.y, ang, 0xFF8AD94A);
      }
    }
    for (var i = 0; i < world.obstacles.length; i++) {
      final o = world.obstacles[i];
      if (o.dead || o.d.hp <= 0) continue;
      final d = distD(f.x, f.y, o.x, o.y);
      if (d < reach + o.r && angleDiff(ang, angleTo(f.x, f.y, o.x, o.y)).abs() < arc / 2 + 0.25) _damageObstacle(i, dmg);
    }
    if (hits > 0 && player && dmg > 80) shake = math.max(shake, 0.3);
  }

  void _addFire(double x, double y, double r, double dps) {
    if (fires.length >= 40) return;
    fires.add(FireZone(x, y, r, 3.6, dps));
  }

  void _updateFires(double dt) {
    for (var i = fires.length - 1; i >= 0; i--) {
      final f = fires[i];
      f.ttl -= dt;
      if (f.ttl <= 0) {
        fires.removeAt(i);
        continue;
      }
      if (rng.nextDouble() < dt * 16) particles.fire(f.x, f.y, spread: f.r * 0.8, rise: 60);
      final gx0 = ((f.x - f.r - 40) / zcell).floor().clamp(0, _zcols - 1), gx1 = ((f.x + f.r + 40) / zcell).floor().clamp(0, _zcols - 1);
      final gy0 = ((f.y - f.r - 40) / zcell).floor().clamp(0, _zrows - 1), gy1 = ((f.y + f.r + 40) / zcell).floor().clamp(0, _zrows - 1);
      for (var yy = gy0; yy <= gy1; yy++) {
        for (var xx = gx0; xx <= gx1; xx++) {
          for (final z in _zg[yy * _zcols + xx]) {
            if (z.dead) continue;
            final rr = f.r + z.r;
            if (dist2(z.x, z.y, f.x, f.y) < rr * rr) {
              z.burnT = math.max(z.burnT, 1.4);
              z.burnDps = math.max(z.burnDps, f.dps);
              z.awake = true;
            }
          }
        }
      }
    }
  }

  void _updateBullets(double dt) {
    for (var i = bullets.length - 1; i >= 0; i--) {
      final b = bullets[i];
      b.px = b.x;
      b.py = b.y;
      var dead = false;
      if (b.lob) {
        // lobbed grenades / shells fly over everything and explode where they land
        b.life -= dt;
        if (!b.landed) {
          b.x += b.vx * dt;
          b.y += b.vy * dt;
          if (b.life <= 0) {
            if (b.fuse > 0) {
              b.landed = true;
              b.vx = 0;
              b.vy = 0;
              b.life = b.fuse;
              b.fuse = 0;
              if (world.hitStatic(b.x, b.y) != -1) {
                b.x = b.px;
                b.y = b.py;
              }
              particles.add(3, b.x, b.y, 0, 0, 0.25, 4, 22, 0xFFFFE08A, 0x00FFB050);
            } else {
              _explode(b.x, b.y, b.blast, zDmg: b.dmg, sDmg: 0, byWeapon: true);
              dead = true;
            }
          }
        } else if (b.life <= 0) {
          _explode(b.x, b.y, b.blast, zDmg: b.dmg, sDmg: 0, byWeapon: true);
          dead = true;
        } else if (rng.nextDouble() < dt * 20) {
          particles.add(2, b.x, b.y, (rng.nextDouble() - .5) * 90, (rng.nextDouble() - .5) * 90, 0.15, 8, 1, 0xFFFFE08A, 0x00FFB050, drag: 4, rot: rng.nextDouble() * kTau);
        }
        if (dead) {
          bullets[i] = bullets.last;
          bullets.removeLast();
        }
        continue;
      }
      if (b.accel > 0) {
        final sp0 = math.sqrt(b.vx * b.vx + b.vy * b.vy);
        if (sp0 < b.maxSpeed) {
          final k = 1 + b.accel * dt;
          b.vx *= k;
          b.vy *= k;
        }
      }
      final sp = math.sqrt(b.vx * b.vx + b.vy * b.vy);
      final steps = math.max(1, (sp * dt / 12).ceil());
      final sdx = b.vx * dt / steps, sdy = b.vy * dt / steps;
      for (var s = 0; s < steps && !dead; s++) {
        b.x += sdx;
        b.y += sdy;
        final h = world.hitStatic(b.x, b.y);
        if (h != -1) {
          if (b.hostile) {
            _spawnCloud(b.x, b.y, b.dmg);
          } else if (b.blast > 0) {
            _explode(b.x, b.y, b.blast, zDmg: b.dmg, sDmg: 0, byWeapon: true);
          } else if (b.burn > 0) {
            particles.fire(b.x, b.y, spread: 10);
            _napalmDrop(b);
          } else {
            particles.impact(b.x, b.y, math.atan2(b.vy, b.vx), b.color);
            _sfx('impact', x: b.x, y: b.y, gap: 0.05, vol: 0.5);
          }
          if (h >= 0 && !b.hostile) _damageObstacle(h, b.dmg);
          dead = true;
          break;
        }
        if (b.hostile) {
          final p = player;
          if (dist2(b.x, b.y, p.x, p.y) < (p.r + 6) * (p.r + 6)) {
            _hurtSurvivor(p, b.dmg * 0.5, poison: true);
            _spawnCloud(b.x, b.y, b.dmg);
            dead = true;
            break;
          }
          for (final a in allies) {
            if (!a.downed && dist2(b.x, b.y, a.x, a.y) < (a.r + 6) * (a.r + 6)) {
              _hurtSurvivor(a, b.dmg * 0.5, poison: true);
              _spawnCloud(b.x, b.y, b.dmg);
              dead = true;
              break;
            }
          }
        } else {
          final gx = (b.x / zcell).floor(), gy = (b.y / zcell).floor();
          for (var yy = gy - 1; yy <= gy + 1 && !dead; yy++) {
            if (yy < 0 || yy >= _zrows) continue;
            for (var xx = gx - 1; xx <= gx + 1 && !dead; xx++) {
              if (xx < 0 || xx >= _zcols) continue;
              for (final z in _zg[yy * _zcols + xx]) {
                if (z.dead || b.hit.contains(z.id)) continue;
                final rr = z.r + b.size * 0.5;
                if (dist2(b.x, b.y, z.x, z.y) > rr * rr) continue;
                b.hit.add(z.id);
                final ang = math.atan2(b.vy, b.vx);
                if (b.blast > 0) {
                  _explode(b.x, b.y, b.blast, zDmg: b.dmg, sDmg: 0, byWeapon: true);
                  dead = true;
                  break;
                }
                if (b.burn > 0) {
                  z.burnT = 3.0;
                  z.burnDps = math.max(z.burnDps, b.burn);
                }
                _hurtZombie(z, b.dmg, ang, crit: b.crit, shownByPlayer: b.fromPlayer && b.burn <= 0, src: b.burn > 0 ? 2 : 0);
                if (b.pierce <= 0) {
                  dead = true;
                  break;
                }
                b.pierce--;
              }
            }
          }
        }
      }
      if (!dead) {
        b.life -= dt;
        if (b.life <= 0) {
          dead = true;
          if (b.hostile) {
            _spawnCloud(b.x, b.y, b.dmg);
          } else if (b.blast > 0) {
            _explode(b.x, b.y, b.blast, zDmg: b.dmg, sDmg: 0, byWeapon: true);
          } else if (b.burn > 0) {
            _napalmDrop(b);
          }
        } else if (b.burn > 0) {
          final grow = 1 - b.life / b.maxLife;
          particles.fire(b.x, b.y, spread: 4 + 14 * grow);
        } else if (b.style == 7) {
          particles.smokeTrail(b.x, b.y);
        } else if (rng.nextDouble() < 0.7) {
          if (b.style == 3 || b.style == 9) {
            particles.add(5, b.x, b.y, (rng.nextDouble() - .5) * 30, (rng.nextDouble() - .5) * 30, 0.4, 4, 14, 0x908AD94A, 0x00507F2A, drag: 2);
          } else if (b.style != 2) {
            particles.trail(b.x, b.y, b.color, b.style == 4 ? 6 : 3.5);
          }
        }
      }
      if (dead) {
        bullets[i] = bullets.last;
        bullets.removeLast();
      }
    }
  }

  /// Napalm (flamethrower with a fire radius) leaves burning ground where its spray ends.
  void _napalmDrop(Bullet b) {
    if (b.weaponId < 0) return;
    final w = kWeapons[b.weaponId];
    if (w.isFlame && w.reach > 0 && rng.nextDouble() < 0.28) _addFire(b.x, b.y, w.reach, b.burn);
  }

  void _spawnCloud(double x, double y, double dmg) {
    particles.gasBurst(x, y, 0, kPi, 14, speed: 90);
    _sfx('gas_burst', x: x, y: y, gap: 0.1, vol: 0.7);
    if (clouds.length > 60) return;
    clouds.add(GasCloud(x, y, 70, 4.0, math.max(3, dmg * 0.35)));
  }

  void _updateClouds(double dt) {
    for (var i = clouds.length - 1; i >= 0; i--) {
      final c = clouds[i];
      c.ttl -= dt;
      if (c.ttl <= 0) {
        clouds.removeAt(i);
        continue;
      }
      if (rng.nextDouble() < dt * 9) {
        final a = rng.nextDouble() * kTau, d = rng.nextDouble() * c.r * 0.8;
        particles.add(5, c.x + math.cos(a) * d, c.y + math.sin(a) * d, (rng.nextDouble() - .5) * 20, (rng.nextDouble() - .5) * 20, 0.9, 10, 30,
            0x708AD94A, 0x00507F2A, drag: 1);
      }
      void tox(Fighter f) {
        if (f.downed) return;
        if (dist2(f.x, f.y, c.x, c.y) < (c.r + f.r) * (c.r + f.r)) {
          f.poisonT = math.max(f.poisonT, 0.7);
          f.poisonDps = math.max(f.poisonDps, c.dps);
        }
      }

      tox(player);
      for (final a in allies) {
        tox(a);
      }
    }
  }

  // ───────────────────────── damage ─────────────────────────
  bool _hurtZombie(Zombie z, double dmg, double ang, {bool crit = false, bool shownByPlayer = true, int src = 0}) {
    if (z.dead) return false;
    z.hp -= dmg;
    z.lastSrc = src;
    z.awake = true;
    z.hitFlash = 0.12;
    particles.damage(z.x, z.y, ang);
    _sfx('zhit', x: z.x, y: z.y, gap: 0.06, vol: 0.6);
    if (shownByPlayer || crit) {
      _text(z.x + (rng.nextDouble() - .5) * 14, z.y - z.r - 6, dmg.round().toString(), crit ? 0xFFFFA040 : 0xFFFFFFFF,
          size: crit ? 18 : 13, life: crit ? 0.9 : 0.6);
    }
    if (z.hp <= 0) {
      _killZombie(z);
      return true;
    }
    return false;
  }

  void _killZombie(Zombie z) {
    if (z.dead) return;
    z.dead = true;
    final d = z.d;
    kills++;
    waveKilled++;
    score += d.xp * 10;
    _gainXp(d.xp * (1 + 0.03 * scaleWave));
    particles.death(z.x, z.y, d.body, d.boss);
    _sfx(d.boss ? 'boss_die' : 'zdie', x: z.x, y: z.y, gap: 0.05, vol: d.boss ? 1 : 0.7);
    _drop(z);
    if (z.lastSrc == 1) {
      meleeKillsRun++;
      save.meleeKills++;
      if (save.meleeKills >= 100) _ach('swordsman');
    } else if (z.lastSrc == 2) {
      burnKillsRun++;
      save.burnKills++;
      if (save.burnKills >= 50) _ach('pyro');
    }
    final total = save.totalKills + kills;
    if (kills == 1) _ach('first_blood');
    if (total >= 100) _ach('slayer100');
    if (total >= 1000) _ach('slayer1000');
    if (d.ab == Ability.explode) {
      _explode(z.x, z.y, 95, zDmg: 60 + scaleWave * 6.0, sDmg: z.dmg * 1.5, byPlayer: false);
    }
    if (d.boss) {
      _ach('boss');
      shake = 1;
      _explode(z.x, z.y, 160, zDmg: 0, sDmg: 0, byPlayer: false);
      _toast('${d.name} falls!', '+${d.xp * 10} score', d.kanji);
    }
  }

  void _drop(Zombie z) {
    final d = z.d;
    final r = rng.nextDouble();
    if (d.boss) {
      pickups.add(Pickup(6, z.x, z.y, 0, 40, 0));
      pickups.add(Pickup(1, z.x + 24, z.y, 60, 40, 1));
      for (var i = 0; i < 8; i++) {
        pickups.add(Pickup(0, z.x + (rng.nextDouble() - .5) * 90, z.y + (rng.nextDouble() - .5) * 90, 12 + scaleWave.round(), 40, i * .7));
      }
      return;
    }
    if (r < 0.55) {
      pickups.add(Pickup(0, z.x, z.y, math.max(1, (d.xp * 0.4).round()), 22, rng.nextDouble() * 6));
    } else if (r < 0.585) {
      pickups.add(Pickup(1, z.x, z.y, 25, 20, 0));
    } else if (r < 0.61) {
      pickups.add(Pickup(2 + rng.nextInt(4), z.x, z.y, 0, 20, 0));
    } else if (r < 0.616) {
      pickups.add(Pickup(6, z.x, z.y, 0, 25, 0));
    }
    if (pickups.length > 260) pickups.removeRange(0, pickups.length - 260);
  }

  void _hurtSurvivor(Fighter f, double dmg, {bool poison = false}) {
    if (f.downed) return;
    if (f is Player) {
      if (f.shieldT > 0 || f.iframes > 0 || f.dashT > 0) return;
      dmg *= (1 - f.armor);
      f.hitFlash = 0.2;
      damagedThisWave = true;
      shake = math.max(shake, 0.45);
      hurtFlash = 1;
      _sfx('hurt', gap: 0.12);
    } else {
      f.hitFlash = 0.15;
    }
    f.hp -= dmg;
    _text(f.x, f.y - 22, dmg.round().toString(), 0xFFFF6A6A, size: 14, life: 0.7);
    if (poison) {
      f.poisonT = math.max(f.poisonT, 2.0);
      f.poisonDps = math.max(f.poisonDps, dmg * 0.25);
    }
    if (f.hp <= 0) _fighterDown(f);
  }

  void _damageObstacle(int i, double dmg) {
    final o = world.obstacles[i];
    if (o.dead || o.d.hp <= 0) return;
    o.hp -= dmg;
    if (o.hp <= 0) _breakObstacle(i);
  }

  void _breakObstacle(int i) {
    final o = world.obstacles[i];
    if (o.dead) return;
    world.destroyObstacle(i);
    particles.petalBurst(o.x, o.y, 8, o.d.c1);
    for (var k = 0; k < 8; k++) {
      final a = rng.nextDouble() * kTau, s = 60 + rng.nextDouble() * 200;
      particles.add(2, o.x, o.y, math.cos(a) * s, math.sin(a) * s, 0.3, 10, 1, o.d.c1, 0x00FFFFFF, drag: 4, rot: a);
    }
    _sfx('break', x: o.x, y: o.y, gap: 0.05);
    if (o.d.explosive) {
      _blasts.add([o.x, o.y, 120, 110 + scaleWave * 12.0, 22]);
      _flushBlasts();
    } else if (rng.nextDouble() < 0.6) {
      pickups.add(Pickup(0, o.x, o.y, 3 + scaleWave ~/ 3, 22, 0));
    }
  }

  void _explode(double x, double y, double radius, {double zDmg = 0, double sDmg = 0, bool byPlayer = true, bool byWeapon = false}) {
    _explodeNow(x, y, radius, zDmg, sDmg, byPlayer, byWeapon);
    _flushBlasts();
  }

  void _flushBlasts() {
    if (_flushing) return;
    _flushing = true;
    var n = 0;
    while (_blasts.isNotEmpty && n++ < 30) {
      final b = _blasts.removeAt(0);
      _explodeNow(b[0], b[1], b[2], b[3], b[4], true);
    }
    _blasts.clear();
    _flushing = false;
  }

  void _explodeNow(double x, double y, double radius, double zDmg, double sDmg, bool byPlayer, [bool byWeapon = false]) {
    particles.explosion(x, y, radius);
    _sfx('explosion', x: x, y: y, gap: 0.04);
    _noise(x, y, 900);
    shake = math.max(shake, math.min(1.0, radius / 140));
    var killed = 0;
    if (zDmg > 0) {
      for (var i = 0; i < zombies.length; i++) {
        final z = zombies[i];
        if (z.dead) continue;
        final d = distD(x, y, z.x, z.y);
        if (d < radius + z.r) {
          final fall = 1 - 0.5 * d / (radius + z.r);
          if (_hurtZombie(z, zDmg * fall, math.atan2(z.y - y, z.x - x), shownByPlayer: true, src: 3)) killed++;
          if (!z.dead) {
            final a = math.atan2(z.y - y, z.x - x);
            final k = z.d.boss ? 60.0 : 380.0 * fall;
            z.kbx += math.cos(a) * k;
            z.kby += math.sin(a) * k;
          }
        }
      }
    }
    if (sDmg > 0) {
      final all = <Fighter>[player, ...allies];
      for (final f in all) {
        final d = distD(x, y, f.x, f.y);
        if (!f.downed && d < radius + f.r) _hurtSurvivor(f, sDmg * (1 - 0.5 * d / (radius + f.r)));
      }
    }
    final dmgObs = zDmg > 0 ? zDmg : sDmg;
    if (dmgObs > 0) {
      for (var i = 0; i < world.obstacles.length; i++) {
        final o = world.obstacles[i];
        if (o.dead || o.d.hp <= 0) continue;
        if (distD(x, y, o.x, o.y) < radius + o.r) {
          o.hp -= dmgObs;
          if (o.hp <= 0) _breakObstacleQueued(i);
        }
      }
    }
    if (killed >= 10 && byPlayer) _ach('demolition');
    if (killed >= 5 && byPlayer && byWeapon) _ach('grenadier');
  }

  void _breakObstacleQueued(int i) {
    final o = world.obstacles[i];
    if (o.dead) return;
    world.destroyObstacle(i);
    particles.petalBurst(o.x, o.y, 6, o.d.c1);
    _sfx('break', x: o.x, y: o.y, gap: 0.05);
    if (o.d.explosive) _blasts.add([o.x, o.y, 120, 110 + scaleWave * 12.0, 22]);
  }

  // ───────────────────────── zombies ─────────────────────────
  void _updateZombie(Zombie z, double dt) {
    final d = z.d;
    z.hitFlash = math.max(0, z.hitFlash - dt);
    z.atkCd -= dt;
    z.abCd -= dt;
    z.swing = math.max(0, z.swing - dt * 4);
    z.slowT -= dt;
    if (z.spawnT > 0) {
      z.spawnT -= dt;
      return;
    }
    // burning damage over time
    if (z.burnT > 0) {
      z.burnT -= dt;
      z.hp -= z.burnDps * dt;
      z.burnTick -= dt;
      if (rng.nextDouble() < dt * 14) particles.fire(z.x, z.y, spread: z.r, rise: 50);
      if (z.burnTick <= 0) {
        z.burnTick = 0.5;
        if (z.burnDps > 0) _text(z.x, z.y - z.r - 8, (z.burnDps * 0.5).round().toString(), 0xFFFF9A3A, size: 12, life: 0.5);
      }
      if (z.hp <= 0) {
        z.lastSrc = 2;
        _killZombie(z);
        return;
      }
      if (z.burnT <= 0) z.burnDps = 0;
    }
    // knockback from melee hits and blasts
    if (z.kbx.abs() > 1 || z.kby.abs() > 1) {
      z.x += z.kbx * dt;
      z.y += z.kby * dt;
      final k = math.max(0.0, 1 - 6 * dt);
      z.kbx *= k;
      z.kby *= k;
      world.resolveCircle(z);
    }
    // sleeping zombies shuffle in place until a survivor comes close or noise wakes them
    if (!z.awake) {
      final wakeR = d.boss ? 800.0 : 520.0;
      var wake = dist2(z.x, z.y, player.x, player.y) < wakeR * wakeR;
      if (!wake) {
        for (final a in allies) {
          if (!a.downed && dist2(z.x, z.y, a.x, a.y) < wakeR * wakeR) wake = true;
        }
      }
      if (wake) {
        z.awake = true;
        z.abCd = 1 + rng.nextDouble() * 2;
      } else {
        z.idleT -= dt;
        if (z.idleT <= 0) {
          z.idleT = 1 + rng.nextDouble() * 2.5;
          z.idleAng = rng.nextDouble() * kTau;
        }
        z.x += math.cos(z.idleAng) * z.speed * 0.12 * dt;
        z.y += math.sin(z.idleAng) * z.speed * 0.12 * dt;
        world.resolveCircle(z);
        z.face = z.idleAng;
        z.walkT += dt * 0.5;
        return;
      }
    }
    Fighter? tgt;
    var best = double.infinity;
    if (!player.downed) {
      best = dist2(z.x, z.y, player.x, player.y);
      tgt = player;
    }
    for (final a in allies) {
      if (a.downed) continue;
      final d2 = dist2(z.x, z.y, a.x, a.y);
      if (d2 < best) {
        best = d2;
        tgt = a;
      }
    }
    if (tgt == null) return;
    final tx = tgt.x, ty = tgt.y;
    final dist = math.sqrt(best);
    final dir = math.atan2(ty - z.y, tx - z.x);

    z.losT -= dt;
    if (z.losT <= 0) {
      z.losT = 0.25 + rng.nextDouble() * 0.15;
      z.hasLos = dist < 900 ? !world.segmentBlocked(z.x, z.y, tx, ty) : false;
    }
    var mvAng = dir;
    if (!z.hasLos) {
      final a = world.navPlayer.dirAt(z.x, z.y);
      if (a != null) mvAng = a;
    }
    // stuck detection → short sideways detour
    z.stuckT += dt;
    if (z.stuckT >= 0.3) {
      if (dist2(z.x, z.y, z.lastX, z.lastY) < math.pow(z.speed * 0.3 * 0.2, 2) && dist > z.r + tgt.r + 20) {
        z.detourT = 0.7;
        z.detourDir = rng.nextBool() ? 1 : -1;
      }
      z.lastX = z.x;
      z.lastY = z.y;
      z.stuckT = 0;
    }
    if (z.detourT > 0) {
      z.detourT -= dt;
      mvAng += z.detourDir * 1.3;
    }

    var sp = z.speed * (z.slowT > 0 ? 0.6 : 1.0);
    // abilities
    switch (d.ab) {
      case Ability.spit:
        if (dist < 230) {
          mvAng = dir + kPi;
          sp *= 0.7;
        } else if (dist < 340 && z.hasLos) {
          sp = 0;
        }
        if (dist < 560 && z.hasLos && z.abCd <= 0) {
          z.abCd = 3.0 + rng.nextDouble() * 1.5;
          z.swing = 1;
          final spd = 330.0;
          bullets.add(Bullet(z.x, z.y, math.cos(dir) * spd, math.sin(dir) * spd, z.dmg * 0.6, clampD(dist / spd, 0.3, 1.8), 0, 0, true,
              9, 0xFF8AD94A, 7, false, false));
          _sfx('spit', x: z.x, y: z.y, gap: 0.1, vol: 0.7);
        }
        break;
      case Ability.charge:
        if (z.chargeT > 0) {
          z.chargeT -= dt;
          sp = 0;
          z.vx = z.chargeDx * z.speed * 4.2;
          z.vy = z.chargeDy * z.speed * 4.2;
        } else if (z.chargeTele > 0) {
          z.chargeTele -= dt;
          sp = 0;
          if (z.chargeTele <= 0) {
            z.chargeT = 0.45;
            z.chargeDx = math.cos(dir);
            z.chargeDy = math.sin(dir);
          }
        } else if (z.abCd <= 0 && z.hasLos && dist > 110 && dist < 420) {
          z.chargeTele = 0.5;
          z.abCd = 3.5 + rng.nextDouble() * 1.5;
          _sfx('charge', x: z.x, y: z.y, gap: 0.15, vol: 0.7);
        }
        break;
      case Ability.summon:
        if (z.abCd <= 0 && zombies.length < maxZombies - 4) {
          z.abCd = 7;
          z.swing = 1;
          for (var i = 0; i < 2; i++) {
            _spawnZombie(0, x: z.x + (i == 0 ? -34 : 34), y: z.y + 10);
          }
          particles.gasRing(z.x, z.y, 90);
          _sfx('spit', x: z.x, y: z.y, gap: 0.2);
        }
        break;
      default:
        break;
    }
    // boss gas shockwave
    if (d.boss) {
      z.ringCd -= dt;
      if (z.ringCd <= 0) {
        z.ringCd = d.ab == Ability.ring ? 7 : 10;
        particles.gasRing(z.x, z.y, 230);
        _sfx('boss_roar', x: z.x, y: z.y, gap: 0.3);
        shake = math.max(shake, 0.5);
        for (final f in <Fighter>[player, ...allies]) {
          if (!f.downed && dist2(f.x, f.y, z.x, z.y) < 240 * 240) _hurtSurvivor(f, z.dmg * 0.7, poison: true);
        }
        if (clouds.length < 60) clouds.add(GasCloud(z.x, z.y, 100, 5, math.max(4, z.dmg * 0.3)));
      }
    }

    if (z.chargeT <= 0) {
      z.vx = math.cos(mvAng) * sp;
      z.vy = math.sin(mvAng) * sp;
    }
    z.x += z.vx * dt;
    z.y += z.vy * dt;
    _separate(z);
    world.resolveCircle(z);
    z.face = dir;
    z.walkT += dt * (0.05 + math.sqrt(z.vx * z.vx + z.vy * z.vy) / 22);

    // melee
    if (dist <= z.r + tgt.r + 6 && z.atkCd <= 0) {
      z.atkCd = 0.9;
      z.swing = 1;
      if (d.ab == Ability.explode) {
        z.hp = 0;
        _killZombie(z);
        return;
      }
      _hurtSurvivor(tgt, z.dmg, poison: true);
      particles.impact(tgt.x, tgt.y, dir, 0xFFFF8A8A);
      _sfx('melee', x: z.x, y: z.y, gap: 0.08, vol: 0.7);
    }
    // ambient bad breath
    z.breathT -= dt;
    if (z.breathT <= 0) {
      z.breathT = 0.5 + rng.nextDouble() * 0.6;
      if (dist2(z.x, z.y, player.x, player.y) < 900 * 900) {
        particles.breath(z.x + math.cos(z.face) * z.r, z.y + math.sin(z.face) * z.r, z.face);
      }
    }
  }

  void _separate(Zombie z) {
    final gx = (z.x / zcell).floor().clamp(0, _zcols - 1), gy = (z.y / zcell).floor().clamp(0, _zrows - 1);
    for (var yy = gy - 1; yy <= gy + 1; yy++) {
      if (yy < 0 || yy >= _zrows) continue;
      for (var xx = gx - 1; xx <= gx + 1; xx++) {
        if (xx < 0 || xx >= _zcols) continue;
        for (final o in _zg[yy * _zcols + xx]) {
          if (identical(o, z) || o.dead) continue;
          final dx = z.x - o.x, dy = z.y - o.y;
          final minD = z.r + o.r;
          final d2 = dx * dx + dy * dy;
          if (d2 >= minD * minD || d2 < 0.01) continue;
          final d = math.sqrt(d2);
          final push = (minD - d) * 0.5;
          z.x += dx / d * push;
          z.y += dy / d * push;
        }
      }
    }
  }

  // ───────────────────────── allies ─────────────────────────
  void _updateAllies(double dt) {
    final pingActive = pingT > 0;
    for (var i = 0; i < allies.length; i++) {
      final a = allies[i];
      a.hitFlash = math.max(0, a.hitFlash - dt);
      a.fireCd -= dt;
      a.swingT = math.max(0, a.swingT - dt);
      a.bashCd -= dt;
      if (a.downed) continue;
      _tickPoison(a, dt);
      if (a.downed) continue;
      a.hp = math.min(a.maxHp, a.hp + 0.6 * dt);

      final w = kWeapons[a.weapon];
      a.retarget -= dt;
      if (a.retarget <= 0) {
        a.retarget = 0.2 + rng.nextDouble() * 0.1;
        Zombie? bestZ;
        var bd = 640.0 * 640.0;
        for (final z in zombies) {
          if (z.dead || z.spawnT > 0 || !z.active) continue;
          final d2 = dist2(a.x, a.y, z.x, z.y);
          if (!z.awake && d2 > 260 * 260) continue; // let sleeping zombies lie
          if (d2 < bd && !world.segmentBlocked(a.x, a.y, z.x, z.y)) {
            bd = d2;
            bestZ = z;
          }
        }
        a.target = bestZ;
      }
      final t = a.target;
      if (t != null && t.dead) a.target = null;

      final tz0 = a.target;
      var chase = false;
      var chaseStop = 50.0;
      if (tz0 != null && !pingActive && distD(tz0.x, tz0.y, player.x, player.y) < 650) {
        if (w.isMelee) {
          chase = true;
          chaseStop = w.reach * 0.55;
        } else if (w.isFlame) {
          chase = true;
          chaseStop = w.range * 0.6;
        }
      }
      double gx, gy;
      if (chase) {
        gx = tz0!.x;
        gy = tz0.y;
      } else if (pingActive) {
        gx = pingX;
        gy = pingY;
      } else {
        final ang = a.slot + time * 0.25;
        gx = player.x + math.cos(ang) * (150 + i * 10);
        gy = player.y + math.sin(ang) * (150 + i * 10);
      }
      var mx = 0.0, my = 0.0;
      final dg = distD(a.x, a.y, gx, gy);
      final stop = chase ? chaseStop : (pingActive ? 60.0 : 50.0);
      if (dg > stop) {
        var ang = angleTo(a.x, a.y, gx, gy);
        if (world.segmentBlocked(a.x, a.y, gx, gy)) {
          final n = (pingActive ? world.navPing : world.navPlayer).dirAt(a.x, a.y);
          if (n != null) ang = n;
        }
        final boost = dg > 250 ? 1.15 : 1.0;
        mx = math.cos(ang) * boost;
        my = math.sin(ang) * boost;
      }
      // keep away from close zombies
      var fx = 0.0, fy = 0.0;
      Zombie? nearZ;
      var nearD2 = 1e12;
      for (final z in zombies) {
        if (z.dead || !z.active) continue;
        final d2 = dist2(a.x, a.y, z.x, z.y);
        if (d2 < 130 * 130 && d2 > 1) {
          final d = math.sqrt(d2);
          fx += (a.x - z.x) / d * (1 - d / 130);
          fy += (a.y - z.y) / d * (1 - d / 130);
          if (d2 < nearD2) {
            nearD2 = d2;
            nearZ = z;
          }
        }
      }
      final fleeK = w.isMelee ? 0.0 : (w.isFlame ? 0.6 : 1.6);
      mx += fx * fleeK;
      my += fy * fleeK;
      if (a.target != null && dg <= stop) {
        a.strafeT -= dt;
        if (a.strafeT <= 0) {
          a.strafeDir = rng.nextBool() ? 1 : -1;
          a.strafeT = 1 + rng.nextDouble() * 1.5;
        }
        final ta = angleTo(a.x, a.y, a.target!.x, a.target!.y);
        mx += math.cos(ta + kPi / 2) * 0.5 * a.strafeDir;
        my += math.sin(ta + kPi / 2) * 0.5 * a.strafeDir;
      }
      final ml = math.sqrt(mx * mx + my * my);
      if (ml > 1.2) {
        mx = mx / ml * 1.2;
        my = my / ml * 1.2;
      }
      final spd = 175 * a.def.speed;
      a.x += mx * spd * dt;
      a.y += my * spd * dt;
      world.resolveCircle(a);
      if (ml > 0.05) a.walkT += dt * 8;

      final tz = a.target;
      if (tz != null) {
        final aimAng = angleTo(a.x, a.y, tz.x, tz.y);
        a.face = aimAng;
        final dT = distD(a.x, a.y, tz.x, tz.y);
        final engage = w.isMelee ? w.reach * 0.95 + tz.r : w.range * 0.9;
        final minR = w.isLob ? 120.0 : 0.0;
        if (a.fireCd <= 0 && dT < engage && dT >= minR) {
          _fire(a, w, aimAng + (rng.nextDouble() - .5) * 0.06,
              player: false, dmgScale: allyPower * a.def.dmg, tx: tz.x, ty: tz.y, wid: a.weapon, crit: 0.05);
          a.fireCd = 1 / (w.rate * 0.7 * a.def.rate);
        }
      } else if (ml > 0.05) {
        a.face = math.atan2(my, mx);
      }
      // allies bash anything that gets too close
      if (nearZ != null && nearD2 < 52 * 52 && a.bashCd <= 0 && !w.isMelee) {
        a.bashCd = 0.7;
        _meleeSwing(a, 62, 1.6, 20 * allyPower * a.def.dmg, angleTo(a.x, a.y, nearZ.x, nearZ.y), 0.05, false, knock: 240, color: 0xFFFFE3EA);
      }
    }
  }

  // ───────────────────────── pickups ─────────────────────────
  void _updatePickups(double dt) {
    final p = player;
    for (var i = pickups.length - 1; i >= 0; i--) {
      final k = pickups[i];
      k.ttl -= dt;
      k.bob += dt * 4;
      if (k.ttl <= 0) {
        pickups.removeAt(i);
        continue;
      }
      final d = distD(k.x, k.y, p.x, p.y);
      final mag = k.kind == 0 ? p.magnet : p.magnet * 0.5;
      if (d < mag) {
        final s = (380 + (mag - d) * 3) * dt;
        k.x += (p.x - k.x) / math.max(d, 1) * s;
        k.y += (p.y - k.y) / math.max(d, 1) * s;
      }
      if (d < 26) {
        _collect(k);
        pickups.removeAt(i);
      }
    }
  }

  void _collect(Pickup k) {
    final p = player;
    switch (k.kind) {
      case 0:
        final v = math.max(1, (k.value * p.coinMul * diff.coin).round());
        coins += v;
        coinsCollected += v;
        score += v;
        particles.pickup(k.x, k.y, 0xFFFFD35A);
        _sfx('coin', gap: 0.04, vol: 0.6);
        if (coinsCollected >= 500) _ach('rich');
        break;
      case 1:
        p.hp = math.min(p.maxHp, p.hp + math.max(25, p.maxHp * 0.3));
        particles.heal(p.x, p.y);
        _text(p.x, p.y - 26, '+HP', 0xFF9CFFB0, size: 15, life: 1);
        _sfx('pickup', gap: 0.05);
        break;
      case 2:
        p.rageT = 12;
        _text(p.x, p.y - 26, 'RAGE 怒', 0xFFFF6A4A, size: 16, life: 1.2);
        particles.pickup(p.x, p.y, 0xFFFF6A4A);
        _sfx('pickup', gap: 0.05);
        break;
      case 3:
        p.hasteT = 12;
        _text(p.x, p.y - 26, 'HASTE 風', 0xFF9FD3FF, size: 16, life: 1.2);
        particles.pickup(p.x, p.y, 0xFF9FD3FF);
        _sfx('pickup', gap: 0.05);
        break;
      case 4:
        p.shieldT = 8;
        _text(p.x, p.y - 26, 'SHIELD 盾', 0xFFFFE08A, size: 16, life: 1.2);
        particles.pickup(p.x, p.y, 0xFFFFE08A);
        _sfx('pickup', gap: 0.05);
        break;
      case 5:
        _text(p.x, p.y - 26, 'BOOM!', 0xFFFFA040, size: 18, life: 1.2);
        _explode(p.x, p.y, 280, zDmg: 200 + scaleWave * 30.0, sDmg: 0);
        break;
      case 6:
        final missing = [for (var i = 0; i < kWeapons.length; i++) if (!ownsWeapon(i)) i];
        if (missing.isEmpty) {
          coins += 100;
          _text(p.x, p.y - 26, '+100 coins', 0xFFFFD35A, size: 16, life: 1.2);
        } else {
          final wi = missing[rng.nextInt(missing.length)];
          _giveWeapon(wi);
          _toast('Found ${kWeapons[wi].name}!', kWeapons[wi].desc, kWeapons[wi].kanji);
        }
        particles.pickup(p.x, p.y, 0xFFFFC2D1);
        _sfx('pickup', gap: 0.05);
        break;
    }
  }
}
