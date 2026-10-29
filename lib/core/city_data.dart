// Data for "Zombie City": you are the zombie. Pure Dart (no Flutter imports).

/// Look of a person. hairStyle: 0 bald, 1 short, 2 long, 3 mohawk, 4 bun, 5 ponytail, 6 curly, 7 messy.
/// hat: 0 none, 1 cap, 2 hard hat, 3 kasa, 4 police cap, 5 hood, 6 beret, 7 headband, 8 helmet, 9 mask, 10 toque.
/// outfit: 0 plain, 1 tie, 2 apron, 3 stripe, 4 vest, 5 obi, 6 robe, 7 armor, 8 hoodie, 9 sailor, 10 cross.
/// item: 0 none, 1 briefcase, 2 umbrella, 3 backpack, 4 bag, 5 phone, 6 camera, 7 baton, 8 pistol, 9 rifle,
/// 10 shield, 11 katana, 12 spear, 13 staff, 14 shuriken, 15 sniper, 16 minigun, 17 launcher, 18 guitar,
/// 19 skateboard, 20 tray, 21 canvas, 22 glowstick, 23 cane, 24 nunchaku, 25 balloon.
class PersonStyle {
  final int skin, body, legs, hair, accent;
  final int hairStyle, hat, outfit, item;
  final double size;
  const PersonStyle(this.skin, this.body, this.legs, this.hair, this.accent,
      {this.hairStyle = 1, this.hat = 0, this.outfit = 0, this.item = 0, this.size = 1.0});
}

// ───────────────────────── Zombie avatars (10) ─────────────────────────
class CityZombieDef {
  final String name, kanji, title, desc;
  final PersonStyle style;
  final double hp, speed; // speed in px/s
  final double breath; // bad-breath damage per second
  final double breathRange, burstRadius, burstDmg, burstCd, regen, stealth;
  const CityZombieDef(this.name, this.kanji, this.title, this.desc, this.style, this.hp, this.speed, this.breath, this.breathRange,
      this.burstRadius, this.burstDmg, this.burstCd, this.regen, this.stealth);
}

