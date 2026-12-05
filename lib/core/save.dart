import 'dart:convert';

import 'campaign.dart';
import 'data.dart';
import 'round9_data.dart';

class SaveData {
  int honor = 0;
  int totalKills = 0;
  int runs = 0;
  int bestWaveAll = 0;
  int meleeKills = 0, burnKills = 0;
  int bossKills = 0, revives = 0, allyRevives = 0, hordes = 0, honorEarned = 0;
  List<int> campCleared = List<int>.filled(kCampaigns.length, 0); // stages cleared per campaign
  List<int> bestWave = List<int>.filled(kMaps.length, 0);
  Set<int> avatars = {0, 1, 2};
  Map<String, int> dojo = {};
  Set<String> ach = {};
  int lastAvatar = 0, lastMap = 0, lastDiff = 0;
  Set<String> unlockedModes = {}; // game mode IDs that have been unlocked
  // Lone Wolf, new blades, Zombie City retaliation
  Map<String, int> wolfBest = {}, wolfBestTime = {}, wolfWins = {};
  // display (Windows): fullscreen flag, saved window client size (0 = default), keep the mouse inside the window
  bool fullscreen = false, lockCursor = true;
  // Settings > Automation (all game modes): random blessing, random weapon replace on a full inventory, random supplies
  bool autoBlessing = false, autoWeaponSwap = false, autoSupplies = false;
  int resW = 0, resH = 0;
  // graphics: 0 = Auto-detect, 1 = Low, 2 = Medium, 3 = High, 4 = Ultra; Auto-detect uses the first-launch benchmark result
  int gfxPreset = 0;
  // Survival: the five sentry types taken into a run (indices into kSentryDefs)
  List<int> sentryPick = [...kDefaultSentryPick];
  int gfxAutoTier = -1; // GfxTier index measured by the benchmark
  bool gfxBenched = false;
  int bellKills = 0;
  int wolfRuns = 0, backstabs = 0, guards = 0, enfKills = 0, lastWolf = 0;
  double sfxVol = 0.8, musicVol = 0.5;
  Map<String, int> keys = {}; // action -> LogicalKeyboardKey.keyId (filled by the UI layer)

  // Special Ops (best wave / panels per map, wins) and quests
  Map<String, int> spec = {};
  Map<String, int> questProg = {}; // quest id -> progress inside its current period
  Set<String> questClaimed = {};
  Map<String, String> questStamp = {}; // period letter -> period id the progress belongs to
  int specBest(int mode, int map) => spec['b$mode-$map'] ?? 0;
  void setSpecBest(int mode, int map, int v) {
    if (v > specBest(mode, map)) spec['b$mode-$map'] = v;
  }

  int get specialWinsTotal => spec['wins'] ?? 0;

  int dojoLevel(String id) => dojo[id] ?? 0;

  bool mapUnlocked(int i) {
    if (i <= 0) return true;
    return bestWave[i - 1] >= kMaps[i].unlockWave;
  }

  int get unlockedMaps {
    var n = 0;
    for (var i = 0; i < kMaps.length; i++) {
      if (mapUnlocked(i)) n++;
    }
    return n;
  }

  int get stagesClearedTotal => campCleared.fold(0, (a, b) => a + b);

  bool campaignUnlocked(int c) => c <= 0 || campCleared[c - 1] >= kCampaigns[c - 1].stageCount;
  bool campaignDone(int c) => campCleared[c] >= kCampaigns[c].stageCount;
  bool stageUnlocked(int c, int s) => campaignUnlocked(c) && s <= campCleared[c];

  // ───────────────────────── Game Mode Unlocks ─────────────────────────
  /// Game mode IDs
  static const String modeSurvival = 'survival';
  static const String modeZombieCity = 'zombie_city';
  static const String modeLoneWolf = 'lone_wolf';
  static const String modeBlossomTrials = 'blossom_trials';
  static const String modeMechaOnslaught = 'mecha_onslaught';

  /// Check if a game mode is unlocked
  bool isModeUnlocked(String modeId) {
    if (modeId == modeSurvival) return _checkSurvivalUnlock();
    if (modeId == modeZombieCity) return _checkZombieCityUnlock();
    if (modeId == modeLoneWolf) return _checkLoneWolfUnlock();
    if (modeId == modeBlossomTrials) return _checkBlossomTrialsUnlock();
    if (modeId == modeMechaOnslaught) return _checkMechaOnslaughtUnlock();
    return true;
  }

