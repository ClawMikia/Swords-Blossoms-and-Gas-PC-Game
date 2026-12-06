// All static game content. Pure Dart (no Flutter imports) so it can be unit tested headless.
import 'round9_data.dart';
import 'round11_data.dart';

// ───────────────────────── Difficulty ─────────────────────────
class DiffDef {
  final String name, kanji, sub;
  final double hp, dmg, count, speed, coin, honor;
  const DiffDef(this.name, this.kanji, this.sub, this.hp, this.dmg, this.count, this.speed, this.coin, this.honor);
}

const List<DiffDef> kDiffs = [
  DiffDef('Shu', '守', 'Beginner — learn the form', 0.8, 0.7, 0.8, 0.92, 1.0, 0.8),
  DiffDef('Ha', '破', 'Intermediate — break the form', 1.0, 1.0, 1.0, 1.0, 1.2, 1.2),
  DiffDef('Ri', '離', 'Expert — leave the form', 1.35, 1.35, 1.3, 1.12, 1.5, 1.8),
];

// ───────────────────────── Avatars ─────────────────────────
// hairStyle: 0 topknot, 1 ponytail, 2 kasa hat, 3 kabuto helmet, 4 long hair, 5 headband, 6 bald monk, 7 ninja hood
class AvatarDef {
  final String name, kanji, title;
  final int kimono, hakama, accent, hair, skin, hairStyle;
  final double hp, speed, dmg, rate;
  final int cost, startWeapon;
  const AvatarDef(this.name, this.kanji, this.title, this.kimono, this.hakama, this.accent, this.hair, this.skin,
      this.hairStyle, this.hp, this.speed, this.dmg, this.rate, this.cost, this.startWeapon);
}

const List<AvatarDef> kAvatars = [
  AvatarDef('Musashi', '武蔵', 'Wandering Ronin', 0xFF2E3A59, 0xFF1B1F2E, 0xFFD4A94A, 0xFF111111, 0xFFF0C8A0, 0, 120, 1.0, 1.0, 1.0, 0, 0),
  AvatarDef('Tomoe', '巴', 'Blade Maiden', 0xFFB3365B, 0xFF3A1F2E, 0xFFFFE3EA, 0xFF1A0E14, 0xFFF7D9C4, 1, 105, 1.08, 1.0, 1.1, 0, 0),
  AvatarDef('Kenshin', '剣心', 'Scarred Wanderer', 0xFFB5483A, 0xFFEEE6D8, 0xFF7A1F1F, 0xFFB0462E, 0xFFF0C8A0, 5, 110, 1.15, 0.95, 1.05, 0, 0),
  AvatarDef('Sakura', '桜', 'Kunoichi', 0xFFF4A6BC, 0xFF5A2B45, 0xFFFFFFFF, 0xFF2B1B2E, 0xFFF7D9C4, 4, 95, 1.2, 1.0, 1.15, 300, 4),
  AvatarDef('Benkei', '弁慶', 'Warrior Monk', 0xFF6B4A2B, 0xFF2A2A2A, 0xFFE0B050, 0xFF222222, 0xFFE2B48C, 6, 170, 0.88, 1.15, 0.9, 400, 3),
  AvatarDef('Hanzo', '半蔵', 'Shadow Ninja', 0xFF22252B, 0xFF14161A, 0xFFC8325A, 0xFF14161A, 0xFFE8C8A0, 7, 90, 1.25, 1.05, 1.2, 500, 4),
  AvatarDef('Yuki', '雪', 'Snow Maiden', 0xFFDDEBFA, 0xFF4B6C9A, 0xFF9FD3FF, 0xFFEFF6FF, 0xFFF8E8E8, 4, 100, 1.05, 1.1, 1.0, 600, 2),
  AvatarDef('Nobu', '信長', 'Daimyo Lord', 0xFF7A1424, 0xFF1B1010, 0xFFFFD35A, 0xFF111111, 0xFFF0C8A0, 3, 150, 0.95, 1.2, 0.95, 800, 1),
  AvatarDef('Kasumi', '霞', 'Archer of the Mist', 0xFF3F7F6E, 0xFFEDE3CF, 0xFFFFB7C5, 0xFF1E2A22, 0xFFF7D9C4, 1, 100, 1.1, 1.15, 1.0, 700, 2),
  AvatarDef('Ryu', '龍', 'Dragon Samurai', 0xFF1F4E5F, 0xFF0E2630, 0xFF4AE0C8, 0xFF0A0A0A, 0xFFF0C8A0, 2, 140, 1.0, 1.25, 1.0, 1200, 1),
  // round 8 characters
  AvatarDef('Tsubaki', '椿', 'Camellia Duelist', 0xFF8E1F3A, 0xFF2A1420, 0xFFFFD0DC, 0xFF1A0E14, 0xFFF7D9C4, 1, 110, 1.12, 1.05, 1.1, 900, 3),
  AvatarDef('Raiden', '雷電', 'Thunder Wrestler', 0xFF3A4A7A, 0xFF1A1E30, 0xFFFFE860, 0xFF111111, 0xFFE2B48C, 6, 180, 0.9, 1.2, 0.9, 1000, 3),
  AvatarDef('Mio', '澪', 'Harbor Pilot', 0xFF2A6A7A, 0xFFE8E0D0, 0xFFFFA040, 0xFF2B1B2E, 0xFFF7D9C4, 4, 105, 1.15, 1.0, 1.15, 850, 4),
  AvatarDef('Gen', '玄', 'Mech Wright', 0xFF4A4A52, 0xFF202026, 0xFF9AE04A, 0xFF0E0E10, 0xFFF0C8A0, 3, 135, 1.0, 1.15, 1.0, 1100, 1),
];

// ───────────────────────── Zombies ─────────────────────────
enum Ability { none, spit, charge, explode, summon, ring, bell, mechaBreath }

// acc: 0 none, 1 kabuto, 2 kasa, 3 oni mask, 4 long hair, 5 straw mino, 6 topknot ronin, 7 hachimaki,
//      8 tengu nose, 9 monk beads, 10 kanzashi geisha, 11 plague beak, 12 crown/horns (boss), 13 skull helm
class ZombieDef {
  final String name, kanji;
  final double hp, speed, dmg, radius;
  final Ability ab;
  final int body, cloth, acc, minWave, cost, xp;
  final bool boss;
  const ZombieDef(this.name, this.kanji, this.hp, this.speed, this.dmg, this.radius, this.ab, this.body, this.cloth,
      this.acc, this.minWave, this.cost, this.xp,
      {this.boss = false});
}

