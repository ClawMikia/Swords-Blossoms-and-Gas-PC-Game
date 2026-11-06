// 100 extra Dojo upgrades (25 families x 4 tiers). Pure Dart.
import 'data.dart';
import 'save.dart';

class DojoFamily {
  final String effect, title, unit, kanjis;
  final double per; // value of one level of a tier-0 upgrade
  final List<String> names;
  const DojoFamily(this.effect, this.title, this.per, this.unit, this.kanjis, this.names);
}

/// unit: '%' (value shown as percent), '' (flat number), '/s' (per second), 'px'
const List<DojoFamily> kDojoFamilies = [
  DojoFamily('hp', 'Body', 5, '', '体骨筋命', ['Bone Marrow Drill', 'Tendon Wrapping', 'Iron Shirt Basics', 'Immortal Frame']),
  DojoFamily('dmg', 'Blade', 1.5, '%', '刃斬撃破', ['Whetstone Dawn', 'Cutting Wind Kata', 'Falling Petal Cut', 'Heaven Cleaver']),
  DojoFamily('spd', 'Footwork', 1.0, '%', '走駆跳疾', ['Straw Sandals Run', 'Rooftop Bounding', 'Fox Trot Drill', 'Storm Walk']),
  DojoFamily('coin', 'Trade', 2.0, '%', '銭商財宝', ['Pocket Abacus', 'Rice Broker Pact', 'Harbor Toll Ledger', 'Dragon Treasury']),
  DojoFamily('xp', 'Study', 2.5, '%', '学識悟智', ['Moss Scroll Study', 'Monk Notes', 'Zen Riddles', 'Enlightened Mind']),
  DojoFamily('ally', 'Bonds', 3.0, '%', '仲友援団', ['Shared Rations', 'Squad Drills', 'Banner Oath', 'Clan Legion Spirit']),
  DojoFamily('allyhp', 'Guard', 3.0, '%', '盾護守堅', ['Padded Straps', 'Lacquered Plates', 'Shield Wall Training', 'Unbreakable Ranks']),
  DojoFamily('crit', 'Fortune', 1.0, '%', '運幸閃狙', ['Lucky Coin Toss', 'Four-Leaf Charm', 'Hawk Eye Focus', 'Sniper Breath']),
  DojoFamily('reload', 'Handling', 1.5, '%', '装弾換速', ['Greased Chambers', 'Speed Loader Habit', 'Dual Pouch Rig', 'Flicker Reload']),
  DojoFamily('rate', 'Tempo', 1.2, '%', '連射乱迅', ['Trigger Rhythm', 'Wrist Conditioning', 'Cadence Counting', 'Metronome of War']),
  DojoFamily('armor', 'Armor', 0.8, '%', '鎧甲装防', ['Cloth Lining', 'Hardened Leather', 'Layered Lamellar', 'Daimyo Plate']),
  DojoFamily('regen', 'Recovery', 0.15, '/s', '癒息養復', ['Slow Breathing', 'Herbal Poultice', 'Hot Spring Soak', 'Phoenix Rest']),
  DojoFamily('magnet', 'Reach', 8, 'px', '引寄磁招', ['Long Fingers', 'Loot Whistle', 'Iron Sand Bag', 'Gravity Fan']),
  DojoFamily('honor', 'Glory', 3.0, '%', '誉名栄勲', ['Story Teller', 'Village Fame', 'Shogun Notice', 'Legend Etched']),
  DojoFamily('startcoins', 'Savings', 25, '', '蓄資貯備', ['Hidden Coin Jar', 'Travel Fund', 'War Chest Share', 'Treasury Key']),
  DojoFamily('dashcd', 'Evasion', 2.0, '%', '瞬跳駆翔', ['Quick Pivot', 'Slide Step', 'Shadow Hop', 'Blink Mastery']),
  DojoFamily('boss', 'Giant Slaying', 2.5, '%', '鬼魔王将', ['Oni Lore', 'Weak Point Charts', 'Horn Breaker', 'Demon Lord Bane']),
  DojoFamily('panel', 'Engineering', 4.0, '%', '機電操制', ['Spare Fuses', 'Insulated Gloves', 'Panel Schematics', 'Master Technician']),
  DojoFamily('turret', 'Gunnery', 3.0, '%', '冷氷砲銃', ['Coolant Rags', 'Vented Barrels', 'Water Jacket Pipes', 'Cryo Barrel Liners']),
  DojoFamily('air', 'Air Command', 2.5, '%', '空翼航隊', ['Radio Etiquette', 'Pilot Rotation', 'Rapid Rearm Crew', 'Wing Commander Link']),
  DojoFamily('airrad', 'Ordnance', 2.0, '%', '爆広域圏', ['Fat Fuses', 'Heavier Warheads', 'Fuel-Air Charges', 'Thermobaric Doctrine']),
  DojoFamily('danger', 'Danger Close', 4.0, '%', '安避退警', ['Smoke Marker Drills', 'Take Cover Habit', 'Blast Blankets', 'Shock Wave Surfing']),
  DojoFamily('shield', 'Barrier', 3.0, '%', '障壁結界', ['Paper Wards', 'Cedar Talismans', 'Temple Seals', 'Sacred Bulwark']),
  DojoFamily('rage', 'Fury', 3.0, '%', '怒激烈猛', ['Cold Anger', 'Battle Cry', 'Red Mist', 'Berserker Vow']),
  DojoFamily('heal', 'Medicine', 4.0, '%', '薬医治療', ['Sake Rinse', 'Bandage Roll', 'Field Surgery', 'Miracle Herbs']),
];

