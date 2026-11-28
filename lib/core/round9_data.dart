import 'data.dart';

// ───────────────────────── Round 9 content ─────────────────────────
// 60 new weapons (indices kRound9Start .. kRound9Start + 59), 50 blessings, 40 supplies and 11 sentry types.
// Every effect string is "key=amount;key=amount" and is applied by Game._applyFx (see core/game.dart).

const int kRound9Start = 37; // first new weapon index (the original list ends at 36 = Tank Main Cannon)
const int kMgStart = kRound9Start; // 20 machine guns
const int kLmgStart = kMgStart + 20; // 10 light machine guns
const int kHmgStart = kLmgStart + 10; // 10 heavy machine guns
const int kToxicStart = kHmgStart + 10; // 10 stronger toxic sprays
const int kFlameStart = kToxicStart + 10; // 10 stronger flamethrowers
const int kGatlingStart = kFlameStart + 10; // 6 gatling guns, one per uploaded gatling recording
const int kRound9End = kGatlingStart + 6; // exclusive

/// Weapon family used by the weapon-class blessings and supplies: 0 none, 1 machine guns (all kinds), 2 flamethrowers, 3 toxic sprays.
const int kFamMg = 1, kFamFlame = 2, kFamToxic = 3;

// (name, kanji, real-world pattern named in the description)
const List<(String, String, String)> _mgNames = [
  ('Kaze-Kiri Assault Rifle', '風切', 'AK-47'),
  ('Tsuki-Kage Carbine', '月影', 'M4A1'),
  ('Hayate Rifle', '疾風', 'HK416'),
  ('Shirasagi Battle Rifle', '白鷺', 'SCAR-H'),
  ('Yamabiko Auto', '山彦', 'AK-74'),
  ('Kitsune Burst Rifle', '狐火', 'FAMAS'),
  ('Tora-Bako Rifle', '虎箱', 'G36'),
  ('Sazanami Assault', '漣', 'Steyr AUG'),
  ('Hoshi-Kuzu Rifle', '星屑', 'SIG 550'),
  ('Kamikaze Assault', '神風', 'AN-94'),
  ('Taka-Me Marksman Auto', '鷹目', 'M14 EBR'),
  ('Fubuki Carbine', '吹雪', 'SCAR-L'),
  ('Shigure Auto Rifle', '時雨', 'ACR'),
  ('Hotaru-Bi Bullpup', '蛍火', 'Tavor X95'),
  ('Kuro-Tsubame Auto', '黒燕', 'AEK-971'),
  ('Akatsuki Rifle', '暁', 'M16A4'),
  ('Raikou Assault', '雷光', 'XM8'),
  ('Tatsumaki Battle Rifle', '竜巻', 'HK G3'),
  ('Kagerou Rifle', '陽炎', 'FN FAL'),
  ('Ten-Ryu Assault', '天龍', 'CZ 805 BREN'),
];

const List<(String, String, String)> _lmgNames = [
  ('Oh-Shio Light MG', '大潮', 'M249 SAW'),
  ('Ame-Furi Light MG', '雨降', 'RPK'),
  ('Kawa-Nagare Light MG', '川流', 'MG4'),
  ('Take-Yabu Light MG', '竹藪', 'IWI Negev'),
  ('Kiri-Giri Light MG', '霧切', 'HK21'),
  ('Nami-Daiko Light MG', '波鼓', 'Ultimax 100'),
  ('Mizu-Chidori Light MG', '千鳥', 'Type 95 LSW'),
  ('Kasumi-Gumo Light MG', '霞雲', 'Mk 46'),
  ('Yuki-Oroshi Light MG', '雪颪', 'L86 LSW'),
  ('Oh-Nami Light MG', '大波', 'RPD'),
];