  /// Survival unlocks after completing the first stage of Campaign 1 (The Blossom Road)
  bool _checkSurvivalUnlock() => campCleared[0] >= 1;

  /// Zombie City unlocks after completing Campaign 1 (The Blossom Road)
  bool _checkZombieCityUnlock() => campaignDone(0);

  /// Lone Wolf unlocks after completing Campaign 2 (Moonshadow Bamboo)
  bool _checkLoneWolfUnlock() => campaignDone(1);

  /// Blossom Trials unlocks after completing Campaign 3 (Snow Lantern Pilgrimage)
  bool _checkBlossomTrialsUnlock() => campaignDone(2);

  /// Mecha Onslaught unlocks after completing Campaign 6 (Torii of Yomi)
  bool _checkMechaOnslaughtUnlock() => campaignDone(5);

  /// Get unlock requirement description for a mode
  String getUnlockRequirement(String modeId) {
    if (modeId == modeSurvival) return 'Clear Stage 1 of "${kCampaigns[0].name}"';
    if (modeId == modeZombieCity) return 'Complete "${kCampaigns[0].name}"';
    if (modeId == modeLoneWolf) return 'Complete "${kCampaigns[1].name}"';
    if (modeId == modeBlossomTrials) return 'Complete "${kCampaigns[2].name}"';
    if (modeId == modeMechaOnslaught) return 'Complete "${kCampaigns[5].name}"';
    return '';
  }

  /// Try to unlock modes based on current progress (call after campaign completion)
  /// Returns a list of newly unlocked mode IDs
  List<String> checkAndUnlockModes() {
    final newlyUnlocked = <String>[];
    if (_checkSurvivalUnlock() && unlockedModes.add(modeSurvival)) {
      newlyUnlocked.add(modeSurvival);
    }
    if (_checkZombieCityUnlock() && unlockedModes.add(modeZombieCity)) {
      newlyUnlocked.add(modeZombieCity);
    }
    if (_checkLoneWolfUnlock() && unlockedModes.add(modeLoneWolf)) {
      newlyUnlocked.add(modeLoneWolf);
    }
    if (_checkBlossomTrialsUnlock() && unlockedModes.add(modeBlossomTrials)) {
      newlyUnlocked.add(modeBlossomTrials);
    }
    if (_checkMechaOnslaughtUnlock() && unlockedModes.add(modeMechaOnslaught)) {
      newlyUnlocked.add(modeMechaOnslaught);
    }
    return newlyUnlocked;
  }

  Map<String, dynamic> toJson() => {
        'meleeKills': meleeKills,
        'burnKills': burnKills,
        'bossKills': bossKills,
        'revives': revives,
        'allyRevives': allyRevives,
        'hordes': hordes,
        'honorEarned': honorEarned,
        'campCleared': campCleared,
        'honor': honor,
        'totalKills': totalKills,
        'runs': runs,
        'bestWaveAll': bestWaveAll,
        'bestWave': bestWave,
        'avatars': avatars.toList(),
        'dojo': dojo,
        'ach': ach.toList(),
        'bellKills': bellKills,
        'fullscreen': fullscreen,
        'lockCursor': lockCursor,
        'autoBlessing': autoBlessing,
        'autoWeaponSwap': autoWeaponSwap,
        'autoSupplies': autoSupplies,
        'resW': resW,
        'resH': resH,
        'gfxPreset': gfxPreset,
        'sentryPick': sentryPick,
        'gfxAutoTier': gfxAutoTier,
        'gfxBenched': gfxBenched,
        'wolfBest': wolfBest,
        'wolfBestTime': wolfBestTime,
        'wolfWins': wolfWins,
        'wolfRuns': wolfRuns,
        'backstabs': backstabs,
        'guards': guards,
        'enfKills': enfKills,
        'lastWolf': lastWolf,
        'lastAvatar': lastAvatar,
        'lastMap': lastMap,
        'lastDiff': lastDiff,
        'sfxVol': sfxVol,
        'musicVol': musicVol,
        'keys': keys,
        'spec': spec,
        'qp': questProg,
        'qc': questClaimed.toList(),
        'qs': questStamp,
        'unlockedModes': unlockedModes.toList(),
      };

  String encode() => const JsonEncoder.withIndent(' ').convert(toJson());

