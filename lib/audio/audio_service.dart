import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:typed_data';

import '../core/synth.dart';

/// Maps a game sound name to the uploaded sound files (assets/sounds/<name>.wav). A random variant is played each time.
/// Sounds without a mapping (or whose files are missing) fall back to the synthesised version.
class _FileSfx {
  final List<String> files;
  final double vol, rate;
  // sustain: one long looping recording that plays for as long as the weapon keeps firing (minigun)
  final bool sustain;
  const _FileSfx(this.files, this.vol, this.rate, {this.sustain = false});
}

class _Loop {
  final AudioPlayer player;
  String? name; // null while idle
  int heard = 0;
  double vol = -1;
  _Loop(this.player);
}

/// Uploaded recordings that are not .wav files.
const Map<String, String> _fileExt = {'m60': 'mp3'};
String _extOf(String f) => _fileExt[f] ?? 'wav';

const List<String> _pistol = ['pistol_1', 'pistol_2', 'pistol_3'];
const List<String> _mg = ['machine_gun_1', 'machine_gun_2', 'machine_gun_3', 'machine_gun_4'];
const List<String> _boom = ['explosion_1', 'explosion_3', 'explosion_4', 'explosion_5'];

const Map<String, _FileSfx> _baseFileMap = {
  'shoot_pistol': _FileSfx(_pistol, 1.0, 1.0),
  'shoot_rifle': _FileSfx(_pistol, 1.0, 0.82), // no rifle file: deeper pistol
  'shoot_bow': _FileSfx(['pistol_1', 'pistol_2'], 0.7, 1.4),
  'shoot_shotgun': _FileSfx(['shotgun_1', 'shotgun_2'], 1.0, 1.0),
  // the three new shotguns, one uploaded recording each
  'shoot_shotgun_a': _FileSfx(['shotgun_new_1'], 1.0, 1.0),
  'shoot_shotgun_b': _FileSfx(['shotgun_new_2'], 1.0, 1.0),
  'shoot_shotgun_c': _FileSfx(['shotgun_new_3'], 1.0, 1.0),
  'shoot_smg': _FileSfx(_mg, 0.9, 1.0),
  // Arashi Machine Gun (M60) and Raiu Gatling (minigun) use their own recordings
  'shoot_mg': _FileSfx(['m60'], 1.0, 1.0),
  'shoot_minigun': _FileSfx(['minigun'], 1.0, 1.0, sustain: true),
  'shoot_rail': _FileSfx(_mg, 1.0, 1.35), // no rail file: sharper machine gun
  'shoot_cannon': _FileSfx(_boom, 0.65, 1.0),
  'shoot_flame': _FileSfx(['flamethrower_1', 'flamethrower_2'], 0.9, 1.0),
  'shoot_launcher': _FileSfx(_boom, 0.5, 1.3),
  'shoot_rocket': _FileSfx(_boom, 0.6, 1.15),
  'shoot_melee': _FileSfx(['melee_1', 'melee_2', 'melee_3', 'melee_4'], 0.9, 1.0),
  'explosion': _FileSfx(_boom, 1.0, 1.0),
  // Sky Mechs (round 11): one volley recording each, made from scratch (20 missiles / 15 rockets)
  'shoot_mechmissile': _FileSfx(['mech_missile_volley'], 1.0, 1.0),
  'shoot_mechrocket': _FileSfx(['mech_rocket_volley'], 1.0, 1.0),
  // campaign horde alert: samurai slash (reuses the melee slash recordings)
  'horde_slash': _FileSfx(['melee_1', 'melee_2', 'melee_3', 'melee_4'], 1.0, 0.92),
};

/// Round 10 recordings (assets/sounds/*.wav): long continuous-fire loops, played while the trigger is held.
/// mgx_1..6 machine guns (pitched per class: machine gun, light MG, heavy MG), gtl_1..6 gatlings,
/// fts_1..4 flame and toxic sprays (flame a little lower, toxic a little higher), snt_1..3 sentry machine guns.
const List<String> _round10Sounds = [
  'mgx_1', 'mgx_2', 'mgx_3', 'mgx_4', 'mgx_5', 'mgx_6',
  'gtl_1', 'gtl_2', 'gtl_3', 'gtl_4', 'gtl_5', 'gtl_6',
  'fts_1', 'fts_2', 'fts_3', 'fts_4',
  'snt_1', 'snt_2', 'snt_3',
];