const List<(String, String, String)> _hmgNames = [
  ('Oh-Zutsu Heavy MG', '重筒', 'M2 Browning'),
  ('Tetsu-Kabuto Heavy MG', '鉄兜', 'DShK'),
  ('Oni-Gumo Heavy MG', '鬼雲', 'Kord'),
  ('Kongo Heavy MG', '金剛', 'NSV'),
  ('Iwa-Kuzushi Heavy MG', '岩崩', 'KPV'),
  ('Raiden Heavy MG', '雷電', 'Type 77'),
  ('Dai-Jishin Heavy MG', '地震', 'GAU-19'),
  ('Yama-Kuzure Heavy MG', '山崩', 'M85'),
  ('Ryujin Heavy MG', '竜神', 'MG 151/20'),
  ('Fudo Heavy MG', '不動', 'ZPU-1'),
];

const List<(String, String)> _gatlingNames = [
  ('Ikazuchi Gatling', '雷鳴'),
  ('Arare Gatling', '霰'),
  ('Shura Gatling', '修羅'),
  ('Taiko Gatling', '太鼓'),
  ('Kamunari Gatling', '神鳴'),
  ('Tengoku Gatling', '天獄'),
];

const List<(String, String)> _toxicNames = [
  ('Doku-Kiri Mist', '毒霧'),
  ('Hebi-Iki Sprayer', '蛇息'),
  ('Mamushi Fog', '蝮'),
  ('Fugu-Kiri Mist', '河豚霧'),
  ('Kinoko Cloud Sprayer', '茸雲'),
  ('Doku-Ga Swarm', '毒蛾'),
  ('Nue Breath Sprayer', '鵺息'),
  ('Orochi Miasma', '蛇瘴'),
  ('Jorogumo Veil', '蜘蛛'),
  ('Yamata Pestilence', '八岐'),
];

const List<(String, String)> _flameNames = [
  ('Hi-Fuki Dragon', '火吹'),
  ('Kage-Bi Burner', '陰火'),
  ('Oni-Bi Torch', '鬼火'),
  ('Shiranui Flame', '不知火'),
  ('Hi-no-Tori Jet', '火鳥'),
  ('Karasu-Tengu Blaze', '天狗'),
  ('Ryuko Inferno', '竜虎'),
  ('Suzaku Pyre', '朱雀'),
  ('Kagutsuchi-Oh Napalm', '迦具'),
  ('Amaterasu Wrath', '天照'),
];

