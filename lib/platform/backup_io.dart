import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../app.dart';
import '../core/save_backup.dart';

enum ImportMode { replace, merge }

/// Export / import of .sbgsave backup files through the system file dialogs (Windows save/open dialog,
/// Android document picker). The same file works on both platforms.
class BackupIO {
  static String get device => Platform.isAndroid ? 'android' : 'desktop';

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _stamp() {
    final n = DateTime.now();
    return '${n.year}${_two(n.month)}${_two(n.day)}_${_two(n.hour)}${_two(n.minute)}';
  }

  /// Opens the save dialog and writes the backup. Returns where it was saved, or null if the player cancelled.
  static Future<String?> exportBackup() async {
    App.persist();
    final text = SaveBackup.build(App.save, device);
    final bytes = Uint8List.fromList(utf8.encode(text));
    final name = 'SwordsBlossomsGas_${_stamp()}.${SaveBackup.extension}';
    final chosen = await FilePicker.platform.saveFile(
      dialogTitle: 'Export backup save',
      fileName: name,
      bytes: bytes, // Android writes these bytes itself; desktop ignores them and we write below
    );
    if (chosen == null) return null;
    if (Platform.isAndroid) return name;
    var path = chosen;
    if (!path.toLowerCase().endsWith('.${SaveBackup.extension}')) {
      path = '$path.${SaveBackup.extension}';
    }
    await File(path).writeAsBytes(bytes, flush: true);
    return path;
  }

  /// Opens the file dialog and returns the verified backup, or null if the player cancelled.
  /// Throws [BackupException] for files that are not valid backups.
  static Future<BackupInfo?> pickBackup() async {
    final res = await FilePicker.platform.pickFiles(
      dialogTitle: 'Import backup save',
      type: FileType.any,
      withData: true,
    );
    if (res == null || res.files.isEmpty) return null;
    final f = res.files.first;
    Uint8List? bytes = f.bytes;
    if (bytes == null && f.path != null) {
      bytes = await File(f.path!).readAsBytes();
    }
    if (bytes == null) {
      throw const BackupException('The selected file could not be read.');
    }
    if (bytes.length > SaveBackup.maxBytes) {
      throw const BackupException('The selected file is too large to be a backup.');
    }
    String text;
    try {
      text = utf8.decode(bytes);
    } catch (_) {
      throw const BackupException('This file is not a valid Swords, Blossoms and Gas backup.');
    }
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    return SaveBackup.parse(text);
  }

  /// Applies a verified backup to the running game and writes it to disk.
  /// The current save is kept as a "save.json.bak" safety copy first.
  static void apply(BackupInfo info, ImportMode mode) {
    final local = App.save;
    final next = mode == ImportMode.merge ? SaveBackup.merge(local, info.data) : SaveBackup.replace(local, info, device);
    App.snapshotBeforeImport();
    final defaults = Keys.defaults();
    for (final k in Keys.actions) {
      next.keys.putIfAbsent(k, () => defaults[k]!);
    }
    App.save = next;
    App.audio.setVolumes(sfx: next.sfxVol, music: next.musicVol);
    App.persist();
  }
}
