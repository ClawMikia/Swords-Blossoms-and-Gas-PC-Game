// Lone Wolf 独狼: static content for the solo mode. Pure Dart (no Flutter imports).
import 'data.dart';

/// Objective kinds. Every sub-mode maps to exactly one rule set in core/wolf.dart.
enum WolfKind { stand, dojo, torii, flags, gas, dawn, scroll, duel, shadow, rush }

class WolfModeDef {
  final WolfKind kind;
  final String id, name, kanji, tagline, rules;
  final int waves; // > 0: classic waves with a shop in between, win by clearing the last one
  final double time; // seconds; meaning depends on the mode (limit, or how long to survive)
  final int goal; // flags / scrolls / kills / bosses
  final int honorBase;
  final bool timed; // best time is tracked (lower = better)
  const WolfModeDef(this.kind, this.id, this.name, this.kanji, this.tagline, this.rules, this.waves, this.time, this.goal, this.honorBase, this.timed);
  int get index => kind.index;
}

const List<WolfModeDef> kWolfModes = [
  WolfModeDef(WolfKind.stand, 'stand', 'Last Stand', '最後の砦', 'Survive 12 waves alone.',
      'No allies. Clear all 12 waves to win. Bosses arrive on waves 5 and 10. Shop between waves.', 12, 0, 0, 260, false),
  WolfModeDef(WolfKind.dojo, 'dojo', 'Hold the Dojo', '守道場', 'Defend your territory for 10 waves.',
      'Zombies tear at your two gates and the dojo banner. Keep the banner alive for 10 waves. Press B to raise barricades (30 coins).', 10, 0, 0, 280, false),
  WolfModeDef(WolfKind.torii, 'torii', 'Race to the Torii', '鳥居疾走', 'Reach the far gate before time runs out.',
      'Run the pilgrim road through the dead. Each checkpoint torii adds time. Reach the great torii at the end.', 0, 130, 0, 220, true),
  WolfModeDef(WolfKind.flags, 'flags', 'Flag Raid', '旗取り', 'Capture three flags, plant them at home.',
      'Carry one flag at a time to your territory. Zombies try to steal planted flags back. Hold all three at once to win.', 0, 420, 3, 300, true),
  WolfModeDef(WolfKind.gas, 'gas', 'Gas Lockdown', '毒霧封鎖', 'The poison fog closes in. Stay inside.',
      'A toxic ring shrinks in three steps. Outside it you rot. Survive until the fog stops closing.', 0, 270, 0, 270, false),
  WolfModeDef(WolfKind.dawn, 'dawn', 'Dawn Watch', '夜明けの番', 'Keep your lantern alive until sunrise.',
      'Your lantern burns oil. Low oil means darkness and faster zombies. Collect oil flasks from the fallen. Survive 4 minutes.', 0, 240, 0, 290, false),
  WolfModeDef(WolfKind.scroll, 'scroll', 'Scroll Hunt', '巻物探し', 'Recover 6 sacred scrolls before time is up.',
      'Scrolls are scattered across the ruins. Each one adds 15 seconds. A compass points to the nearest.', 0, 300, 6, 280, true),
  WolfModeDef(WolfKind.duel, 'duel', 'Oni Duel', '鬼の一騎打ち', 'Three giant bosses in an arena.',
      'Three rounds, one great boss each with a few retainers. Shop between rounds.', 3, 0, 3, 340, false),
  WolfModeDef(WolfKind.shadow, 'shadow', 'Shadow Infiltration', '影の潜入', 'Slip through sleeping zombies to the exit.',
      'Zombies sleep until they see or hear you. Gunfire is loud, blades are quiet. Sleeping foes die to a single sneak cut. Reach the exit torii.', 0, 0, 0, 320, true),
  WolfModeDef(WolfKind.rush, 'rush', 'Kill Rush', '殺陣連撃', 'Defeat 140 zombies before time runs out.',
      'Chain kills to build a combo. Every 10 combo adds 3 seconds. Reach the quota to win.', 0, 150, 140, 250, true),
];

// ───────────────────────── dedicated maps ─────────────────────────
// layout 20 + mode index drives World._wolfLayout. Map index 100 + mode index.
const List<(String, String, int, int, int, int, int, double, double, double)> _wolfSeeds = [
  // name, kanji, ground, colA, colB, accent, petal, night, width, height
  ("Ronin's Last Field", '浪人の野', 0, 0xFF6A8A52, 0xFF5B7B47, 0xFFE0B8C0, 0xFFFFC2D1, 0.0, 2800, 2000),
  ('Dojo of the Last Gate', '最後の道場', 3, 0xFFA98458, 0xFF96734A, 0xFFE8D4A8, 0xFFFFC2D1, 0.0, 3400, 2500),
  ('Pilgrim Road of Torii', '参道', 7, 0xFF6A5A44, 0xFF5C4D3A, 0xFFE0402A, 0xFFFFC2D1, 0.1, 7200, 1700),
  ('Banner Fields', '旗野', 0, 0xFF7BA05A, 0xFF6D9150, 0xFFD94A3A, 0xFFFFB7C5, 0.0, 3900, 2700),
  ('Miasma Plateau', '瘴気台地', 8, 0xFF3A4A38, 0xFF2F3E2E, 0xFF8AE04A, 0xFFB8E8A0, 0.3, 3300, 3300),
  ('Lantern Vigil Garden', '灯守の庭', 8, 0xFF262640, 0xFF202038, 0xFFFFB84A, 0xFFFFC2D1, 0.6, 3000, 2200),
  ('Scroll Library Ruins', '巻物蔵', 2, 0xFFC0AE68, 0xFFB29F5C, 0xFF7A2E2E, 0xFFFFC2D1, 0.0, 3900, 2700),
  ('Oni Arena', '鬼の闘技場', 1, 0xFF6A5560, 0xFF5E4A55, 0xFFC8283A, 0xFFFFC2D1, 0.15, 2100, 2100),
  ('Shadow Keep', '影の城', 8, 0xFF2E2A38, 0xFF282532, 0xFF9C8CF0, 0xFFD8CCF5, 0.4, 4800, 2800),
  ('Blade Storm Plaza', '殺陣広場', 6, 0xFFD2CBB6, 0xFFC4BDA8, 0xFF6E8B6E, 0xFFFFC2D1, 0.0, 2700, 1900),
];

List<MapDef> _buildWolfMaps() {
  final out = <MapDef>[];
  for (var i = 0; i < _wolfSeeds.length; i++) {
    final s = _wolfSeeds[i];
    final objs = <int>[for (var j = 0; j < 6; j++) (i * 7 + j * 3 + 2) % 40, 36 + (i % 4), 36 + ((i + 2) % 4)];
    out.add(MapDef(100 + i, s.$1, s.$2, s.$3, s.$4, s.$5, s.$6, s.$7, s.$8, (i * 4 + 1) % 20, 20 + i, 7000 + i * 131, 0, s.$9, s.$10, objs));
  }
  return out;
}

final List<MapDef> kWolfMaps = _buildWolfMaps();

// ───────────────────────── scoring helpers ─────────────────────────
/// Rank letter from a 0..1 performance value.
String wolfRank(double v) => v >= 0.92 ? 'S' : (v >= 0.75 ? 'A' : (v >= 0.5 ? 'B' : 'C'));
