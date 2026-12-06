import 'data.dart';
import 'round11_data.dart';

// ───────────────────────── Castle Defense data ─────────────────────────
// Map list of the mode (kSpecialMaps[9]): 0..9 = 20-wave defense, 10..14 = endless defense, 15 = endless defense in mechs.

const int kCastleWaves = 20;
const int kCastleTypeCount = 3;

const List<String> kCastleTypeNames = ['20-Wave Defense', 'Endless Defense', 'Endless Mech Defense'];
const List<String> kCastleTypeKanji = ['二十波', '無限', '巨兵'];
const List<String> kCastleTypeDesc = [
  'Defend the castle through 20 waves. Survive wave 20 to win the mission.',
  'The waves never stop. Hold the castle as long as you can.',
  'Endless waves, fought from combat mechs. One colossal castle.',
];

/// First map id and map count of every type.
const List<int> kCastleTypeFirst = [0, 10, 15];
const List<int> kCastleTypeCount_ = [10, 5, 1];

int castleTypeOfMap(int smap) => smap < 10 ? 0 : (smap < 15 ? 1 : 2);

List<int> castleMapsOfType(int type) {
  final t = type.clamp(0, kCastleTypeCount - 1).toInt();
  return [for (var i = 0; i < kCastleTypeCount_[t]; i++) kCastleTypeFirst[t] + i];
}

class CastleDef {
  final String name, kanji, desc;
  final int style; // drawing style 0..15 (one silhouette per castle)
  final double hw, hh; // half width / half height of the walled block (world px)
  final double hp;
  final int wall, roof, accent, trim;
  const CastleDef(this.name, this.kanji, this.desc, this.style, this.hw, this.hh, this.hp, this.wall, this.roof, this.accent, this.trim);
  double get reach => hw > hh ? hw : hh;
}

const List<CastleDef> kCastles = [
  // ── 20-wave defense (10 castles) ──
  CastleDef('Shirasagi White Heron Castle', '白鷺城', 'Snow-white tiered keep with curved grey roofs.', 0, 380, 300, 7000, 0xFFF2F2EE, 0xFF5A6068, 0xFFFFD35A, 0xFFC8C8C0),
  CastleDef('Karasu Crow Castle', '烏城', 'Black lacquered keep behind a moat, with a red bridge.', 1, 390, 290, 7400, 0xFF2A2A32, 0xFF14141A, 0xFFE0402A, 0xFF50505C),
  CastleDef('Hyosetsu Frost Keep', '氷雪城', 'Spires of blue ice that never melt.', 2, 370, 310, 7000, 0xFFCDE8F8, 0xFF6AC0E8, 0xFFFFFFFF, 0xFF8AB8D8),
  CastleDef('Suna Sandstone Citadel', '砂の城塞', 'Golden domes and minarets rising from the dunes.', 3, 400, 290, 7600, 0xFFE0C890, 0xFFF0D060, 0xFF3AA0D8, 0xFFB89A60),
  CastleDef('Sangaku Mountain Fortress', '山岳砦', 'Stepped grey terraces cut into the rock.', 4, 400, 320, 8200, 0xFF8A8C90, 0xFF5E6064, 0xFFE8D4A8, 0xFF6E7074),
  CastleDef('Kosui Floating Castle', '湖上の城', 'A round keep ringed by deep water.', 5, 360, 330, 7200, 0xFFEEE8DC, 0xFF3A6E9A, 0xFF6AC8FF, 0xFFB8B0A0),
  CastleDef('Take Bamboo Stockade', '竹砦', 'A timber palisade with sharpened stakes and watch huts.', 6, 400, 280, 6200, 0xFF9A7A48, 0xFF6A5030, 0xFF9AE04A, 0xFF4E3A20),
  CastleDef('Kazan Volcano Forge', '火山城', 'Black basalt walls veined with living lava.', 7, 390, 310, 8000, 0xFF3A3236, 0xFF22181A, 0xFFFF6A1A, 0xFF5A484C),
  CastleDef('Kotei Imperial Citadel', '皇城', 'Vermilion walls, golden roofs and nine gates.', 8, 420, 320, 9000, 0xFFC03A32, 0xFFE8B83A, 0xFFFFE08A, 0xFF8A2420),
  CastleDef('Hoshi Star Fortress', '星形要塞', 'Angular bastions placed to cover every approach.', 9, 410, 330, 8800, 0xFF9A9CA4, 0xFF5A5C64, 0xFFB0FF4A, 0xFF72747C),
  // ── endless defense (5 castles) ──
  CastleDef('Sakura Hill Castle', '桜丘城', 'A pale keep wrapped in blossoming trees.', 10, 430, 330, 9600, 0xFFF4E4EA, 0xFFD87A98, 0xFFFF9AC0, 0xFFC8A4B0),
  CastleDef('Tetsu Iron Bastion', '鉄壁城', 'Riveted steel drums and round gun towers.', 11, 440, 340, 10400, 0xFF70747E, 0xFF3A3E48, 0xFFFFC04A, 0xFF52565E),
  CastleDef('Tsuki Moon Pagoda Castle', '月塔城', 'A nine-tier pagoda glowing under the moon.', 12, 420, 350, 10000, 0xFF4A5488, 0xFFB0C8FF, 0xFFE8F0FF, 0xFF343C66),
  CastleDef('Numa Swamp Ruin', '沼の砦', 'Mossy broken walls that still stand.', 13, 450, 340, 11000, 0xFF6A7A5A, 0xFF3E4C34, 0xFF8AE04A, 0xFF4A5A40),
  CastleDef('Arashi Storm Cliff Castle', '嵐崖城', 'Lightning rods crown a keep on a storm-lashed cliff.', 14, 460, 350, 11600, 0xFF58607A, 0xFF2A3048, 0xFFFFE04A, 0xFF3E4660),
  // ── endless mech defense (1 colossal castle) ──
  CastleDef('Daishogun Grand Citadel', '大将軍大要塞', 'The largest castle: concentric walls, four corner keeps and a golden throne tower.', 15, 600, 480, 26000, 0xFFD8B050, 0xFF8A1E1E, 0xFFFFF0A0, 0xFF9A7A28),
];

// ───────────────────────── castle supply cache ─────────────────────────
// cat 6 = Castle. These are kept out of kShopItems on purpose: they appear only in Castle Defense (see Game.shopItems).
const List<ShopItem> kCastleShop = [
  ShopItem('c_repair', 'Mortar & Timber', '修', 'Repair 35% of the castle\'s health.', 140, 50, fx: 'special=castle_repair', cat: 6),
  ShopItem('c_wall', 'Reinforced Walls', '壁', 'Castle maximum health +10% (and heals the same amount).', 260, 50, fx: 'special=castle_wall', cat: 6),
  ShopItem('c_plate', 'Lacquered Battlements', '甲', 'The castle takes 3% less damage (up to 60%).', 300, 50, fx: 'special=castle_plate', cat: 6),
  ShopItem('c_tower', 'Tower Powder', '薬', 'Castle tower damage +8%.', 240, 50, fx: 'special=castle_tower', cat: 6),
  ShopItem('c_cool', 'Tower Coolers', '冷', 'Castle towers cool down 10% faster.', 220, 50, fx: 'special=castle_cool', cat: 6),
  ShopItem('c_garrison', 'Garrison Tower', '塔', 'Build one more tower on the castle wall (up to 8).', 520, 4, fx: 'special=castle_garrison', cat: 6),
];

final List<ShopItem> kAllShopItems = [...kShopItems, ...kCastleShop, ...kMechShop];