const List<ZombieDef> kZombies = [
  ZombieDef('Shambling Villager', '村人', 40, 62, 8, 13, Ability.none, 0xFF8FA37A, 0xFF7B6A4F, 0, 1, 1, 4),
  ZombieDef('Rotting Footman', '足軽', 55, 70, 10, 13, Ability.none, 0xFF86996F, 0xFF4A5A3A, 1, 1, 1, 5),
  ZombieDef('Gasping Peasant', '農民', 38, 55, 6, 13, Ability.spit, 0xFF9AB07A, 0xFF8A7A52, 2, 2, 2, 6),
  ZombieDef('Hungry Monk', '僧', 60, 66, 11, 13, Ability.none, 0xFF93A685, 0xFF8B4A2B, 9, 2, 2, 6),
  ZombieDef('Straw-Cloak Crawler', '蓑虫', 35, 98, 9, 12, Ability.none, 0xFF7E9468, 0xFFB9A25A, 5, 2, 1, 5),
  ZombieDef('Ronin Lunger', '浪人', 70, 72, 14, 14, Ability.charge, 0xFF8AA07A, 0xFF3A3F55, 6, 3, 3, 9),
  ZombieDef('Bloated Bomber', '爆人', 50, 60, 30, 17, Ability.explode, 0xFFA9BC5A, 0xFFB04A3A, 7, 3, 3, 9),
  ZombieDef('Yurei Wisp', '幽霊', 45, 64, 8, 13, Ability.spit, 0xFFB8D4E8, 0xFFE8EEF4, 4, 4, 3, 10),
  ZombieDef('Taiko Brute', '太鼓男', 230, 45, 22, 20, Ability.none, 0xFF7F9468, 0xFF8A2A2A, 7, 5, 5, 16),
  ZombieDef('Geisha Wailer', '芸者', 90, 58, 10, 13, Ability.spit, 0xFFD8C8B8, 0xFFC03A6A, 10, 5, 4, 14),
  ZombieDef('Oni Mask Slasher', '鬼面', 130, 80, 18, 15, Ability.charge, 0xFF8AA07A, 0xFF5A1F2A, 3, 6, 5, 18),
  ZombieDef('Tengu Gasser', '天狗', 110, 66, 12, 14, Ability.spit, 0xFFC86A5A, 0xFF2A4A3A, 8, 7, 5, 18),
  ZombieDef('Armored Kabuto Guard', '鎧武者', 320, 55, 20, 18, Ability.none, 0xFF7A8F68, 0xFF3A3A48, 1, 8, 7, 28),
  ZombieDef('Onryo Crawler', '怨霊', 150, 78, 16, 14, Ability.charge, 0xFFC8D8D0, 0xFFEEEEEE, 4, 9, 6, 24),
  ZombieDef('Sumo Titan', '力士', 520, 40, 30, 24, Ability.none, 0xFF9AAA78, 0xFF5A4A3A, 0, 11, 9, 40),
  ZombieDef('Plague Doctor Monk', '疫医', 170, 56, 14, 15, Ability.summon, 0xFF8FA37A, 0xFF2A2A30, 11, 12, 8, 34),
  // bosses
  ZombieDef('Gashadokuro Giant', '餓者髑髏', 2600, 50, 35, 34, Ability.ring, 0xFFE8E4D4, 0xFF4A4A52, 13, 99, 99, 400, boss: true),
  ZombieDef('Oni Warlord', '鬼将軍', 3400, 60, 40, 30, Ability.charge, 0xFFB04A4A, 0xFF2A1A3A, 12, 99, 99, 500, boss: true),
  ZombieDef('Nue Plague Beast', '鵺', 3000, 58, 28, 30, Ability.spit, 0xFF6A8F5A, 0xFF3A2A4A, 8, 99, 99, 450, boss: true),
  ZombieDef('Rokurokubi Matriarch', 'ろくろ首', 3800, 52, 32, 32, Ability.summon, 0xFFD8C0B0, 0xFF7A2A5A, 4, 99, 99, 550, boss: true),
  // campaign special (index kBellDef, after the bosses so every boss index stays put): never picked by the normal spawner
  ZombieDef('Plague Bell', '疫鐘', 300, 52, 14, 17, Ability.bell, 0xFF9AB87A, 0xFF4A3A5A, 14, 99, 99, 60),
  // Road Rage raiders (indices kRaiderBase..): zombies riding vehicles; acc 20-26 selects the vehicle drawing. Never picked by the normal spawner.
  ZombieDef('Motorcycle Raider', '単車', 70, 430, 10, 14, Ability.none, 0xFF8FA37A, 0xFF3A3F55, 20, 99, 99, 8),
  ZombieDef('Raider Car', '車', 230, 370, 18, 24, Ability.none, 0xFF8FA37A, 0xFFB04A3A, 21, 99, 99, 14),
  ZombieDef('Dirty Sedan', '汚セダン', 340, 335, 22, 26, Ability.none, 0xFF8FA37A, 0xFF6A6A4A, 22, 99, 99, 18),
  ZombieDef('Raider Truck', 'トラック', 760, 300, 40, 34, Ability.none, 0xFF8FA37A, 0xFF4A5A6A, 23, 99, 99, 40),
  ZombieDef('Tricycle Raider', '三輪', 120, 340, 12, 18, Ability.none, 0xFF8FA37A, 0xFFC8A040, 24, 99, 99, 9),
  ZombieDef('Chopper Biker', 'チョッパー', 140, 410, 15, 16, Ability.none, 0xFF8FA37A, 0xFF2A2A30, 25, 99, 99, 12),
  ZombieDef('Dirty Biker', '汚バイク', 95, 445, 11, 14, Ability.none, 0xFF8FA37A, 0xFF7A5A3A, 26, 99, 99, 8),
  // Mecha Onslaught: the giant zombie mecha boss and its massive minions (indices after kRaiderBase+7 = 28)
  ZombieDef('Kurenai Shogun', '紅将軍', 12000, 35, 50, 48, Ability.mechaBreath, 0xFFB8264E, 0xFF2A1A2E, 27, 99, 99, 1000, boss: true),
  ZombieDef('Tetsu Golem', '鉄塊', 11000, 32, 48, 48, Ability.mechaBreath, 0xFF7A4A34, 0xFF2A1A1A, 28, 99, 99, 1000, boss: true),
  ZombieDef('Hi-no-Kami Reactor', '火神炉', 11500, 34, 45, 48, Ability.mechaBreath, 0xFFFF7A2A, 0xFF3A0E0E, 29, 99, 99, 1000, boss: true),
  ZombieDef('Neon Colossus', '電脳巨像', 10500, 38, 52, 48, Ability.mechaBreath, 0xFF4AF0FF, 0xFF1E1230, 30, 99, 99, 1000, boss: true),
  ZombieDef('Magma Forge Colossus', '溶岩鍛冶神', 13000, 30, 55, 48, Ability.mechaBreath, 0xFFFF6A1A, 0xFF1A1214, 31, 99, 99, 1200, boss: true),
  // Massive zombie minions for Mecha Onslaught
  ZombieDef('Colossal Shambler', '巨人村人', 800, 40, 25, 28, Ability.none, 0xFF8FA37A, 0xFF7B6A4F, 0, 99, 99, 50),
  ZombieDef('Titan Footman', '巨人足軽', 1100, 45, 30, 30, Ability.none, 0xFF86996F, 0xFF4A5A3A, 1, 99, 99, 60),
  ZombieDef('Monstrous Bomber', '巨人爆人', 1000, 38, 80, 36, Ability.explode, 0xFFA9BC5A, 0xFFB04A3A, 7, 99, 99, 80),
  ZombieDef('Gargantuan Monk', '巨人僧', 1200, 42, 35, 30, Ability.spit, 0xFF93A685, 0xFF8B4A2B, 9, 99, 99, 70),
  ZombieDef('Behemoth Ronin', '巨人浪人', 1400, 50, 45, 32, Ability.charge, 0xFF8AA07A, 0xFF3A3F55, 6, 99, 99, 100),
  ZombieDef('Leviathan Oni', '巨人鬼面', 2600, 55, 55, 38, Ability.charge, 0xFF8AA07A, 0xFF5A1F2A, 3, 99, 99, 150),
  ZombieDef('World-Eater Kabuto', '巨人鎧武者', 6400, 35, 60, 42, Ability.none, 0xFF7A8F68, 0xFF3A3A48, 1, 99, 99, 200),
  // Mecha Onslaught colossal bosses (indices 40..45, acc 32..37 = maps 5..10): twice the size of the first five
  ZombieDef('Glacier Sovereign', '氷帝', 18000, 28, 60, 48, Ability.mechaBreath, 0xFF9ADCF4, 0xFF2A5A8A, 32, 99, 99, 1500, boss: true),
  ZombieDef('Doku-Mori Spore Titan', '毒森巨神', 19000, 26, 58, 48, Ability.mechaBreath, 0xFF6A7A3A, 0xFF7A3A8A, 33, 99, 99, 1500, boss: true),
  ZombieDef('Raijin Storm Walker', '雷神', 17000, 32, 66, 48, Ability.mechaBreath, 0xFF3A4668, 0xFF1E2438, 34, 99, 99, 1500, boss: true),
  ZombieDef('Tenkai Void Emperor', '天海虚帝', 22000, 24, 72, 48, Ability.mechaBreath, 0xFF140A28, 0xFFB06AFF, 35, 99, 99, 2000, boss: true),
  ZombieDef('Ares Prime', '軍神', 20000, 30, 68, 48, Ability.mechaBreath, 0xFFF2F4FA, 0xFF2A5AC8, 36, 99, 99, 1800, boss: true),
  ZombieDef('Maneki Neko-Tetsu', '招鉄猫', 19000, 36, 62, 48, Ability.mechaBreath, 0xFFE6E8F0, 0xFFFFC857, 37, 99, 99, 1800, boss: true),
  // Mecha Onslaught: the three small survivor maps (smaller, lighter bosses). acc 38..40 = art design 11..13
  ZombieDef('Kani-Tetsu Crab Walker', '蟹鉄', 6500, 38, 34, 48, Ability.mechaBreath, 0xFFD0603A, 0xFF2A1A1A, 38, 99, 99, 700, boss: true),
  ZombieDef('Jorogumo Spider Walker', '絡新婦', 6000, 44, 32, 48, Ability.mechaBreath, 0xFF7A3AA8, 0xFF1E1426, 39, 99, 99, 700, boss: true),
  ZombieDef('Mogura Drill Behemoth', '土竜巨獣', 7500, 34, 38, 48, Ability.mechaBreath, 0xFF9A8A6A, 0xFF3A3024, 40, 99, 99, 700, boss: true),
];

