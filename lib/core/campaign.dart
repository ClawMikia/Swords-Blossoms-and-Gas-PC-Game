import 'data.dart';

class StageDef {
  final String name, kanji, sub;
  const StageDef(this.name, this.kanji, this.sub);
}

class CampaignDef {
  final String name, kanji, sub;
  final int ground, colA, colB, accent, petal, wallStyle;
  final double night;
  final List<StageDef> stages;
  const CampaignDef(this.name, this.kanji, this.sub, this.ground, this.colA, this.colB, this.accent, this.petal, this.wallStyle, this.night, this.stages);
  int get stageCount => stages.length;
}

const List<CampaignDef> kCampaigns = [
  CampaignDef('The Blossom Road', '桜花の道', 'Where the first petals fell upon the dead', 0, 0xFF5E8C4A, 0xFF6FA05A, 0xFFFFB7C5, 0xFFFFC2D1, 1, 0.0, [
    StageDef('Petal Gate', '花門', 'The village gate stands open. Nobody answers.'),
    StageDef('Lantern Lane', '灯路', 'Paper lights flicker over empty streets.'),
    StageDef('Hollow Orchard', '空園', 'Blossoms bloom on rotten branches.'),
    StageDef('The Last Hanami', '最後の花見', 'Hold the cherry hill against three tides.'),
  ]),
  CampaignDef('Moonshadow Bamboo', '月影の竹林', 'A green sea that sways with the hungry', 7, 0xFF3E6B4B, 0xFF335A3F, 0xFFB8E8A0, 0xFFDDEEFF, 3, 0.35, [
    StageDef('Whispering Stalks', '囁竹', 'The grove hums with a thousand groans.'),
    StageDef('Moon Well Crossing', '月井', 'A silver well and a dozen shuffling guards.'),
    StageDef('Green Cathedral', '緑堂', 'Bamboo arches tower over the narrow path.'),
    StageDef('The Fox Shrine', '狐社', 'Kitsune lanterns light the way to shelter.'),
    StageDef('Moonfall Stand', '月落', 'The moon sets. Survive until dawn.'),
  ]),
  CampaignDef('Snow Lantern Pilgrimage', '雪燈の巡礼', 'Prayers freeze on the lips of the living', 5, 0xFFE6EEF5, 0xFFD4E0EC, 0xFFB3342E, 0xFFFFD0DC, 2, 0.1, [
    StageDef('First Frost Steps', '初霜', 'A thousand stone steps toward the temple.'),
    StageDef('Silent Prayer Wheels', '経車', 'The wheels still turn. Something turns them.'),
    StageDef('Frozen Bell Tower', '氷鐘', 'Do not ring the bell.'),
    StageDef('Avalanche Pass', '雪崩', 'The mountain itself wants you buried.'),
    StageDef('Dawn of the Pale Monks', '白僧', 'The pilgrims rise as one. Hold the temple.'),
  ]),
  CampaignDef('Crimson Castle', '紅蓮の城', 'The shogun fell. His garrison did not stay down', 1, 0xFF5A5560, 0xFF4D4954, 0xFFD4A94A, 0xFFFFC2D1, 4, 0.2, [
    StageDef('Outer Moat', '外堀', 'Black water, white bones, one narrow bridge.'),
    StageDef('Drawbridge of Ash', '灰橋', 'Smoke chokes the gatehouse.'),
    StageDef('Barracks of the Fallen', '兵舎', 'Rows of beds. Rows of the restless.'),
    StageDef('Armory Inferno', '武器庫', 'Fire, powder and steel. Choose your fights.'),
    StageDef('Throne Corridor', '玉座', 'Silk banners hang over a hall of ghosts.'),
    StageDef("The Shogun's Last Stand", '将軍最後', 'Three waves break against the throne.'),
  ]),
  CampaignDef('Tide-Song Harbor', '潮騒の港', 'The sea gave back what it swallowed', 6, 0xFFCDB98A, 0xFFBFAB7C, 0xFF4A8FB5, 0xFFFFC2D1, 0, 0.0, [
    StageDef("Fishermen's Wharf", '漁港', 'Nets, hooks and a shore that moves.'),
    StageDef('Fog Bell Docks', '霧鐘', 'Bells toll in the mist. Follow the sound.'),
    StageDef('Sunken Market', '沈市', 'The tide market never closed.'),
    StageDef('Lighthouse of Embers', '灯台', 'Light the beacon and hold the stairs.'),
  ]),
  CampaignDef('Torii of Yomi', '黄泉の鳥居', 'Every red gate leads a little deeper down', 8, 0xFF332B35, 0xFF2B2430, 0xFFE0402A, 0xFFFFC2D1, 0, 0.5, [
    StageDef('Gate of a Thousand Reds', '千朱', 'A tunnel of vermilion and whispers.'),
    StageDef('Path of Bones', '骨道', 'The road is paved with those who tried.'),
    StageDef('River of Lanterns', '灯川', 'Float on light. Do not look down.'),
    StageDef('Ghost Market', '幽市', 'Spirits haggle. Zombies do not.'),
    StageDef('The Final Threshold', '黄泉口', 'The last gate opens. Three tides pour through.'),
  ]),
  CampaignDef("Heaven's Cherry Finale", '天桜の終幕', 'Above the clouds, the last blossom waits', 5, 0xFFF0E6EE, 0xFFE4D6E2, 0xFFFF7FA8, 0xFFFFB7C5, 2, 0.1, [
    StageDef('Cloud Stairs', '雲階', 'Stone steps through a sea of cloud.'),
    StageDef('Garden Above the Mist', '霧園', 'A garden too beautiful to be safe.'),
    StageDef('Hall of Mirrors', '鏡殿', 'Every reflection is hungry.'),
    StageDef('Moon Palace Gates', '月門', 'Silver gates and silver-eyed guards.'),
    StageDef('Throne of Petals', '花座', 'The petals gather around the throne.'),
    StageDef('The Last Blossom', '終桜', 'Three waves. One tree. The end of the road.'),
  ]),
];