const List<CityZombieDef> kCityZombies = [
  CityZombieDef('Shambling Salaryman', '社', 'Overtime Undead', 'Balanced. Never clocked out.',
      PersonStyle(0xFF9DB87A, 0xFF39424E, 0xFF22262E, 0xFF1A1A1A, 0xFFB5342E, hairStyle: 1, outfit: 1, item: 1), 130, 150, 36, 215, 165, 70, 7.0, 0.5, 1.0),
  CityZombieDef('Jogger Ghoul', '走', 'Morning Run Gone Wrong', 'Very fast, fragile.',
      PersonStyle(0xFFA8C48A, 0xFF2FA3C8, 0xFF1D3A4A, 0xFF3A2A1A, 0xFFFFE08A, hairStyle: 5, hat: 7), 90, 205, 30, 190, 150, 60, 7.5, 0.4, 1.0),
  CityZombieDef('Rotten Chef', '料', 'Poison Seasoning', 'Foulest breath in the city.',
      PersonStyle(0xFF9AB070, 0xFFEFEFEF, 0xFF2A2A30, 0xFF2A1E14, 0xFFB5342E, hairStyle: 0, hat: 10, outfit: 2), 125, 140, 52, 205, 160, 70, 8.0, 0.4, 1.0),
  CityZombieDef('Schoolgirl Wraith', '学', 'Class Dismissed', 'Huge burst radius, low health.',
      PersonStyle(0xFFB4D0A0, 0xFFF4F4F8, 0xFF1F2A5A, 0xFF1A0E14, 0xFFB5342E, hairStyle: 5, outfit: 9), 85, 165, 30, 195, 230, 80, 8.5, 0.5, 1.0),
  CityZombieDef('Construction Brute', '工', 'Heavy Machinery', 'Tough and slow.',
      PersonStyle(0xFF8FA672, 0xFFE8A93A, 0xFF3A4A5A, 0xFF2A2A2A, 0xFFEEEEEE, hairStyle: 1, hat: 2, outfit: 4), 230, 120, 34, 200, 165, 90, 8.0, 1.0, 0.9),
  CityZombieDef('Punk Revenant', '髪', 'Anarchy in the UK-yo', 'Short burst cooldown.',
      PersonStyle(0xFFA0BE82, 0xFF222226, 0xFF3A1A3A, 0xFFE83A8A, 0xFFB8C0D0, hairStyle: 3, outfit: 8), 105, 160, 33, 195, 170, 65, 4.8, 0.4, 1.0),
  CityZombieDef('Plague Nurse', '看', 'Night Shift', 'Heals herself steadily.',
      PersonStyle(0xFFB0CC96, 0xFFF4EAEA, 0xFFE8D0D4, 0xFF3A2A2A, 0xFFD43A4A, hairStyle: 4, hat: 6, outfit: 10), 120, 148, 32, 200, 160, 70, 7.5, 3.2, 1.0),
  CityZombieDef('Sumo Bloat', '相', 'Heavyweight Champion', 'Massive health, slow, wide breath.',
      PersonStyle(0xFFA4BC84, 0xFF8A6A4A, 0xFF4A3A2A, 0xFF1A1A1A, 0xFFD4A94A, hairStyle: 4, outfit: 5, size: 1.3), 280, 105, 38, 235, 190, 90, 8.5, 0.8, 0.8),
  CityZombieDef('Idol Siren', '歌', 'Last Encore', 'Long-range breath, quick feet.',
      PersonStyle(0xFFB4D8A6, 0xFFFF7AC0, 0xFF5A2A6A, 0xFF7A3AE0, 0xFFFFE08A, hairStyle: 2, outfit: 3, item: 22), 95, 175, 34, 265, 150, 60, 7.5, 0.5, 1.0),
  CityZombieDef('Hollow Monk', '僧', 'Silent Vow', 'Hard to notice. Civilians stay unaware longer.',
      PersonStyle(0xFF98B07C, 0xFF6A4A2A, 0xFF3A2A1A, 0xFF1A1A1A, 0xFFD4A94A, hairStyle: 0, hat: 3, outfit: 6, item: 13), 125, 150, 33, 205, 165, 70, 7.5, 0.6, 1.6),
];

// ───────────────────────── Civilians (20) ─────────────────────────
class CivilianDef {
  final String name;
  final PersonStyle style;
  final double speed, hp, nerve; // nerve: how far away they notice a zombie
  const CivilianDef(this.name, this.style, this.speed, this.hp, this.nerve);
}

