import 'save.dart';

/// Settings > Automation. Three separate switches that apply in every game mode:
/// random blessing on level-up, random weapon to replace when the weapon slots are full and a weapon crate is picked up,
/// and random supplies bought automatically whenever the supply shop opens.
class AutoPlay {
  static SaveData Function()? _get;

  static void init(SaveData Function() getSave) => _get = getSave;

  static bool get blessing => _get?.call().autoBlessing ?? false;
  static bool get weaponSwap => _get?.call().autoWeaponSwap ?? false;
  static bool get supplies => _get?.call().autoSupplies ?? false;
}
