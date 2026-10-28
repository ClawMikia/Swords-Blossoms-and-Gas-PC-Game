import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/synth.dart';

/// Maps a game sound name to the uploaded sound files (assets/sounds/<name>.wav). A random variant is played each time.
/// Sounds without a mapping (or whose files are missing) fall back to the synthesised version.
class _FileSfx {
  final List<String> files;
  final double vol, rate;
  const _FileSfx(this.files, this.vol, this.rate);
}

const List<String> _pistol = ['pistol_1', 'pistol_2', 'pistol_3'];
const List<String> _mg = ['machine_gun_1', 'machine_gun_2', 'machine_gun_3', 'machine_gun_4'];
const List<String> _boom = ['explosion_1', 'explosion_3', 'explosion_4', 'explosion_5'];

const Map<String, _FileSfx> _fileMap = {
  'shoot_pistol': _FileSfx(_pistol, 1.0, 1.0),
  'shoot_rifle': _FileSfx(_pistol, 1.0, 0.82), // no rifle file: deeper pistol
  'shoot_bow': _FileSfx(['pistol_1', 'pistol_2'], 0.7, 1.4),
  'shoot_shotgun': _FileSfx(['shotgun_1', 'shotgun_2'], 1.0, 1.0),
  'shoot_smg': _FileSfx(_mg, 0.9, 1.0),
  'shoot_rail': _FileSfx(_mg, 1.0, 1.35), // no rail file: sharper machine gun
  'shoot_cannon': _FileSfx(_boom, 0.65, 1.0),
  'shoot_flame': _FileSfx(['flamethrower_1', 'flamethrower_2'], 0.9, 1.0),
  'shoot_launcher': _FileSfx(_boom, 0.5, 1.3),
  'shoot_rocket': _FileSfx(_boom, 0.6, 1.15),
  'shoot_melee': _FileSfx(['melee_1', 'melee_2', 'melee_3', 'melee_4'], 0.9, 1.0),
  'explosion': _FileSfx(_boom, 1.0, 1.0),
};

/// Plays procedurally synthesised sounds. All audio is generated in code (see core/synth.dart),
/// written once to the temp folder and played through audioplayers. Failures never crash the game.
class AudioService {
  final Map<String, String> _paths = {};
  final Map<String, List<String>> _variants = {};
  final List<double> _rates = [];
  final List<AudioPlayer> _pool = [];
  AudioPlayer? _music;
  int _next = 0;
  int _musicKind = -1;
  bool ready = false;
  double sfxVol = 0.8, musicVol = 0.5;

  Future<void> init(double sfx, double music) async {
    sfxVol = sfx;
    musicVol = music;
    try {
      final data = await Isolate.run(buildAllAudio);
      final dir = Directory('${Directory.systemTemp.path}${Platform.pathSeparator}sbg_audio_v1');
      await dir.create(recursive: true);
      for (final e in data.entries) {
        final f = File('${dir.path}${Platform.pathSeparator}${e.key.replaceAll(':', '_')}.wav');
        await f.writeAsBytes(e.value);
        _paths[e.key] = f.path;
      }
      // uploaded sound effects (assets/sounds) override the synthesised ones where mapped
      final have = <String, String>{};
      final sdir = Directory('${dir.path}${Platform.pathSeparator}files');
      await sdir.create(recursive: true);
      for (final f in {..._pistol, ..._mg, ..._boom, 'shotgun_1', 'shotgun_2', 'flamethrower_1', 'flamethrower_2', 'melee_1', 'melee_2', 'melee_3', 'melee_4'}) {
        try {
          final bytes = await rootBundle.load('assets/sounds/$f.wav');
          final file = File('${sdir.path}${Platform.pathSeparator}$f.wav');
          await file.writeAsBytes(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
          have[f] = file.path;
        } catch (_) {}
      }
      _fileMap.forEach((name, m) {
        final list = [for (final f in m.files) if (have[f] != null) have[f]!];
        if (list.isNotEmpty) _variants[name] = list;
      });
      for (var i = 0; i < 14; i++) {
        _pool.add(AudioPlayer());
        _rates.add(1.0);
      }
      final m = AudioPlayer();
      await m.setReleaseMode(ReleaseMode.loop);
      _music = m;
      ready = true;
    } catch (e) {
      debugPrint('Audio disabled: $e');
      ready = false;
    }
  }

  final math.Random _rnd = math.Random();

  void sfx(String name, {double vol = 1}) {
    if (!ready) return;
    String? path;
    var gain = 1.0, rate = 1.0;
    final v = _variants[name];
    if (v != null) {
      path = v[_rnd.nextInt(v.length)];
      final m = _fileMap[name]!;
      gain = m.vol;
      rate = m.rate;
    } else {
      path = _paths['sfx:$name'];
    }
    if (path == null) return;
    final vv = (vol * gain * sfxVol).clamp(0.0, 1.0);
    if (vv < 0.02) return;
    final idx = _next;
    final p = _pool[idx];
    _next = (_next + 1) % _pool.length;
    try {
      if (_rates[idx] != rate) {
        _rates[idx] = rate;
        p.setPlaybackRate(rate).catchError((Object _) {});
      }
      p.play(DeviceFileSource(path), volume: vv).catchError((Object _) {});
    } catch (_) {}
  }

  Future<void> playMusic(int kind) async {
    if (!ready || _musicKind == kind) return;
    _musicKind = kind;
    try {
      final m = _music!;
      await m.stop();
      await m.play(DeviceFileSource(_paths['music:$kind']!), volume: (musicVol * 0.7).clamp(0.0, 1.0));
    } catch (_) {}
  }

  Future<void> stopMusic() async {
    _musicKind = -1;
    try {
      await _music?.stop();
    } catch (_) {}
  }

  void setVolumes({double? sfx, double? music}) {
    if (sfx != null) sfxVol = sfx;
    if (music != null) {
      musicVol = music;
      try {
        _music?.setVolume((musicVol * 0.7).clamp(0.0, 1.0));
      } catch (_) {}
    }
  }
}