const int kFirstBoss = 16;
const int kBellDef = 20;
const int kRaiderBase = 21; // 21..27
// Mecha Onslaught boss indices (29-33)
const int kMechaInfernoCore = 29;
const int kMechaFrostCore = 30;
const int kMechaToxicCore = 31;
const int kMechaVoltCore = 32;
const int kMechaPlasmaCore = 33;
// Mecha Onslaught massive minion indices (34-40)
const int kMechaMassiveBase = 34; // 34..40

// ───────────────────────── Obstacles (40) ─────────────────────────
class ObstacleDef {
  final String name, kanji;
  final int drawer, c1, c2, c3;
  final double r, hp;
  final bool explosive;
  const ObstacleDef(this.name, this.kanji, this.drawer, this.c1, this.c2, this.c3, this.r, this.hp, this.explosive);
}

class _ObBase {
  final String name, kanji;
  final double r, hp;
  final bool explosive;
  const _ObBase(this.name, this.kanji, this.r, this.hp, this.explosive);
}

const List<_ObBase> _obBases = [
  _ObBase('Stone Lantern', '灯籠', 20, 0, false),
  _ObBase('Torii Pillar', '鳥居', 24, 0, false),
  _ObBase('Sake Barrel', '酒樽', 18, 45, false),
  _ObBase('Wooden Crate', '木箱', 20, 40, false),
  _ObBase('Bonsai Pot', '盆栽', 22, 0, false),
  _ObBase('Mossy Boulder', '岩', 26, 0, false),
  _ObBase('Bamboo Cluster', '竹', 22, 0, false),
  _ObBase('Taiko Drum', '太鼓', 24, 0, false),
  _ObBase('Stone Well', '井戸', 28, 0, false),
  _ObBase('Gas Urn', '毒壺', 18, 25, true),
];

const List<String> _variantNames = ['Sakura', 'Moss', 'Ink', 'Gold'];
const List<List<int>> _variantCols = [
  [0xFFE8A0B4, 0xFF8B5A66, 0xFFFFE3EA],
  [0xFF6E9B5A, 0xFF3F5A33, 0xFFC5E0A5],
  [0xFF4A4A55, 0xFF1E1E26, 0xFFB0B0C0],
  [0xFFD4A94A, 0xFF8A6A1E, 0xFFFFF0B0],
];
const List<int> _toxic = [0xFF7AD14A, 0xFFA04AD1, 0xFFE08A3A, 0xFF3AD1C0];

/// 10 drawers x 4 colour variants = 40 obstacle designs. Index = drawer * 4 + variant.
List<ObstacleDef> _buildObstacles() {
  final out = <ObstacleDef>[];
  for (var d = 0; d < _obBases.length; d++) {
    for (var v = 0; v < 4; v++) {
      final b = _obBases[d];
      final c = _variantCols[v];
      out.add(ObstacleDef('${_variantNames[v]} ${b.name}', b.kanji, d, c[0], c[1], b.explosive ? _toxic[v] : c[2], b.r, b.hp, b.explosive));
    }
  }
  return out;
}

final List<ObstacleDef> kObstacles = _buildObstacles();

// ───────────────────────── Walls (20) ─────────────────────────
class WallDef {
  final String name, kanji;
  final int pattern, c1, c2, c3;
  const WallDef(this.name, this.kanji, this.pattern, this.c1, this.c2, this.c3);
}

const List<String> _wallNames = ['Plank Fence', 'Stone Rampart', 'Shoji Screen', 'Bamboo Fence', 'Plaster Wall'];
const List<String> _wallKanji = ['木柵', '石垣', '障子', '竹垣', '土塀'];
const List<String> _wallVariants = ['Cherry', 'Cedar', 'Slate', 'Ivory'];
const List<List<int>> _wallCols = [
  [0xFF8B3A3A, 0xFF4F1F1F, 0xFFFFB7C5],
  [0xFFA9784A, 0xFF5E3F22, 0xFFE8D4A8],
  [0xFF5C6370, 0xFF2B2F38, 0xFFB8C0D0],
  [0xFFEDE3CF, 0xFF8C7B5A, 0xFFD4A94A],
];

List<WallDef> _buildWalls() {
  final out = <WallDef>[];
  for (var p = 0; p < 5; p++) {
    for (var v = 0; v < 4; v++) {
      final c = _wallCols[v];
      out.add(WallDef('${_wallVariants[v]} ${_wallNames[p]}', _wallKanji[p], p, c[0], c[1], c[2]));
    }
  }
  return out;
}

final List<WallDef> kWalls = _buildWalls();

// ───────────────────────── Weapons ─────────────────────────
// style: 0 glowing round, 1 arrow, 2 pellet, 3 gas puff, 4 cannon shell, 5 rail beam
// kind: 0 gun/projectile, 1 melee swing, 3 lobbed (grenade / launcher shell)
// styles: 0 round, 1 arrow, 2 pellet, 3 gas puff, 4 cannon shell, 5 rail beam, 6 flame, 7 rocket, 8 hand grenade, 10 launcher shell
// mag == 0 means unlimited (melee). burn = burning damage per second applied to zombies. fuse = seconds a landed grenade waits.
class WeaponDef {
  final String name, kanji, desc, sfx;
  final double damage, rate, spread, speed, range, reload, blast, size;
  final int pellets, mag, pierce, cost, style, color;
  final int kind;
  final double reach, arc, burn, fuse, knock;
  // special: 0 none, 1 iaido (hold to charge, release to draw), 2 ninjato (backstab crits), 3 bokken (stun + guard)
  final int special;
  // homing: missile turn rate (rad/s); limited: finite stock (mag = start amount, refills bought in the shop); playerOnly: allies never use it
  final double homing;
  final bool limited, playerOnly;
  // weapon family for class blessings/supplies: 0 = derive from style, 1 machine guns, 2 flamethrowers, 3 toxic sprays
  final int family;
  const WeaponDef(this.name, this.kanji, this.desc, this.sfx, this.damage, this.rate, this.pellets, this.spread, this.speed,
      this.range, this.mag, this.reload, this.pierce, this.blast, this.cost, this.style, this.color, this.size,
      {this.kind = 0, this.reach = 0, this.arc = 0, this.burn = 0, this.fuse = 0, this.knock = 0, this.special = 0, this.homing = 0, this.limited = false, this.playerOnly = false, this.family = 0});
  int get fam => family != 0 ? family : (style == 6 ? 2 : (style == 3 && kind == 0 ? 3 : 0));
  /// Round 10 weapons and sentries play a long looping recording while the trigger is held (see audio_service.dart).
  bool get sustainedSfx => sfx.startsWith('mgx') || sfx.startsWith('gtl') || sfx.startsWith('fts') || sfx.startsWith('snt');
  bool get isMelee => kind == 1;
  bool get isLob => kind == 3;
  bool get isFlame => style == 6;
  bool get infiniteAmmo => mag <= 0;
  int get limitedCap => mag * 2;
  int get refillCost => (cost * 0.35).round();
}

