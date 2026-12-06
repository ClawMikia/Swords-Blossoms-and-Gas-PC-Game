// Loadouts for the four Special Ops modes added in round 8: riot shields, vehicles, mech suits and tanks. Pure Dart.
import 'data.dart';
import 'round9_data.dart';

class ShieldDef {
  final String name, kanji, desc;
  final double hp, arc, regen, speed; // arc = half-angle (radians) of the protected front, speed = move multiplier while raised
  final int color;
  const ShieldDef(this.name, this.kanji, this.desc, this.hp, this.arc, this.regen, this.speed, this.color);
}

const List<ShieldDef> kShields = [
  ShieldDef('Ashigaru Tower Shield', '足軽盾', 'Balanced. A wide, sturdy wall.', 260, 1.15, 14, 0.62, 0xFFB8D4E8),
  ShieldDef('Kabuto Visor Shield', '兜盾', 'Light and quick, but a narrow cover.', 170, 0.85, 20, 0.85, 0xFFFFE08A),
  ShieldDef('Bulwark Gate', '城門盾', 'Huge and heavy: very tough, very slow.', 420, 1.4, 10, 0.45, 0xFFE8A07A),
  ShieldDef('Mirror Aegis', '鏡盾', 'Recovers fast while lowered. Medium cover.', 220, 1.0, 30, 0.7, 0xFFC9A0FF),
];

class VehicleDef {
  final String name, kanji, desc;
  final double hp, speed, time, len, wid, armor; // speed px/s along the road, time = seconds to survive, armor = damage reduction
  final int color, accent;
  const VehicleDef(this.name, this.kanji, this.desc, this.hp, this.speed, this.time, this.len, this.wid, this.armor, this.color, this.accent);
}

const List<VehicleDef> kVehicles = [
  VehicleDef('Rust Pickup', '錆の軽トラ', 'Fast and nimble, thin armor.', 700, 330, 240, 150, 70, 0.0, 0xFF8A5A3A, 0xFFFFC04A),
  VehicleDef('Armored Bus', '装甲バス', 'Slow, very tough, long trip.', 1500, 240, 300, 230, 84, 0.25, 0xFF4A5A6A, 0xFFFF6A4A),
  VehicleDef('Jeep Wagon', 'ジープ', 'All-rounder with a decent hull.', 950, 300, 270, 170, 76, 0.1, 0xFF5A6A3A, 0xFF9AE04A),
  VehicleDef('Battle Hearse', '霊柩車', 'Heavy plating, loud engine, short trip.', 1100, 280, 210, 200, 78, 0.2, 0xFF2A2A34, 0xFFC9A0FF),
];

class SuitDef {
  final String name, kanji, desc;
  final int weapon, allyWeapon; // kWeapons index for the pilot / for CPU allies (who cannot use player-only weapons)
  final double hp, speed, scale;
  final int color, accent;
  const SuitDef(this.name, this.kanji, this.desc, this.weapon, this.allyWeapon, this.hp, this.speed, this.scale, this.color, this.accent);
}

const List<SuitDef> kSuits = [
  SuitDef('Raiu Gatling Suit', '雷雨機', 'Minigun arms. Hold to spin up and shred.', 23, 4, 420, 0.62, 1.7, 0xFF5A6A8A, 0xFFFFE08A),
  SuitDef('Arashi M60 Suit', '嵐機', 'Belt-fed machine gun with steady heavy fire.', 22, 4, 460, 0.66, 1.7, 0xFF5A7A5A, 0xFFFFD08A),
  SuitDef('Tsubame Missile Suit', '燕機', 'Shoulder launchers fire homing missiles.', 24, 16, 400, 0.7, 1.7, 0xFF7A5A8A, 0xFF9FD3FF),
  SuitDef('Hotaru Rocket Suit', '蛍機', 'Salvos of rockets with big blasts.', 27, 17, 440, 0.64, 1.75, 0xFF8A6A4A, 0xFFFF9A4A),
  SuitDef('Gouka Napalm Suit', '業火機', 'Massive napalm wave that burns everything.', 35, 13, 480, 0.6, 1.8, 0xFF8A4A3A, 0xFFFF7A2A),
  SuitDef('Doku-Iki Toxic Suit', '毒息機', 'Massive toxic breath wave that eats armor.', 34, 7, 440, 0.64, 1.75, 0xFF4A7A4A, 0xFF8AE04A),
];

/// Mecha Onslaught: loadout choices (on foot vs piloting a mech)
class MechaLoadoutDef {
  final String name, kanji, desc;
  final bool isMech; // true = pilot a mech, false = fight on foot
  final int weapon, allyWeapon;
  final double hp, speed, scale, armor;
  final int color, accent;
  const MechaLoadoutDef(this.name, this.kanji, this.desc, this.isMech, this.weapon, this.allyWeapon, this.hp, this.speed, this.scale, this.armor, this.color, this.accent);
}

