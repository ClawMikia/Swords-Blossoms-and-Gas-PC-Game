// Loadouts for the four Special Ops modes added in round 8: riot shields, vehicles, mech suits and tanks. Pure Dart.
import 'data.dart';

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

String loadoutKindName(int mode) => const ['', '', '', 'Shield', 'Vehicle', 'Combat suit', 'Tank', 'Escorted tank'][mode.clamp(0, 7).toInt()];

int loadoutCount(int mode) => mode == 3 ? kShields.length : (mode == 4 ? kVehicles.length : (mode == 5 ? kSuits.length : (mode == 6 || mode == 7 ? kTanks.length : 0)));

String loadoutName(int mode, int i) {
  switch (mode) {
    case 3:
      return kShields[i.clamp(0, kShields.length - 1).toInt()].name;
    case 4:
      return kVehicles[i.clamp(0, kVehicles.length - 1).toInt()].name;
    case 5:
      return kSuits[i.clamp(0, kSuits.length - 1).toInt()].name;
    case 6:
    case 7:
      return kTanks[i.clamp(0, kTanks.length - 1).toInt()].name;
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
      return kSuits[i.clamp(0, kSuits.length - 1).toInt()].kanji;
    case 6:
    case 7:
      return kTanks[i.clamp(0, kTanks.length - 1).toInt()].kanji;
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
      return kSuits[i.clamp(0, kSuits.length - 1).toInt()].desc;
    case 6:
    case 7:
      return kTanks[i.clamp(0, kTanks.length - 1).toInt()].desc;
  }
  return '';
}