const List<WeaponDef> _kBaseWeapons = [
  WeaponDef('Hanabi Pistol', '花火', 'Reliable sidearm. Fireworks in a barrel.', 'pistol', 14, 4.0, 1, 0.03, 900, 650, 12, 1.0, 0, 0, 0, 0, 0xFFFFE08A, 3.5),
  WeaponDef('Tachi-Ju Rifle', '太刀銃', 'Katana-rifle. Long range, hard hitting.', 'rifle', 26, 2.2, 1, 0.015, 1250, 950, 8, 1.4, 1, 0, 250, 0, 0xFFFFC2D1, 4),
  WeaponDef('Yumi Bow-Rifle', '弓', 'Piercing arrows that skewer lines of foes.', 'bow', 30, 1.7, 1, 0.02, 1000, 900, 6, 1.2, 3, 0, 300, 1, 0xFFE8D4A8, 4),
  WeaponDef('Kasumi Scatter', '霞', 'Mist of pellets. Devastating up close.', 'shotgun', 9, 1.1, 7, 0.36, 950, 400, 6, 1.6, 0, 0, 350, 2, 0xFFFFB7C5, 3),
  WeaponDef('Raijin SMG', '雷神', 'Thunder-god rapid fire.', 'smg', 8, 13.0, 1, 0.1, 1000, 600, 40, 1.6, 0, 0, 400, 0, 0xFF9FD3FF, 3, family: 1),
  WeaponDef('Ozutsu Cannon', '大筒', 'Hand cannon. Explosive blossoms.', 'cannon', 60, 0.8, 1, 0.02, 650, 800, 3, 2.2, 0, 95, 600, 4, 0xFFFF9A4A, 7),
  WeaponDef('Kaminari Rail', '雷', 'Lightning lance pierces everything.', 'rail', 90, 0.7, 1, 0.0, 2200, 1200, 4, 2.0, 9, 0, 700, 5, 0xFFB48CFF, 4),
  WeaponDef('Dokuen Sprayer', '毒炎', 'Short range toxic flame spray.', 'gas', 5, 18.0, 3, 0.26, 520, 270, 100, 2.2, 2, 0, 500, 3, 0xFF8AE04A, 6),
  // ── melee (8-11) ──
  WeaponDef('Sakura-Giri Katana', '桜斬', 'Fast sweeping cuts. Never runs dry.', 'melee', 46, 2.6, 1, 0, 0, 0, 0, 0, 99, 0, 200, 0, 0xFFE8EEF4, 4, kind: 1, reach: 84, arc: 1.8),
  WeaponDef('Nagi-Hana Naginata', '薙刀', 'Long reach polearm sweeps a wide arc.', 'melee', 40, 1.8, 1, 0, 0, 0, 0, 0, 99, 0, 350, 0, 0xFFFFC2D1, 4, kind: 1, reach: 128, arc: 1.4),
  WeaponDef('Oni Kanabo', '金棒', 'Spiked iron club. Slow, crushing, huge knockback.', 'melee', 120, 0.9, 1, 0, 0, 0, 0, 0, 99, 0, 450, 0, 0xFFFF8A4A, 4, kind: 1, reach: 92, arc: 2.0),
  WeaponDef('Kunai Flurry', '苦無', 'Twin blades, rapid stabs at close range.', 'melee', 19, 6.5, 1, 0, 0, 0, 0, 0, 99, 0, 300, 0, 0xFF9FD3FF, 4, kind: 1, reach: 62, arc: 1.5),
  // ── flamethrowers (12-13) ──
  WeaponDef('Hi-no-Ryu Flamethrower', '火龍', 'Dragon-breath fire. Sets zombies ablaze.', 'flame', 6, 22.0, 1, 0.16, 520, 330, 150, 2.4, 99, 0, 650, 6, 0xFFFF8A2A, 7, burn: 14),
  WeaponDef('Kagutsuchi Napalm', '迦具土', 'Heavy napalm. Leaves burning ground behind.', 'flame', 9, 15.0, 2, 0.2, 480, 380, 110, 2.6, 99, 0, 1000, 6, 0xFFFF5A1A, 9, burn: 26, reach: 46),
  // ── grenades, launchers, rockets (14-17) ──
  WeaponDef('Hanabi-Dama Grenades', '花火玉', 'Lobbed frag grenades with a short fuse.', 'grenade', 125, 0.9, 1, 0.03, 460, 460, 4, 3.0, 0, 135, 500, 8, 0xFF9AD05A, 7, kind: 3, fuse: 0.8),
  WeaponDef('Oh-Zutsu Grenade Launcher', '臼砲', 'Lobs explosive shells that burst on landing.', 'launcher', 90, 1.5, 1, 0.03, 560, 620, 6, 2.4, 0, 112, 800, 10, 0xFFFFC040, 8, kind: 3),
  WeaponDef('Rai-Geki Rocket Launcher', '雷撃', 'Rockets accelerate and detonate on impact.', 'rocket', 150, 0.75, 1, 0.012, 420, 900, 3, 2.8, 0, 145, 1200, 7, 0xFFFF7A3A, 7),
  WeaponDef('Hana-Bachi Rocket Pods', '花蜂', 'Volley of three small rockets.', 'rocket', 58, 0.55, 3, 0.2, 400, 800, 6, 3.0, 0, 85, 1600, 7, 0xFFFF9ACD, 6),
  WeaponDef('Aiki-Jō Staff', '合気杖', 'Long wooden jo. Fast thrusts that shove foes back. Low damage.', 'melee', 15, 4.4, 1, 0, 0, 0, 0, 0, 99, 0, 320, 0, 0xFFD9B77A, 4, kind: 1, reach: 122, arc: 0.6, knock: 430),
  // ── round 5 melee (19-21) ──
  WeaponDef('Iai-Giri Iaido Blade', '居合斬', 'Hold attack to sheathe and charge, release for a lightning draw: a dash and one huge cut.', 'melee', 62, 1.2, 1, 0, 0, 0, 0, 0, 99, 0, 550, 0, 0xFFBFE9FF, 4,
      kind: 1, reach: 104, arc: 2.3, knock: 260, special: 1),
  WeaponDef('Ninja-to Shadow Blade', '忍者刀', 'Short straight blade. Blindingly fast. Backstabs and sleeping foes take triple damage; light feet.', 'melee', 24, 7.4, 1, 0, 0, 0, 0, 0, 99, 0, 400, 0, 0xFF9C8CF0, 4,
      kind: 1, reach: 68, arc: 1.3, knock: 110, special: 2),
  WeaponDef('Aiki Bokken', '合気木刀', 'Oak training sword. Blunt hits stun and shove foes. Hold right mouse to guard and deflect bullets and bites.', 'melee', 34, 2.3, 1, 0, 0, 0, 0, 0, 99, 0, 380, 0, 0xFFE0B77A, 4,
      kind: 1, reach: 90, arc: 1.9, knock: 400, special: 3),
  // ── round 7: machine guns, homing launchers, limited-ammo tools (22-29), all player-only ──
  WeaponDef('Arashi Machine Gun', '嵐', 'M60 machine gun. Heavy sustained fire from a 100-round belt.', 'mg', 17, 10.5, 1, 0.07, 1150, 780, 100, 4.2, 1, 0, 1300, 0, 0xFFE8D090, 3.6, playerOnly: true, family: 1),
  WeaponDef('Raiu Gatling', '雷雨', 'Minigun. Hold to spin up, then a hail of lead. Slows you while it spins.', 'minigun', 9, 28.0, 1, 0.13, 1100, 680, 300, 5.5, 0, 0, 2200, 0, 0xFFFFE8A0, 3.2, special: 5, playerOnly: true, family: 1),
  WeaponDef('Tsubame Seeker', '燕', 'Homing missile launcher, 1 missile. Fast, sharp homing, small blast.', 'missile', 120, 0.9, 1, 0.04, 780, 1100, 4, 2.6, 0, 85, 1800, 11, 0xFF9FE8FF, 5, special: 4, homing: 6.5, playerOnly: true),
  WeaponDef('Hotaru Seeker Rocket', '蛍', 'Homing rocket launcher, 1 rocket. Slow, big blast, gentle homing.', 'rocket', 190, 0.65, 1, 0.02, 330, 1200, 3, 3.2, 0, 150, 2000, 7, 0xFFFF8A4A, 7, special: 4, homing: 1.7, playerOnly: true),
  WeaponDef('Tsubame-Gumo Triple Seeker', '燕群', 'Homing missile launcher, 3 missiles per salvo.', 'missile', 70, 0.6, 3, 0.3, 780, 1100, 6, 3.4, 0, 55, 2600, 11, 0xFF9FE8FF, 4.5, special: 4, homing: 6.5, playerOnly: true),
  WeaponDef('Hotaru-Gumo Triple Rocket', '蛍群', 'Homing rocket launcher, 3 rockets per salvo.', 'rocket', 105, 0.5, 3, 0.28, 330, 1200, 6, 3.8, 0, 110, 3000, 7, 0xFFFF8A4A, 6, special: 4, homing: 1.7, playerOnly: true),
  WeaponDef('Jirai Land Mines', '地雷', 'Limited ammo. Arms in 1 second, blasts anything that steps close. It can hurt you too. Refill in the shop.', 'mine', 260, 1.5, 1, 0, 0, 0, 4, 0, 0, 130, 450, 0, 0xFFB0B8A0, 5, special: 6, limited: true, playerOnly: true),
  WeaponDef('Senko-Dama Flashbangs', '閃光玉', 'Limited ammo. Blinds and freezes nearby zombies for 4 seconds. Refill in the shop.', 'flash', 0, 1.3, 1, 0.02, 520, 420, 3, 0, 0, 300, 380, 12, 0xFFFFFFFF, 6, kind: 3, fuse: 0.9, special: 7, limited: true, playerOnly: true),
  // ── round 8: three shotguns, each with its own uploaded recording (30-32) ──
  WeaponDef('Hibana Pump Gun', '火花', 'Pump-action shotgun. Wide spread, heavy thump.', 'shotgun_a', 11, 1.0, 9, 0.34, 960, 430, 8, 2.0, 0, 0, 450, 2, 0xFFFFD08A, 3),
  WeaponDef('Arare Auto Shotgun', '霰', 'Rapid-fire hail of pellets from a drum.', 'shotgun_b', 7, 3.2, 6, 0.4, 940, 380, 12, 2.4, 0, 0, 800, 2, 0xFFB8E0FF, 3),
  WeaponDef('Tessen Double Barrel', '鉄扇', 'Two barrels, a fan of pellets. Brutal at point blank.', 'shotgun_c', 14, 0.7, 12, 0.5, 920, 360, 2, 2.2, 0, 0, 650, 2, 0xFFFF9A9A, 3),
  // ── Special Ops loadout weapons (33-36), assigned by the modes and never sold or dropped ──
  WeaponDef('Riot Shield', '盾', 'Hold right mouse to raise the shield and shove foes back.', 'melee', 16, 1.7, 1, 0, 0, 0, 0, 0, 99, 0, 0, 0, 0xFFB8D4E8, 4,
      kind: 1, reach: 84, arc: 1.7, knock: 480, special: 3, playerOnly: true),
  WeaponDef('Doku-Iki Toxic Breath', '毒息', 'Massive wave of toxic breath. Never runs dry.', 'gas', 8, 17.0, 6, 0.6, 560, 400, 0, 0, 3, 0, 0, 3, 0xFF8AE04A, 8, playerOnly: true),
  WeaponDef('Gouka Napalm Wave', '業火', 'Massive napalm wave. Sets everything ablaze.', 'flame', 12, 18.0, 4, 0.5, 520, 470, 0, 0, 99, 0, 0, 6, 0xFFFF7A2A, 9, playerOnly: true),
  WeaponDef('Tank Main Cannon', '主砲', 'Heavy shell with a big blast.', 'cannon', 140, 1.1, 1, 0.01, 820, 1000, 0, 0, 0, 130, 0, 4, 0xFFFF9A4A, 9, playerOnly: true),
];
const int kShotgunA = 30, kShotgunB = 31, kShotgunC = 32, kRiotWeapon = 33, kMechToxic = 34, kMechNapalm = 35, kTankCannon = 36;