const List<MechaLoadoutDef> kMechaLoadouts = [
  // On foot (campaign-style)
  MechaLoadoutDef('Survivor', '生存者', 'Fight on foot with your chosen weapons. Agile but fragile. Limited ammo, must reload.', false, 0, 0, 120, 1.0, 1.0, 0.0, 0xFF8A6A4A, 0xFFFFC04A),
  // Mech pilot (Mech Rampage style suits)
  MechaLoadoutDef('Raiu Gatling Mech', '雷雨巨神', 'Minigun arms. Hold to spin up and shred hordes.', true, 23, 4, 600, 0.65, 2.0, 0.25, 0xFF5A6A8A, 0xFFFFE08A),
  MechaLoadoutDef('Arashi M60 Mech', '嵐巨神', 'Belt-fed machine gun. Steady heavy fire.', true, 22, 4, 650, 0.7, 2.0, 0.2, 0xFF5A7A5A, 0xFFFFD08A),
  MechaLoadoutDef('Tsubame Missile Mech', '燕巨神', 'Shoulder launchers fire homing missile salvos.', true, 24, 16, 550, 0.75, 2.0, 0.15, 0xFF7A5A8A, 0xFF9FD3FF),
  MechaLoadoutDef('Hotaru Rocket Mech', '蛍巨神', 'Salvos of rockets with massive blast radius.', true, 27, 17, 620, 0.68, 2.1, 0.18, 0xFF8A6A4A, 0xFFFF9A4A),
  MechaLoadoutDef('Gouka Napalm Mech', '業火巨神', 'Massive napalm wave that incinerates everything.', true, 35, 13, 700, 0.62, 2.1, 0.22, 0xFF8A4A3A, 0xFFFF7A2A),
  MechaLoadoutDef('Doku-Iki Toxic Mech', '毒息巨神', 'Massive toxic breath wave that melts armor.', true, 34, 7, 620, 0.68, 2.0, 0.2, 0xFF4A7A4A, 0xFF8AE04A),
  // Heavier mechs built around the stronger ranged weapon families
  MechaLoadoutDef('Kongo Heavy MG Mech', '金剛巨神', 'Twin heavy machine guns. Huge rounds, relentless fire.', true, kHmgStart + 8, 4, 700, 0.64, 2.1, 0.24, 0xFF6A6A74, 0xFFFFC04A),
  MechaLoadoutDef('Tengoku Gatling Mech', '天雷巨神', 'Six-barrel rotary cannon. The highest rate of fire there is.', true, kGatlingStart + 5, 4, 680, 0.62, 2.1, 0.22, 0xFF4A5A7A, 0xFF8AD0FF),
  MechaLoadoutDef('Amaterasu Wrath Mech', '天照巨神', 'Sun-hot flamethrower stream that melts whole crowds.', true, kFlameStart + 9, 13, 720, 0.6, 2.2, 0.24, 0xFF8A3A2A, 0xFFFFB84A),
  MechaLoadoutDef('Yamata Pestilence Mech', '八岐巨神', 'Concentrated toxic spray. Armor and flesh both dissolve.', true, kToxicStart + 9, 7, 700, 0.62, 2.1, 0.22, 0xFF3A6A4A, 0xFFB0FF4A),
  MechaLoadoutDef('Kaminari Rail Mech', '雷光巨神', 'Piercing rail slugs that punch through whole lines.', true, 6, 4, 640, 0.7, 2.0, 0.2, 0xFF6A4AA0, 0xFFE0C8FF),
  MechaLoadoutDef('Ozutsu Siege Mech', '大筒巨神', 'Siege cannon. Slow, tough, and every shell is a blast.', true, 5, 17, 760, 0.56, 2.3, 0.3, 0xFF5A5040, 0xFFFFA040),
];

class TankDef {
  final String name, kanji, desc;
  final double hp, speed, radius, armor; // armor = damage reduction
  final double cannonDmg, cannonRate, mgDmg, mgRate, mgRange;
  final int color, accent;
  const TankDef(this.name, this.kanji, this.desc, this.hp, this.speed, this.radius, this.armor, this.cannonDmg, this.cannonRate, this.mgDmg, this.mgRate, this.mgRange, this.color, this.accent);
}

const List<TankDef> kTanks = [
  TankDef('Chi-Ha Medium Tank', '九七式', 'Balanced hull, quick cannon.', 1100, 150, 38, 0.15, 150, 0.9, 9, 9, 560, 0xFF6A7A4A, 0xFFFFE08A),
  TankDef('Oni Heavy Tank', '鬼重戦車', 'Massive armor. Slow, heavy cannon.', 2100, 105, 46, 0.35, 260, 0.6, 11, 8, 600, 0xFF5A4A5A, 0xFFFF6A4A),
  TankDef('Hover Lancer', '浮遊槍', 'Fast light tank with rapid MGs.', 800, 205, 34, 0.05, 110, 1.3, 8, 12, 520, 0xFF4A7A8A, 0xFF6AC8FF),
  TankDef('Behemoth Siege Tank', '巨獣砲', 'Huge splash cannon, strong hull.', 1700, 125, 50, 0.28, 320, 0.5, 10, 8, 640, 0xFF8A6A3A, 0xFFE8D4A8),
];