const List<CivilianDef> kCivilians = [
  CivilianDef('Salaryman', PersonStyle(0xFFF0C8A0, 0xFF39424E, 0xFF22262E, 0xFF1A1A1A, 0xFFB5342E, outfit: 1, item: 1), 100, 50, 170),
  CivilianDef('Office Lady', PersonStyle(0xFFF7D9C4, 0xFF8A4A6A, 0xFF2A2A34, 0xFF2A1A14, 0xFFEEEEEE, hairStyle: 2, item: 4), 100, 45, 170),
  CivilianDef('Schoolboy', PersonStyle(0xFFF0C8A0, 0xFFF4F4F8, 0xFF1F2A5A, 0xFF1A1A1A, 0xFF3A6BD0, hairStyle: 7, item: 3), 120, 40, 150),
  CivilianDef('Schoolgirl', PersonStyle(0xFFF7D9C4, 0xFFF4F4F8, 0xFF1F2A5A, 0xFF2A1A14, 0xFFB5342E, hairStyle: 5, outfit: 9, item: 3), 120, 40, 150),
  CivilianDef('Tourist', PersonStyle(0xFFF0C8A0, 0xFFFF8A4A, 0xFFE8D4A8, 0xFF6A4A2A, 0xFF3AA0C8, hat: 1, outfit: 4, item: 6), 90, 50, 120),
  CivilianDef('Shopkeeper', PersonStyle(0xFFE8BE94, 0xFFE8E0D0, 0xFF4A3A2A, 0xFF2A2A2A, 0xFF3A8A4A, hat: 7, outfit: 2), 85, 55, 150),
  CivilianDef('Grandma', PersonStyle(0xFFF0D0B0, 0xFF7A5A8A, 0xFF4A3A4A, 0xFFE8E8E8, 0xFFD4A94A, hairStyle: 4, outfit: 6, item: 23), 55, 35, 140),
  CivilianDef('Grandpa', PersonStyle(0xFFE8BE94, 0xFF5A6A4A, 0xFF3A3A2A, 0xFFE0E0E0, 0xFF8A5A2B, hairStyle: 0, hat: 6, item: 23), 55, 40, 140),
  CivilianDef('Little Kid', PersonStyle(0xFFF7D9C4, 0xFFFFD04A, 0xFF3A6BD0, 0xFF3A2A1A, 0xFFFF5A5A, hairStyle: 7, item: 25, size: 0.72), 130, 25, 190),
  CivilianDef('Ramen Chef', PersonStyle(0xFFF0C8A0, 0xFFF4F4F8, 0xFF2A2A30, 0xFF1A1A1A, 0xFFB5342E, hairStyle: 0, hat: 10, outfit: 2), 90, 55, 130),
  CivilianDef('Delivery Rider', PersonStyle(0xFFE8BE94, 0xFF3AB060, 0xFF2A3A2A, 0xFF1A1A1A, 0xFFFFE08A, hat: 8, item: 3), 125, 50, 180),
  CivilianDef('Umbrella Commuter', PersonStyle(0xFFF0C8A0, 0xFF5A5A6A, 0xFF2A2A34, 0xFF1A1A1A, 0xFFFF5AA0, hairStyle: 2, item: 2), 95, 45, 150),
  CivilianDef('Jogger', PersonStyle(0xFFE8BE94, 0xFFFF5A8A, 0xFF2A2A3A, 0xFF3A2A1A, 0xFFFFFFFF, hairStyle: 5, hat: 7), 150, 45, 200),
  CivilianDef('Street Musician', PersonStyle(0xFFE8BE94, 0xFF8A3A3A, 0xFF2A2A2A, 0xFF1A1A1A, 0xFFD4A94A, hairStyle: 6, outfit: 8, item: 18), 80, 50, 90),
  CivilianDef('Photographer', PersonStyle(0xFFF0C8A0, 0xFF6A6A4A, 0xFF3A3A2A, 0xFF2A1A14, 0xFFEEEEEE, hat: 1, outfit: 4, item: 6), 90, 50, 80),
  CivilianDef('Skater Teen', PersonStyle(0xFFF0C8A0, 0xFF3A3A4A, 0xFF1A1A2A, 0xFF1A1A1A, 0xFF3AD0A0, hat: 1, outfit: 8, item: 19), 115, 45, 160),
  CivilianDef('Idol Fan', PersonStyle(0xFFF7D9C4, 0xFF2A2A5A, 0xFF1A1A2A, 0xFF1A1A1A, 0xFFFF7AC0, hairStyle: 7, outfit: 3, item: 22), 100, 40, 80),
  CivilianDef('Barista', PersonStyle(0xFFF0C8A0, 0xFF6A4A2A, 0xFF2A2A2A, 0xFF3A2A1A, 0xFFEEE6D8, hairStyle: 4, outfit: 2, item: 20), 95, 45, 150),
  CivilianDef('Street Artist', PersonStyle(0xFFE8BE94, 0xFFE8D4A8, 0xFF4A4A6A, 0xFF1A1A1A, 0xFFE83A3A, hairStyle: 6, hat: 6, item: 21), 85, 45, 70),
  CivilianDef('Takoyaki Vendor', PersonStyle(0xFFE8BE94, 0xFFD4A94A, 0xFF3A2A1A, 0xFF1A1A1A, 0xFFFFFFFF, hairStyle: 0, hat: 7, outfit: 2, item: 20), 80, 60, 100),
];