/// Every weapon: the original 37 followed by the 60 added in round 9 (see round9_data.dart).
final List<WeaponDef> kWeapons = [..._kBaseWeapons, ...buildRound9Weapons(), ...buildRound11Weapons()];

/// Weapon indices CPU allies may carry, by avatar (first = preferred signature weapon).
const Map<int, List<int>> _kBaseAllyPool = {
  0: [8, 19, 0, 1],
  1: [8, 1, 11],
  2: [11, 0, 4],
  3: [4, 20, 11, 3],
  4: [10, 21, 3, 14],
  5: [20, 11, 4, 2],
  6: [12, 2, 15],
  7: [16, 19, 1, 8],
  8: [2, 21, 1, 15],
  9: [17, 13, 6],
};

/// Each avatar's signature weapons: the originals plus two round 9 guns per avatar.
final Map<int, List<int>> kAllyWeaponPool = {
  for (final e in _kBaseAllyPool.entries) e.key: [...e.value, ...?kRound9AllyExtra[e.key]],
};

// ───────────────────────── Level-up upgrades ─────────────────────────
class UpgradeDef {
  final String id, name, kanji, desc;
  final int max;
  final String fx; // "key=amount;key=amount", applied by Game._applyFx (round 9 blessings)
  const UpgradeDef(this.id, this.name, this.kanji, this.desc, this.max, {this.fx = ''});
}