/// Builds the 60 new weapons. Stats climb with the tier so every weapon in a family has its own niche.
List<WeaponDef> buildRound9Weapons() {
  final out = <WeaponDef>[];
  // 20 machine guns: reliable automatic rifles
  for (var i = 0; i < 20; i++) {
    final n = _mgNames[i];
    final dmg = 10.0 + 0.9 * i;
    final rate = 8.0 + 4.0 * ((i * 7) % 10) / 10 + 0.08 * i;
    final mag = 30 + ((i * 3) % 5) * 6;
    out.add(WeaponDef(n.$1, n.$2, '${n.$3}-pattern automatic rifle. Tier ${i + 1} machine gun.', 'mgx${i % 6 + 1}_0', dmg, rate, 1, 0.09 - 0.0025 * i, 1000.0 + i * 10,
        640.0 + i * 8, mag, 1.9 + ((i * 2) % 5) * 0.15, i >= 18 ? 2 : (i >= 12 ? 1 : 0), 0, 750 + i * 140, 0, 0xFFE8D090 + (i % 4) * 0x00000500, 3.4, family: kFamMg));
  }
  // 10 light machine guns: bigger belts, steady fire
  for (var i = 0; i < 10; i++) {
    final n = _lmgNames[i];
    out.add(WeaponDef(n.$1, n.$2, '${n.$3}-pattern light machine gun. Large belt, steady fire.', 'mgx${(i + 2) % 6 + 1}_1', 15.0 + 1.8 * i, 9.0 + 0.2 * i, 1, 0.075 - 0.002 * i, 1100.0 + i * 12, 760.0 + i * 10,
        75 + 12 * i, 3.2 + 0.1 * i, 1 + (i >= 6 ? 1 : 0), 0, 1500 + i * 260, 0, 0xFFFFE8A0, 3.6, family: kFamMg));
  }
  // 10 heavy machine guns: slow, hard-hitting, piercing
  for (var i = 0; i < 10; i++) {
    final n = _hmgNames[i];
    out.add(WeaponDef(n.$1, n.$2, '${n.$3}-pattern heavy machine gun. Slow, brutal rounds that punch through lines.', 'mgx${(i + 4) % 6 + 1}_2', 36.0 + 6.0 * i, 6.0 + 0.25 * i, 1, 0.05, 1250.0 + i * 10,
        900.0 + i * 12, 60 + 10 * i, 4.2 + 0.15 * i, 2 + i ~/ 3, 0, 2600 + i * 420, 0, 0xFFFFC870, 5.0 + i * 0.2, family: kFamMg));
  }
  // 10 stronger toxic sprays (the original Dokuen Sprayer is 5 damage x3 at 18/s, 270 range)
  for (var i = 0; i < 10; i++) {
    final n = _toxicNames[i];
    out.add(WeaponDef(n.$1, n.$2, 'Stronger toxic spray. More pellets, longer reach, deeper poison fog.', 'fts${(i + 2) % 4 + 1}_1', 7.0 + 1.4 * i, 18.0 + 0.6 * i, 3 + i ~/ 3, 0.26 + 0.01 * i, 540.0 + i * 8,
        300.0 + i * 14, 120 + 20 * i, 2.2, 3 + i ~/ 4, 0, 900 + i * 330, 3, 0xFF8AE04A - (i % 3) * 0x00101000, 6.0 + i * 0.4, family: kFamToxic));
  }
  // 10 stronger flamethrowers (Hi-no-Ryu is 6 damage, 22/s, 14 burn; Kagutsuchi Napalm is 9 damage, 26 burn)
  for (var i = 0; i < 10; i++) {
    final n = _flameNames[i];
    out.add(WeaponDef(n.$1, n.$2, 'Stronger flamethrower. Hotter fire, longer jet${i >= 4 ? ', leaves burning ground' : ''}.', 'fts${i % 4 + 1}_0', 8.0 + 1.6 * i, 22.0 + 0.8 * i, 1 + (i >= 5 ? 1 : 0) + (i >= 8 ? 1 : 0),
        0.16 + 0.012 * i, 520.0 + i * 6, 360.0 + i * 16, 160 + 24 * i, 2.4, 99, 0, 1100 + i * 380, 6, 0xFFFF8A2A - (i % 3) * 0x00001500, 7.0 + i * 0.3,
        burn: 18.0 + 4.5 * i, reach: i >= 4 ? 40.0 + i * 3 : 0, family: kFamFlame));
  }
  // 6 gatling guns: very fast, huge drums; each one plays its own uploaded gatling recording
  for (var i = 0; i < 6; i++) {
    final n = _gatlingNames[i];
    out.add(WeaponDef(n.$1, n.$2, 'Rotary gatling gun. Spins up into a continuous roar of fire.', 'gtl${i + 1}', 9.0 + 1.4 * i, 20.0 + 2.4 * i, 1, 0.1 - 0.004 * i, 1150.0 + i * 15,
        700.0 + i * 20, 300 + 60 * i, 5.0 + 0.2 * i, 1 + i ~/ 3, 0, 3500 + i * 700, 0, 0xFFFFE8A0, 3.6 + i * 0.2, family: kFamMg));
  }
  return out;
}

/// Extra signature weapons so CPU allies also carry the new guns (two per avatar).
const Map<int, List<int>> kRound9AllyExtra = {
  0: [kMgStart + 2, kLmgStart + 1],
  1: [kMgStart + 5, kHmgStart],
  2: [kMgStart + 9, kToxicStart + 1, kGatlingStart],
  3: [kLmgStart + 4, kFlameStart],
  4: [kMgStart + 14, kHmgStart + 3, kGatlingStart + 2],
  5: [kToxicStart + 4, kMgStart + 11],
  6: [kLmgStart + 7, kFlameStart + 3],
  7: [kMgStart + 17, kToxicStart + 2, kGatlingStart + 4],
  8: [kHmgStart + 6, kMgStart + 7],
  9: [kFlameStart + 6, kLmgStart + 9],
};


