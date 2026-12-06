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
  // ───────── round 11: seven more campaigns (indices 7-13) ─────────
  CampaignDef('Autumn Maple Pass', '紅葉の峠', 'The leaves fall red. So do the travelers', 7, 0xFF8A6A3A, 0xFF7A5C30, 0xFFE0602A, 0xFFFFA070, 3, 0.0, [
    StageDef('Foot of the Pass', '峠口', 'A toll post nobody dares to open.'),
    StageDef('Crimson Switchbacks', '紅折', 'Every bend hides another shuffling patrol.'),
    StageDef('Falling Leaf Shrine', '落葉社', 'The shrine bells ring without a hand.'),
    StageDef('Woodcutters Hollow', '樵谷', 'Axes still swing in the hands of the dead.'),
    StageDef('Lantern Ridge', '灯稜', 'Light the ridge fires and hold the high road.'),
    StageDef('The Maple Gate Stand', '楓門', 'Three tides crash against the old border gate.'),
  ]),
  CampaignDef('Hot Spring Mist', '湯けむりの里', 'Warm water, cold stares', 1, 0xFF6F8A93, 0xFF5F7A83, 0xFFFFFFFF, 0xFFFFC2D1, 2, 0.1, [
    StageDef('Steam Gate', '湯門', 'White clouds roll out of the bathhouse doors.'),
    StageDef('Bamboo Baths', '竹湯', 'Rows of stone pools, none of them empty.'),
    StageDef('Ryokan Corridors', '旅籠', 'Paper walls hide a very crowded inn.'),
    StageDef('Sulfur Vents', '硫黄', 'The air itself stings. Move fast.'),
    StageDef('Mountain Onsen Terrace', '山湯', 'A moonlit terrace above the valley.'),
    StageDef('Geyser Garden', '間欠', 'The ground erupts on a schedule. The dead do not mind.'),
    StageDef('The Last Bath', '最後湯', 'Three waves in the grand bathhouse.'),
  ]),
  CampaignDef('Ghost Battlefield', '亡霊の古戦場', 'A war that never stopped being fought', 8, 0xFF3A3A42, 0xFF32323A, 0xFF9FE0B0, 0xFFE8D0F0, 4, 0.6, [
    StageDef('Broken Banners', '折旗', 'Torn standards flap over a silent field.'),
    StageDef('Arrow Rain Plain', '矢野', 'Rusted arrows stand like a harvest.'),
    StageDef('Helmet Hill', '兜丘', 'A mound of empty helmets. Not all are empty.'),
    StageDef('Drum of the Dead', '亡鼓', 'A war drum beats. Something answers it.'),
    StageDef('Cavalry Ruins', '騎跡', 'Skeletal horses, hungry riders.'),
    StageDef('Spirit Fire Ford', '鬼火', 'Blue flames light the river crossing.'),
    StageDef("The General's Grave", '将墓', 'Three waves rise around the burial mound.'),
  ]),
  CampaignDef('Wisteria Dreamway', '藤夢の回廊', 'A sweet scent that lulls the living', 0, 0xFF5F7A66, 0xFF526C5A, 0xFFB48CE0, 0xFFD8B8F5, 1, 0.15, [
    StageDef('Violet Arbor', '紫棚', 'Blossoms hang like curtains. Something moves behind.'),
    StageDef('Drowsy Lane', '眠道', 'Stay awake. The path is soft underfoot.'),
    StageDef('Moth Lantern Court', '蛾灯', 'Pale moths gather around cold lanterns.'),
    StageDef('Hanging Garden', '吊園', 'Vines lift the fallen back to their feet.'),
    StageDef('Perfume Halls', '香殿', 'The scent is thick enough to taste.'),
    StageDef('The Dreamer Tree', '夢樹', 'Three waves beneath the great wisteria.'),
  ]),
  CampaignDef('Tea Hills Uprising', '茶丘の蜂起', 'The pickers never went home', 9, 0xFF5F9A4A, 0xFF4E8A3E, 0xFFB7E08A, 0xFFFFC2D1, 3, 0.0, [
    StageDef('Terraced Rows', '段畝', 'Green steps climb the hill. So do the dead.'),
    StageDef('Drying Sheds', '干小屋', 'Rows of racks, rows of watchers.'),
    StageDef('Picker Path', '摘道', 'Baskets lie spilled along the trail.'),
    StageDef('Kettle Works', '釜場', 'Steam and iron and a boiling pot of trouble.'),
    StageDef('Mist Plantation', '霧園', 'Fog hides everything but the groans.'),
    StageDef('Rope Bridge Gorge', '吊橋', 'One narrow bridge. Many hungry guests.'),
    StageDef("Estate Master's Yard", '館庭', 'The manor gates are barred from inside.'),
    StageDef('The Last Harvest', '最後収', 'Three waves reap the final field.'),
  ]),
  CampaignDef('Zen Garden Requiem', '枯山水の鎮魂', 'Raked sand, restless souls', 6, 0xFFD9D2BE, 0xFFCBC4AF, 0xFF6E8B6E, 0xFFFFC2D1, 2, 0.05, [
    StageDef('Gravel Threshold', '砂門', 'Perfect lines, broken by a single footprint.'),
    StageDef('Stone Islands', '石島', 'Boulders in a sea of sand. Do not step on the lines.'),
    StageDef('Silent Tea House', '茶室', 'The kettle is warm. The host is not alive.'),
    StageDef('Monk Cloister', '僧坊', 'The chanting has changed its tune.'),
    StageDef('Moss Temple', '苔寺', 'Green silence over a hundred sleepers.'),
    StageDef('Bell of Rest', '安鐘', 'Ring it once and everything wakes.'),
    StageDef('The Last Requiem', '鎮魂', 'Three waves around the central stone.'),
  ]),
  CampaignDef('Night Festival Inferno', '夜祭の業火', 'The lanterns burn. The festival never ends', 8, 0xFF2B2740, 0xFF25223A, 0xFFFFB84A, 0xFFFFC2D1, 0, 0.55, [
    StageDef('Festival Gate', '祭門', 'Drums, smoke and a crowd that will not clap.'),
    StageDef('Food Stall Row', '屋台', 'Grills still sizzle. Nobody is cooking.'),
    StageDef('Goldfish Alley', '金魚', 'Tiny lights in water. Big trouble on land.'),
    StageDef('Mask Merchants', '面屋', 'Every mask has a face behind it. Most are wrong.'),
    StageDef('Fireworks Yard', '花火場', 'One spark could light the whole district.'),
    StageDef('Taiko Stage', '太鼓台', 'The great drum calls the horde.'),
    StageDef('Lantern River Bridge', '灯橋', 'A bridge of paper lights over black water.'),
    StageDef('The Last Firework', '最後花火', 'Three waves under the final bursting sky.'),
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
