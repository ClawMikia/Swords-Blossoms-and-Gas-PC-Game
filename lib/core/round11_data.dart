import 'data.dart';
import 'round9_data.dart';

// ───────────────────────── Round 11 content ─────────────────────────
// 15 heavy melee weapons (indices kRound11Start .. kRound11End - 1), each stronger than the strongest ranged weapon in the game,
// and the two Mech supplies (kMechShop) that are sold only in the endless survivor modes.

const int kRound11Start = kRound9End; // first heavy melee weapon index
const int kNunchakuStart = kRound11Start; // 3 nunchaku
const int kSamuraiStart = kNunchakuStart + 3; // 3 samurai swords
const int kNinjaStart = kSamuraiStart + 3; // 3 ninja swords
const int kTorchStart = kNinjaStart + 3; // 3 burning torches
const int kPitchforkStart = kTorchStart + 3; // 3 pitchforks
const int kRound11End = kPitchforkStart + 3; // exclusive

/// Mech supplies: id of the missile mech and of the rocket mech.
const String kMechMissileId = 's_mech_missile';
const String kMechRocketId = 's_mech_rocket';
const int kMechPrice = 6500;
const double kMechSeconds = 60;

const List<ShopItem> kMechShop = [
  ShopItem(kMechMissileId, 'Sky Hunter Missile Mech', '空', 'Fly a floating metal mech for 60 s. Fire 20 homing missiles at once, they never miss. Reusable.', kMechPrice, 0, cat: 7),
  ShopItem(kMechRocketId, 'Sky Breaker Rocket Mech', '翔', 'Fly a floating metal mech for 60 s. Fire 15 homing rockets at once, they never miss. Reusable.', kMechPrice, 0, cat: 7),
];

// (name, kanji, description, damage, rate, reach, arc, cost, color, extra)
List<WeaponDef> buildRound11Weapons() {
  final out = <WeaponDef>[];
  WeaponDef melee(String name, String kanji, String desc, double dmg, double rate, double reach, double arc, int cost, int color, double size,
          {double knock = 0, double burn = 0, int special = 0}) =>
      WeaponDef(name, kanji, desc, 'melee', dmg, rate, 1, 0, 0, 0, 0, 0, 99, 0, cost, 0, color, size,
          kind: 1, reach: reach, arc: arc, knock: knock, burn: burn, special: special, playerOnly: true);

  // 3 nunchaku: very fast chained strikes in a wide circle
  const nunchaku = [
    ('Kuro-Kon Black Nunchaku', '黒棍', 380.0, 7.5, 74.0, 2.6, 2800, 0xFF8A8F9A),
    ('Tora-Kon Tiger Nunchaku', '虎棍', 520.0, 8.5, 80.0, 2.8, 4600, 0xFFFFB03A),
    ('Ryu-Kon Dragon Nunchaku', '龍棍', 700.0, 9.5, 88.0, 3.0, 7200, 0xFF4AE0C8),
  ];
  for (var i = 0; i < 3; i++) {
    final n = nunchaku[i];
    out.add(melee(n.$1, n.$2, 'Twin chained sticks. Blindingly fast spinning strikes all around you. Tier ${i + 1} nunchaku.', n.$3, n.$4, n.$5, n.$6, n.$7, n.$8, 4, knock: 180 + i * 40));
  }
  // 3 samurai swords: huge reach and arc, enormous cuts
  const samurai = [
    ('Masamune Katana', '正宗', 1400.0, 3.2, 112.0, 2.4, 3200, 0xFFE8F4FF),
    ('Muramasa Crimson Blade', '村正', 2000.0, 3.4, 120.0, 2.5, 5200, 0xFFFF5A6A),
    ('Kusanagi Storm Tachi', '草薙', 2800.0, 3.6, 130.0, 2.6, 8000, 0xFF8AF0A8),
  ];
  for (var i = 0; i < 3; i++) {
    final n = samurai[i];
    out.add(melee(n.$1, n.$2, 'Legendary samurai blade. Long sweeping cuts that cleave whole crowds. Tier ${i + 1} samurai sword.', n.$3, n.$4, n.$5, n.$6, n.$7, n.$8, 4.6, knock: 260 + i * 50));
  }
  // 3 ninja swords: short, extremely fast, backstabs and sleeping foes take triple damage (special 2)
  const ninja = [
    ('Kage-Ha Shadow Ninjato', '影刃', 600.0, 6.0, 78.0, 1.5, 3000, 0xFF9C8CF0),
    ('Kirigakure Mist Ninjato', '霧刃', 850.0, 6.6, 82.0, 1.6, 5000, 0xFF7ADFF0),
    ('Yami-Tsubame Night Ninjato', '闇燕', 1150.0, 7.2, 86.0, 1.7, 7600, 0xFFFF6AE0),
  ];
  for (var i = 0; i < 3; i++) {
    final n = ninja[i];
    out.add(melee(n.$1, n.$2, 'Straight ninja blade. Blazing fast. Backstabs and sleeping foes take triple damage. Tier ${i + 1} ninja sword.', n.$3, n.$4, n.$5, n.$6, n.$7, n.$8, 3.6,
        knock: 120, special: 2));
  }
  // 3 torches: every hit sets zombies ablaze with an ignited flame
  const torch = [
    ('Hi-Taimatsu Ember Torch', '火松', 900.0, 3.6, 96.0, 2.2, 2600, 0xFFFF9A3A, 120.0),
    ('Oni-Bi Blaze Torch', '鬼火松', 1300.0, 4.0, 102.0, 2.3, 4400, 0xFFFF6A2A, 220.0),
    ('Kagutsuchi Inferno Torch', '迦具松', 1800.0, 4.4, 110.0, 2.4, 7000, 0xFFFF3A1A, 360.0),
  ];
  for (var i = 0; i < 3; i++) {
    final n = torch[i];
    out.add(melee(n.$1, n.$2, 'Ignited fire torch. Every hit sets the zombie burning. Tier ${i + 1} torch.', n.$3, n.$4, n.$5, n.$6, n.$7, n.$8, 5.0, knock: 200, burn: n.$9));
  }
  // 3 pitchforks: very long reach, narrow devastating thrusts through whole lines
  const fork = [
    ('Hatake Harvest Pitchfork', '畑叉', 1100.0, 2.8, 150.0, 1.1, 2400, 0xFFD9B77A),
    ('Tetsu Iron Pitchfork', '鉄叉', 1600.0, 3.0, 162.0, 1.2, 4200, 0xFFB8C0D0),
    ('Gouka Hellfire Pitchfork', '業叉', 2300.0, 3.2, 176.0, 1.3, 6800, 0xFFFF5A3A),
  ];
  for (var i = 0; i < 3; i++) {
    final n = fork[i];
    out.add(melee(n.$1, n.$2, 'Three-pronged pitchfork. Huge reach, brutal thrusts that skewer a whole line of zombies. Tier ${i + 1} pitchfork.', n.$3, n.$4, n.$5, n.$6, n.$7, n.$8, 4.8,
        knock: 320 + i * 60));
  }
  return out;
}
