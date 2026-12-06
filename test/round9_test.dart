import 'package:flutter_test/flutter_test.dart';
import 'package:swords_blossoms_gas/core/autoplay.dart';
import 'package:swords_blossoms_gas/core/data.dart';
import 'package:swords_blossoms_gas/core/entities.dart';
import 'package:swords_blossoms_gas/core/game.dart';
import 'package:swords_blossoms_gas/core/round9_data.dart';
import 'package:swords_blossoms_gas/core/round11_data.dart';
import 'package:swords_blossoms_gas/core/save.dart';

void main() {
  test('round 9 content counts', () {
    expect(kRound9Upgrades.length, equals(50));
    expect(buildRound9Shop().length, equals(40));
    expect(kShopItems.length, equals(48));
    expect(kShopItems.every((s) => s.max == 50), isTrue); // every supply, old and new, has 50 levels
    expect(kWeapons.length, equals(kRound11End));
    expect(kLmgStart - kMgStart, equals(20));
    expect(kHmgStart - kLmgStart, equals(10));
    expect(kToxicStart - kHmgStart, equals(10));
    expect(kFlameStart - kToxicStart, equals(10));
    expect(kGatlingStart - kFlameStart, equals(10));
    expect(kRound9End - kGatlingStart, equals(6));
    expect(kSentryDefs.length, equals(14)); // 11 + 3 sentry machine guns
    // every round 10 recording-backed weapon and sentry plays a looping sustained sound
    for (var wi = kMgStart; wi < kRound9End; wi++) {
      final w = kWeapons[wi];
      expect(w.sustainedSfx || w.sfx == 'smg' || w.sfx == 'mg', isTrue, reason: w.name);
    }
    for (var wi = kGatlingStart; wi < kRound9End; wi++) {
      expect(kWeapons[wi].sfx, equals('gtl${wi - kGatlingStart + 1}'));
    }
    for (var i = 11; i < 14; i++) {
      expect(kSentryDefs[i].sfx, equals('snt${i - 10}'));
    }
    expect({for (final u in kUpgrades) u.id}.length, equals(kUpgrades.length));
    expect({for (final s in kShopItems) s.id}.length, equals(kShopItems.length));
  });

  test('every new weapon fires headless', () {
    for (var wi = kRound9Start; wi < kRound9End; wi++) {
      final g = Game(const GameConfig(1, 0, 3), SaveData(), seed: wi);
      final p = g.player;
      p.weapons
        ..clear()
        ..add(wi);
      p.cur = 0;
      p.mag[wi] = kWeapons[wi].mag;
      for (var f = 0; f < 300; f++) {
        g.input.fire = true;
        g.aimX = p.x + 200;
        g.aimY = p.y;
        if (g.phase == Phase.levelUp) g.chooseUpgrade(0);
        if (g.phase == Phase.shop) g.nextWave();
        g.update(1 / 60);
      }
    }
  });

  test('supply levels get pricier by 10% of the base price each', () {
    final g = Game(const GameConfig(1, 0, 3), SaveData(), seed: 5);
    g.coins = 1000000;
    g.phase = Phase.shop;
    final base = kShopItems.firstWhere((s) => s.id == 's_whet').cost;
    expect(g.priceOf('s_whet'), equals(base));
    expect(g.buy('s_whet'), isTrue);
    expect(g.priceOf('s_whet'), equals((base * 1.1).round()));
  });

  test('Automation switches: random blessing, random weapon replace, random supplies', () {
    final save = SaveData();
    AutoPlay.init(() => save);
    // blessing
    save.autoBlessing = true;
    var g = Game(const GameConfig(1, 0, 3), save, seed: 11);
    g.pendingLevel = 3;
    g.update(1 / 60);
    expect(g.phase, equals(Phase.playing));
    expect(g.pendingLevel, equals(0));
    save.autoBlessing = false;
    g = Game(const GameConfig(1, 0, 3), save, seed: 11);
    g.pendingLevel = 1;
    g.update(1 / 60);
    expect(g.phase, equals(Phase.levelUp));
    // weapon crate with full slots
    save.autoWeaponSwap = true;
    g = Game(const GameConfig(1, 0, 3), save, seed: 12);
    final p = g.player;
    for (var wi = 0; wi < 40 && p.weapons.length < Game.kMaxWeapons; wi++) {
      if (!g.ownsWeapon(wi) && g.weaponAllowed(wi)) {
        p.weapons.add(wi);
        p.mag[wi] = kWeapons[wi].mag;
      }
    }
    p.cur = 2;
    final held = p.weapons[p.cur];
    g.pickups.add(Pickup(6, p.x + 5, p.y, 0, 30, 0));
    g.update(1 / 60);
    expect(g.swapOpen, isFalse);
    expect(p.weapons.length, equals(Game.kMaxWeapons));
    expect(p.weapons.contains(held), isTrue);
    save.autoWeaponSwap = false;
    // supplies
    save.autoSupplies = true;
    g = Game(const GameConfig(1, 0, 3), save, seed: 13);
    g.coins = 5000;
    g.phase = Phase.stageClear;
    g.openStageShop();
    expect(g.coins, lessThan(5000));
    save.autoSupplies = false;
    g = Game(const GameConfig(1, 0, 3), save, seed: 13);
    g.coins = 5000;
    g.phase = Phase.stageClear;
    g.openStageShop();
    expect(g.coins, equals(5000));
  });

  test('sentries: place, shoot, get destroyed, cooldown, LAN snapshot', () {
    final g = Game(const GameConfig(1, 0, 3), SaveData(), seed: 3);
    expect(g.sentryEnabled, isTrue);
    final p = g.player;
    g.sentrySelect(0);
    g.aimX = p.x + 200;
    g.aimY = p.y;
    expect(g.sentryPlace(), isTrue);
    expect(g.sentryPlace(), isFalse); // one copy per chosen type
    final snap = g.netSnapshot([]);
    final guest = Game(const GameConfig(1, 0, 3), SaveData(), seed: 1, mirror: true);
    guest.netApplySnapshot(snap, 1);
    expect(guest.sentries.length, equals(1));
    final s = g.sentries.first;
    for (var i = 0; i < 40; i++) {
      g.spawnZombieAt(10 + (i % 6), s.x + 30 + i, s.y + (i % 5) * 10);
    }
    for (var f = 0; f < 60 * 30 && g.sentries.isNotEmpty; f++) {
      p.hp = p.maxHp;
      if (g.phase == Phase.levelUp) g.chooseUpgrade(0);
      g.update(1 / 60);
    }
    expect(g.sentries, isEmpty);
    expect(g.sentryCd[0], greaterThan(0));
  });
}