int totalStages() => kCampaigns.fold(0, (a, c) => a + c.stageCount);

/// Global stage index across all campaigns (0-based) — drives difficulty scaling.
int globalStageIndex(int c, int s) {
  var g = 0;
  for (var i = 0; i < c; i++) {
    g += kCampaigns[i].stageCount;
  }
  return g + s;
}

bool isFinalStage(int c, int s) => s == kCampaigns[c].stageCount - 1;

/// Zombie scaling "wave equivalent" for a stage.
double stageScaleWave(int c, int s) => 1 + globalStageIndex(c, s) * 0.9;

/// Builds the huge procedurally generated map for a campaign stage. layout 8 = route to the safe room, 9 = final stand.
MapDef stageMap(int c, int s) {
  final camp = kCampaigns[c];
  final g = globalStageIndex(c, s);
  final fin = isFinalStage(c, s);
  final objs = <int>[for (var j = 0; j < 6; j++) (c * 6 + s * 2 + j * 5) % 40, 36 + ((c + s) % 4), 36 + ((c + s + 2) % 4)];
  final night = (camp.night + (s % 3) * 0.06).clamp(0.0, 0.7).toDouble();
  return MapDef(200 + g, camp.stages[s].name, camp.stages[s].kanji, camp.ground, camp.colA, camp.colB, camp.accent, camp.petal, night,
      (camp.wallStyle + s) % 20, fin ? 9 : 8, 5000 + c * 331 + s * 57, 0, 9000.0, 6000.0, objs);
}

/// Everything carried from one stage to the next.
class CarryState {
  List<int> weapons = [];
  int cur = 0;
  Map<int, int> mag = {};
  double maxHp = 100, dmgMul = 1, rateMul = 1, speedMul = 1, reloadMul = 1, critChance = 0.05;
  double regen = 0, magnet = 130, coinMul = 1, allyMul = 1, armor = 0, xpMul = 1, allyHpMul = 1, allyRegen = 0.6;
  int pierceBonus = 0, charms = 0, level = 1, xp = 0, coins = 0, kills = 0, score = 0;
  Map<String, int> stacks = {};
  Map<String, int> bought = {};
  Map<String, double> fx = {}; // round 9 blessing/supply effects
  List<int> allyAvatars = [];
  List<int> allyWeapons = [];
  List<double> allyMaxHp = [];
  List<List<int>> allyArsenals = [];
  List<int> allyCur = [];

  CarryState copy() {
    final c = CarryState()
      ..weapons = [...weapons]
      ..cur = cur
      ..mag = {...mag}
      ..maxHp = maxHp
      ..dmgMul = dmgMul
      ..rateMul = rateMul
      ..speedMul = speedMul
      ..reloadMul = reloadMul
      ..critChance = critChance
      ..regen = regen
      ..magnet = magnet
      ..coinMul = coinMul
      ..allyMul = allyMul
      ..armor = armor
      ..xpMul = xpMul
      ..allyHpMul = allyHpMul
      ..allyRegen = allyRegen
      ..pierceBonus = pierceBonus
      ..charms = charms
      ..level = level
      ..xp = xp
      ..coins = coins
      ..kills = kills
      ..score = score
      ..stacks = {...stacks}
      ..bought = {...bought}
      ..fx = {...fx}
      ..allyAvatars = [...allyAvatars]
      ..allyWeapons = [...allyWeapons]
      ..allyMaxHp = [...allyMaxHp]
      ..allyArsenals = [for (final l in allyArsenals) [...l]]
      ..allyCur = [...allyCur];
    return c;
  }
}

/// Extra gear when the player jumps into a later stage without having played the earlier ones.
List<int> catchUpWeapons(int g) {
  final w = <int>[];
  if (g >= 2) w.add(1);
  if (g >= 3) w.add(8);
  if (g >= 5) w.add(3);
  if (g >= 7) w.add(12);
  if (g >= 9) w.add(14);
  if (g >= 12) w.add(4);
  if (g >= 15) w.add(16);
  if (g >= 19) w.add(2);
  if (g >= 24) w.add(17);
  return w;
}
