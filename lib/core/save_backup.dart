import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import 'save.dart';

/// Thrown with a player-readable message when a backup cannot be created or read.
class BackupException implements Exception {
  final String message;
  const BackupException(this.message);
  @override
  String toString() => message;
}

/// A parsed, checksum-verified backup file.
class BackupInfo {
  final SaveData data;
  final String device; // 'android' or 'desktop' (where the backup was made)
  final String gameVersion;
  final DateTime? created;
  final int formatVersion;
  const BackupInfo({
    required this.data,
    required this.device,
    required this.gameVersion,
    required this.created,
    required this.formatVersion,
  });
}

/// The .sbgsave backup file: a small JSON envelope around the complete save (same layout on Windows and Android).
///
/// {
///   "magic": "SBGSAVE", "formatVersion": 1, "gameVersion": "1.0.0", "device": "android",
///   "created": "...", "sha256": "<hash of payload>", "payload": "<the save as a JSON string>"
/// }
class SaveBackup {
  static const String magic = 'SBGSAVE';
  static const int formatVersion = 1;
  static const String gameVersion = '1.0.0';
  static const String extension = 'sbgsave';
  static const int maxBytes = 8 * 1024 * 1024;

  static String _digest(String payload) => sha256.convert(utf8.encode(payload)).toString();