/// Ranged weapons that can be picked as the single Road Rage Escape gun (everything except melee and limited-ammo throwables).
final List<int> kRoadGuns = [
  for (var i = 0; i < kRiotWeapon; i++)
    if (!kWeapons[i].isMelee && !kWeapons[i].limited) i
];

/// Next / previous entry of [kRoadGuns] after the weapon index [cur].
int stepRoadGun(int cur, int dir) {
  final at = kRoadGuns.indexOf(cur);
  final i = at < 0 ? 0 : at;
  return kRoadGuns[(i + dir + kRoadGuns.length) % kRoadGuns.length];
}

String loadoutKindName(int mode) => const ['', '', '', 'Shield', 'Vehicle', 'Combat suit', 'Tank', 'Escorted tank', 'Mecha loadout', 'Combat suit (mech type)'][mode.clamp(0, 9).toInt()];

int loadoutCount(int mode) => mode == 3 ? kShields.length : (mode == 4 ? kVehicles.length : ((mode == 5 || mode == 9) ? kSuits.length : (mode == 6 || mode == 7 ? kTanks.length : (mode == 8 ? kMechaLoadouts.length : 0))));

String loadoutName(int mode, int i) {
  switch (mode) {
    case 3:
      return kShields[i.clamp(0, kShields.length - 1).toInt()].name;
    case 4:
      return kVehicles[i.clamp(0, kVehicles.length - 1).toInt()].name;
    case 5:
    case 9:
      return kSuits[i.clamp(0, kSuits.length - 1).toInt()].name;
    case 6:
    case 7:
      return kTanks[i.clamp(0, kTanks.length - 1).toInt()].name;
    case 8:
      return kMechaLoadouts[i.clamp(0, kMechaLoadouts.length - 1).toInt()].name;
  }
  return '';
}

String loadoutKanji(int mode, int i) {
  switch (mode) {
    case 3:
      return kShields[i.clamp(0, kShields.length - 1).toInt()].kanji;
    case 4:
      return kVehicles[i.clamp(0, kVehicles.length - 1).toInt()].kanji;
    case 5:
    case 9:
      return kSuits[i.clamp(0, kSuits.length - 1).toInt()].kanji;
    case 6:
    case 7:
      return kTanks[i.clamp(0, kTanks.length - 1).toInt()].kanji;
    case 8:
      return kMechaLoadouts[i.clamp(0, kMechaLoadouts.length - 1).toInt()].kanji;
  }
  return '';
}

String loadoutDesc(int mode, int i) {
  switch (mode) {
    case 3:
      return kShields[i.clamp(0, kShields.length - 1).toInt()].desc;
    case 4:
      return kVehicles[i.clamp(0, kVehicles.length - 1).toInt()].desc;
    case 5:
    case 9:
      return kSuits[i.clamp(0, kSuits.length - 1).toInt()].desc;
    case 6:
    case 7:
      return kTanks[i.clamp(0, kTanks.length - 1).toInt()].desc;
    case 8:
      return kMechaLoadouts[i.clamp(0, kMechaLoadouts.length - 1).toInt()].desc;
  }
  return '';
}

/// Mecha Onslaught bosses: one per map (index = map index). Their zombie definitions start at kMechaBossBase in kZombies (data.dart).
const int kMechaBossBase = 28;
const List<String> kMechaBossNames = ['Kurenai Shogun', 'Tetsu Golem', 'Hi-no-Kami Reactor', 'Neon Colossus', 'Magma Forge Colossus', 'Glacier Sovereign', 'Doku-Mori Spore Titan', 'Raijin Storm Walker', 'Tenkai Void Emperor', 'Ares Prime', 'Maneki Neko-Tetsu', 'Kani-Tetsu Crab Walker', 'Jorogumo Spider Walker', 'Mogura Drill Behemoth'];
/// kZombies index of each map's boss (the four colossal ones are appended at the end of kZombies).
const List<int> kMechaBossDefs = [28, 29, 30, 31, 32, 40, 41, 42, 43, 44, 45, 46, 47, 48];
/// Maps 5 and up carry a boss twice the size of the first five.
const int kMechaColossalFrom = 5;
const List<String> kMechaBossKanji = ['紅将軍', '鉄塊', '火神炉', '電脳巨像', '溶岩鍛冶神', '氷帝', '毒森巨神', '雷神', '天海虚帝', '軍神', '招鉄猫', '蟹鉄', '絡新婦', '土竜巨獣'];

/// Mecha Onslaught: the three small survivor-only maps (internal ids 11..13) come first in every menu, then the large mech maps.
const List<int> kMechaMapOrder = [11, 12, 13, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
const int kMechaSmallFrom = 11;
bool mechaMapIsSmall(int smap) => smap >= kMechaSmallFrom;

/// Loadouts offered on a Mecha Onslaught map: the small maps allow only the Survivor (0), the large maps only the mechs (1..).
List<int> mechaLoadoutsFor(int smap) => mechaMapIsSmall(smap) ? [0] : [for (var i = 1; i < kMechaLoadouts.length; i++) i];

int mechaLoadoutFor(int smap, int loadout) {
  if (mechaMapIsSmall(smap)) return 0;
  if (loadout <= 0 || loadout >= kMechaLoadouts.length) return 1;
  return loadout;
}