// ───────────────────────── Blessings (50) ─────────────────────────
// ids: wc_ weapon-class, sn_ sentry (Survival only), ec_ defense / survival / economy, al_ ally-focused.
const List<UpgradeDef> kRound9Upgrades = [
  // weapon-class: machine guns
  UpgradeDef('wc_mg_dmg', 'Gunsmith Oath', '銃', '+10% machine gun damage', 8, fx: 'mg_dmg=0.10'),
  UpgradeDef('wc_mg_rate', 'Drumroll Hands', '連', '+8% machine gun fire rate', 8, fx: 'mg_rate=0.08'),
  UpgradeDef('wc_mg_reload', 'Belt Dancer', '帯', '-10% machine gun reload time', 5, fx: 'mg_reload=0.10'),
  UpgradeDef('wc_mg_aim', 'Steady Sights', '照', '-12% machine gun spread', 5, fx: 'mg_spread=0.12'),
  UpgradeDef('wc_mg_pierce', 'Tungsten Core', '貫', '+1 machine gun pierce', 3, fx: 'mg_pierce=1'),
  // weapon-class: flamethrowers
  UpgradeDef('wc_fl_dmg', 'Hotter Wick', '芯', '+10% flamethrower damage', 8, fx: 'fl_dmg=0.10'),
  UpgradeDef('wc_fl_burn', 'Lingering Embers', '燼', '+20% burning damage', 8, fx: 'fl_burn=0.20'),
  UpgradeDef('wc_fl_range', 'Long Dragon', '竜', '+8% flamethrower range', 5, fx: 'fl_range=0.08'),
  UpgradeDef('wc_fl_rate', 'Bellows Master', '鞴', '+8% flamethrower fire rate', 5, fx: 'fl_rate=0.08'),
  UpgradeDef('wc_fl_reload', 'Fuel Runner', '燃', '-10% flamethrower reload time', 5, fx: 'fl_reload=0.10'),
  // weapon-class: toxic sprays
  UpgradeDef('wc_tx_dmg', 'Venom Brew', '毒', '+10% toxic spray damage', 8, fx: 'tx_dmg=0.10'),
  UpgradeDef('wc_tx_range', 'Wide Mist', '霧', '+8% toxic spray range', 5, fx: 'tx_range=0.08'),
  UpgradeDef('wc_tx_rate', 'Quick Valve', '弁', '+8% toxic spray fire rate', 5, fx: 'tx_rate=0.08'),
  UpgradeDef('wc_tx_reload', 'Tank Swap', '槽', '-10% toxic spray reload time', 5, fx: 'tx_reload=0.10'),
  UpgradeDef('wc_tx_pierce', 'Clinging Fog', '纏', '+1 toxic spray pierce', 3, fx: 'tx_pierce=1'),
  // sentries (Survival only)
  UpgradeDef('sn_dmg', 'Sentry Powder', '砲', '+12% sentry damage', 6, fx: 'sn_dmg=0.12'),
  UpgradeDef('sn_hp', 'Sentry Armor', '装', '+15% sentry max health', 6, fx: 'sn_hp=0.15'),
  UpgradeDef('sn_rate', 'Sentry Gears', '歯', '+10% sentry fire rate', 6, fx: 'sn_rate=0.10'),
  UpgradeDef('sn_range', 'Sentry Eyes', '眼', '+8% sentry range', 5, fx: 'sn_range=0.08'),
  UpgradeDef('sn_cool', 'Quick Builders', '建', '-10% sentry re-place cooldown', 5, fx: 'sn_cool=0.10'),
  UpgradeDef('sn_repair', 'Thrifty Mechanic', '修', '-12% sentry repair cost', 5, fx: 'sn_repair=0.12'),
  UpgradeDef('sn_regen', 'Self-Mending Gears', '癒', 'Sentries regenerate +1.5 HP/s', 5, fx: 'sn_regen=1.5'),
  UpgradeDef('sn_blast', 'Bigger Shells', '爆', '+10% sentry blast radius', 5, fx: 'sn_blast=0.10'),
  // defense, survival and economy
  UpgradeDef('ec_vigor', 'Vigor of Cedar', '杉', '+30 max HP and heal 30', 8, fx: 'maxhp=30'),
  UpgradeDef('ec_skin', 'Tempered Skin', '膚', '-3% damage taken', 8, fx: 'armor=0.03'),
  UpgradeDef('ec_breath', 'Second Wind', '息', '+0.6 HP/second regeneration', 6, fx: 'regen=0.6'),
  UpgradeDef('ec_stride', 'Crane Stride', '鶴', '+5% move speed', 6, fx: 'speed=0.05'),
  UpgradeDef('ec_purse', 'Overflowing Purse', '袋', '+10% coins', 6, fx: 'coin=0.10'),
  UpgradeDef('ec_scholar', 'Scroll Scholar', '書', '+8% XP', 6, fx: 'xp=0.08'),
  UpgradeDef('ec_wind', 'Wind of Fortune', '福', '+90 pickup magnet range', 5, fx: 'magnet=90'),
  UpgradeDef('ec_focus', 'Hawk Focus', '鷹', '+4% critical chance', 8, fx: 'crit=0.04'),
  UpgradeDef('ec_critdmg', 'Killing Blow', '殺', '+20% critical damage', 6, fx: 'critdmg=0.20'),
  UpgradeDef('ec_haggle', 'Sharp Haggler', '値', 'Supplies cost 4% less', 6, fx: 'discount=0.04'),
  UpgradeDef('ec_bloodlust', 'Bloodlust', '血', 'Heal 0.5 HP for every zombie you defeat', 6, fx: 'killheal=0.5'),
  UpgradeDef('ec_lastbreath', 'Last Breath', '終', '+10% damage while below 35% HP', 5, fx: 'lowhp_dmg=0.10'),
  UpgradeDef('ec_charm', 'Fox Favor', '狐', '+1 Kitsune Charm (extra life)', 2, fx: 'charm=1'),
  UpgradeDef('ec_steel', 'Whetted Steel', '研', '+8% damage', 8, fx: 'dmg=0.08'),
  UpgradeDef('ec_drill', 'Quick Hands', '早', '-8% reload time on every weapon', 5, fx: 'reload=0.08'),
  // ally-focused
  UpgradeDef('al_dmg', 'Clan Fury', '怒', '+10% ally damage', 8, fx: 'allydmg=0.10'),
  UpgradeDef('al_hp', 'Clan Vigor', '族', '+12% ally health', 8, fx: 'allyhp=0.12'),
  UpgradeDef('al_regen', 'Clan Salve', '薬', 'Allies regenerate +0.9 HP/s', 6, fx: 'allyregen=0.9'),
  UpgradeDef('al_armor', 'Clan Lacquer', '漆', 'Allies take 5% less damage', 6, fx: 'allyarmor=0.05'),
  UpgradeDef('al_rate', 'Clan Tempo', '拍', '+8% ally fire rate', 6, fx: 'allyrate=0.08'),
  UpgradeDef('al_speed', 'Clan Swiftness', '駆', '+6% ally move speed', 5, fx: 'allyspeed=0.06'),
  UpgradeDef('al_crit', 'Clan Eyes', '眼', '+5% ally critical chance', 6, fx: 'allycrit=0.05'),
  UpgradeDef('al_revive', 'Clan Miracle', '蘇', 'Revived allies return with +15% more health', 4, fx: 'allyrevhp=0.15'),
  UpgradeDef('al_range', 'Clan Scopes', '遠', '+8% ally weapon range', 5, fx: 'allyrange=0.08'),
  UpgradeDef('al_flat', 'Clan Mettle', '鋼', 'Allies gain +20 max health', 6, fx: 'allyflat=20'),
  UpgradeDef('al_hero', 'Heroes Together', '英', '+6% ally damage and +6% ally health', 5, fx: 'allydmg=0.06;allyhp=0.06'),
  UpgradeDef('al_spirit', 'Spirit of the Clan', '魂', 'Allies take 2% less damage and regenerate +0.4 HP/s', 5, fx: 'allyarmor=0.02;allyregen=0.4'),
];