  /// Builds the text of a backup file for [save]. [device] is 'android' or 'desktop'.
  static String build(SaveData save, String device) {
    final payload = jsonEncode(save.toJson());
    final envelope = <String, dynamic>{
      'magic': magic,
      'formatVersion': formatVersion,
      'gameVersion': gameVersion,
      'device': device,
      'created': DateTime.now().toUtc().toIso8601String(),
      'sha256': _digest(payload),
      'payload': payload,
    };
    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Reads and verifies a backup file. Throws [BackupException] if it is not a backup, was made by a newer
  /// version of the game, or is damaged (checksum mismatch).
  static BackupInfo parse(String text) {
    Object? root;
    try {
      root = jsonDecode(text);
    } catch (_) {
      throw const BackupException('This file is not a valid Swords, Blossoms and Gas backup.');
    }
    if (root is! Map || root['magic'] != magic) {
      throw const BackupException('This file is not a valid Swords, Blossoms and Gas backup.');
    }
    final fv = root['formatVersion'];
    if (fv is! int) {
      throw const BackupException('The backup has no version number.');
    }
    if (fv > formatVersion) {
      throw const BackupException('This backup was made by a newer version of the game. Update the game and try again.');
    }
    final payload = root['payload'];
    final hash = root['sha256'];
    if (payload is! String || hash is! String) {
      throw const BackupException('The backup is incomplete.');
    }
    if (_digest(payload) != hash) {
      throw const BackupException('The backup is damaged (checksum does not match). It was not imported.');
    }
    Object? decoded;
    try {
      decoded = jsonDecode(payload);
    } catch (_) {
      throw const BackupException('The backup data could not be read.');
    }
    if (decoded is! Map) {
      throw const BackupException('The backup data could not be read.');
    }
    return BackupInfo(
      data: SaveData.decode(payload),
      device: (root['device'] ?? 'desktop').toString(),
      gameVersion: (root['gameVersion'] ?? '?').toString(),
      created: DateTime.tryParse((root['created'] ?? '').toString()),
      formatVersion: fv,
    );
  }

  static SaveData _copy(SaveData s) => SaveData.decode(s.encode());

  /// REPLACE: the backup becomes the current save. Display settings (fullscreen, window size, mouse lock) always
  /// stay as they are on this device; keyboard bindings are only taken over when the backup comes from the same
  /// kind of device (a desktop backup does not overwrite the keys of an Android save and vice versa).
  static SaveData replace(SaveData local, BackupInfo info, String thisDevice) {
    final out = _copy(info.data);
    out.fullscreen = local.fullscreen;
    out.lockCursor = local.lockCursor;
    out.resW = local.resW;
    out.resH = local.resH;
    out.sentryPick = [...local.sentryPick];
    out.autoBlessing = local.autoBlessing;
    out.autoWeaponSwap = local.autoWeaponSwap;
    out.autoSupplies = local.autoSupplies;
    out.gfxPreset = local.gfxPreset; // graphics belong to this device, not to the backup
    out.gfxAutoTier = local.gfxAutoTier;
    out.gfxBenched = local.gfxBenched;
    if (info.device != thisDevice) {
      out.keys = Map<String, int>.from(local.keys);
    }
    return out;
  }

  static Map<String, int> _maxMap(Map<String, int> a, Map<String, int> b) {
    final out = Map<String, int>.from(a);
    for (final e in b.entries) {
      out[e.key] = math.max(out[e.key] ?? 0, e.value);
    }
    return out;
  }

  static Map<String, int> _minMap(Map<String, int> a, Map<String, int> b) {
    final out = Map<String, int>.from(a);
    for (final e in b.entries) {
      final cur = out[e.key];
      out[e.key] = cur == null ? e.value : math.min(cur, e.value);
    }
    return out;
  }

  /// MERGE: keeps the best of both saves (highest counters, best waves, most campaign stages, every unlocked
  /// avatar and achievement, highest dojo levels, fastest Lone Wolf times). Settings, key bindings and the
  /// "last used" selections stay as they are on this device.
  static SaveData merge(SaveData local, SaveData incoming) {
    final out = _copy(local);
    out.honor = math.max(local.honor, incoming.honor);
    out.totalKills = math.max(local.totalKills, incoming.totalKills);
    out.runs = math.max(local.runs, incoming.runs);
    out.bestWaveAll = math.max(local.bestWaveAll, incoming.bestWaveAll);
    out.meleeKills = math.max(local.meleeKills, incoming.meleeKills);
    out.burnKills = math.max(local.burnKills, incoming.burnKills);
    out.bossKills = math.max(local.bossKills, incoming.bossKills);
    out.revives = math.max(local.revives, incoming.revives);
    out.allyRevives = math.max(local.allyRevives, incoming.allyRevives);
    out.hordes = math.max(local.hordes, incoming.hordes);
    out.honorEarned = math.max(local.honorEarned, incoming.honorEarned);
    out.bellKills = math.max(local.bellKills, incoming.bellKills);
    out.wolfRuns = math.max(local.wolfRuns, incoming.wolfRuns);
    out.backstabs = math.max(local.backstabs, incoming.backstabs);
    out.guards = math.max(local.guards, incoming.guards);
    out.enfKills = math.max(local.enfKills, incoming.enfKills);

    for (var i = 0; i < out.campCleared.length && i < incoming.campCleared.length; i++) {
      out.campCleared[i] = math.max(out.campCleared[i], incoming.campCleared[i]);
    }
    for (var i = 0; i < out.bestWave.length && i < incoming.bestWave.length; i++) {
      out.bestWave[i] = math.max(out.bestWave[i], incoming.bestWave[i]);
    }

    out.avatars = {...local.avatars, ...incoming.avatars};
    out.ach = {...local.ach, ...incoming.ach};
    out.dojo = _maxMap(local.dojo, incoming.dojo);
    out.wolfBest = _maxMap(local.wolfBest, incoming.wolfBest);
    out.wolfWins = _maxMap(local.wolfWins, incoming.wolfWins);
    out.wolfBestTime = _minMap(local.wolfBestTime, incoming.wolfBestTime);
    out.spec = _maxMap(local.spec, incoming.spec);

    // Quests only combine inside the same period (same day / week / month / year); otherwise this device's stay.
    for (final letter in const ['d', 'w', 'm', 'y']) {
      final mine = local.questStamp[letter];
      final theirs = incoming.questStamp[letter];
      if (theirs == null || mine != theirs) continue;
      for (final e in incoming.questProg.entries) {
        if (!e.key.startsWith(letter)) continue;
        out.questProg[e.key] = math.max(out.questProg[e.key] ?? 0, e.value);
      }
      for (final id in incoming.questClaimed) {
        if (id.startsWith(letter)) out.questClaimed.add(id);
      }
    }
    return out;
  }
}
