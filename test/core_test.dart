import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:swords_blossoms_gas/core/campaign.dart';
import 'package:swords_blossoms_gas/core/data.dart';
import 'package:swords_blossoms_gas/core/entities.dart';
import 'package:swords_blossoms_gas/core/game.dart';
import 'package:swords_blossoms_gas/core/save.dart';
import 'package:swords_blossoms_gas/core/synth.dart';
import 'package:swords_blossoms_gas/core/wolf_data.dart';
import 'package:swords_blossoms_gas/core/world.dart';

void main() {
  test('content counts match the design brief', () {
    expect(kObstacles.length, equals(40));
    expect(kAvatars.length, equals(10));
    expect(kZombies.length, equals(20));
    expect(kWalls.length, equals(20));
    expect(kMaps.length, equals(25));
    expect(kDiffs.length, equals(3));
    expect(kDiffs.map((d) => d.name).toList().join(','), equals('Shu,Ha,Ri'));
  });

  test('every map builds, centre is clear and spawn area is reachable', () {
    for (final m in kMaps) {
      final w = World(m);
      expect(w.circleBlocked(w.cx, w.cy, 30), isFalse);
      expect(w.reachableFromCenter(w.cx, w.cy), isTrue);
    }
  });

  test('headless bot survives several waves on a map without errors', () {
    final g = Game(const GameConfig(1, 0, 3), SaveData(), seed: 11);
    final rng = math.Random(1);
    for (var f = 0; f < 60 * 120 && g.phase != Phase.gameOver; f++) {
      if (g.phase == Phase.levelUp) {
        g.chooseUpgrade(rng.nextInt(g.upgradeChoices.length));
        continue;
      }
      if (g.phase == Phase.shop) {
        g.nextWave();
        continue;
      }
      g.input.fire = true;
      g.aimX = g.player.x + 100;
      g.player.hp = g.player.maxHp;
      g.update(1 / 60);
      g.sfx.clear();
    }
    expect(g.wave >= 2, isTrue);
  });

  test('synthesised audio is valid 16-bit WAV', () {
    final audio = buildAllAudio();
    expect(audio.length >= 40, isTrue);
    audio.forEach((k, Uint8List v) {
      expect(String.fromCharCodes(v.sublist(0, 4)), equals('RIFF'));
      expect(v.length > 1000, isTrue);
    });
  });

  test('save data round-trips through JSON', () {
    final s = SaveData()
      ..honor = 77
      ..avatars.add(5)
      ..dojo['vit'] = 3
      ..ach.add('boss');
    final r = SaveData.decode(s.encode());
    expect(r.honor, equals(77));
    expect(r.avatars.contains(5), isTrue);
    expect(r.dojoLevel('vit'), equals(3));
    expect(r.ach.contains('boss'), isTrue);
  });

  test('22 weapons: every weapon fires headless without errors', () {
    expect(kWeapons.length, equals(22));
    for (var wi = 0; wi < kWeapons.length; wi++) {
      final g = Game(const GameConfig(1, 0, 0), SaveData(), seed: 40 + wi);
      g.player.weapons
        ..clear()
        ..add(wi);
      g.player.cur = 0;
      g.player.mag[wi] = kWeapons[wi].mag;
      for (var f = 0; f < 60 * 12 && g.phase != Phase.gameOver; f++) {
        if (g.phase == Phase.levelUp) g.chooseUpgrade(0);
        if (g.phase == Phase.shop) g.nextWave();
        g.input.fire = true;
        g.input.bashPressed = f % 40 == 0;
        g.aimX = g.player.x + 120;
        g.aimY = g.player.y;
        g.player.hp = g.player.maxHp;
        g.update(1 / 60);
        g.sfx.clear();
      }
    }
  });

  test('7 campaigns, 4-6 stages each, every stage map is solvable', () {
    expect(kCampaigns.length, equals(7));
    for (var c = 0; c < kCampaigns.length; c++) {
      expect(kCampaigns[c].stageCount >= 4 && kCampaigns[c].stageCount <= 6, isTrue);
      for (var s = 0; s < kCampaigns[c].stageCount; s++) {
        final w = World(stageMap(c, s));
        expect(w.w, equals(9000.0));
        expect(w.circleBlocked(w.spawnX, w.spawnY, 30), isFalse);
        if (!isFinalStage(c, s)) {
          expect(w.hasSafeRoom, isTrue);
          expect(w.reachableFromCenter(w.safeX0 - 120, w.safeDoorY), isTrue);
        }
      }
    }
  });

  test('campaign: a bot reaches the safe room, then the final stand is won after 3 waves', () {
    final save = SaveData();
    var g = Game(const GameConfig(1, 0, 0, campaign: 0, stage: 0), save, seed: 9);
    var t = 0.0;
    while (t < 900 && g.phase != Phase.stageClear && g.phase != Phase.gameOver) {
      t += 1 / 60;
      if (g.phase == Phase.levelUp) g.chooseUpgrade(0);
      g.world.navPing.build(g.world.safeCx, g.world.safeCy);
      final a = g.world.navPing.dirAt(g.player.x, g.player.y) ?? 0;
      g.input
        ..right = math.cos(a) > 0.3
        ..left = math.cos(a) < -0.3
        ..down = math.sin(a) > 0.3
        ..up = math.sin(a) < -0.3;
      g.player.hp = g.player.maxHp;
      for (final al in g.allies) {
        al.downed = false;
        al.hp = al.maxHp;
      }
      g.update(1 / 60);
      g.sfx.clear();
    }
    expect(g.phase == Phase.stageClear, isTrue);
    expect(save.campCleared[0], equals(1));
    // carry-over into the next stage keeps weapons and coins
    final carry = g.exportCarry();
    g = Game(const GameConfig(1, 0, 0, campaign: 0, stage: 3), save, seed: 10, carry: carry);
    expect(g.finalStand, isTrue);
    var wavesSeen = 0;
    t = 0;
    while (t < 900 && g.phase != Phase.victory && g.phase != Phase.gameOver) {
      t += 1 / 60;
      if (g.phase == Phase.levelUp) g.chooseUpgrade(0);
      if (g.phase == Phase.shop) g.nextWave();
      if (g.wave > wavesSeen) wavesSeen = g.wave;
      var near;
      var bd = 1e12;
      for (final z in g.zombies) {
        final d = (z.x - g.player.x) * (z.x - g.player.x) + (z.y - g.player.y) * (z.y - g.player.y);
        if (d < bd) {
          bd = d;
          near = z;
        }
      }
      if (near != null) {
        g.aimX = near.x;
        g.aimY = near.y;
        g.input.fire = true;
      }
      g.player.hp = g.player.maxHp;
      for (final al in g.allies) {
        al.downed = false;
        al.hp = al.maxHp;
      }
      g.update(1 / 60);
      g.sfx.clear();
    }
    expect(g.phase == Phase.victory, isTrue);
    expect(wavesSeen, equals(3));
  });
  test('lone wolf: ten sub-modes build, run and have no allies', () {
    expect(kWolfModes.length, equals(10));
    expect(kWolfMaps.length, equals(10));
    for (var m = 0; m < kWolfModes.length; m++) {
      final g = Game(GameConfig(1, 0, m, wolf: m), SaveData(), seed: 11 + m);
      expect(g.allies, isEmpty);
      expect(g.world.circleBlocked(g.world.spawnX, g.world.spawnY, 30), isFalse);
      g.player.maxHp = g.player.hp = 1e9;
      for (var f = 0; f < 600; f++) {
        g.update(1 / 60);
      }
      expect(g.wolfHud().title.isNotEmpty, isTrue);
    }
  });

  test('lone wolf: goals end the run with a win', () {
    var g = Game(const GameConfig(1, 0, 2, wolf: 2), SaveData(), seed: 3);
    g.player.maxHp = g.player.hp = 1e9;
    g.player.x = g.world.goalX;
    g.player.y = g.world.goalY;
    g.update(1 / 60);
    expect(g.phase, equals(Phase.victory));
    g = Game(const GameConfig(1, 0, 6, wolf: 6), SaveData(), seed: 3);
    g.player.maxHp = g.player.hp = 1e9;
    for (final s in g.world.spots) {
      g.player.x = s.$1;
      g.player.y = s.$2;
      g.update(1 / 60);
    }
    expect(g.phase, equals(Phase.victory));
  });

  test('lone wolf music is synthesized', () {
    final audio = buildAllAudio();
    expect(audio.containsKey('music:4'), isTrue);
  });
  test('full inventory: a weapon crate or shop weapon asks which weapon to swap', () {
    final g = Game(const GameConfig(1, 0, 0), SaveData(), seed: 4);
    g.allies.clear();
    final p = g.player;
    p.weapons
      ..clear()
      ..addAll([0, 1, 2, 3, 4, 5, 6, 7, 8]);
    p.cur = 0;
    g.pickups.add(Pickup(6, p.x, p.y, 0, 30, 0));
    g.update(1 / 60);
    expect(g.swapOpen, isTrue);
    g.resolveSwap(-1);
    expect(g.swapOpen, isFalse);
    expect(p.weapons.length, equals(9));
    g.phase = Phase.shop;
    g.coins = 5000;
    final buy = [for (var i = 0; i < kWeapons.length; i++) if (!g.ownsWeapon(i)) i].first;
    expect(g.buyWeapon(buy), isFalse);
    expect(g.swapOpen, isTrue);
    g.resolveSwap(0);
    expect(g.ownsWeapon(buy), isTrue);
    expect(p.weapons.length, equals(9));
  });
}
