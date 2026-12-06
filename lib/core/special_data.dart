// Special Ops 特殊作戦: static content for the three extra game modes (Panel Siege, Turret Zone, Air Support).
// Pure Dart (no Flutter imports).
import 'data.dart';

enum SpecialKind { siege, turret, air, riot, road, mech, tank, escort, mecha, castle }

class SpecialModeDef {
  final SpecialKind kind;
  final String id, name, kanji, tagline, rules;
  final bool endless; // true: endless waves with a shop between them
  final int honorBase;
  const SpecialModeDef(this.kind, this.id, this.name, this.kanji, this.tagline, this.rules, this.endless, this.honorBase);
  int get index => kind.index;
}

const List<SpecialModeDef> kSpecialModes = [
  SpecialModeDef(
      SpecialKind.siege,
      'siege',
      'Panel Siege',
      '制御盤',
      'Power up 6-10 control panels, then reach the extraction point.',
      'Fight through a ruined city, mall, arena or coliseum. Hold E (interact) next to a control panel to activate it. '
          'Every panel blasts a loud alarm and draws a bigger horde. Activate them all, then every survivor must reach the final point.',
      false,
      320),
  SpecialModeDef(
      SpecialKind.turret,
      'turret',
      'Turret Zone',
      '銃塔地帯',
      'Roam the central zone while machine gun turrets cover both flanks.',
      'One fortified zone sits in the middle of the map with unique machine gun turrets on its west and east sides. '
          'Turrets overheat and go silent until they cool down, so keep moving. Endless waves.',
      true,
      300),
  SpecialModeDef(
      SpecialKind.air,
      'air',
      'Air Support',
      '航空支援',
      'Call in massive air strikes. Mind the danger close.',
      'Choose a strike, aim and call it yourself, or let the CPU pilot decide where to hit using the doctrine you select. '
          'Every strike has a cooldown, covers a huge area and also hurts survivors who stand too close. Endless waves.',
      true,
      300),
  SpecialModeDef(
      SpecialKind.riot,
      'riot',
      'Riot Wall',
      '盾壁',
      'No weapons. Only a riot shield. Reach the glowing destination.',
      'Every survivor carries a riot shield and nothing else. An endless crowd of ordinary zombies spits long-range bad breath waves at you. '
          'Every zombie attack, breath wave or bite, bounces off every survivor while the shield holds. A raised shield (right mouse) wears down slower, and a broken one needs a few seconds to recover. Your CPU allies stay with you and only shield. Push on until you stand on the destination at the very far end.',
      false,
      340),
  SpecialModeDef(
      SpecialKind.road,
      'road',
      'Road Rage Escape',
      '走行防衛',
      'Defend your running vehicle until it reaches the escape gate.',
      'Your crew rides a vehicle that keeps looping a road, everybody armed with the one ranged weapon you pick. Zombies on motorcycles, cars, dirty sedans, trucks, tricycles, chopper bikes and dirty bikes chase it from behind, ram it and breathe bad breath on it. '
          'Shoot them down until you pass the escape gate. If the vehicle is destroyed it explodes and you are thrown off.',
      false,
      360),
  SpecialModeDef(
      SpecialKind.mech,
      'mech',
      'Mech Rampage',
      '機甲',
      'Pilot a heavily armored combat suit with one weapon. Endless waves.',
      'Each survivor pilots a mechanized combat suit with a single, never-empty weapon: gatling, M60, homing missiles, rockets, napalm wave or toxic breath wave. '
          'Choose your suit and hold out through endless waves.',
      true,
      320),
  SpecialModeDef(
      SpecialKind.tank,
      'tank',
      'Tank Escort',
      '戦車',
      'Drive a big tank to the glowing destination. Do not let it be destroyed.',
      'Every survivor commands a very big tank with a rotating cannon and machine guns that engage nearby zombies. '
          'Defend the tank at all costs on the long road to the destination. There are no weapon crates, only the cannon and machine guns. If your tank is destroyed, the mission is lost.',
      false,
      360),
  SpecialModeDef(
      SpecialKind.escort,
      'escort',
      'Iron Escort',
      '護送',
      'On foot, guard one huge tank all the way to the destination.',
      'You and your allies walk beside one very large tank that rolls toward the glowing destination by itself and fires its cannon and machine guns at nearby zombies. '
          'It stops if you leave it behind. Defend it at all costs: if the tank is destroyed the mission is lost, and when it reaches the destination you win.',
      false,
      360),
  SpecialModeDef(
      SpecialKind.mecha,
      'mecha',
      'Mecha Onslaught',
      '巨神',
      'Defeat the colossal mecha before it destroys everything.',
      'A titanic combat mecha towers over the battlefield, unleashing waves of fire, toxic gas, lightning, frost, and plasma breath. '
          'Choose your loadout: fight on foot as a survivor, or pilot a combat mech. No endless waves — defeat the mecha to win.',
      false,
      500),
  SpecialModeDef(
      SpecialKind.castle,
      'castle',
      'Castle Defense',
      '城',
      'Hold a great castle against the horde, with towers, walls and a supply cache.',
      'A huge castle stands at the center of the map and the dead come for it. Survivors defend it with their own weapons and the castle towers; between waves you spend coins at the supply cache '
          'on castle repairs, thicker walls and stronger towers. Three types: 20-wave defense (10 castles), endless defense (5 castles) and endless defense in combat mechs (1 colossal castle). '
          'If the castle falls the mission is lost.',
      true,
      420),
];