const List<UpgradeDef> _kBaseUpgrades = [
  UpgradeDef('dmg', 'Keen Edge', '鋭', '+15% damage', 8),
  UpgradeDef('rate', 'Swift Hands', '速', '+12% fire rate', 8),
  UpgradeDef('hp', 'Iron Body', '鉄', '+25 max HP and heal 25', 8),
  UpgradeDef('speed', 'Light Step', '軽', '+8% move speed', 6),
  UpgradeDef('reload', 'Quick Draw', '抜', '-15% reload time', 5),
  UpgradeDef('pierce', 'Piercing Will', '貫', '+1 pierce on bullets', 4),
  UpgradeDef('crit', 'Lucky Petal', '運', '+8% critical chance', 6),
  UpgradeDef('regen', 'Sakura Breath', '息', '+1 HP/second regeneration', 5),
  UpgradeDef('magnet', 'Golden Wind', '風', '+60 pickup magnet range', 5),
  UpgradeDef('coin', 'Merchant Soul', '商', '+15% coins', 5),
  UpgradeDef('ally', 'Brothers in Arms', '絆', '+15% ally damage & health', 6),
  UpgradeDef('armor', 'Lacquer Armor', '甲', '-6% damage taken', 6),
  UpgradeDef('allyregen', 'Mending Bonds', '癒', 'Allies regenerate +1.2 HP every second', 5),
  // Riot Wall only (rt_ ids never appear anywhere else)
  UpgradeDef('rt_bulwark', 'Bulwark Spirit', '盾', '+20% shield durability', 5),
  UpgradeDef('rt_mend', 'Quick Mending', '修', '+35% shield recovery speed', 5),
  UpgradeDef('rt_wide', 'Wide Guard', '幅', 'Shield covers a wider arc', 4),
  // Road Rage Escape only (rd_ ids)
  UpgradeDef('rd_plating', 'Reinforced Plating', '装', '+80 vehicle max HP and repair 80', 6),
  UpgradeDef('rd_repair', 'Field Repairs', '繕', 'Repair the vehicle by 12% max HP', 6),
  UpgradeDef('rd_armor', 'Armor Bracing', '鎧', '-10% damage the vehicle takes', 5),
  UpgradeDef('rd_turbo', 'Turbo Engine', '機', '+8% vehicle speed (shorter trip)', 5),
  UpgradeDef('rd_ram', 'Spiked Ram', '衝', 'Vehicle rams harder and shakes off raiders', 4),
];

/// All blessings: the originals plus the 50 added in round 9.
final List<UpgradeDef> kUpgrades = [..._kBaseUpgrades, ...kRound9Upgrades];

// ───────────────────────── Dojo (permanent) ─────────────────────────
class DojoDef {
  final String id, name, kanji, desc;
  final int max, baseCost;
  const DojoDef(this.id, this.name, this.kanji, this.desc, this.max, this.baseCost);
  int costFor(int level) => (baseCost * (1 + level * 0.8)).round();
}

const List<DojoDef> kDojo = [
  DojoDef('vit', 'Vitality Training', '体', '+10 starting max HP per level', 8, 60),
  DojoDef('pow', 'Blade Mastery', '剣', '+4% damage per level', 8, 80),
  DojoDef('swf', 'Wind Footwork', '歩', '+3% move speed per level', 6, 70),
  DojoDef('for', 'Merchant Guild', '財', '+5% coins per level', 8, 60),
  DojoDef('pur', 'Starting Purse', '金', '+60 starting coins per level', 8, 50),
  DojoDef('sch', 'Scholar Path', '学', '+6% XP per level', 6, 70),
  DojoDef('ald', 'Clan Bond', '族', '+8% ally damage per level', 6, 90),
  DojoDef('chm', 'Kitsune Charm', '狐', 'Start each run with +1 revive charm (max 2)', 2, 400),
];

// ───────────────────────── Shop ─────────────────────────
class ShopItem {
  final String id, name, kanji, desc;
  final int cost, max; // every supply has 50 levels (one level per purchase)
  final String fx; // "key=amount;key=amount" or "special=name"; empty for the original supplies, which have their own code
  final int cat; // 0 core, 1 player, 2 weapon class, 3 ally, 4 sentry (Survival only), 5 utility
  const ShopItem(this.id, this.name, this.kanji, this.desc, this.cost, this.max, {this.fx = '', this.cat = 0});
}

const List<ShopItem> _kBaseShop = [
  ShopItem('heal', 'Sake Gourd', '瓢', 'Restore all your HP', 60, 0),
  ShopItem('maxhp', 'Temple Blessing', '祈', '+25 max HP', 150, 6),
  ShopItem('tonic', 'Rage Tonic', '怒', '+8% damage permanently this run', 200, 6),
  ShopItem('revive', 'Revive All Allies', '蘇', 'Bring every fallen ally back at 60% HP', 120, 0),
  ShopItem('charm', 'Kitsune Charm', '狐', 'Extra life: revive once when slain', 260, 3),
  ShopItem('allyhp', 'Ally Armor', '盾', '+20% ally health', 180, 5),
  ShopItem('allyregen', 'Healing Salve', '薬', 'Allies regenerate +1.5 HP every second', 220, 5),
  ShopItem('repair', 'Dojo Repair', '修', 'Lone Wolf: restore 45% of your gate, flag and barricade health', 110, 0),
];

/// All supplies. Every supply has 50 levels (one per purchase): the 8 originals plus 40 added in round 9.
final List<ShopItem> kShopItems = [
  for (final s in _kBaseShop) ShopItem(s.id, s.name, s.kanji, s.desc, s.cost, 50),
  ...buildRound9Shop(),
];

/// Supplies that make no sense when fighting alone.
const Set<String> _kBaseAllyShopIds = {'revive', 'allyhp', 'allyregen'};
final Set<String> kAllyShopIds = {..._kBaseAllyShopIds, ...kAllySupplyIds};

// ───────────────────────── Achievements ─────────────────────────
class AchDef {
  final String id, name, kanji, desc;
  // Data-driven achievements (kind != ''): n = threshold, d = difficulty (-1 = any) or campaign index.
  final String kind;
  final int n, d;
  const AchDef(this.id, this.name, this.kanji, this.desc, {this.kind = '', this.n = 0, this.d = -1});
}

const List<AchDef> _baseAchievements = [
  AchDef('first_blood', 'First Blood', '初', 'Defeat your first zombie'),
  AchDef('slayer100', 'Hundred Cuts', '百', 'Defeat 100 zombies in total'),
  AchDef('slayer1000', 'Thousand Petals', '千', 'Defeat 1000 zombies in total'),
  AchDef('wave5', 'Dawn Guard', '五', 'Reach wave 5'),
  AchDef('wave10', 'Tenth Moon', '十', 'Reach wave 10'),
  AchDef('wave20', 'Twenty Winters', '廿', 'Reach wave 20'),
  AchDef('wave30', 'Undying Blade', '卅', 'Reach wave 30'),
  AchDef('boss', 'Giant Slayer', '鬼', 'Defeat a boss zombie'),
  AchDef('demolition', 'Chain Blossom', '爆', 'Defeat 10 zombies with a single explosion'),
  AchDef('healer', 'Hand of Mercy', '癒', 'Revive a fallen ally'),
  AchDef('arsenal', 'Master of Arms', '武', 'Own 5 weapons at once'),
  AchDef('rich', 'Golden Koban', '小', 'Collect 500 coins in one run'),
  AchDef('ri10', 'Beyond the Form', '離', 'Reach wave 10 on Ri difficulty'),
  AchDef('untouched', 'Untouchable', '無', 'Clear a wave (5+) without taking damage'),
  AchDef('veteran', 'Seasoned Warrior', '歴', 'Complete 10 runs'),
  AchDef('pyro', 'Dragon Breath', '炎', 'Burn 50 zombies to death'),
  AchDef('grenadier', 'Hanabi Master', '玉', 'Defeat 5 zombies with one grenade, shell or rocket'),
  AchDef('swordsman', 'Hundred Slashes', '刀', 'Defeat 100 zombies with melee weapons'),
  AchDef('horde1', 'Tide Breaker', '波', 'Survive a campaign horde'),
  AchDef('camp1', 'Road Opened', '道', 'Complete your first campaign'),
  AchDef('camp_all', 'Blossom Legend', '伝', 'Complete all 14 campaigns'),
  AchDef('maps10', 'Wanderer', '旅', 'Unlock 10 maps'),
];