// ───────────────────────── Supplies (40 new) ─────────────────────────
// cat: 0 core, 1 player, 2 weapon class, 3 ally, 4 sentry (Survival only), 5 utility
List<ShopItem> buildRound9Shop() => const [
      // player (12)
      ShopItem('s_whet', 'Whetstone', '砥', '+3% damage', 220, 50, fx: 'dmg=0.03', cat: 1),
      ShopItem('s_oil', 'Oiled Bearings', '油', '+3% fire rate', 220, 50, fx: 'rate=0.03', cat: 1),
      ShopItem('s_sandal', 'Straw Sandals', '履', '+2% move speed', 160, 50, fx: 'speed=0.02', cat: 1),
      ShopItem('s_luck', 'Fortune Charm', '運', '+1.5% critical chance', 200, 50, fx: 'crit=0.015', cat: 1),
      ShopItem('s_belt', 'Quick Ammo Belt', '帯', '-3% reload time', 200, 50, fx: 'reload=0.03', cat: 1),
      ShopItem('s_plate', 'Lacquer Plate', '甲', '-1% damage taken', 240, 50, fx: 'armor=0.01', cat: 1),
      ShopItem('s_ginseng', 'Ginseng Root', '参', '+0.3 HP/second regeneration', 180, 50, fx: 'regen=0.3', cat: 1),
      ShopItem('s_purse', 'Koban Purse', '財', '+2% coins', 170, 50, fx: 'coin=0.02', cat: 1),
      ShopItem('s_scroll', 'Study Scroll', '巻', '+2% XP', 170, 50, fx: 'xp=0.02', cat: 1),
      ShopItem('s_bell', 'Magnet Bell', '鈴', '+20 pickup magnet range', 120, 50, fx: 'magnet=20', cat: 1),
      ShopItem('s_edge', 'Killing Edge', '刃', '+3% critical damage', 230, 50, fx: 'critdmg=0.03', cat: 1),
      ShopItem('s_rice', 'Rice Ball', '飯', '+8 max HP', 130, 50, fx: 'maxhp=8', cat: 1),
      // weapon class (9)
      ShopItem('s_mgbarrel', 'MG Barrel Liner', '筒', '+3% machine gun damage', 240, 50, fx: 'mg_dmg=0.03', cat: 2),
      ShopItem('s_mgspring', 'MG Recoil Spring', '発', '+2.5% machine gun fire rate', 240, 50, fx: 'mg_rate=0.025', cat: 2),
      ShopItem('s_mgdrum', 'MG Quick Drum', '弾', '-3% machine gun reload time', 210, 50, fx: 'mg_reload=0.03', cat: 2),
      ShopItem('s_mgsight', 'MG Steady Sight', '照', '-3% machine gun spread', 210, 50, fx: 'mg_spread=0.03', cat: 2),
      ShopItem('s_flfuel', 'Fuel Additive', '燃', '+4% flamethrower burn damage', 230, 50, fx: 'fl_burn=0.04', cat: 2),
      ShopItem('s_flnozzle', 'Long Nozzle', '嘴', '+2% flamethrower range', 210, 50, fx: 'fl_range=0.02', cat: 2),
      ShopItem('s_flcore', 'Flame Core', '炎', '+3% flamethrower damage', 240, 50, fx: 'fl_dmg=0.03', cat: 2),
      ShopItem('s_txvenom', 'Toxin Concentrate', '毒', '+3% toxic spray damage', 240, 50, fx: 'tx_dmg=0.03', cat: 2),
      ShopItem('s_txatom', 'Toxic Atomiser', '霧', '+2% toxic spray range', 210, 50, fx: 'tx_range=0.02', cat: 2),
      // ally (7)
      ShopItem('s_admg', 'Ally Whetstone', '砥', '+3% ally damage', 230, 50, fx: 'allydmg=0.03', cat: 3),
      ShopItem('s_arate', 'Ally Oil', '油', '+2% ally fire rate', 220, 50, fx: 'allyrate=0.02', cat: 3),
      ShopItem('s_aspeed', 'Ally Sandals', '履', '+2% ally move speed', 170, 50, fx: 'allyspeed=0.02', cat: 3),
      ShopItem('s_aarmor', 'Ally Plate', '甲', 'Allies take 1% less damage', 240, 50, fx: 'allyarmor=0.01', cat: 3),
      ShopItem('s_acrit', 'Ally Fortune', '運', '+1.5% ally critical chance', 210, 50, fx: 'allycrit=0.015', cat: 3),
      ShopItem('s_arange', 'Ally Scope', '遠', '+1.5% ally weapon range', 200, 50, fx: 'allyrange=0.015', cat: 3),
      ShopItem('s_arevive', 'Ally Elixir', '蘇', 'Revived allies return with +1% more health', 190, 50, fx: 'allyrevhp=0.01', cat: 3),
      // sentry (8, Survival only)
      ShopItem('s_sdmg', 'Sentry Ammunition', '砲', '+3% sentry damage', 240, 50, fx: 'sn_dmg=0.03', cat: 4),
      ShopItem('s_shp', 'Sentry Plating', '装', '+4% sentry max health', 230, 50, fx: 'sn_hp=0.04', cat: 4),
      ShopItem('s_srate', 'Sentry Servo', '歯', '+2.5% sentry fire rate', 230, 50, fx: 'sn_rate=0.025', cat: 4),
      ShopItem('s_srange', 'Sentry Optics', '眼', '+2% sentry range', 210, 50, fx: 'sn_range=0.02', cat: 4),
      ShopItem('s_scool', 'Sentry Foreman', '建', '-2% sentry re-place cooldown', 200, 50, fx: 'sn_cool=0.02', cat: 4),
      ShopItem('s_sthrift', 'Sentry Toolkit', '修', 'Sentry repairs cost 2% less', 200, 50, fx: 'sn_repair=0.02', cat: 4),
      ShopItem('s_sregen', 'Sentry Nanomesh', '癒', 'Sentries regenerate +0.4 HP/s', 220, 50, fx: 'sn_regen=0.4', cat: 4),
      ShopItem('s_srepair', 'Sentry Repair Kit', '工', 'Repair every damaged sentry to full', 90, 50, fx: 'special=sentryrepair', cat: 4),
      // utility (4)
      ShopItem('s_ammo', 'Ammo Crate', '薬', 'Refill every weapon magazine', 100, 50, fx: 'special=ammo', cat: 5),
      ShopItem('s_talisman', 'Paper Talisman', '札', 'Every new wave starts with +0.15 s of shield', 260, 50, fx: 'wave_shield=0.15', cat: 5),
      ShopItem('s_offering', 'Shrine Offering', '供', 'Gain one level-up blessing right now', 450, 50, fx: 'special=levelup', cat: 5),
      ShopItem('s_elixir', 'Heart Elixir', '心', 'Heal 40% of your max HP', 110, 50, fx: 'special=healfrac', cat: 5),
    ];