// ───────────────────────── maps ─────────────────────────
// layout code = 40 + mode * 4 + variant (see World._specialLayout)
typedef _SM = (String, String, int, int, int, int, int, double, int, double, double);

// name, kanji, ground, colA, colB, accent, petal, night, wallStyle, width, height
const List<List<_SM>> _specialSeeds = [
  [
    ('Dead Downtown', '廃都市', 1, 0xFF6C6F78, 0xFF60636C, 0xFFFFC04A, 0xFFFFC2D1, 0.15, 10, 5600, 3800),
    ('Neon Galleria Mall', '商場', 3, 0xFF8E7A68, 0xFF806C5C, 0xFFFF6BA0, 0xFFFFC2D1, 0.05, 14, 5000, 3400),
    ('Gladiator Arena', '闘技場', 7, 0xFF8A6E4C, 0xFF7C6244, 0xFFE0402A, 0xFFFFC2D1, 0.0, 6, 4600, 4000),
    ('Grand Colosseum', '大円形劇場', 6, 0xFFCDB98A, 0xFFBFAB7C, 0xFFB3342E, 0xFFFFD0DC, 0.0, 17, 5400, 4200),
  ],
  [
    ('Plaza of Fountains', '噴水広場', 1, 0xFF7E8590, 0xFF717883, 0xFF6AC8FF, 0xFFFFC2D1, 0.0, 12, 4800, 3400),
    ('Stadium Pitch', '競技場', 0, 0xFF4E8A4A, 0xFF447C41, 0xFFFFFFFF, 0xFFD8FFD0, 0.2, 18, 5200, 3600),
    ('Foundry Yard', '鋳造所', 8, 0xFF3A3640, 0xFF332F3A, 0xFFFF8A2A, 0xFFFFC2D1, 0.45, 10, 5000, 3400),
    ('Harbor Dock', '港埠', 3, 0xFF5E7488, 0xFF52687C, 0xFFFFD35A, 0xFFDDEEFF, 0.1, 15, 5400, 3200),
  ],
  [
    ('Ruined Boulevard', '廃墟大通り', 1, 0xFF70727A, 0xFF646670, 0xFFFF6B4A, 0xFFFFC2D1, 0.1, 10, 5200, 3600),
    ('Desert Airfield', '砂漠飛行場', 6, 0xFFD6C18A, 0xFFC8B37C, 0xFF3A8AD0, 0xFFFFE0A0, 0.0, 17, 5600, 3600),
    ('Refinery Complex', '精油所', 8, 0xFF38343C, 0xFF302C36, 0xFFFF9A2A, 0xFFFFC2D1, 0.5, 10, 5200, 3800),
    ('Fort Perimeter', '要塞外周', 7, 0xFF6A5A44, 0xFF5C4D3A, 0xFFE8D4A8, 0xFFFFC2D1, 0.25, 6, 5400, 3800),
  ],
  [
    ('Burning Highway', '炎上高速', 1, 0xFF5A5A62, 0xFF4E4E58, 0xFFFF7A2A, 0xFFFFC2D1, 0.35, 10, 9600, 2400),
    ('Shuttered Arcade', '閉鎖商店街', 3, 0xFF8A7664, 0xFF7C6858, 0xFFFF6BA0, 0xFFFFC2D1, 0.1, 14, 9600, 2400),
    ('Collapsed Metro', '崩落地下鉄', 8, 0xFF34303A, 0xFF2C2832, 0xFF6AC8FF, 0xFFFFC2D1, 0.55, 12, 9600, 2400),
    ('Border Wall Road', '国境の道', 7, 0xFF8A6E4C, 0xFF7C6244, 0xFFE8D4A8, 0xFFFFD0DC, 0.0, 6, 9600, 2400),
  ],
  [
    ('Coastal Ring Road', '海岸環状線', 1, 0xFF6C7078, 0xFF60646E, 0xFF6AC8FF, 0xFFFFC2D1, 0.05, 10, 6600, 4600),
    ('Desert Circuit', '砂漠周回路', 6, 0xFFD6C18A, 0xFFC8B37C, 0xFFE0402A, 0xFFFFE0A0, 0.0, 17, 6600, 4600),
    ('Night Speedway', '夜間高速環', 8, 0xFF38343C, 0xFF302C36, 0xFFFFD35A, 0xFFFFC2D1, 0.6, 10, 6600, 4600),
    ('Mountain Loop', '山岳周回', 7, 0xFF6A5A44, 0xFF5C4D3A, 0xFF9AE04A, 0xFFFFC2D1, 0.2, 6, 6600, 4600),
  ],
  [
    ('Scrapyard Pit', '廃車場', 7, 0xFF6A5C48, 0xFF5C503E, 0xFFFF9A2A, 0xFFFFC2D1, 0.15, 10, 5600, 3800),
    ('Ruined Plaza', '廃墟広場', 1, 0xFF72757E, 0xFF666972, 0xFF9AE04A, 0xFFFFC2D1, 0.1, 12, 5600, 3800),
    ('Toxic Flats', '毒の平原', 5, 0xFFB8C8B0, 0xFFA8BAA0, 0xFF8AE04A, 0xFFD8FFD0, 0.2, 17, 5600, 3800),
    ('Neon Dockyard', '電脳埠頭', 8, 0xFF2E2A38, 0xFF282430, 0xFFFF4AC8, 0xFFFFC2D1, 0.6, 15, 5600, 3800),
  ],
  [
    ('Eastbound Road', '東行街道', 1, 0xFF70727A, 0xFF646670, 0xFFFFC04A, 0xFFFFC2D1, 0.1, 10, 10800, 3000),
    ('Broken Bridge', '落橋', 3, 0xFF5E7488, 0xFF52687C, 0xFF6AC8FF, 0xFFDDEEFF, 0.1, 15, 10800, 3000),
    ('Fortress Approach', '要塞への道', 7, 0xFF6A5A44, 0xFF5C4D3A, 0xFFE8D4A8, 0xFFFFC2D1, 0.25, 6, 10800, 3000),
    ('Wasteland March', '荒野行軍', 6, 0xFFCDB98A, 0xFFBFAB7C, 0xFFB3342E, 0xFFFFD0DC, 0.0, 17, 10800, 3000),
  ],
  [
    ('Convoy Highway', '護送街道', 1, 0xFF72747C, 0xFF666872, 0xFFFFC04A, 0xFFFFC2D1, 0.15, 10, 10800, 3000),
    ('Ruined Causeway', '廃堤道', 3, 0xFF6E7A88, 0xFF62707E, 0xFF6AC8FF, 0xFFDDEEFF, 0.2, 15, 10800, 3000),
    ('Canyon Pass', '峡谷の関', 7, 0xFF7A5E44, 0xFF6C5238, 0xFFFF9A2A, 0xFFFFC2D1, 0.1, 6, 10800, 3000),
    ('Salt Flat Route', '塩原の道', 6, 0xFFD4D0C0, 0xFFC6C2B2, 0xFF3A8AD0, 0xFFFFFFFF, 0.0, 17, 10800, 3000),
  ],
  [
    ('Mecha Crater', '巨神火口', 8, 0xFF2A1A2E, 0xFF1E1424, 0xFFFF4A8A, 0xFFFFC2D1, 0.7, 19, 7200, 5000),
    ('Scrap Titan Yard', '巨兵屑場', 7, 0xFF4A3A44, 0xFF3A2E36, 0xFFE0402A, 0xFFFFE0A0, 0.5, 10, 6800, 4800),
    ('Furnace Core', '熔核', 8, 0xFF5A1A1A, 0xFF3A0E0E, 0xFFFF7A2A, 0xFFFFB0A0, 0.8, 19, 6000, 6000),
    ('Neon Colossus Plaza', '巨像広場', 3, 0xFF2E1A3A, 0xFF1E142A, 0xFFFF4AC8, 0xFFFFD0F0, 0.6, 14, 7000, 5200),
    ('Volcanic Forge', '火山鍛冶場', 8, 0xFF3A1A12, 0xFF2A100C, 0xFFFF6A1A, 0xFFFFB060, 0.75, 19, 7600, 5200),
    ('Frostbound Citadel', '氷結城塞', 3, 0xFFB8D8EE, 0xFFA8CCE4, 0xFF6AE0FF, 0xFFE8F8FF, 0.25, 17, 10200, 7000),
    ('Spore Cathedral', '胞子大聖堂', 5, 0xFF3C4A34, 0xFF323E2C, 0xFFB0FF4A, 0xFFD8FFB0, 0.55, 19, 10200, 7000),
    ('Stormcaller Plateau', '雷神高原', 7, 0xFF424A5C, 0xFF384050, 0xFFFFE04A, 0xFFFFF4B0, 0.4, 6, 10400, 7000),
    ('Abyssal Throne', '深淵玉座', 8, 0xFF20143A, 0xFF160E2C, 0xFFB06AFF, 0xFFE0C8FF, 0.85, 19, 10800, 7200),
    ('Orbital Dockyard', '軌道造船所', 8, 0xFF2A3448, 0xFF202A3C, 0xFF4AA8FF, 0xFFCCE4FF, 0.55, 15, 10400, 7000),
    ('Maneki Shrine Courtyard', '招き猫の境内', 6, 0xFFD8C0B0, 0xFFCAB2A2, 0xFFFFC857, 0xFFFFC2D1, 0.2, 17, 10400, 7000),
    ('Rusted Harbor Pit', '錆港の穴', 7, 0xFF5A4A40, 0xFF4C3E36, 0xFFFF8A3A, 0xFFFFC2D1, 0.3, 10, 3800, 2900),
    ('Lantern Web Hall', '灯網の間', 8, 0xFF2E2438, 0xFF241C2E, 0xFFFFB84A, 0xFFFFD0A0, 0.65, 14, 4000, 3000),
    ('Collapsed Mine Pit', '崩坑', 7, 0xFF584C3C, 0xFF4A3F32, 0xFFFFD35A, 0xFFFFC2D1, 0.35, 6, 3600, 3200),
  ],
  [
    ('Heron Meadow', '白鷺の野', 0, 0xFF6E9A58, 0xFF628C4E, 0xFFFFD35A, 0xFFFFC2D1, 0.0, 16, 6400, 5200),
    ('Crow Moat Plain', '烏の濠原', 7, 0xFF5E5A4C, 0xFF524E42, 0xFFE0402A, 0xFFFFC2D1, 0.35, 6, 6400, 5200),
    ('Frost Keep Field', '氷雪の野', 3, 0xFFB8D8EE, 0xFFA8CCE4, 0xFF6AE0FF, 0xFFE8F8FF, 0.2, 17, 6400, 5200),
    ('Dune Basin', '砂丘の盆地', 6, 0xFFD6C18A, 0xFFC8B37C, 0xFF3A8AD0, 0xFFFFE0A0, 0.0, 17, 6600, 5200),
    ('Mountain Shelf', '山棚', 7, 0xFF6A5A44, 0xFF5C4D3A, 0xFFE8D4A8, 0xFFFFC2D1, 0.15, 6, 6600, 5400),
    ('Lakeside Shallows', '湖畔の浅瀬', 0, 0xFF5E8A74, 0xFF52806A, 0xFF6AC8FF, 0xFFDDEEFF, 0.1, 15, 6600, 5400),
    ('Bamboo Stockade Grove', '竹林の砦', 0, 0xFF5A8C48, 0xFF4E803E, 0xFF9AE04A, 0xFFD8FFB0, 0.1, 16, 6600, 5400),
    ('Ash Forge Plain', '灰の鍛冶原', 8, 0xFF3A1A12, 0xFF2A100C, 0xFFFF6A1A, 0xFFFFB060, 0.75, 19, 6800, 5600),
    ('Imperial Gardens', '皇城の庭', 0, 0xFF6A9A5E, 0xFF5E8C52, 0xFFFFC857, 0xFFFFC2D1, 0.05, 16, 6800, 5600),
    ('Star Fort Glacis', '星塞の斜堤', 7, 0xFF72757E, 0xFF666972, 0xFFB0FF4A, 0xFFFFC2D1, 0.2, 12, 6800, 5600),
    ('Sakura Hill', '桜丘', 0, 0xFF86A862, 0xFF7A9C58, 0xFFFF9AC0, 0xFFFFC2D1, 0.0, 16, 7000, 5600),
    ('Iron Bastion Yard', '鉄壁の庭', 1, 0xFF70727A, 0xFF646670, 0xFFFFC04A, 0xFFFFC2D1, 0.25, 10, 7000, 5800),
    ('Moonlit Terrace', '月夜の段丘', 8, 0xFF20284A, 0xFF181E3C, 0xFFB0C8FF, 0xFFE0E8FF, 0.8, 19, 7200, 5800),
    ('Swamp Ruin Bog', '沼の廃砦', 5, 0xFF4A6A44, 0xFF3E5E3A, 0xFF8AE04A, 0xFFD8FFD0, 0.45, 17, 7200, 5800),
    ('Storm Cliff Top', '嵐崖', 7, 0xFF424A5C, 0xFF384050, 0xFFFFE04A, 0xFFFFF4B0, 0.5, 6, 7400, 6000),
    ('Grand Shogun Plateau', '大将軍の高原', 6, 0xFFC8AE78, 0xFFBA9E6C, 0xFFFFC857, 0xFFFFE0A0, 0.15, 16, 9600, 8000),
  ],
];