// ───────────────────────── Enforcers (18) ─────────────────────────
/// cls: 0 police, 1 military, 2 samurai, 3 ninja, 4 martial artist.
const List<String> kEnforcerClassNames = ['Police', 'Military', 'Samurai', 'Ninja', 'Martial Artists'];
const List<int> kEnforcerClassColors = [0xFF3A6BD0, 0xFF6A8A3A, 0xFFC8283A, 0xFF8A4AC8, 0xFFE8903A];

class EnforcerDef {
  final String name, kanji;
  final int cls, minLevel;
  final double hp, speed, dmg; // hp is only used for visuals; enforcers cannot be hurt by zombies
  final bool ranged;
  final double range, rate, projSpeed, knock, weight;
  final int projKind; // 0 bullet, 1 shuriken, 2 heavy round
  final int projColor;
  final PersonStyle style;
  const EnforcerDef(this.name, this.kanji, this.cls, this.minLevel, this.hp, this.speed, this.dmg, this.ranged, this.range, this.rate,
      this.projSpeed, this.projKind, this.projColor, this.knock, this.weight, this.style);
}

const List<EnforcerDef> kEnforcers = [
  // police
  EnforcerDef('Beat Cop', '巡', 0, 1, 80, 150, 9, false, 38, 1.4, 0, 0, 0, 40, 3.0, PersonStyle(0xFFF0C8A0, 0xFF2A4A8A, 0xFF1A2A4A, 0xFF1A1A1A, 0xFFE8D4A8, hat: 4, outfit: 3, item: 7)),
  EnforcerDef('Pistol Officer', '警', 0, 2, 80, 150, 8, true, 360, 1.5, 620, 0, 0xFFFFE08A, 0, 2.5, PersonStyle(0xFFE8BE94, 0xFF2A4A8A, 0xFF1A2A4A, 0xFF2A1A14, 0xFFE8D4A8, hat: 4, outfit: 3, item: 8)),
  EnforcerDef('Riot Shield Cop', '盾', 0, 3, 140, 120, 12, false, 44, 1.0, 0, 0, 0, 260, 1.8, PersonStyle(0xFFF0C8A0, 0xFF1A2A4A, 0xFF121A2A, 0xFF1A1A1A, 0xFF8AB0E0, hat: 8, outfit: 7, item: 10)),
  EnforcerDef('SWAT Rifleman', '特', 0, 4, 110, 165, 10, true, 460, 3.2, 760, 0, 0xFFFFE08A, 0, 1.8, PersonStyle(0xFFE8BE94, 0xFF1F2A33, 0xFF161C22, 0xFF1A1A1A, 0xFFB8C0D0, hat: 8, outfit: 7, item: 9)),
  // military
  EnforcerDef('Army Soldier', '兵', 1, 4, 120, 165, 11, true, 480, 2.8, 780, 0, 0xFFFFD070, 0, 2.4, PersonStyle(0xFFE8BE94, 0xFF4A5A2A, 0xFF3A4A22, 0xFF2A1A14, 0xFF8A9A5A, hat: 8, outfit: 4, item: 9)),
  EnforcerDef('Marksman', '狙', 1, 5, 90, 125, 30, true, 720, 0.6, 1250, 2, 0xFFFFFFFF, 0, 1.2, PersonStyle(0xFFE8BE94, 0xFF3A4A2A, 0xFF2A3A1A, 0xFF1A1A1A, 0xFF6A7A4A, hat: 5, outfit: 4, item: 15)),
  EnforcerDef('Heavy Gunner', '重', 1, 6, 220, 105, 7, true, 440, 9.0, 760, 0, 0xFFFF9A4A, 0, 1.2, PersonStyle(0xFFE8BE94, 0xFF3A3F2A, 0xFF2A2F1A, 0xFF1A1A1A, 0xFFB8A04A, hat: 8, outfit: 7, item: 16, size: 1.15)),
  EnforcerDef('Grenadier', '榴', 1, 6, 130, 135, 26, true, 520, 0.8, 520, 2, 0xFFFF7A3A, 120, 1.2, PersonStyle(0xFFE8BE94, 0xFF4A5A2A, 0xFF3A4A22, 0xFF3A2A1A, 0xFFFF7A3A, hat: 8, outfit: 4, item: 17)),
  // samurai
  EnforcerDef('Ashigaru Spearman', '槍', 2, 5, 130, 150, 14, false, 74, 1.1, 0, 0, 0, 80, 2.2, PersonStyle(0xFFE8BE94, 0xFF8A3A2A, 0xFF3A2A1A, 0xFF1A1A1A, 0xFFD4A94A, hat: 3, outfit: 7, item: 12)),
  EnforcerDef('Ronin', '浪', 2, 6, 140, 190, 16, false, 52, 2.4, 0, 0, 0, 90, 2.0, PersonStyle(0xFFE8BE94, 0xFF4A4A5A, 0xFF2A2A3A, 0xFF1A1A1A, 0xFF9A9AAA, hairStyle: 2, outfit: 6, item: 11)),
  EnforcerDef('Kenshi Master', '剣', 2, 7, 190, 215, 24, false, 56, 2.8, 0, 0, 0, 140, 1.5, PersonStyle(0xFFE8BE94, 0xFFC8283A, 0xFF1A1A2A, 0xFF1A1A1A, 0xFFD4A94A, hairStyle: 4, outfit: 5, item: 11, size: 1.08)),
  // ninja
  EnforcerDef('Genin', '忍', 3, 5, 80, 215, 11, false, 40, 2.2, 0, 0, 0, 50, 2.0, PersonStyle(0xFFE8BE94, 0xFF2A2A3A, 0xFF1A1A2A, 0xFF1A1A1A, 0xFF6A4AC8, hat: 9, item: 11)),
  EnforcerDef('Shuriken Thrower', '手', 3, 6, 80, 185, 10, true, 420, 1.8, 650, 1, 0xFFB8C0D0, 0, 2.0, PersonStyle(0xFFE8BE94, 0xFF3A2A4A, 0xFF1A1A2A, 0xFF1A1A1A, 0xFF8A4AC8, hat: 9, item: 14)),
  EnforcerDef('Shadow Assassin', '影', 3, 7, 110, 245, 22, false, 44, 3.0, 0, 0, 0, 110, 1.6, PersonStyle(0xFFE8BE94, 0xFF1A1A22, 0xFF101018, 0xFF1A1A1A, 0xFFC8283A, hat: 9, item: 11)),
  // martial artists
  EnforcerDef('Karateka', '空', 4, 3, 100, 170, 10, false, 40, 1.8, 0, 0, 0, 120, 2.4, PersonStyle(0xFFF0C8A0, 0xFFF4F4F8, 0xFFF4F4F8, 0xFF1A1A1A, 0xFF1A1A1A, hat: 7, outfit: 5)),
  EnforcerDef('Shaolin Monk', '少', 4, 4, 120, 160, 12, false, 72, 1.6, 0, 0, 0, 140, 2.0, PersonStyle(0xFFE8BE94, 0xFFE8903A, 0xFF8A4A1A, 0xFF1A1A1A, 0xFFB5342E, hairStyle: 0, outfit: 6, item: 13)),
  EnforcerDef('Muay Thai Fighter', '拳', 4, 5, 130, 200, 13, false, 42, 2.6, 0, 0, 0, 160, 1.8, PersonStyle(0xFFE0B088, 0xFF2A5AA0, 0xFFC8283A, 0xFF1A1A1A, 0xFFFFE08A, hairStyle: 3, outfit: 3)),
  EnforcerDef('Capoeira Master', '舞', 4, 6, 110, 205, 14, false, 46, 2.4, 0, 0, 0, 180, 1.6, PersonStyle(0xFFB8845A, 0xFFF4F4F8, 0xFF3AA060, 0xFF1A1A1A, 0xFFFFD04A, hairStyle: 6, outfit: 3)),
];