/// effect + value of every extra upgrade, by id
final Map<String, (String, double)> kDojoEffects = {};
final List<String> kDojoCategoryOf = []; // parallel to kDojoExtra

List<DojoDef> _buildExtra() {
  final out = <DojoDef>[];
  for (var f = 0; f < kDojoFamilies.length; f++) {
    final fam = kDojoFamilies[f];
    for (var t = 0; t < 4; t++) {
      final id = 'x_${fam.effect}_$t';
      final v = fam.per * (1 + 0.25 * t);
      final vs = fam.unit == '%' ? '${_fmt(v)}%' : (fam.unit == '/s' ? '${_fmt(v)} HP/s' : (fam.unit == 'px' ? '${_fmt(v)} px' : _fmt(v)));
      final desc = switch (fam.effect) {
        'hp' => '+$vs max HP per level',
        'dmg' => '+$vs damage per level',
        'spd' => '+$vs move speed per level',
        'coin' => '+$vs coins per level',
        'xp' => '+$vs XP per level',
        'ally' => '+$vs ally damage per level',
        'allyhp' => '+$vs ally health per level',
        'crit' => '+$vs critical chance per level',
        'reload' => '-$vs reload time per level',
        'rate' => '+$vs fire rate per level',
        'armor' => '-$vs damage taken per level',
        'regen' => '+$vs regeneration per level',
        'magnet' => '+$vs pickup magnet range per level',
        'honor' => '+$vs honor earned per level',
        'startcoins' => '+$vs starting coins per level',
        'dashcd' => '-$vs dash cooldown per level',
        'boss' => '+$vs damage against bosses per level',
        'panel' => '+$vs control panel hacking speed per level (Panel Siege)',
        'turret' => '+$vs turret cooling speed per level (Turret Zone)',
        'air' => '-$vs air strike cooldown per level (Air Support)',
        'airrad' => '+$vs air strike blast radius per level (Air Support)',
        'danger' => '-$vs air strike damage to survivors per level (danger close)',
        'shield' => '+$vs shield pickup duration per level',
        'rage' => '+$vs rage pickup duration per level',
        _ => '+$vs healing from health pickups per level',
      };
      out.add(DojoDef(id, fam.names[t], fam.kanjis[t], desc, 5, 70 + t * 45 + (f % 5) * 6));
      kDojoEffects[id] = (fam.effect, v);
      kDojoCategoryOf.add(fam.title);
    }
  }
  return out;
}

String _fmt(double v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');

final List<DojoDef> kDojoExtra = _buildExtra();

/// All dojo upgrades: the original 8 followed by the 100 extra ones.
final List<DojoDef> kDojoAll = [...kDojo, ...kDojoExtra];

/// Sums every owned extra upgrade into one value per effect (e.g. fx.of('dmg') = total percent).
class DojoFx {
  final Map<String, double> _v = {};
  DojoFx(SaveData s) {
    kDojoEffects.forEach((id, e) {
      final lvl = s.dojoLevel(id);
      if (lvl > 0) _v[e.$1] = (_v[e.$1] ?? 0) + e.$2 * lvl;
    });
  }
  double of(String effect) => _v[effect] ?? 0;
  /// percent effects as a multiplier delta, e.g. 12 -> 0.12
  double pct(String effect) => of(effect) / 100;
}