List<List<MapDef>> _buildSpecialMaps() {
  final out = <List<MapDef>>[];
  for (var m = 0; m < _specialSeeds.length; m++) {
    final row = <MapDef>[];
    for (var v = 0; v < _specialSeeds[m].length; v++) {
      final s = _specialSeeds[m][v];
      final i = m == 9 ? 60 + v : m * 4 + v;
      // crates, barrels and boulders (city clutter) plus two gas-urn designs at the end
      final objs = <int>[12 + (i % 4), 8 + ((i + 1) % 4), 20 + (i % 4), 12 + ((i + 2) % 4), 8 + ((i + 3) % 4), 24 + (i % 4), 36 + (i % 4), 36 + ((i + 2) % 4)];
      row.add(MapDef(200 + i, s.$1, s.$2, s.$3, s.$4, s.$5, s.$6, s.$7, s.$8, s.$9, 40 + i, 9000 + i * 173, 0, s.$10, s.$11, objs));
    }
    out.add(row);
  }
  return out;
}

final List<List<MapDef>> kSpecialMaps = _buildSpecialMaps();

MapDef specialMap(int mode, int variant) {
  final row = kSpecialMaps[mode.clamp(0, kSpecialModes.length - 1).toInt()];
  return row[variant.clamp(0, row.length - 1).toInt()];
}