// ───────────────────────── Wanted levels ─────────────────────────
const List<String> kWantedKanji = ['一', '二', '三', '四', '五', '六', '七'];
const List<String> kWantedNames = ['Disturbance', 'Public Panic', 'Riot', 'Outbreak', 'Martial Law', 'Total Lockdown', 'Annihilation Order'];

/// Enforcers alive at once for each wanted level (index = level).
const List<int> kWantedForce = [0, 2, 4, 7, 10, 14, 19, 25];

// ───────────────────────── Upgrades ─────────────────────────
class CityUpgrade {
  final String id, name, kanji, desc;
  final int max;
  const CityUpgrade(this.id, this.name, this.kanji, this.desc, this.max);
}

const List<CityUpgrade> kCityUpgrades = [
  CityUpgrade('breath', 'Rancid Breath', '息', '+22% bad breath damage', 6),
  CityUpgrade('range', 'Long Exhale', '吐', '+12% breath range', 5),
  CityUpgrade('radius', 'Wider Bloom', '爆', '+14% burst radius', 5),
  CityUpgrade('burstdmg', 'Rotten Core', '腐', '+25% burst damage', 5),
  CityUpgrade('burstcd', 'Quick Bloom', '速', '-12% burst cooldown', 5),
  CityUpgrade('speed', 'Restless Legs', '走', '+7% movement speed', 5),
  CityUpgrade('maxhp', 'Thick Hide', '皮', '+20% max health and a little healing', 6),
  CityUpgrade('regen', 'Undying Flesh', '癒', 'Regenerate +1.5 HP per second', 5),
  CityUpgrade('convert', 'Contagion', '伝', '+2 infected followers allowed, and they are tougher', 5),
  CityUpgrade('stealth', 'Shadow Gait', '影', 'Lose the law faster; civilians notice you later', 4),
  CityUpgrade('allies', 'Pack Bond', '絆', 'Allies and followers get +20% health and damage', 4),
];