/// Supplies that only make sense with allies / sentries.
const Set<String> kAllySupplyIds = {'s_admg', 's_arate', 's_aspeed', 's_aarmor', 's_acrit', 's_arange', 's_arevive'};
const Set<String> kSentrySupplyIds = {'s_sdmg', 's_shp', 's_srate', 's_srange', 's_scool', 's_sthrift', 's_sregen', 's_srepair'};

// ───────────────────────── Sentries (11) ─────────────────────────
class SentryDef {
  final String name, kanji, desc, sfx;
  final double hp, range, rate, damage, spread, speed, blast, burn, homing, fuse, size, repairPerHp, cooldown;
  final int shots, pierce, style, color;
  final bool lob;
  const SentryDef(this.name, this.kanji, this.desc, this.sfx, this.hp, this.range, this.rate, this.damage, this.shots, this.spread, this.speed, this.pierce, this.style, this.blast,
      this.color, this.size, this.repairPerHp, this.cooldown,
      {this.burn = 0, this.homing = 0, this.fuse = 0, this.lob = false});

  WeaponDef toWeapon({double rangeMul = 1}) => WeaponDef(name, kanji, desc, sfx, damage, rate, shots, spread, speed, range * rangeMul, 0, 0, pierce, blast, 0, style, color, size,
      kind: lob ? 3 : 0, burn: burn, homing: homing, fuse: fuse);
}