// ───────────────────────── turrets (Turret Zone) ─────────────────────────
class TurretDef {
  final String name, kanji, desc;
  final double dmg, rate, range, heatPerShot, coolRate, lockout, spread;
  final int color;
  const TurretDef(this.name, this.kanji, this.desc, this.dmg, this.rate, this.range, this.heatPerShot, this.coolRate, this.lockout, this.spread, this.color);
}

/// Six unique turrets: three on each flank. Heat runs 0..100. At 100 a turret overheats and is silent until it has cooled below [lockout] percent.
const List<TurretDef> kTurretTypes = [
  TurretDef('Arashi Twin-60', '嵐', 'Heavy slugs, steady rate, slow to cool.', 26, 7.5, 820, 4.2, 15, 28, 0.03, 0xFFFFE08A),
  TurretDef('Raiu Gatling', '雷雨', 'Blistering fire rate, overheats fast.', 14, 16, 700, 3.4, 20, 22, 0.07, 0xFF9FD3FF),
  TurretDef('Tora Ripper', '虎', 'Long range, hard-hitting, slow rate.', 48, 3.4, 1050, 6.0, 12, 30, 0.015, 0xFFFFA040),
  TurretDef('Kaze Needle SMG', '風', 'Light rounds, cools very quickly.', 10, 13, 640, 2.2, 28, 18, 0.08, 0xFFB8FFD0),
  TurretDef('Oni Quad-Maw', '鬼', 'Four barrels: huge damage, rapid overheating.', 34, 9.5, 760, 6.4, 14, 40, 0.06, 0xFFFF6A6A),
  TurretDef('Hoshi Rail-Auto', '星', 'Piercing needles, precise, moderate heat.', 30, 6.2, 980, 3.6, 18, 25, 0.01, 0xFFE0C8FF),
];

