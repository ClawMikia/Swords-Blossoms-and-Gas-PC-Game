import 'package:flutter_test/flutter_test.dart';
import 'package:swords_blossoms_gas/core/campaign.dart';
import 'package:swords_blossoms_gas/core/data.dart';
import 'package:swords_blossoms_gas/core/entities.dart';
import 'package:swords_blossoms_gas/core/game.dart';
import 'package:swords_blossoms_gas/core/round11_data.dart';
import 'package:swords_blossoms_gas/core/save.dart';

void main() {
  test('round 11: 14 campaigns, the new seven have 6-8 stages', () {
    expect(kCampaigns.length, equals(14));
    for (var c = 7; c < 14; c++) {
      expect(kCampaigns[c].stageCount >= 6 && kCampaigns[c].stageCount <= 8, isTrue);
    }
  });

  test('round 11: 15 heavy melee weapons beat every ranged weapon in damage per second', () {
    expect(kRound11End - kRound11Start, equals(15));
    var bestRanged = 0.0;
    for (var i = 0; i < kRound11Start; i++) {
      final w = kWeapons[i];
      if (w.isMelee) continue;
      final d = w.damage * w.pellets * w.rate;
      if (d > bestRanged) bestRanged = d;
    }
    for (var i = kRound11Start; i < kRound11End; i++) {
      final w = kWeapons[i];
      expect(w.isMelee, isTrue);
      expect(w.damage * w.rate, greaterThan(bestRanged), reason: w.name);
    }
    for (var i = kTorchStart; i < kTorchStart + 3; i++) {
      expect(kWeapons[i].burn, greaterThan(0));
    }
  });

  test('round 11: torches set zombies on fire', () {
    final g = Game(const GameConfig(1, 0, 0), SaveData(), seed: 11);
    g.allies.clear();
    g.player.weapons
      ..clear()
      ..add(kTorchStart);
    g.player.cur = 0;
    g.zombies.clear();
    final z = Zombie(9000, 0, g.player.x + 40, g.player.y, 1e9, 0, 0, 13);
    z.awake = true;
    z.spawnT = 0;
    g.zombies.add(z);
    g.aimX = g.player.x + 100;
    g.aimY = g.player.y;
    g.input.fire = true;
    for (var f = 0; f < 30; f++) {
      g.player.hp = g.player.maxHp;
      g.update(1 / 60);
    }
    expect(z.burnT > 0 || z.hp < 1e9, isTrue);
  });

  test('round 11: mech supply is sold in Survival, costs 6500, lasts 60 s and fires 20 / 15 homing projectiles that never miss', () {
    final g = Game(const GameConfig(1, 0, 0), SaveData(), seed: 12);
    g.allies.clear();
    expect(g.mechSupplyAllowed, isTrue);
    expect(g.shopItems.any((s) => s.id == kMechMissileId), isTrue);
    g.phase = Phase.shop;
    g.coins = 7000;
    expect(g.priceOf(kMechMissileId), equals(6500));
    expect(g.buy(kMechMissileId), isTrue);
    expect(g.coins, equals(500));
    expect(g.mechT, closeTo(60, 0.01));
    g.phase = Phase.playing;
    g.zombies.clear();
    for (var k = 0; k < 6; k++) {
      final z = Zombie(9100 + k, 0, g.player.x + 300 + k * 40, g.player.y + (k - 3) * 60, 1.0, 0, 0, 13);
      z.awake = true;
      z.spawnT = 0;
      g.zombies.add(z);
    }
    g.aimX = g.player.x + 100;
    g.aimY = g.player.y;
    g.input.fire = true;
    g.mechCd = 0;
    g.update(1 / 60);
    expect(g.bullets.where((b) => b.seek).length, equals(20));
    g.input.fire = false;
    for (var f = 0; f < 60 * 6; f++) {
      g.player.hp = g.player.maxHp;
      g.update(1 / 60);
    }
    expect(g.zombies.where((z) => !z.dead && z.hp > 0).length, equals(0));
    // the rocket mech fires 15
    g.mechT = 0;
    g.phase = Phase.shop;
    g.coins = 7000;
    expect(g.buy(kMechRocketId), isTrue);
    g.phase = Phase.playing;
    g.mechCd = 0;
    g.input.fire = true;
    g.update(1 / 60);
    expect(g.bullets.where((b) => b.seek).length, greaterThanOrEqualTo(15));
  });

  test('round 11: mechs are not sold in campaigns or Mech Rampage', () {
    final c = Game(const GameConfig(1, 0, 0, campaign: 0, stage: 0), SaveData(), seed: 13);
    expect(c.mechSupplyAllowed, isFalse);
    final m = Game(const GameConfig(1, 0, 0, special: 5, smap: 0), SaveData(), seed: 14);
    expect(m.mechSupplyAllowed, isFalse);
    final t = Game(const GameConfig(1, 0, 0, special: 1, smap: 0), SaveData(), seed: 15);
    expect(t.mechSupplyAllowed, isTrue);
  });
}