const List<SentryDef> kSentryDefs = [
  SentryDef('Gatling Sentry Gun', '連砲', 'Spins up a hail of rounds at anything in range.', 'gtl1', 260, 640, 15.0, 8.0, 1, 0.09, 1100, 0, 0, 0, 0xFFFFE08A, 3.2, 0.5, 35),
  SentryDef('Sentry Grenades', '榴弾', 'Lobs frag grenades that burst on the pack.', 'grenade', 300, 560, 0.8, 95, 1, 0.03, 480, 0, 8, 120, 0xFF9AD05A, 6.5, 0.6, 40, lob: true, fuse: 0.7),
  SentryDef('Sentry Flamethrower', '火炎', 'Short jet of fire that sets zombies ablaze.', 'flame', 320, 330, 22.0, 7.0, 1, 0.18, 520, 99, 6, 0, 0xFFFF8A2A, 7.0, 0.55, 35, burn: 16),
  SentryDef('Sentry Toxic Spray', '毒霧', 'Wide toxic fog that pierces through crowds.', 'gas', 280, 310, 18.0, 6.0, 3, 0.28, 540, 2, 3, 0, 0xFF8AE04A, 6.0, 0.5, 35),
  SentryDef('Sentry Missile', '誘弾', 'Fast single missile, small blast.', 'missile', 240, 980, 0.9, 105, 1, 0.03, 760, 0, 11, 80, 0xFF9FE8FF, 5.0, 0.7, 45),
  SentryDef('Sentry Rocket', '火箭', 'Slow, heavy rocket with a big blast.', 'rocket', 260, 880, 0.65, 150, 1, 0.02, 380, 0, 7, 145, 0xFFFF7A3A, 7.0, 0.7, 45),
  SentryDef('Sentry Multi-Missile', '群弾', 'Salvo of three fast missiles.', 'missile', 250, 980, 0.6, 62, 3, 0.28, 760, 0, 11, 55, 0xFF9FE8FF, 4.5, 0.8, 50),
  SentryDef('Sentry Multi-Rocket', '群箭', 'Salvo of three heavy rockets.', 'rocket', 270, 880, 0.5, 92, 3, 0.26, 380, 0, 7, 105, 0xFFFF8A4A, 6.0, 0.85, 50),
  SentryDef('Sentry Homing Rockets', '追箭', 'Salvo of three rockets that curve toward zombies.', 'rocket', 270, 900, 0.5, 90, 3, 0.3, 340, 0, 7, 105, 0xFFFFB05A, 6.0, 0.95, 55, homing: 1.8),
  SentryDef('Sentry Homing Missiles', '追弾', 'Salvo of three sharply homing missiles.', 'missile', 250, 1000, 0.6, 60, 3, 0.3, 780, 0, 11, 55, 0xFFB8F0FF, 4.5, 0.95, 55, homing: 6.5),
  SentryDef('Sentry Multi-Grenades', '群榴', 'Barrage of four lobbed grenades.', 'grenade', 310, 560, 0.45, 80, 4, 0.05, 480, 0, 8, 105, 0xFFBAE06A, 6.0, 0.9, 50, lob: true, fuse: 0.7),
  // round 10: sentry machine guns, one per uploaded sentry machine gun recording (types 11-13)
  SentryDef('Sentry Rapid Machine Gun', '連機', 'Fast, accurate bursts at long range.', 'snt1', 240, 600, 12.0, 9.0, 1, 0.08, 1100, 0, 0, 0, 0xFFFFE08A, 3.2, 0.45, 30),
  SentryDef('Sentry Heavy Machine Gun', '重機', 'Slow, heavy rounds that pierce through the pack.', 'snt2', 340, 760, 6.0, 30, 1, 0.05, 1250, 2, 0, 0, 0xFFFFB05A, 4.6, 0.6, 40),
  SentryDef('Sentry Twin Machine Gun', '双機', 'Two guns firing side by side.', 'snt3', 280, 620, 13.0, 7.0, 2, 0.14, 1100, 0, 0, 0, 0xFFFFD35A, 3.2, 0.55, 35),
];

/// The sentry weapons as WeaponDef objects (built once, used by Game._fire).
final List<WeaponDef> kSentryWeapons = [for (final d in kSentryDefs) d.toWeapon()];

const int kSentrySlots = 5; // the player takes exactly this many sentry types into a Survival run
const List<int> kDefaultSentryPick = [0, 1, 2, 3, 4];