String _fmt(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// The 78 achievements added for long-term progress. Each is checked from the Game by `kind`.
List<AchDef> _buildNewAchievements() {
  final out = <AchDef>[];
  void fam(String kind, List<int> ns, List<String> names, List<String> kanji, String Function(int) desc, {int d = -1}) {
    for (var i = 0; i < ns.length; i++) {
      out.add(AchDef('${kind}_${d >= 0 ? '${d}_' : ''}${ns[i]}', names[i], kanji[i], desc(ns[i]), kind: kind, n: ns[i], d: d));
    }
  }

  fam('kills_total', [250, 500, 2500, 5000, 10000, 25000], ['Petal Storm', 'Five Hundred Falls', 'Rising Tide', 'Reaper of Sakura', 'Ten Thousand Graves', 'Legend of the Blade'],
      ['嵐', '伍', '潮', '死', '万', '神'], (n) => 'Defeat ${_fmt(n)} zombies in total');
  fam('kills_run', [50, 150, 300, 600, 1000, 2000], ['Warm-Up', 'Bloodied Blade', 'Rampage', 'Massacre of Blossoms', 'One-Samurai Army', 'Unstoppable'],
      ['暖', '血', '暴', '殺', '軍', '無'], (n) => 'Defeat $n zombies in a single run');
  fam('wave', [3, 15, 25, 40, 50], ['First Steps', 'Fifteenth Dawn', 'Twenty-Fifth Gate', 'Fortieth Moon', 'Half a Hundred'],
      ['三', '拾', '門', '月', '半'], (n) => 'Reach wave $n in Survival');
  fam('wave_d', [15], ['Gentle Master'], ['優'], (n) => 'Reach wave $n on Shu difficulty', d: 0);
  fam('wave_d', [20], ['Ri-Born Survivor'], ['離'], (n) => 'Reach wave $n on Ri difficulty', d: 2);
  fam('boss_total', [5, 10, 25, 50], ['Giant Hunter', 'Oni Bane', 'Nightmare Breaker', 'Yokai Scourge'], ['狩', '鬼', '悪', '妖'], (n) => 'Defeat $n boss zombies in total');
  fam('boss_run', [3], ['Triple Fall'], ['三'], (n) => 'Defeat $n bosses in a single run');
  fam('melee_total', [500, 1000, 2500], ['Blade Dancer', 'Steel Rain', 'Sword Saint'], ['舞', '鋼', '聖'], (n) => 'Defeat ${_fmt(n)} zombies with melee weapons');
  fam('burn_total', [200, 500, 1000], ['Ember Touch', 'Wildfire', 'Inferno Lord'], ['火', '野', '獄'], (n) => 'Burn ${_fmt(n)} zombies to death');
  fam('rev_total', [5, 25, 100], ['Steady Hands', 'Field Medic', 'Guardian Angel'], ['手', '医', '天'], (n) => 'Revive fallen allies $n times yourself');
  fam('ally_rev_total', [1, 10, 50], ['Brothers Rise', 'Bond of Steel', 'No One Left Behind'], ['兄', '鋼', '誓'], (n) => 'Watch allies revive each other $n time${n == 1 ? '' : 's'}');
  fam('coins_run', [1000, 2500, 5000, 10000], ['Pouch of Koban', 'Merchant Prince', 'Treasure Hoard', 'Dragon Vault'], ['袋', '商', '宝', '竜'], (n) => 'Collect ${_fmt(n)} coins in one run');
  fam('level', [5, 10, 15, 20, 30], ['Apprentice', 'Adept', 'Master', 'Grandmaster', 'Immortal Sage'], ['弟', '達', '師', '宗', '仙'], (n) => 'Reach level $n in a run');
  fam('runs', [25, 50, 100], ['Dedicated', 'Relentless', 'Centurion'], ['志', '倦', '百'], (n) => 'Complete $n runs');
  fam('honor_total', [500, 2000, 10000, 50000], ['Honorable', 'Esteemed', 'Revered', 'Daimyo of Honor'], ['誉', '尊', '崇', '大'], (n) => 'Earn ${_fmt(n)} honor in total');
  fam('stages_total', [5, 10, 20, 30], ['Road Walker', 'Trail Blazer', 'Pathfinder', 'Master of the Road'], ['歩', '拓', '導', '極'], (n) => 'Clear $n campaign stages in total');
  for (var c = 0; c < 14; c++) {
    const names = [
      'Blossom Road Victor', 'Moonshadow Victor', 'Snow Pilgrim Victor', 'Crimson Castle Victor', 'Harbor Victor', 'Yomi Gate Victor', 'Heaven Finale Victor',
      'Maple Pass Victor', 'Hot Spring Victor', 'Battlefield Victor', 'Wisteria Victor', 'Tea Hills Victor', 'Zen Requiem Victor', 'Festival Victor'
    ];
    const kj = ['桜', '月', '雪', '紅', '潮', '黄', '天', '楓', '湯', '戦', '藤', '茶', '禅', '祭'];
    const cn = [
      'The Blossom Road', 'Moonshadow Bamboo', 'Snow Lantern Pilgrimage', 'Crimson Castle', 'Tide-Song Harbor', 'Torii of Yomi', "Heaven's Cherry Finale",
      'Autumn Maple Pass', 'Hot Spring Mist', 'Ghost Battlefield', 'Wisteria Dreamway', 'Tea Hills Uprising', 'Zen Garden Requiem', 'Night Festival Inferno'
    ];
    out.add(AchDef('camp_done_$c', names[c], kj[c], 'Complete the campaign "${cn[c]}"', kind: 'camp_done', n: c, d: c));
  }
  out.add(const AchDef('camp_ri', 'Shogun of Ri', '将', 'Complete a campaign on Ri difficulty', kind: 'camp_ri'));
  fam('hordes_total', [5, 10, 25, 50], ['Wave Rider', 'Tide Turner', 'Sea Splitter', 'Storm of Titans'], ['乗', '転', '裂', '嵐'], (n) => 'Survive $n campaign hordes in total');
  fam('hordes_run', [3], ['Triple Tide'], ['三'], (n) => 'Survive $n hordes in a single stage');
  out.add(const AchDef('flawless', 'Unbroken Line', '陣', 'Clear a campaign stage without any ally falling', kind: 'flawless'));
  fam('arsenal', [8, 12], ['Walking Armory', 'Weapon Master of Edo'], ['庫', '匠'], (n) => 'Own $n weapons at once');
  fam('time_run', [5, 10, 20, 30], ['Five Minutes of Peace', 'Ten Minute Vigil', 'Twenty Minute Watch', 'Half-Hour Legend'], ['五', '十', '廿', '卅'], (n) => 'Survive $n minutes in a single run');
  fam('untouched_wave', [10, 15], ['Ghost Step', 'Wind Without a Trace'], ['影', '風'], (n) => 'Clear wave $n or later without taking damage');
  return out;
}

/// Lone Wolf, new blades and Zombie City retaliation. Granted directly from the game code by id.
const List<AchDef> _wolfAchievements = [
  AchDef('wolf_first', 'Lone Wolf', '独', 'Win any Lone Wolf sub-mode'),
  AchDef('wolf_stand', 'Last Man Standing', '砦', 'Win Last Stand'),
  AchDef('wolf_dojo', 'Gatekeeper', '門', 'Win Hold the Dojo'),
  AchDef('wolf_torii', 'Swift Pilgrim', '参', 'Win Race to the Torii'),
  AchDef('wolf_flags', 'Banner Bearer', '旗', 'Win Flag Raid'),
  AchDef('wolf_gas', 'Fog Walker', '霧', 'Win Gas Lockdown'),
  AchDef('wolf_dawn', 'Dawn Breaker', '暁', 'Win Dawn Watch'),
  AchDef('wolf_scroll', 'Keeper of Scrolls', '巻', 'Win Scroll Hunt'),
  AchDef('wolf_duel', 'Oni Slayer', '鬼', 'Win Oni Duel'),
  AchDef('wolf_shadow', 'Night Whisper', '影', 'Win Shadow Infiltration'),
  AchDef('wolf_rush', 'Storm of Steel', '嵐', 'Win Kill Rush'),
  AchDef('wolf_all', 'Wolf of Edo', '狼', 'Win all 10 Lone Wolf sub-modes'),
  AchDef('wolf_ghost', 'Perfect Shadow', '幻', 'Win Shadow Infiltration without raising the alarm'),
  AchDef('wolf_combo30', 'Blade Tempest', '連', 'Reach a 30 combo in Kill Rush'),
  AchDef('wolf_walls10', 'Wall Builder', '壁', 'Raise 10 barricades in one Hold the Dojo run'),
  AchDef('wolf_untouched', 'Untouched Wolf', '無', 'Win a Lone Wolf sub-mode without taking damage'),
  AchDef('wolf_iai5', 'Quick Draw Master', '抜', 'Defeat 5 zombies with a single Iaido draw'),
  AchDef('wolf_stab25', 'Back-Alley Blade', '刺', 'Defeat 25 zombies with backstabs or sneak cuts'),
  AchDef('wolf_guard30', 'Unmoving Oak', '樫', 'Deflect 30 attacks with the Aiki Bokken'),
  AchDef('wolf_oil', 'Lamplighter', '灯', 'Collect 10 oil flasks in one Dawn Watch'),
  AchDef('bell10', 'Toll the Bell', '鐘', 'Defeat 10 Plague Bells'),
  AchDef('mine5', 'Minefield', '雷', 'Defeat 5 zombies with a single land mine'),
  AchDef('flash20', 'Blinding Light', '光', 'Freeze 20 zombies with a single flashbang'),
  AchDef('city_fight5', 'Fight Back', '反', 'Down 5 enforcers that attacked you in Zombie City'),
  AchDef('city_fight50', 'Street Reckoning', '街', 'Down 50 enforcers in Zombie City in total'),
];

final List<AchDef> kAchievements = [..._baseAchievements, ..._buildNewAchievements(), ..._wolfAchievements];

// ───────────────────────── Maps (25) ─────────────────────────
// ground: 0 grass, 1 stone paving, 2 tatami, 3 wood deck, 4 water, 5 snow, 6 zen sand, 7 dirt path, 8 night cobble, 9 field rows
class MapDef {
  final int index, ground, colA, colB, accent, petal, wallStyle, layout, seed, unlockWave;
  final String name, kanji;
  final double night, width, height;
  final List<int> objs;
  const MapDef(this.index, this.name, this.kanji, this.ground, this.colA, this.colB, this.accent, this.petal, this.night,
      this.wallStyle, this.layout, this.seed, this.unlockWave, this.width, this.height, this.objs);
}

typedef _MS = (String, String, int, int, int, int, int, double);

const List<_MS> _mapSeeds = [
  ('Sakura Garden Path', '桜の庭', 0, 0xFF5E8C4A, 0xFF6FA05A, 0xFFFFB7C5, 0xFFFFC2D1, 0.0),
  ('Dojo Courtyard', '道場', 3, 0xFFA98458, 0xFF96734A, 0xFFE8D4A8, 0xFFFFC2D1, 0.0),
  ('Moonlit Bamboo Grove', '竹林', 7, 0xFF3E6B4B, 0xFF335A3F, 0xFFB8E8A0, 0xFFDDEEFF, 0.35),
  ('Koi Pond Terrace', '鯉池', 4, 0xFF3F7F9F, 0xFF356F8E, 0xFFFF9A6B, 0xFFFFB7C5, 0.0),
  ('Torii Shrine Grounds', '鳥居', 1, 0xFF8A8F98, 0xFF7A808A, 0xFFD94A3A, 0xFFFFC2D1, 0.0),
  ('Castle Keep Yard', '城', 1, 0xFF77727C, 0xFF6A6572, 0xFFE8D4A8, 0xFFFFD6E0, 0.1),
  ('Tatami Great Hall', '畳の間', 2, 0xFFC9B66F, 0xFFBBA862, 0xFF7A2E2E, 0xFFFFC2D1, 0.0),
  ('Misty Mountain Pass', '霧山', 7, 0xFF6B7A68, 0xFF5E6E5C, 0xFFDDE8F0, 0xFFFFE0E8, 0.2),
  ('Seaside Fishing Village', '漁村', 6, 0xFFCDB98A, 0xFFBFAB7C, 0xFF4A8FB5, 0xFFFFC2D1, 0.0),
  ('Snowy Mountain Temple', '雪寺', 5, 0xFFE6EEF5, 0xFFD4E0EC, 0xFFB3342E, 0xFFFFD0DC, 0.1),
  ('Autumn Maple Road', '紅葉', 7, 0xFF8A6A3A, 0xFF7A5C30, 0xFFE0602A, 0xFFFFA070, 0.0),
  ('Hot Spring Retreat', '温泉', 1, 0xFF6F8A93, 0xFF5F7A83, 0xFFFFFFFF, 0xFFFFC2D1, 0.1),
  ('Samurai Barracks', '兵舎', 3, 0xFF7A5E40, 0xFF6A4F36, 0xFFC9A04A, 0xFFFFC2D1, 0.0),
  ('Lantern Festival Night', '祭', 8, 0xFF2B2740, 0xFF25223A, 0xFFFFB84A, 0xFFFFC2D1, 0.55),
  ('Zen Rock Garden', '枯山水', 6, 0xFFD9D2BE, 0xFFCBC4AF, 0xFF6E8B6E, 0xFFFFC2D1, 0.0),
  ('Plum Blossom Orchard', '梅林', 0, 0xFF6B8F55, 0xFF5C7F48, 0xFFE05A8A, 0xFFFFB0C8, 0.0),
  ('Tea Plantation Hills', '茶園', 9, 0xFF5F9A4A, 0xFF4E8A3E, 0xFFB7E08A, 0xFFFFC2D1, 0.0),
  ('Night Market Alley', '夜市', 8, 0xFF332B35, 0xFF2B2430, 0xFFFF6B4A, 0xFFFFC2D1, 0.5),
  ("Shogun's Stronghold", '将軍', 1, 0xFF5A5560, 0xFF4D4954, 0xFFD4A94A, 0xFFFFC2D1, 0.2),
  ('Thousand Torii Tunnel', '千本鳥居', 7, 0xFF4A3A33, 0xFF3F3029, 0xFFE0402A, 0xFFFFC2D1, 0.25),
  ('Wisteria Arbor', '藤棚', 0, 0xFF5F7A66, 0xFF526C5A, 0xFFB48CE0, 0xFFD8B8F5, 0.1),
  ('Blossom Storm Plains', '花嵐', 0, 0xFF7BA05A, 0xFF6D9150, 0xFFFF8FB0, 0xFFFFB7C5, 0.0),
  ('Ghost Battlefield', '古戦場', 8, 0xFF3A3A42, 0xFF32323A, 0xFF9FE0B0, 0xFFE8D0F0, 0.6),
  ('Moon Palace Gardens', '月宮', 1, 0xFF4A5478, 0xFF3F4A6C, 0xFFE8F0FF, 0xFFD8E4FF, 0.45),
  ("Heaven's Cherry Peak", '天桜', 5, 0xFFF0E6EE, 0xFFE4D6E2, 0xFFFF7FA8, 0xFFFFB7C5, 0.0),
];

List<MapDef> _buildMaps() {
  final out = <MapDef>[];
  for (var i = 0; i < _mapSeeds.length; i++) {
    final s = _mapSeeds[i];
    // Every obstacle design appears on at least one map; every map also gets two gas urns.
    final objs = <int>[for (var j = 0; j < 6; j++) (i * 6 + j) % 40, 36 + (i % 4), 36 + ((i + 2) % 4)];
    out.add(MapDef(i, s.$1, s.$2, s.$3, s.$4, s.$5, s.$6, s.$7, s.$8, (i * 3) % 20, i % 8, 1000 + i * 97,
        5 + (i ~/ 8), 2400.0 + (i % 5) * 240, 1800.0 + (i % 3) * 200, objs));
  }
  return out;
}

final List<MapDef> kMaps = _buildMaps();
