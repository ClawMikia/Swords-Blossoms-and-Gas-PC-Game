// Special Ops 特殊作戦: static content for the three extra game modes (Panel Siege, Turret Zone, Air Support).
// Pure Dart (no Flutter imports).
import 'data.dart';

enum SpecialKind { siege, turret, air }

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
];

List<List<MapDef>> _buildSpecialMaps() {
  final out = <List<MapDef>>[];
  for (var m = 0; m < _specialSeeds.length; m++) {
    final row = <MapDef>[];
    for (var v = 0; v < _specialSeeds[m].length; v++) {
      final s = _specialSeeds[m][v];
      final i = m * 4 + v;
      // crates, barrels and boulders (city clutter) plus two gas-urn designs at the end
      final objs = <int>[12 + (i % 4), 8 + ((i + 1) % 4), 20 + (i % 4), 12 + ((i + 2) % 4), 8 + ((i + 3) % 4), 24 + (i % 4), 36 + (i % 4), 36 + ((i + 2) % 4)];
      row.add(MapDef(200 + i, s.$1, s.$2, s.$3, s.$4, s.$5, s.$6, s.$7, s.$8, s.$9, 40 + i, 9000 + i * 173, 0, s.$10, s.$11, objs));
    }
    out.add(row);
  }
  return out;
}

final List<List<MapDef>> kSpecialMaps = _buildSpecialMaps();

MapDef specialMap(int mode, int variant) => kSpecialMaps[mode.clamp(0, 2).toInt()][variant.clamp(0, 3).toInt()];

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