Map<String, _FileSfx> _round10Files() {
  final m = <String, _FileSfx>{};
  const mgRate = [1.05, 0.97, 0.84], mgVol = [0.85, 0.9, 1.0];
  for (var f = 1; f <= 6; f++) {
    for (var c = 0; c < 3; c++) {
      m['shoot_mgx${f}_$c'] = _FileSfx(['mgx_$f'], mgVol[c], mgRate[c], sustain: true);
    }
    m['shoot_gtl$f'] = _FileSfx(['gtl_$f'], 1.0, 1.0, sustain: true);
  }
  for (var f = 1; f <= 4; f++) {
    m['shoot_fts${f}_0'] = _FileSfx(['fts_$f'], 0.9, 0.95, sustain: true);
    m['shoot_fts${f}_1'] = _FileSfx(['fts_$f'], 0.85, 1.12, sustain: true);
  }
  for (var f = 1; f <= 3; f++) {
    m['shoot_snt$f'] = _FileSfx(['snt_$f'], 0.9, 1.0, sustain: true);
  }
  return m;
}

final Map<String, _FileSfx> _fileMap = {..._baseFileMap, ..._round10Files()};

/// Plays procedurally synthesised sounds. All audio is generated in code (see core/synth.dart),
/// written once to the temp folder and played through audioplayers. Failures never crash the game.
class AudioService {
  final Map<String, String> _paths = {};
  final Map<String, List<String>> _variants = {};
  final List<double> _rates = [];
  final List<AudioPlayer> _pool = [];
  final List<String?> _poolPath = []; // file each pooled player currently holds
  final List<int> _poolStart = []; // when each pooled player last started (ms on _clock)
  final List<String?> _repeatPaths = [];
  final List<double> _repeatVolumes = [];
  final List<bool> _repeatPending = [];
  final Map<String, Uint8List> _src = {}; // path -> bytes, so a missing temp file can be rewritten on demand
  final Map<String, int> _lastPlayMs = {};
  final Stopwatch _clock = Stopwatch()..start();
  final List<int> _recent = [];
  AudioPlayer? _music;
  int _next = 0;
  // music is a desired state (_wantKind) that a single worker loop converges the player to, so quick start/stop/start
  // sequences between screens can never leave the player silent while the game thinks music is playing
  int _wantKind = -1, _playingKind = -1;
  bool _busy = false, _initRunning = false;
  Timer? _watchdog;
  bool ready = false;
  double sfxVol = 0.8, musicVol = 0.5;

  Future<void> init(double sfx, double music) async {
    sfxVol = sfx;
    musicVol = music;
    _watchdog ??= Timer.periodic(const Duration(seconds: 2), (_) => _watch());
    if (ready || _initRunning) return;
    _initRunning = true;
    try {
      final data = await Isolate.run(buildAllAudio);
      final dir = Directory('${Directory.systemTemp.path}${Platform.pathSeparator}sbg_audio_v1');
      await dir.create(recursive: true);
      for (final e in data.entries) {
        final f = File('${dir.path}${Platform.pathSeparator}${e.key.replaceAll(':', '_')}.wav');
        final bytes = Uint8List.fromList(e.value);
        try {
          await f.writeAsBytes(bytes, flush: true);
        } catch (_) {
          // file may be locked by a previous run; it is rewritten on demand if it is really missing
        }
        _paths[e.key] = f.path;
        _src[f.path] = bytes;
      }
      // uploaded sound effects (assets/sounds) override the synthesised ones where mapped
      final have = <String, String>{};
      final sdir = Directory('${dir.path}${Platform.pathSeparator}files');
      await sdir.create(recursive: true);
      for (final f in {..._pistol, ..._mg, ..._boom, 'shotgun_1', 'shotgun_2', 'shotgun_new_1', 'shotgun_new_2', 'shotgun_new_3', 'flamethrower_1', 'flamethrower_2', 'melee_1', 'melee_2', 'melee_3', 'melee_4', 'm60', 'minigun', 'mech_missile_volley', 'mech_rocket_volley', ..._round10Sounds}) {
        try {
          final bytes = await rootBundle.load('assets/sounds/$f.${_extOf(f)}');
          final file = File('${sdir.path}${Platform.pathSeparator}$f.${_extOf(f)}');
          final raw = Uint8List.fromList(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
          try {
            await file.writeAsBytes(raw, flush: true);
          } catch (_) {}
          have[f] = file.path;
          _src[file.path] = raw;
        } catch (_) {}
      }
      _fileMap.forEach((name, m) {
        final list = [for (final f in m.files) if (have[f] != null) have[f]!];
        if (list.isNotEmpty) _variants[name] = list;
      });
      try {
        // Android fix: never request/steal audio focus per sound (each play() used to), just mix with whatever is playing.
        await AudioPlayer.global.setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
        );
      } catch (_) {}
      for (var i = 0; i < 8; i++) {
        final player = AudioPlayer();
        // keep the prepared source after a sound ends so playing the same file again does not re-prepare a native MediaPlayer
        player.setReleaseMode(ReleaseMode.stop).catchError((Object _) {});
        final idx = _pool.length;
        _pool.add(player);
        _poolPath.add(null);
        _poolStart.add(0);
        _rates.add(1.0);
        _repeatPaths.add(null);
        _repeatVolumes.add(1.0);
        _repeatPending.add(false);
        player.onPlayerComplete.listen((_) {
          final path = _repeatPaths[idx];
          if (!_repeatPending[idx] || path == null) return;
          _repeatPending[idx] = false;
          player.play(DeviceFileSource(path), volume: _repeatVolumes[idx])
              .catchError((Object _) {});
        });
      }
      final m = AudioPlayer();
      await m.setReleaseMode(ReleaseMode.loop);
      _music = m;
      ready = true;
      _syncMusic();
    } catch (e) {
      debugPrint('Audio init failed, will retry: $e');
      ready = false;
      for (final p in _pool) {
        try {
          p.dispose();
        } catch (_) {}
      }
      _pool.clear();
      _poolPath.clear();
      _poolStart.clear();
      _rates.clear();
      _repeatPaths.clear();
      _repeatVolumes.clear();
      _repeatPending.clear();
    } finally {
      _initRunning = false;
    }
  }