// ───────────────────────── air strikes (Air Support) ─────────────────────────
class StrikeDef {
  final String id, name, kanji, desc;
  final double cooldown, radius, dmg, sDmg, delay;
  final int count; // explosions
  final double length; // line strikes: total length
  final bool fire;
  const StrikeDef(this.id, this.name, this.kanji, this.desc, this.cooldown, this.radius, this.dmg, this.sDmg, this.delay, this.count, this.length, this.fire);
  /// seconds between the blasts of a line strike
  double get interval => id == 'strafe' ? 0.1 : (id == 'carpet' ? 0.22 : 0.2);
}

const List<StrikeDef> kStrikes = [
  StrikeDef('missile', 'Hellfire Missile', '火矢', 'One huge missile. Fast to recall.', 11, 210, 560, 40, 1.6, 1, 0, false),
  StrikeDef('strafe', 'Gunship Strafe', '掃射', 'A line of cannon blasts along the run.', 22, 105, 300, 24, 2.0, 10, 920, false),
  StrikeDef('carpet', 'Carpet Bombing', '絨毯', 'Eight heavy bombs along a long line.', 38, 165, 520, 36, 2.6, 8, 1150, false),
  StrikeDef('napalm', 'Napalm Canister', '焼夷', 'A wide blast that leaves a sea of fire.', 34, 300, 380, 30, 2.2, 1, 0, true),
  StrikeDef('daisy', 'Daisy Cutter', '雛菊', 'Enormous blast over most of the screen.', 85, 560, 1100, 60, 3.4, 1, 0, false),
];

const List<String> kDoctrineNames = ['Free hunt (CPU decides)', 'On call: densest horde', 'On call: my ping marker', 'On call: cover me'];
const List<String> kDoctrineHints = [
  'The CPU pilot fires the chosen strike by itself whenever it is ready and a big crowd is in sight.',
  'When you call, the CPU hits the biggest crowd it can find.',
  'When you call, the CPU hits your ping marker (right click / map tap).',
  'When you call, the CPU hits the crowd closest to you, staying clear of the danger zone when it can.',
];

/// Danger close: survivors inside this fraction of a blast radius take heavy damage.
const double kDangerCloseFrac = 0.55;