// ───────────────────────── Cities (10) ─────────────────────────
class CityMapDef {
  final String name, kanji, desc;
  final int cols, rows, seed;
  final double block, street, park;
  final int lotsMax, crowd;
  final int road, lane, sidewalk, grass, accent;
  final List<int> buildings;
  const CityMapDef(this.name, this.kanji, this.desc, this.cols, this.rows, this.block, this.street, this.park, this.lotsMax, this.crowd, this.seed,
      this.road, this.lane, this.sidewalk, this.grass, this.accent, this.buildings);
}

const List<CityMapDef> kCities = [
  CityMapDef('Shibuya Scramble', '渋谷', 'Packed crossings and narrow blocks. Crowds everywhere.', 7, 5, 430, 190, 0.05, 3, 110, 11, 0xFF34363E, 0xFFE8E0C0, 0xFF8A8A92, 0xFF3A6A3A, 0xFFFF5AA0,
      [0xFF5A6A8A, 0xFF7A5A6A, 0xFF4A6A7A, 0xFF8A7A5A, 0xFF6A5A8A]),
  CityMapDef('Akihabara Neon', '秋葉', 'Electric town: tight streets under glowing signs.', 7, 5, 400, 170, 0.04, 4, 100, 12, 0xFF2A2C36, 0xFFB8E0FF, 0xFF7A7A92, 0xFF2F5A3A, 0xFF3AE0FF,
      [0xFF4A4A7A, 0xFF6A3A7A, 0xFF3A5A8A, 0xFF7A4A5A, 0xFF4A7A7A]),
  CityMapDef('Dotonbori Nights', '道頓', 'Lantern-lit food streets of Osaka.', 6, 5, 470, 200, 0.06, 3, 100, 13, 0xFF3A3236, 0xFFFFD08A, 0xFF8A7A72, 0xFF3A6A3A, 0xFFFF7A3A,
      [0xFF8A4A3A, 0xFF7A5A3A, 0xFF9A6A4A, 0xFF6A4A4A, 0xFF8A6A5A]),
  CityMapDef('Gion Old Town', '祇園', 'Wooden townhouses along quiet lanes.', 8, 5, 380, 150, 0.08, 4, 85, 14, 0xFF4A4238, 0xFFD8C8A0, 0xFF9A8A72, 0xFF4A7A3A, 0xFFC8283A,
      [0xFF7A5A3A, 0xFF8A6A4A, 0xFF6A4A2A, 0xFF9A7A52, 0xFF5A4A3A]),
  CityMapDef('Roppongi Heights', '六本', 'Wide plazas between glass towers.', 5, 4, 640, 240, 0.10, 2, 95, 15, 0xFF30343C, 0xFFD0D8E0, 0xFF9A9AA6, 0xFF3A7A4A, 0xFF8AB0FF,
      [0xFF5A7A9A, 0xFF4A6A8A, 0xFF6A8AAA, 0xFF4A5A7A, 0xFF7A8A9A]),
  CityMapDef('Ueno Park District', '上野', 'Green blocks and museum lanes.', 6, 5, 520, 200, 0.30, 3, 90, 16, 0xFF383A40, 0xFFE8E0C0, 0xFF8A9A8A, 0xFF4A8A4A, 0xFF7AD08A,
      [0xFF7A6A5A, 0xFF8A7A6A, 0xFF6A5A4A, 0xFF9A8A72, 0xFF5A6A5A]),
  CityMapDef('Yokohama Bay', '横浜', 'Broad harbor avenues and warehouse rows.', 6, 4, 560, 260, 0.08, 2, 90, 17, 0xFF2E3640, 0xFFE0E8F0, 0xFF8A98A6, 0xFF3A6A5A, 0xFF3AB0E0,
      [0xFF5A7A8A, 0xFF6A6A7A, 0xFF4A6A6A, 0xFF7A8A8A, 0xFF5A5A6A]),
  CityMapDef('Ginza Avenue', '銀座', 'Luxury boulevards, long straight lines.', 5, 5, 500, 280, 0.05, 3, 95, 18, 0xFF2E2E36, 0xFFF0E0B0, 0xFFA0A0AA, 0xFF3A6A4A, 0xFFE8C84A,
      [0xFF7A7A8A, 0xFF8A8A9A, 0xFF6A6A7A, 0xFF9A8A7A, 0xFF7A6A7A]),
  CityMapDef('Asakusa Temple Town', '浅草', 'Shrine gates and market arcades.', 7, 4, 450, 190, 0.14, 3, 95, 19, 0xFF403830, 0xFFE0C898, 0xFF9A8A6A, 0xFF4A7A3A, 0xFFD04A3A,
      [0xFF8A5A3A, 0xFF7A4A3A, 0xFF9A6A3A, 0xFF6A4A3A, 0xFF8A6A4A]),
  CityMapDef('Harajuku Alleys', '原宿', 'Fashion lanes and tiny colourful shops.', 8, 6, 360, 150, 0.06, 4, 110, 20, 0xFF3A363E, 0xFFFFE0F0, 0xFF9A8A9A, 0xFF4A7A4A, 0xFFFF7AC0,
      [0xFF9A5A8A, 0xFF5A8A9A, 0xFF9A8A4A, 0xFF7A5A9A, 0xFF5A9A7A]),
];