  /// Retries a failed start and revives music that stopped by itself.
  void _watch() {
    if (!ready) {
      if (!_initRunning) init(sfxVol, musicVol);
      return;
    }
    if (_wantKind >= 0 && !_busy) {
      final st = _music?.state;
      if (_playingKind != _wantKind || st == PlayerState.stopped || st == PlayerState.completed || st == PlayerState.disposed) {
        _playingKind = -1;
        _syncMusic();
      }
    }
  }

  final math.Random _rnd = math.Random();

  /// If a round 10 recording could not be loaded, play the matching synthesised weapon sound instead.
  static String _synthFallback(String name) {
    if (name.startsWith('shoot_mgx') || name.startsWith('shoot_snt')) return 'shoot_smg';
    if (name.startsWith('shoot_gtl')) return 'shoot_minigun';
    if (name.startsWith('shoot_fts')) return name.endsWith('_1') ? 'shoot_gas' : 'shoot_flame';
    return name;
  }

  void sfx(String name,
      {double vol = 1, double? rate, bool repeatOnce = false}) {
    if (!ready) return;
    String? path;
    var gain = 1.0;
    final v = _variants[name];
    if (v != null) {
      path = v[_rnd.nextInt(v.length)];
      final m = _fileMap[name]!;
      gain = m.vol;
      rate ??= m.rate;
    } else {
      path = _paths['sfx:$name'] ?? _paths['sfx:${_synthFallback(name)}'];
    }
    if (path == null) return;
    rate ??= 1.0;
    final vv = (vol * gain * sfxVol).clamp(0.0, 1.0);
    if (vv < 0.02) return;
    if (v != null && _fileMap[name]!.sustain && !repeatOnce) {
      _sustain(path, name, vv, rate);
      return;
    }
    // throttle: fewer simultaneous native playbacks means fewer native->Flutter events (the plugin sends them off the platform thread)
    final now = _clock.elapsedMilliseconds;
    final last = _lastPlayMs[name] ?? -1000;
    if (now - last < 45 && name != 'horde_slash') return;
    _lastPlayMs[name] = now;
    _recent.removeWhere((t) => now - t > 1000);
    if (_recent.length >= 14) return;
    _recent.add(now);
    if (!_ensureFile(path)) return;
    final idx = _pickPlayer(path, now);
    final p = _pool[idx];
    _poolPath[idx] = path;
    _poolStart[idx] = now;
    try {
      _repeatPaths[idx] = repeatOnce ? path : null;
      _repeatVolumes[idx] = vv;
      _repeatPending[idx] = repeatOnce;
      if (_rates[idx] != rate) {
        _rates[idx] = rate;
        p.setPlaybackRate(rate).catchError((Object _) {});
      }
      p.play(DeviceFileSource(path), volume: vv).catchError((Object _) {});
    } catch (_) {}
  }