  static SaveData decode(String text) {
    final s = SaveData();
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      s.honor = (j['honor'] ?? 0) as int;
      s.totalKills = (j['totalKills'] ?? 0) as int;
      s.runs = (j['runs'] ?? 0) as int;
      s.bestWaveAll = (j['bestWaveAll'] ?? 0) as int;
      s.meleeKills = (j['meleeKills'] ?? 0) as int;
      s.burnKills = (j['burnKills'] ?? 0) as int;
      s.bossKills = (j['bossKills'] ?? 0) as int;
      s.revives = (j['revives'] ?? 0) as int;
      s.allyRevives = (j['allyRevives'] ?? 0) as int;
      s.hordes = (j['hordes'] ?? 0) as int;
      s.honorEarned = (j['honorEarned'] ?? 0) as int;
      final cc = (j['campCleared'] as List?)?.map((e) => (e as num).toInt()).toList() ?? [];
      for (var i = 0; i < s.campCleared.length && i < cc.length; i++) {
        s.campCleared[i] = cc[i];
      }
      final bw = (j['bestWave'] as List?)?.map((e) => (e as num).toInt()).toList() ?? [];
      for (var i = 0; i < s.bestWave.length && i < bw.length; i++) {
        s.bestWave[i] = bw[i];
      }
      final av = (j['avatars'] as List?)?.map((e) => (e as num).toInt()).toSet();
      if (av != null && av.isNotEmpty) s.avatars = av..addAll({0, 1, 2});
      final dj = j['dojo'] as Map?;
      if (dj != null) s.dojo = dj.map((k, v) => MapEntry(k as String, (v as num).toInt()));
      s.ach = ((j['ach'] as List?) ?? []).map((e) => e as String).toSet();
      Map<String, int> intMap(String k) => ((j[k] as Map?) ?? {}).map((a, b) => MapEntry(a as String, (b as num).toInt()));
      s.bellKills = (j['bellKills'] ?? 0) as int;
      s.fullscreen = (j['fullscreen'] ?? false) as bool;
      s.lockCursor = (j['lockCursor'] ?? true) as bool;
      s.autoBlessing = (j['autoBlessing'] ?? false) as bool;
      s.autoWeaponSwap = (j['autoWeaponSwap'] ?? false) as bool;
      s.autoSupplies = (j['autoSupplies'] ?? false) as bool;
      s.resW = (j['resW'] ?? 0) as int;
      s.resH = (j['resH'] ?? 0) as int;
      s.gfxPreset = ((j['gfxPreset'] ?? 0) as num).toInt().clamp(0, 4).toInt();
      final sp = j['sentryPick'];
      if (sp is List) {
        final pick = <int>[];
        for (final v in sp) {
          if (v is num && v >= 0 && v < kSentryDefs.length && !pick.contains(v.toInt())) pick.add(v.toInt());
        }
        if (pick.length == kSentrySlots) s.sentryPick = pick;
      }
      s.gfxAutoTier = ((j['gfxAutoTier'] ?? -1) as num).toInt();
      s.gfxBenched = (j['gfxBenched'] ?? false) as bool;
      s.wolfBest = intMap('wolfBest');
      s.wolfBestTime = intMap('wolfBestTime');
      s.wolfWins = intMap('wolfWins');
      s.wolfRuns = (j['wolfRuns'] ?? 0) as int;
      s.backstabs = (j['backstabs'] ?? 0) as int;
      s.guards = (j['guards'] ?? 0) as int;
      s.enfKills = (j['enfKills'] ?? 0) as int;
      s.lastWolf = (j['lastWolf'] ?? 0) as int;
      s.lastAvatar = (j['lastAvatar'] ?? 0) as int;
      s.lastMap = (j['lastMap'] ?? 0) as int;
      s.lastDiff = (j['lastDiff'] ?? 0) as int;
      s.sfxVol = ((j['sfxVol'] ?? 0.8) as num).toDouble();
      s.musicVol = ((j['musicVol'] ?? 0.5) as num).toDouble();
      s.spec = intMap('spec');
      s.questProg = intMap('qp');
      s.questClaimed = ((j['qc'] as List?) ?? []).map((e) => e as String).toSet();
      s.questStamp = ((j['qs'] as Map?) ?? {}).map((a, b) => MapEntry(a as String, b as String));
      final ks = j['keys'] as Map?;
      if (ks != null)       s.keys = ks.map((k, v) => MapEntry(k as String, (v as num).toInt()));
      final um = (j['unlockedModes'] as List?)?.map((e) => e as String).toSet();
      if (um != null) s.unlockedModes = um;
    } catch (_) {
      return SaveData();
    }
    return s;
  }
}
