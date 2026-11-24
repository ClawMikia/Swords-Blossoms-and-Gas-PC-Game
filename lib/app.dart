import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'audio/audio_service.dart';
import 'core/save.dart';

/// Rebindable keyboard actions.
class Keys {
  static const List<String> actions = ['up', 'down', 'left', 'right', 'dash', 'melee', 'reload', 'interact', 'prevWeapon', 'nextWeapon', 'map', 'pause', 'build', 'support', 'supportNext', 'supportDoc'];
  static const Map<String, String> labels = {
    'up': 'Move up',
    'down': 'Move down',
    'left': 'Move left',
    'right': 'Move right',
    'dash': 'Dash (Shu-Po step)',
    'melee': 'Quick melee strike',
    'reload': 'Reload',
    'interact': 'Hold to revive ally',
    'prevWeapon': 'Previous weapon',
    'nextWeapon': 'Next weapon',
    'map': 'Big map',
    'pause': 'Pause',
    'build': 'Raise barricade (Lone Wolf)',
    'support': 'Call air strike (Air Support)',
    'supportNext': 'Next air strike type',
    'supportDoc': 'CPU pilot doctrine',
  };

  static Map<String, int> defaults() => {
        'up': LogicalKeyboardKey.keyW.keyId,
        'down': LogicalKeyboardKey.keyS.keyId,
        'left': LogicalKeyboardKey.keyA.keyId,
        'right': LogicalKeyboardKey.keyD.keyId,
        'dash': LogicalKeyboardKey.space.keyId,
        'melee': LogicalKeyboardKey.keyV.keyId,
        'reload': LogicalKeyboardKey.keyR.keyId,
        'interact': LogicalKeyboardKey.keyE.keyId,
        'prevWeapon': LogicalKeyboardKey.keyQ.keyId,
        'nextWeapon': LogicalKeyboardKey.keyF.keyId,
        'map': LogicalKeyboardKey.keyM.keyId,
        'pause': LogicalKeyboardKey.escape.keyId,
        'build': LogicalKeyboardKey.keyB.keyId,
        'support': LogicalKeyboardKey.keyG.keyId,
        'supportNext': LogicalKeyboardKey.keyH.keyId,
        'supportDoc': LogicalKeyboardKey.keyJ.keyId,
      };
}

/// Global singletons: save data and audio.
class App {
  static SaveData save = SaveData();
  static final AudioService audio = AudioService();

  static String? _androidDir; // app-private files folder (Android only, filled in init)

  static String _savePath() {
    if (Platform.isAndroid && _androidDir != null) return '$_androidDir/save.json';
    return _desktopSavePath();
  }

  static String _desktopSavePath() {
    final sep = Platform.pathSeparator;
    String base;
    if (Platform.isWindows) {
      base = Platform.environment['APPDATA'] ?? Directory.systemTemp.path;
    } else if (Platform.isMacOS) {
      base = '${Platform.environment['HOME'] ?? Directory.systemTemp.path}/Library/Application Support';
    } else {
      base = Platform.environment['XDG_DATA_HOME'] ?? '${Platform.environment['HOME'] ?? Directory.systemTemp.path}/.local/share';
    }
    return '$base${sep}SwordsBlossomsGas${sep}save.json';
  }

  static Future<void> init() async {
    if (Platform.isAndroid) {
      try {
        _androidDir = (await getApplicationSupportDirectory()).path;
      } catch (_) {}
    }
    try {
      var f = File(_savePath());
      if (!await f.exists() && Platform.isAndroid) {
        final legacy = File(_desktopSavePath()); // where older builds wrote the save
        if (await legacy.exists()) f = legacy;
      }
      if (await f.exists()) save = SaveData.decode(await f.readAsString());
    } catch (_) {
      save = SaveData();
    }
    final d = Keys.defaults();
    for (final k in Keys.actions) {
      save.keys.putIfAbsent(k, () => d[k]!);
    }
    await audio.init(save.sfxVol, save.musicVol);
  }

  static void persist() {
    try {
      final f = File(_savePath());
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(save.encode());
    } catch (_) {}
  }

  /// Writes the current in-memory save to save.json.bak (safety copy before a backup is imported).
  static void snapshotBeforeImport() {
    try {
      final f = File('${_savePath()}.bak');
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(save.encode());
    } catch (_) {}
  }

  static LogicalKeyboardKey key(String action) => LogicalKeyboardKey(save.keys[action] ?? Keys.defaults()[action]!);

  static String keyLabel(String action) {
    final k = key(action);
    final l = k.keyLabel;
    return l.isEmpty ? k.debugName ?? 'Key' : (l.length == 1 ? l.toUpperCase() : l);
  }
}