  /// Prefers a pooled player that already holds [path] (and finished its last play), so the native player is reused as is
  /// instead of being re-prepared with a new file on every shot; otherwise falls back to round-robin.
  int _pickPlayer(String path, int now) {
    var best = -1, bestAge = 120;
    for (var i = 0; i < _pool.length; i++) {
      if (_poolPath[i] == path) {
        final age = now - _poolStart[i];
        if (age > bestAge) {
          best = i;
          bestAge = age;
        }
      }
    }
    if (best >= 0) return best;
    final idx = _next;
    _next = (_next + 1) % _pool.length;
    return idx;
  }

  /// Stops timers and releases every native player (call when the app shuts down).
  Future<void> dispose() async {
    ready = false;
    _watchdog?.cancel();
    _watchdog = null;
    _loopTimer?.cancel();
    _loopTimer = null;
    final all = <AudioPlayer>[..._pool, ..._loops.map((l) => l.player), if (_music != null) _music!];
    _pool.clear();
    _poolPath.clear();
    _poolStart.clear();
    _loops.clear();
    _music = null;
    for (final p in all) {
      try {
        await p.dispose();
      } catch (_) {}
    }
  }

  // sustained weapon loops (minigun, gatlings, the round 10 machine guns, flame/toxic sprays, sentry machine guns):
  // one looping player per sound name, started with the first shot, kept alive while shots keep coming and stopped
  // by itself shortly after the last shot. Up to six different loops can play at once.
  final List<_Loop> _loops = [];
  Timer? _loopTimer;

  void _sustain(String path, String name, double vol, double rate) {
    if (!_ensureFile(path)) return;
    final now = _clock.elapsedMilliseconds;
    _Loop? l;
    for (final x in _loops) {
      if (x.name == name) {
        l = x;
        break;
      }
    }
    if (l == null) {
      for (final x in _loops) {
        if (x.name == null) {
          l = x;
          break;
        }
      }
      if (l == null && _loops.length < 6) {
        final pl = AudioPlayer();
        pl.setReleaseMode(ReleaseMode.loop).catchError((Object _) {});
        l = _Loop(pl);
        _loops.add(l);
      }
      if (l == null) return; // every loop slot is busy
      l.name = name;
      l.vol = vol;
      try {
        l.player.setPlaybackRate(rate).catchError((Object _) {});
        l.player.play(DeviceFileSource(path), volume: vol).catchError((Object _) {});
      } catch (_) {}
    } else if ((vol - l.vol).abs() > 0.03) {
      l.vol = vol;
      try {
        l.player.setVolume(vol).catchError((Object _) {});
      } catch (_) {}
    }
    l.heard = now;
    _loopTimer ??= Timer.periodic(const Duration(milliseconds: 60), (_) {
      final t = _clock.elapsedMilliseconds;
      var any = false;
      for (final x in _loops) {
        if (x.name == null) continue;
        if (t - x.heard > 260) {
          x.name = null;
          try {
            x.player.stop().catchError((Object _) {});
          } catch (_) {}
        } else {
          any = true;
        }
      }
      if (!any) {
        _loopTimer?.cancel();
        _loopTimer = null;
      }
    });
  }

  /// Makes sure the temp sound file still exists (the OS or a cleaner may remove it) and rewrites it if not.
  bool _ensureFile(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) return true;
      final bytes = _src[path];
      if (bytes == null) return false;
      f.parent.createSync(recursive: true);
      f.writeAsBytesSync(bytes, flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> playMusic(int kind) async {
    _wantKind = kind;
    if (!ready) return; // started by init() once the audio is ready
    await _syncMusic();
  }

  Future<void> stopMusic() async {
    _wantKind = -1;
    if (!ready) return;
    await _syncMusic();
  }

  Future<void> _syncMusic() async {
    if (_busy) return;
    _busy = true;
    try {
      final m = _music;
      if (m == null) return;
      var guard = 0;
      while (_playingKind != _wantKind && guard++ < 6) {
        final target = _wantKind;
        try {
          await m.stop();
          if (target >= 0) {
            final path = _paths['music:$target'];
            if (path != null && _ensureFile(path)) {
              await m.play(DeviceFileSource(path), volume: (musicVol * 0.7).clamp(0.0, 1.0));
            }
          }
          _playingKind = target;
        } catch (_) {
          _playingKind = -1;
          await Future<void>.delayed(const Duration(milliseconds: 150));
        }
      }
    } finally {
      _busy = false;
    }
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
