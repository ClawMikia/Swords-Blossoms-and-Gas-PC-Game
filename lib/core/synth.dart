import 'dart:math' as math;
import 'dart:typed_data';

import 'math.dart';

/// Procedural audio. Everything is rendered to 16-bit mono WAV byte arrays at start-up — no audio assets.
const int kRate = 22050;

class _Buf {
  final Float64List d;
  final bool wrap;
  _Buf(int n, {this.wrap = false}) : d = Float64List(n);
  int get n => d.length;
  void add(int i, double v) {
    if (wrap) {
      d[i % d.length] += v;
    } else if (i >= 0 && i < d.length) {
      d[i] += v;
    }
  }
}

class _S {
  final math.Random rng = math.Random(42);
  double noise() => rng.nextDouble() * 2 - 1;

  /// Karplus–Strong plucked string (koto / shamisen).
  void pluck(_Buf b, double t0, double freq, double dur, double amp, {double decay = 0.996, double bright = 0.5}) {
    final n = math.max(2, (kRate / freq).round());
    final line = Float64List(n);
    var lp = 0.0;
    for (var i = 0; i < n; i++) {
      lp = lp * (1 - bright) + noise() * bright;
      line[i] = lp * 1.6;
    }
    final len = (dur * kRate).round();
    final s0 = (t0 * kRate).round();
    var idx = 0;
    for (var i = 0; i < len; i++) {
      final cur = line[idx];
      final nxt = line[(idx + 1) % n];
      line[idx] = decay * 0.5 * (cur + nxt);
      b.add(s0 + i, cur * amp * (i < 40 ? i / 40 : 1.0));
      idx = (idx + 1) % n;
    }
  }

  void taiko(_Buf b, double t0, double amp, {double pitch = 1.0}) {
    final s0 = (t0 * kRate).round();
    final len = (0.5 * kRate).round();
    var ph = 0.0;
    for (var i = 0; i < len; i++) {
      final t = i / kRate;
      final f = (55 + 110 * math.exp(-t * 14)) * pitch;
      ph += kTau * f / kRate;
      var v = math.sin(ph) * math.exp(-t * 7);
      v += noise() * math.exp(-t * 55) * 0.45;
      b.add(s0 + i, v * amp);
    }
  }

  void tick(_Buf b, double t0, double amp, {double freq = 1800, double k = 60}) {
    final s0 = (t0 * kRate).round();
    final len = (0.12 * kRate).round();
    for (var i = 0; i < len; i++) {
      final t = i / kRate;
      b.add(s0 + i, (math.sin(kTau * freq * t) * 0.8 + noise() * 0.2) * math.exp(-t * k) * amp);
    }
  }

  void gong(_Buf b, double t0, double amp, {double base = 110, double dur = 2.0}) {
    final s0 = (t0 * kRate).round();
    final len = (dur * kRate).round();
    const parts = [1.0, 1.51, 2.04, 2.67, 3.4];
    for (var i = 0; i < len; i++) {
      final t = i / kRate;
      var v = 0.0;
      for (var p = 0; p < parts.length; p++) {
        v += math.sin(kTau * base * parts[p] * t + p) * math.exp(-t * (1.4 + p * 0.9)) / (1 + p * 0.6);
      }
      b.add(s0 + i, v * amp * (i < 60 ? i / 60 : 1.0));
    }
  }

  /// Shakuhachi-like breathy flute.
  void flute(_Buf b, double t0, double freq, double dur, double amp) {
    final s0 = (t0 * kRate).round();
    final len = (dur * kRate).round();
    var ph = 0.0;
    var lp = 0.0;
    for (var i = 0; i < len; i++) {
      final t = i / kRate;
      final env = math.min(1.0, t / 0.12) * math.min(1.0, (dur - t) / 0.25).clamp(0.0, 1.0);
      final vib = 1 + 0.006 * math.sin(kTau * 5.2 * t) * math.min(1.0, t / 0.4);
      ph += kTau * freq * vib / kRate;
      lp = lp * 0.7 + noise() * 0.3;
      final v = math.sin(ph) * 0.8 + math.sin(ph * 2) * 0.12 + lp * 0.22;
      b.add(s0 + i, v * env * amp);
    }
  }

  void burst(_Buf b, double t0, double dur, double amp, {double decay = 20, double smooth = 0.0}) {
    final s0 = (t0 * kRate).round();
    final len = (dur * kRate).round();
    var lp = 0.0;
    for (var i = 0; i < len; i++) {
      final t = i / kRate;
      lp = lp * smooth + noise() * (1 - smooth);
      b.add(s0 + i, lp * math.exp(-t * decay) * amp);
    }
  }

/// Oscillator with frequency sweep. wave: 0 sine, 1 saw, 2 square.
  void sweep(_Buf b, double t0, double dur, double f0, double f1, double amp, {double decay = 10, int wave = 0, double vib = 0}) {
    final s0 = (t0 * kRate).round();
    final len = (dur * kRate).round();
    var ph = 0.0;
    for (var i = 0; i < len; i++) {
      final t = i / kRate, u = i / len;
      final f = f0 * math.pow(f1 / f0, u) * (1 + vib * math.sin(kTau * 7 * t));
      ph += kTau * f / kRate;
      double v;
      if (wave == 1) {
        v = ((ph / kTau) % 1.0) * 2 - 1;
      } else if (wave == 2) {
        v = math.sin(ph) >= 0 ? 0.7 : -0.7;
      } else {
        v = math.sin(ph);
      }
      b.add(s0 + i, v * math.exp(-t * decay) * amp * (i < 30 ? i / 30 : 1.0));
    }
  }

  void bell(_Buf b, double t0, double freq, double amp, {double dur = 0.6}) {
    final s0 = (t0 * kRate).round();
    final len = (dur * kRate).round();
    for (var i = 0; i < len; i++) {
      final t = i / kRate;
      final v = math.sin(kTau * freq * t) * math.exp(-t * 7) + 0.4 * math.sin(kTau * freq * 2.76 * t) * math.exp(-t * 14);
      b.add(s0 + i, v * amp);
    }
  }
}

Uint8List _wav(Float64List s, {double peak = 0.8}) {
  var mx = 0.0;
  for (final v in s) {
    final a = v.abs();
    if (a > mx) mx = a;
  }
  final k = mx > 0 ? peak / mx : 1.0;
  final n = s.length;
  final bytes = Uint8List(44 + n * 2);
  final bd = ByteData.view(bytes.buffer);
  void str(int off, String t) {
    for (var i = 0; i < t.length; i++) {
      bytes[off + i] = t.codeUnitAt(i);
    }
  }

  str(0, 'RIFF');
  bd.setUint32(4, 36 + n * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  bd.setUint32(16, 16, Endian.little);
  bd.setUint16(20, 1, Endian.little);
  bd.setUint16(22, 1, Endian.little);
  bd.setUint32(24, kRate, Endian.little);
  bd.setUint32(28, kRate * 2, Endian.little);
  bd.setUint16(32, 2, Endian.little);
  bd.setUint16(34, 16, Endian.little);
  str(36, 'data');
  bd.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    var v = s[i] * k;
    // soft clip
    v = v / (1 + v.abs() * 0.15);
    bd.setInt16(44 + i * 2, (v.clamp(-1.0, 1.0) * 32000).round(), Endian.little);
  }
  return bytes;
}

// Pentatonic note tables (Hz)
const List<double> _yo = [146.83, 164.81, 196.0, 220.0, 246.94, 293.66, 329.63, 392.0, 440.0, 493.88, 587.33, 659.25]; // D yo scale
const List<double> _in = [82.41, 87.31, 110.0, 123.47, 130.81, 164.81, 174.61, 220.0, 246.94, 261.63, 329.63, 349.23]; // E miyako-bushi

Map<String, Uint8List> _buildSfx(_S s) {
  final out = <String, Uint8List>{};
  Uint8List make(double dur, void Function(_Buf b) f, {double peak = 0.8}) {
    final b = _Buf((dur * kRate).round());
    f(b);
    return _wav(b.d, peak: peak);
  }

  out['shoot_pistol'] = make(0.18, (b) {
    s.burst(b, 0, 0.14, 0.8, decay: 30, smooth: 0.3);
    s.sweep(b, 0, 0.12, 900, 180, 0.8, decay: 25);
  });
  out['shoot_rifle'] = make(0.3, (b) {
    s.burst(b, 0, 0.22, 0.9, decay: 18, smooth: 0.5);
    s.sweep(b, 0, 0.25, 600, 90, 1.0, decay: 14);
  });
  out['shoot_bow'] = make(0.45, (b) {
    s.pluck(b, 0, 196, 0.4, 1.0, decay: 0.99, bright: 0.9);
    s.burst(b, 0.02, 0.2, 0.25, decay: 12, smooth: 0.85);
  });
  out['shoot_shotgun'] = make(0.4, (b) {
    s.burst(b, 0, 0.35, 1.0, decay: 12, smooth: 0.25);
    s.sweep(b, 0, 0.3, 200, 50, 1.1, decay: 12);
  });
  out['shoot_smg'] = make(0.1, (b) {
    s.burst(b, 0, 0.07, 0.8, decay: 45, smooth: 0.2);
    s.sweep(b, 0, 0.08, 800, 300, 0.6, decay: 40);
  });
  out['shoot_cannon'] = make(0.8, (b) {
    s.sweep(b, 0, 0.7, 160, 38, 1.2, decay: 5);
    s.burst(b, 0, 0.5, 0.8, decay: 7, smooth: 0.7);
  });
  out['shoot_rail'] = make(0.5, (b) {
    s.sweep(b, 0, 0.45, 2400, 160, 0.8, decay: 7, wave: 1);
    s.sweep(b, 0, 0.3, 90, 60, 0.9, decay: 10);
    s.burst(b, 0, 0.1, 0.5, decay: 30);
  });
  out['shoot_gas'] = make(0.2, (b) {
    s.burst(b, 0, 0.18, 0.7, decay: 14, smooth: 0.75);
  });
  out['impact'] = make(0.1, (b) {
    s.burst(b, 0, 0.08, 0.7, decay: 45, smooth: 0.1);
  });
  out['zhit'] = make(0.14, (b) {
    s.sweep(b, 0, 0.12, 190, 80, 0.9, decay: 25);
    s.burst(b, 0, 0.06, 0.4, decay: 50, smooth: 0.5);
  });
  out['melee'] = make(0.18, (b) {
    s.sweep(b, 0, 0.16, 240, 70, 1.0, decay: 18);
    s.burst(b, 0, 0.05, 0.5, decay: 60);
  });
  out['zdie'] = make(0.5, (b) {
    s.sweep(b, 0, 0.45, 170, 55, 0.7, decay: 6, wave: 1, vib: 0.05);
    s.burst(b, 0, 0.2, 0.3, decay: 14, smooth: 0.6);
  });
  out['hurt'] = make(0.25, (b) {
    s.sweep(b, 0, 0.22, 420, 140, 0.8, decay: 10, wave: 2);
    s.burst(b, 0, 0.1, 0.3, decay: 30, smooth: 0.4);
  });
  out['explosion'] = make(1.0, (b) {
    s.burst(b, 0, 0.9, 1.0, decay: 4.5, smooth: 0.82);
    s.sweep(b, 0, 0.8, 120, 28, 1.3, decay: 4.5);
  });
  out['break'] = make(0.3, (b) {
    s.burst(b, 0, 0.25, 0.7, decay: 14, smooth: 0.3);
    s.tick(b, 0.03, 0.4, freq: 700);
    s.tick(b, 0.08, 0.3, freq: 500);
  });
  out['coin'] = make(0.3, (b) {
    s.bell(b, 0, 1318, 0.8, dur: 0.25);
    s.bell(b, 0.07, 1760, 0.8, dur: 0.25);
  });
  out['pickup'] = make(0.5, (b) {
    for (var i = 0; i < 3; i++) {
      s.bell(b, i * 0.08, _yo[7 + i] * 2, 0.7, dur: 0.4);
    }
  });
  out['levelup'] = make(1.4, (b) {
    for (var i = 0; i < 6; i++) {
      s.pluck(b, i * 0.1, _yo[5 + (i % 5)], 0.9, 0.8, decay: 0.997);
    }
    s.gong(b, 0.5, 0.35, base: 146.83, dur: 0.9);
  });
  out['wave_start'] = make(2.2, (b) {
    s.taiko(b, 0, 1.0);
    s.taiko(b, 0.35, 0.8, pitch: 1.1);
    s.taiko(b, 0.7, 1.0);
    s.gong(b, 0.7, 0.5, base: 98, dur: 1.5);
  });
  out['wave_clear'] = make(1.6, (b) {
    const seq = [0, 2, 4, 6, 8];
    for (var i = 0; i < seq.length; i++) {
      s.pluck(b, i * 0.14, _yo[seq[i]], 0.9, 0.8, decay: 0.997);
    }
    s.flute(b, 0.6, 587.33, 0.9, 0.5);
  });
  out['boss'] = make(2.6, (b) {
    for (var i = 0; i < 4; i++) {
      s.taiko(b, i * 0.3, 1.1, pitch: 0.8);
    }
    s.gong(b, 1.2, 0.7, base: 73, dur: 1.4);
    s.sweep(b, 0.4, 1.8, 90, 40, 0.5, decay: 1.5, wave: 1, vib: 0.03);
  });
  out['boss_roar'] = make(1.0, (b) {
    s.sweep(b, 0, 0.9, 110, 40, 0.9, decay: 2.5, wave: 1, vib: 0.06);
    s.burst(b, 0, 0.6, 0.35, decay: 4, smooth: 0.8);
  });
  out['boss_die'] = make(1.8, (b) {
    s.burst(b, 0, 1.2, 0.9, decay: 3, smooth: 0.8);
    s.sweep(b, 0, 1.2, 100, 25, 1.2, decay: 2.5);
    s.gong(b, 0.2, 0.6, base: 82, dur: 1.6);
  });
  out['click'] = make(0.1, (b) {
    s.tick(b, 0, 0.9, freq: 1500, k: 55);
  });
  out['hover'] = make(0.06, (b) {
    s.tick(b, 0, 0.5, freq: 2400, k: 90);
  }, peak: 0.4);
  out['buy'] = make(0.4, (b) {
    s.bell(b, 0, 1568, 0.8, dur: 0.3);
    s.tick(b, 0, 0.5, freq: 1200);
    s.bell(b, 0.09, 2093, 0.7, dur: 0.3);
  });
  out['reload'] = make(0.45, (b) {
    s.tick(b, 0, 0.8, freq: 900, k: 50);
    s.tick(b, 0.22, 0.9, freq: 1300, k: 50);
  });
  out['reload_done'] = make(0.15, (b) {
    s.tick(b, 0, 1.0, freq: 1100, k: 45);
  });
  out['dash'] = make(0.3, (b) {
    s.burst(b, 0, 0.25, 0.7, decay: 9, smooth: 0.9);
    s.sweep(b, 0, 0.2, 500, 1400, 0.2, decay: 12);
  });
  out['revive'] = make(1.2, (b) {
    for (var i = 0; i < 5; i++) {
      s.bell(b, i * 0.09, _yo[6 + i] * 2, 0.7, dur: 0.6);
    }
  });
  out['ally_down'] = make(0.5, (b) {
    s.sweep(b, 0, 0.45, 330, 90, 0.8, decay: 6, wave: 2);
  });
  out['ping'] = make(0.5, (b) {
    s.bell(b, 0, 880, 0.7, dur: 0.4);
    s.bell(b, 0.12, 1318, 0.7, dur: 0.4);
  });
  out['achievement'] = make(1.8, (b) {
    for (var i = 0; i < 3; i++) {
      s.pluck(b, i * 0.05, _yo[5 + i * 2], 1.2, 0.8, decay: 0.998);
    }
    s.gong(b, 0.1, 0.4, base: 196, dur: 1.5);
    s.bell(b, 0.3, 1568, 0.5, dur: 0.8);
  });
  out['gameover'] = make(3.0, (b) {
    const seq = [9, 7, 5, 3, 1];
    for (var i = 0; i < seq.length; i++) {
      s.pluck(b, i * 0.3, _yo[seq[i]], 1.2, 0.8, decay: 0.998);
    }
    s.taiko(b, 1.6, 1.0, pitch: 0.75);
    s.gong(b, 1.6, 0.6, base: 73, dur: 1.4);
  });
  out['spit'] = make(0.3, (b) {
    s.sweep(b, 0, 0.25, 260, 800, 0.6, decay: 9, vib: 0.1);
    s.burst(b, 0, 0.2, 0.4, decay: 12, smooth: 0.7);
  });
  out['gas_burst'] = make(0.5, (b) {
    s.burst(b, 0, 0.45, 0.7, decay: 6, smooth: 0.8);
  });
  // fallbacks for weapons that normally use the uploaded sound files (used if the files are missing)
  out['shoot_melee'] = make(0.3, (b) {
    s.burst(b, 0, 0.25, 0.6, decay: 10, smooth: 0.88);
    s.sweep(b, 0, 0.22, 700, 1800, 0.25, decay: 12);
  });
  out['shoot_flame'] = make(0.5, (b) {
    s.burst(b, 0, 0.45, 0.8, decay: 4, smooth: 0.7);
  });
  out['shoot_grenade'] = make(0.3, (b) {
    s.burst(b, 0, 0.25, 0.5, decay: 10, smooth: 0.9);
    s.sweep(b, 0, 0.2, 300, 120, 0.4, decay: 14);
  });
  out['shoot_launcher'] = make(0.5, (b) {
    s.sweep(b, 0, 0.4, 220, 60, 1.0, decay: 8);
    s.burst(b, 0, 0.15, 0.6, decay: 25, smooth: 0.4);
  });
  out['shoot_rocket'] = make(0.8, (b) {
    s.burst(b, 0, 0.7, 0.8, decay: 3.5, smooth: 0.85);
    s.sweep(b, 0, 0.5, 180, 70, 0.8, decay: 5);
  });
  // round 7: machine guns, homing missiles, flashbang
  out['shoot_mg'] = make(0.12, (b) {
    s.burst(b, 0, 0.09, 0.9, decay: 38, smooth: 0.3);
    s.sweep(b, 0, 0.1, 520, 150, 0.8, decay: 32);
  });
  out['shoot_minigun'] = make(0.07, (b) {
    s.burst(b, 0, 0.05, 0.7, decay: 55, smooth: 0.25);
    s.sweep(b, 0, 0.06, 640, 200, 0.5, decay: 50);
  });
  out['shoot_missile'] = make(0.6, (b) {
    s.sweep(b, 0, 0.5, 1400, 260, 0.6, decay: 5, wave: 1);
    s.burst(b, 0, 0.4, 0.55, decay: 6, smooth: 0.7);
  });
  out['shoot_flash'] = make(0.2, (b) {
    s.sweep(b, 0, 0.18, 500, 1200, 0.35, decay: 12, wave: 1);
    s.tick(b, 0.12, 0.3, freq: 1800);
  });
  out['flashbang'] = make(1.1, (b) {
    s.burst(b, 0, 0.35, 1.0, decay: 9, smooth: 0.15);
    s.bell(b, 0.02, 3200, 0.7, dur: 0.9);
    s.sweep(b, 0.02, 0.9, 4200, 3000, 0.25, decay: 3, wave: 1);
  });
  out['horde_siren'] = make(3.2, (b) {
    for (var i = 0; i < 3; i++) {
      s.sweep(b, i * 1.0, 0.5, 320, 760, 0.55, decay: 1.2, wave: 2);
      s.sweep(b, i * 1.0 + 0.5, 0.5, 760, 320, 0.55, decay: 1.2, wave: 2);
    }
    s.taiko(b, 0, 0.8, pitch: 0.7);
    s.taiko(b, 1.0, 0.8, pitch: 0.7);
    s.taiko(b, 2.0, 0.8, pitch: 0.7);
    s.gong(b, 0.2, 0.4, base: 82, dur: 2.8);
  });
  out['stage_clear'] = make(2.6, (b) {
    const seq = [0, 2, 4, 5, 7, 9];
    for (var i = 0; i < seq.length; i++) {
      s.pluck(b, i * 0.16, _yo[seq[i]], 1.4, 0.8, decay: 0.998);
    }
    s.taiko(b, 0.9, 0.9);
    s.gong(b, 0.9, 0.5, base: 98, dur: 1.7);
    s.flute(b, 1.0, 587.33, 1.4, 0.45);
  });
  out['victory'] = make(5.0, (b) {
    const seq = [0, 2, 4, 5, 7, 9, 10, 11];
    for (var i = 0; i < seq.length; i++) {
      s.pluck(b, i * 0.2, _yo[seq[i]], 1.6, 0.8, decay: 0.998);
    }
    for (var i = 0; i < 4; i++) {
      s.taiko(b, 1.8 + i * 0.25, 0.9, pitch: 0.9 + i * 0.08);
    }
    s.gong(b, 1.8, 0.7, base: 110, dur: 3.0);
    s.flute(b, 2.2, 659.25, 2.4, 0.5);
    for (var i = 0; i < 5; i++) {
      s.bell(b, 3.0 + i * 0.12, _yo[7 + i % 4] * 2, 0.6, dur: 1.0);
    }
  });
  out['charge'] = make(0.4, (b) {
    s.sweep(b, 0, 0.35, 90, 260, 0.8, decay: 5, wave: 1, vib: 0.08);
  });

  // ───── Round 8: shotgun aliases (the real recordings are mapped in the audio service) and loadout sounds ─────
  out['shoot_shotgun_a'] = out['shoot_shotgun']!;
  out['shoot_shotgun_b'] = out['shoot_shotgun']!;
  out['shoot_shotgun_c'] = out['shoot_shotgun']!;
  out['shield_hit'] = make(0.35, (b) {
    s.bell(b, 0, 520, 0.7, dur: 0.3);
    s.tick(b, 0, 0.7, freq: 1800, k: 60);
    s.burst(b, 0, 0.05, 0.4, decay: 50, smooth: 0.3);
  });
  out['shield_break'] = make(0.9, (b) {
    s.burst(b, 0, 0.3, 0.9, decay: 14, smooth: 0.2);
    s.bell(b, 0, 330, 0.7, dur: 0.7);
    s.bell(b, 0.05, 247, 0.6, dur: 0.8);
    s.sweep(b, 0, 0.5, 900, 140, 0.4, decay: 4, wave: 2);
  });
  out['veh_hit'] = make(0.3, (b) {
    s.burst(b, 0, 0.14, 0.9, decay: 22, smooth: 0.35);
    s.sweep(b, 0, 0.2, 180, 60, 0.7, decay: 12, wave: 1);
    s.tick(b, 0.02, 0.5, freq: 1100, k: 50);
  });
  out['veh_explode'] = make(3.0, (b) {
    s.burst(b, 0, 0.18, 1.2, decay: 20, smooth: 0.1);
    s.burst(b, 0, 2.8, 0.9, decay: 1.4, smooth: 0.9);
    s.sweep(b, 0, 2.4, 80, 18, 1.6, decay: 1.2);
    s.sweep(b, 0.1, 1.4, 320, 50, 0.9, decay: 2.6, wave: 1);
    s.gong(b, 0.05, 0.6, base: 55, dur: 2.6);
  });
  out['tank_fire'] = make(0.9, (b) {
    s.burst(b, 0, 0.2, 1.1, decay: 18, smooth: 0.2);
    s.sweep(b, 0, 0.5, 140, 40, 1.2, decay: 5, wave: 1);
    s.gong(b, 0.02, 0.3, base: 98, dur: 0.8);
  });

  // ───── Special Ops: Panel Siege ─────
  out['panel_on'] = make(0.9, (b) {
    s.sweep(b, 0, 0.18, 300, 900, 0.7, decay: 6, wave: 2);
    s.tick(b, 0.2, 0.6, freq: 2400, k: 40);
    s.sweep(b, 0.28, 0.5, 520, 1040, 0.5, decay: 4, wave: 2);
    s.bell(b, 0.4, 880, 0.5, dur: 0.5);
  });
  out['panel_alarm'] = make(3.0, (b) {
    // loud two-tone alarm klaxon with a thumping low pulse
    for (var i = 0; i < 4; i++) {
      s.sweep(b, i * 0.7, 0.35, 480, 840, 0.7, decay: 1.5, wave: 2);
      s.sweep(b, i * 0.7 + 0.35, 0.35, 840, 480, 0.7, decay: 1.5, wave: 2);
      s.taiko(b, i * 0.7, 0.9, pitch: 0.6);
    }
    s.gong(b, 0.1, 0.45, base: 73.4, dur: 2.6);
    s.burst(b, 0, 0.6, 0.3, decay: 4, smooth: 0.8);
  });
  out['final_open'] = make(2.4, (b) {
    for (var i = 0; i < 5; i++) {
      s.pluck(b, i * 0.12, _yo[4 + i], 1.2, 0.8, decay: 0.997);
    }
    s.gong(b, 0.5, 0.6, base: 110, dur: 1.8);
    s.sweep(b, 0.2, 1.6, 200, 620, 0.35, decay: 1.2, wave: 1, vib: 0.02);
    s.flute(b, 0.8, 659.25, 1.4, 0.45);
  });
  out['mission_complete'] = make(4.4, (b) {
    const seq = [0, 3, 5, 7, 8, 10, 11];
    for (var i = 0; i < seq.length; i++) {
      s.pluck(b, i * 0.17, _yo[seq[i]], 1.5, 0.8, decay: 0.998);
    }
    for (var i = 0; i < 3; i++) {
      s.taiko(b, 1.4 + i * 0.22, 0.95, pitch: 0.85 + i * 0.1);
    }
    s.gong(b, 1.4, 0.7, base: 98, dur: 2.8);
    s.flute(b, 1.7, 587.33, 2.2, 0.5);
    s.bell(b, 2.6, 1318, 0.5, dur: 1.2);
  });

  // ───── Special Ops: Turret Zone (three timbres; six turrets share them) ─────
  out['turret_heavy'] = make(0.22, (b) {
    s.burst(b, 0, 0.16, 0.9, decay: 24, smooth: 0.35);
    s.sweep(b, 0, 0.18, 260, 70, 1.0, decay: 16, wave: 1);
    s.tick(b, 0.01, 0.4, freq: 900, k: 80);
  });
  out['turret_rapid'] = make(0.1, (b) {
    s.burst(b, 0, 0.07, 0.85, decay: 50, smooth: 0.15);
    s.sweep(b, 0, 0.08, 1100, 420, 0.55, decay: 40, wave: 2);
  });
  out['turret_light'] = make(0.09, (b) {
    s.tick(b, 0, 0.8, freq: 2800, k: 90);
    s.burst(b, 0, 0.05, 0.5, decay: 60, smooth: 0.1);
  });
  out['turret_overheat'] = make(1.4, (b) {
    s.sweep(b, 0, 0.9, 1800, 260, 0.45, decay: 2.4, wave: 1, vib: 0.03);
    s.burst(b, 0.05, 1.2, 0.45, decay: 2.6, smooth: 0.9);
    s.tick(b, 0.9, 0.5, freq: 600, k: 25);
  });
  out['turret_cool'] = make(0.7, (b) {
    s.bell(b, 0, 1046, 0.5, dur: 0.4);
    s.bell(b, 0.1, 1568, 0.4, dur: 0.4);
    s.burst(b, 0, 0.35, 0.18, decay: 6, smooth: 0.92);
  });

  // ───── Special Ops: Air Support ─────
  out['air_call'] = make(1.6, (b) {
    // radio squelch, then a jet passing overhead
    s.burst(b, 0, 0.12, 0.5, decay: 20, smooth: 0.2);
    s.tick(b, 0.14, 0.5, freq: 1900, k: 50);
    s.burst(b, 0.3, 1.2, 0.5, decay: 2.2, smooth: 0.93);
    s.sweep(b, 0.3, 1.2, 300, 120, 0.4, decay: 2, wave: 1, vib: 0.02);
  });
  out['air_whistle'] = make(2.4, (b) {
    // falling bomb whistle
    s.sweep(b, 0, 2.2, 2200, 380, 0.55, decay: 0.35, wave: 0, vib: 0.005);
    s.burst(b, 0.2, 2.0, 0.12, decay: 1.0, smooth: 0.9);
  });
  out['air_boom'] = make(2.6, (b) {
    // massive blast: crack, sub drop, long rumble
    s.burst(b, 0, 0.12, 1.2, decay: 24, smooth: 0.1);
    s.burst(b, 0, 2.4, 1.0, decay: 1.8, smooth: 0.9);
    s.sweep(b, 0, 2.2, 90, 20, 1.6, decay: 1.4);
    s.sweep(b, 0.05, 1.2, 240, 40, 0.9, decay: 3, wave: 1);
    s.gong(b, 0.1, 0.5, base: 49, dur: 2.4);
  });
  return out;
}

Uint8List _music(_S s, int kind) {
  final bpm = [72.0, 132.0, 150.0, 108.0, 168.0, 140.0, 124.0, 156.0, 100.0, 172.0, 130.0, 92.0, 96.0, 88.0, 104.0][kind];
  final beats = [16, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 48, 64][kind];
  final spb = 60.0 / bpm;
  final total = beats * spb;
  final b = _Buf((total * kRate).round(), wrap: true);
  final rng = math.Random(100 + kind);
  if (kind == 3) {
    // zombie city: sleazy minor groove, deep plucked bass, hats, snare hits, dissonant bell stabs and a distant siren
    const bass = [55.0, 55.0, 65.4, 55.0, 73.4, 55.0, 61.7, 58.3]; // A, A, C, A, D, A, B, Bb
    const stab = [440.0, 523.3, 622.3, 659.3, 466.2]; // A, C, Eb, E, Bb: tritone and chromatic bite
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      if (i % 4 == 0 || i % 8 == 3) s.taiko(b, t, 0.95, pitch: 0.7);
      if (i % 4 == 2) {
        s.burst(b, t, 0.16, 0.5, decay: 22, smooth: 0.3); // snare
        s.taiko(b, t, 0.25, pitch: 1.6);
      }
      for (var h = 0; h < 4; h++) {
        s.tick(b, t + h * spb / 4, h % 2 == 0 ? 0.2 : 0.11, freq: 5200, k: 160);
      }
      // bass walks every beat with a syncopated off-beat push
      final n = bass[(i + (i ~/ 8)) % bass.length];
      s.pluck(b, t, n, 0.45, 0.85, decay: 0.994, bright: 0.35);
      if (i % 2 == 1) s.pluck(b, t + spb * 0.75, n * 2, 0.25, 0.4, decay: 0.99, bright: 0.5);
      // dissonant bell stabs
      if (i % 8 == 6) s.bell(b, t, stab[rng.nextInt(stab.length)], 0.22, dur: 0.9);
      if (i % 16 == 14) s.bell(b, t + spb * 0.5, stab[1] * 1.5, 0.18, dur: 1.1);
    }
    // wailing siren in the distance, twice per loop
    for (var bar = 0; bar < 2; bar++) {
      s.sweep(b, bar * 16 * spb + 9 * spb, spb * 3, 520, 760, 0.07, decay: 1.2, wave: 2, vib: 0.01);
      s.sweep(b, bar * 16 * spb + 12 * spb, spb * 3, 760, 520, 0.07, decay: 1.2, wave: 2, vib: 0.01);
    }
    s.gong(b, 0, 0.35, base: 55.0, dur: 3.5);
  } else if (kind == 12) {
    // Iron Escort: a slow convoy march. Engine drone, marching snare, steady kick, brass swells, a lone flute line
    const line = [0, 2, 4, 2, 5, 4, 2, 0];
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      s.taiko(b, t, 0.9, pitch: 0.6);
      if (i % 2 == 1) {
        for (var h = 0; h < 3; h++) {
          s.burst(b, t + h * spb / 6, 0.05, 0.26 - h * 0.05, decay: 44, smooth: 0.3); // snare roll
        }
      }
      if (i % 8 == 0) {
        for (final c in const [0, 2, 4]) {
          s.sweep(b, t, spb * 7.6, _yo[c] * 0.5, _yo[c] * 0.503, 0.07, decay: 0.25, wave: 1, vib: 0.01);
        }
        s.gong(b, t, 0.35, base: 65.4, dur: 3.2);
      }
      if (i % 4 == 0) s.pluck(b, t, _yo[line[(i ~/ 4) % 8]], 1.4, 0.7, decay: 0.997, bright: 0.4);
    }
    for (var bar = 0; bar < 4; bar++) {
      s.sweep(b, bar * 8 * spb, spb * 8, 52.0, 52.5, 0.12, decay: 0.2, wave: 1, vib: 0.02); // engine drone
      s.flute(b, bar * 8 * spb + 4 * spb, _yo[(bar * 2) % 6 + 2], 3 * spb, 0.22);
    }
  } else if (kind == 8) {
    // Riot Wall: slow, heavy shield-wall march. Taiko on every beat, low horn drone, metallic shield clangs
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      s.taiko(b, t, 1.0, pitch: 0.62);
      if (i % 2 == 1) s.taiko(b, t + spb * 0.5, 0.45, pitch: 0.9);
      if (i % 4 == 2) s.bell(b, t, 196.0, 0.3, dur: 1.2);
      if (i % 8 == 6) s.bell(b, t + spb * 0.5, 233.1, 0.22, dur: 0.9);
      s.burst(b, t + spb * 0.5, 0.06, 0.22, decay: 40, smooth: 0.5);
    }
    for (var bar = 0; bar < 4; bar++) {
      final t0 = bar * 8 * spb;
      s.sweep(b, t0, spb * 7.5, 55.0, 55.6, 0.16, decay: 0.3, wave: 1, vib: 0.01);
      s.sweep(b, t0, spb * 7.5, 82.4, 82.9, 0.09, decay: 0.3, wave: 1, vib: 0.012);
      s.flute(b, t0 + 4 * spb, _yo[bar % 3], 3 * spb, 0.2);
    }
    s.gong(b, 0, 0.4, base: 49.0, dur: 3.8);
  } else if (kind == 9) {
    // Road Rage Escape: fast and driving. Four-on-the-floor kick, revving saw bass, hi-hats, riff plucks
    const riff = [0, 3, 5, 3, 7, 5, 3, 2];
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      s.taiko(b, t, 0.95, pitch: 0.7);
      if (i % 2 == 1) s.burst(b, t, 0.1, 0.45, decay: 30, smooth: 0.25);
      for (var h = 0; h < 4; h++) {
        s.tick(b, t + h * spb / 4, h % 2 == 0 ? 0.22 : 0.14, freq: 5200, k: 160);
      }
      final n = _yo[riff[i % 8].clamp(0, _yo.length - 1)] * 0.5;
      for (var h = 0; h < 2; h++) {
        s.sweep(b, t + h * spb / 2, spb * 0.42, n, n * 1.01, 0.2, decay: 6, wave: 1);
      }
      if (i % 2 == 0) s.pluck(b, t, _yo[riff[(i + 3) % 8].clamp(0, _yo.length - 1)], 0.5, 0.7, decay: 0.994, bright: 0.7);
    }
    for (var bar = 0; bar < 4; bar++) {
      s.sweep(b, bar * 8 * spb, spb * 8, 90, 220, 0.05, decay: 0.2, wave: 1, vib: 0.03); // engine rev
    }
    s.gong(b, 0, 0.25, base: 82.4, dur: 2.0);
  } else if (kind == 10) {
    // Mech Rampage: industrial. Stomping taiko, anvil hits, sweeping synth, distorted sub bass
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      if (i % 4 == 0 || i % 4 == 2) s.taiko(b, t, 1.0, pitch: 0.7);
      if (i % 4 == 3) s.taiko(b, t + spb * 0.5, 0.7, pitch: 1.1);
      s.bell(b, t + (i % 2) * spb * 0.5, 1046.5 * (i % 3 == 0 ? 1.0 : 0.75), 0.12, dur: 0.25); // anvil
      s.burst(b, t, 0.07, 0.35, decay: 36, smooth: 0.4);
      final n = [55.0, 55.0, 65.4, 49.0][(i ~/ 2) % 4];
      s.sweep(b, t, spb * 0.9, n, n * 1.02, 0.26, decay: 3, wave: 1);
      s.sweep(b, t, spb * 0.9, n * 2.01, n * 2.03, 0.1, decay: 3, wave: 2);
    }
    for (var bar = 0; bar < 4; bar++) {
      s.sweep(b, bar * 8 * spb + 6 * spb, spb * 2, 300, 900, 0.07, decay: 0.8, wave: 2);
    }
    s.gong(b, 0, 0.35, base: 61.7, dur: 3.0);
  } else if (kind == 11) {
    // Tank Escort: epic march. Deep taiko, brass-like saw chords, snare rolls, gongs
    const chord = [0, 2, 4];
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      s.taiko(b, t, 1.0, pitch: 0.58);
      if (i % 2 == 1) s.burst(b, t, 0.08, 0.35, decay: 34, smooth: 0.3); // snare-ish
      if (i % 4 == 3) {
        for (var h = 0; h < 5; h++) {
          s.burst(b, t + h * spb / 5, 0.05, 0.22, decay: 44, smooth: 0.3);
        }
      }
      if (i % 8 == 0) {
        for (final c in chord) {
          s.sweep(b, t, spb * 7.6, _yo[c] * 0.5, _yo[c] * 0.502, 0.07, decay: 0.25, wave: 1, vib: 0.01);
        }
      }
      if (i % 4 == 0) s.pluck(b, t, _yo[[0, 4, 2, 5][(i ~/ 4) % 4]], 1.2, 0.8, decay: 0.997, bright: 0.45);
    }
    for (var bar = 0; bar < 2; bar++) {
      s.sweep(b, bar * 16 * spb + 12 * spb, spb * 4, 110, 330, 0.08, decay: 0.5, wave: 1, vib: 0.02);
      s.flute(b, bar * 16 * spb + 8 * spb, _yo[7], 4 * spb, 0.26);
    }
    s.gong(b, 0, 0.45, base: 73.4, dur: 3.6);
  } else if (kind == 5) {
    // Panel Siege: urban dread. Four-on-the-floor taiko, pulsing bass, klaxon sweeps, cold bell stabs
    const bass = [55.0, 55.0, 65.4, 55.0, 49.0, 55.0, 73.4, 61.7];
    const stab = [440.0, 523.3, 659.3, 622.3, 392.0];
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      s.taiko(b, t, 1.0, pitch: 0.65);
      if (i % 2 == 1) s.taiko(b, t + spb * 0.5, 0.5, pitch: 1.0);
      if (i % 4 == 2) s.burst(b, t, 0.15, 0.5, decay: 24, smooth: 0.3);
      for (var h = 0; h < 4; h++) {
        s.tick(b, t + h * spb / 4, h % 2 == 0 ? 0.2 : 0.12, freq: 4800, k: 150);
      }
      final n = bass[(i ~/ 2) % bass.length];
      s.sweep(b, t, spb * 0.45, n * 2, n * 2.02, 0.22, decay: 5, wave: 1);
      s.sweep(b, t + spb * 0.5, spb * 0.45, n * 2, n * 2.02, 0.16, decay: 6, wave: 1);
      if (i % 8 == 5) s.bell(b, t, stab[rng.nextInt(stab.length)], 0.22, dur: 0.9);
    }
    for (var bar = 0; bar < 4; bar++) {
      s.sweep(b, bar * 8 * spb + 4 * spb, spb * 2, 480, 840, 0.06, decay: 0.9, wave: 2);
      s.sweep(b, bar * 8 * spb + 6 * spb, spb * 2, 840, 480, 0.06, decay: 0.9, wave: 2);
    }
    s.gong(b, 0, 0.4, base: 55.0, dur: 3.5);
  } else if (kind == 6) {
    // Turret Zone: mechanical. Machine-gun tick bursts, metallic square arpeggio, heavy bass pulse, gongs
    final scale = _in;
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      if (i % 4 == 0) s.taiko(b, t, 1.0, pitch: 0.75);
      if (i % 4 == 2) s.taiko(b, t, 0.7, pitch: 0.9);
      // gun chatter: a burst of ticks on every other beat
      if (i % 2 == 1) {
        for (var h = 0; h < 6; h++) {
          s.tick(b, t + h * spb / 12, 0.22 - h * 0.02, freq: 3000, k: 120);
        }
      }
      for (var h = 0; h < 4; h++) {
        final deg = [0, 2, 5, 3, 7, 5, 3, 2][(i * 4 + h) % 8];
        final note = scale[deg.clamp(0, scale.length - 1)] * 2.0;
        s.sweep(b, t + h * spb / 4, spb * 0.22, note, note, 0.11, decay: 14, wave: 2);
      }
      if (i % 4 == 0) s.pluck(b, t, scale[0], 0.8, 0.8, decay: 0.996, bright: 0.5);
      if (i % 8 == 4) s.gong(b, t, 0.35, base: 98, dur: 2.0);
    }
    for (var bar = 0; bar < 2; bar++) {
      s.sweep(b, bar * 16 * spb + 12 * spb, spb * 3.5, 130, 240, 0.1, decay: 0.8, wave: 1, vib: 0.02);
    }
  } else if (kind == 7) {
    // Air Support: rotor thump, marching taiko, brass-like saw swells, rising heroic line
    const lead = [0, 4, 7, 4, 9, 7, 4, 2];
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      // helicopter rotor: four thumps per beat
      for (var h = 0; h < 4; h++) {
        s.burst(b, t + h * spb / 4, 0.07, 0.35, decay: 38, smooth: 0.94);
      }
      s.taiko(b, t, 0.9, pitch: 0.8);
      if (i % 2 == 1) s.taiko(b, t + spb * 0.5, 0.45, pitch: 1.15);
      if (i % 4 == 2) s.burst(b, t, 0.14, 0.4, decay: 26, smooth: 0.3);
      final deg = lead[i % 8] + (i % 16 >= 8 ? 2 : 0);
      final note = _yo[deg.clamp(0, _yo.length - 1)];
      s.sweep(b, t, spb * 0.9, note, note * 1.004, 0.16, decay: 2.2, wave: 1, vib: 0.01);
      if (i % 4 == 0) s.pluck(b, t, _yo[0] * 0.5, 0.8, 0.8, decay: 0.996, bright: 0.5);
      if (i % 8 == 0) s.gong(b, t, 0.3, base: 73.4, dur: 2.2);
    }
    for (var bar = 0; bar < 2; bar++) {
      s.sweep(b, bar * 16 * spb + 8 * spb, spb * 4, 200, 520, 0.09, decay: 0.6, wave: 1, vib: 0.02);
      s.flute(b, bar * 16 * spb + 12 * spb, _yo[9], 3 * spb, 0.28);
    }
  } else if (kind == 4) {
    // lone wolf: fast war-drum battle theme. Galloping taiko, driving shamisen ostinato, war-horn swells, gong hits.
    final scale = _in;
    const riff = [0, 0, 3, 0, 5, 3, 2, 0];
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      s.taiko(b, t, 1.0, pitch: 0.75);
      s.taiko(b, t + spb * 0.5, 0.55, pitch: 1.0);
      if (i % 2 == 1) {
        s.taiko(b, t + spb * 0.25, 0.4, pitch: 1.25);
        s.taiko(b, t + spb * 0.75, 0.45, pitch: 1.25);
      }
      if (i % 4 == 2) s.burst(b, t, 0.14, 0.45, decay: 24, smooth: 0.3);
      s.tick(b, t + spb * 0.25, 0.18, freq: 2600, k: 90);
      s.tick(b, t + spb * 0.75, 0.18, freq: 2600, k: 90);
      for (var h = 0; h < 2; h++) {
        final deg = riff[(i * 2 + h) % 8] + (i % 16 >= 8 ? 2 : 0);
        final note = scale[deg.clamp(0, scale.length - 1)];
        s.pluck(b, t + h * spb / 2, note, 0.3, 0.65, decay: 0.992, bright: 0.95);
      }
      if (i % 4 == 0) s.pluck(b, t, scale[0] * 0.5, 0.7, 0.85, decay: 0.996, bright: 0.5);
      if (i % 8 == 0) s.gong(b, t, 0.45, base: 73.4, dur: 2.0);
    }
    for (var bar = 0; bar < beats ~/ 16; bar++) {
      s.sweep(b, bar * 16 * spb + 12 * spb, spb * 3.5, 110, 165, 0.12, decay: 0.8, wave: 1, vib: 0.02);
      s.flute(b, bar * 16 * spb + 4 * spb, scale[9], 3 * spb, 0.28);
      s.flute(b, bar * 16 * spb + 8 * spb, scale[10], 3 * spb, 0.28);
    }
  } else if (kind == 0) {
    // calm: koto arpeggios, drone, shakuhachi phrases, gong
    s.gong(b, 0, 0.5, base: 73.4, dur: 4);
    for (var i = 0; i < beats * 2; i++) {
      final note = _yo[3 + rng.nextInt(8)];
      s.pluck(b, i * spb / 2, note, 1.6, 0.55, decay: 0.9985, bright: 0.4);
      if (i % 4 == 0) s.pluck(b, i * spb / 2, _yo[rng.nextInt(3)], 2.5, 0.7, decay: 0.9992);
    }
    for (var bar = 0; bar < 4; bar += 2) {
      final t0 = bar * 4 * spb + spb;
      s.flute(b, t0, _yo[8 + rng.nextInt(3)], spb * 2.5, 0.35);
      s.flute(b, t0 + spb * 3, _yo[7], spb * 3, 0.3);
    }
  } else if (kind == 13) {
    // Mecha Onslaught: colossal, terrifying. Massive taiko, sub-bass drones, screaming synth leads,
    // metallic impacts, horror choir, phase-shifting textures that evolve through 5 elemental phases
    final scale = _in;
    final phaseNotes = [
      [0, 1, 3, 1, 5, 3, 1, 0], // Inferno: chromatic descent
      [0, 2, 4, 2, 7, 4, 2, 0], // Frost: hollow fourths
      [0, 3, 5, 3, 8, 5, 3, 0], // Toxic: tritone-heavy
      [0, 4, 6, 4, 9, 6, 4, 0], // Volt: augmented
      [0, 5, 7, 5, 10, 7, 5, 0], // Plasma: wide intervals
    ];
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      final phase = (i ~/ 9).clamp(0, 4);
      // Colossal taiko - slow, earth-shaking
      if (i % 6 == 0) s.taiko(b, t, 1.4, pitch: 0.4);
      if (i % 6 == 3) s.taiko(b, t + spb * 0.3, 0.8, pitch: 0.6);
      // Sub-bass drone that shifts with phases
      final droneBase = [55.0, 51.9, 49.0, 55.0, 46.3][phase];
      s.sweep(b, t, spb * 5.8, droneBase, droneBase * 1.005, 0.25, decay: 0.15, wave: 1, vib: 0.02);
      // Metallic impacts (mecha footsteps)
      if (i % 3 == 1) {
        s.bell(b, t, 1046.5 * (phase == 4 ? 1.5 : 1.0), 0.18, dur: 0.4);
        s.burst(b, t, 0.1, 0.3, decay: 20, smooth: 0.4);
      }
      // Horror choir swells
      if (i % 12 == 4) {
        s.sweep(b, t, spb * 3, 220.0 * (phase + 1) * 0.5, 440.0 * (phase + 1) * 0.5, 0.12, decay: 0.8, wave: 0, vib: 0.03);
      }
      // Screaming synth leads - phase-specific melodies
      if (i % 4 == 0) {
        final deg = phaseNotes[phase][(i ~/ 4) % 8];
        final note = scale[deg.clamp(0, scale.length - 1)] * 2.0;
        s.sweep(b, t, spb * 1.8, note, note * 1.002, 0.2, decay: 1.5, wave: 1, vib: 0.05);
      }
      // Phase transition markers
      if (i % 24 == 23) {
        s.gong(b, t, 0.5, base: [49.0, 43.7, 41.2, 49.0, 36.7][phase], dur: 4.0);
        // Elemental texture sweep
        s.sweep(b, t, spb * 6, [480.0, 420.0, 380.0, 520.0, 600.0][phase], [840.0, 380.0, 420.0, 900.0, 1200.0][phase], 0.15, decay: 0.6, wave: 2, vib: 0.02);
      }
      // Hi-hat / percussive texture
      for (var h = 0; h < 3; h++) {
        s.tick(b, t + h * spb / 3, h == 1 ? 0.15 : 0.08, freq: 6000, k: 200);
      }
    }
    // Extended atmospheric sections for each phase
    for (var p = 0; p < 5; p++) {
      final t0 = (p * 9 + 8) * spb;
      s.flute(b, t0, _yo[p % 3 + 5], 4 * spb, 0.15); // shakuhachi-like cries
      s.sweep(b, t0, spb * 9, [55.0, 52.0, 49.0, 55.0, 46.0][p], [56.0, 53.0, 50.0, 56.0, 47.0][p], 0.18, decay: 0.12, wave: 1, vib: 0.03);
    }
    s.gong(b, 0, 0.6, base: 41.2, dur: 5.0);
  } else if (kind == 14) {
    // Castle Defense: epic medieval war march in D minor. Marching drums, snare rolls, brass fanfare, deep drone, horns and a tolling bell.
    const roots = [73.42, 58.27, 65.41, 55.0]; // D, Bb, C, A (one chord per bar)
    const brass = [
      [293.66, 293.66, 349.23, 440.0],
      [466.16, 440.0, 349.23, 293.66],
      [261.63, 329.63, 392.0, 523.25],
      [440.0, 392.0, 329.63, 261.63],
    ];
    const answer = [
      [587.33, 523.25, 440.0, 349.23],
      [466.16, 587.33, 466.16, 349.23],
      [523.25, 440.0, 392.0, 329.63],
      [440.0, 523.25, 659.25, 440.0],
    ];
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      final bar = i ~/ 4, beat = i % 4;
      final ch = bar % 4;
      // war drums: heavy on 1 and 3, rim and snare on 2 and 4, a roll to close every fourth bar
      if (beat == 0) s.taiko(b, t, 1.25, pitch: 0.55);
      if (beat == 2) s.taiko(b, t, 0.95, pitch: 0.62);
      if (beat == 1 || beat == 3) {
        s.burst(b, t, 0.13, 0.42, decay: 24, smooth: 0.3);
        s.taiko(b, t, 0.3, pitch: 1.5);
      }
      if (bar % 4 == 3 && beat == 3) {
        for (var r = 1; r < 4; r++) {
          s.burst(b, t + spb * r / 4, 0.09, 0.3 + 0.05 * r, decay: 30, smooth: 0.3);
        }
      }
      s.tick(b, t + spb * 0.5, 0.16, freq: 3400, k: 110);
      // marching bass
      if (beat % 2 == 0) s.pluck(b, t, roots[ch] * 2, 0.5, 0.55, decay: 0.994, bright: 0.4);
      // brass fanfare: bars 0-7 state the call, bars 8-15 answer it an octave higher
      final phrase = (bar ~/ 4) % 2 == 0 ? brass[ch] : answer[ch];
      final f = phrase[beat];
      final long = beat == 3 && ch % 2 == 1;
      s.sweep(b, t, long ? spb * 1.8 : spb * 0.92, f, f * 1.003, 0.2, decay: 0.7, wave: 1, vib: 0.014);
      s.sweep(b, t, spb * 0.9, f * 0.5, f * 0.5 * 1.002, 0.12, decay: 0.7, wave: 1, vib: 0.012); // second horn an octave below
    }
    for (var bar = 0; bar < beats ~/ 4; bar++) {
      final t0 = bar * 4 * spb;
      s.sweep(b, t0, spb * 3.9, roots[bar % 4], roots[bar % 4] * 1.004, 0.24, decay: 0.3, wave: 1, vib: 0.01); // deep drone
      if (bar % 2 == 0) s.flute(b, t0 + spb, 587.33, spb * 2.5, 0.16);
      if (bar % 8 == 0) s.gong(b, t0, 0.5, base: 73.4, dur: 2.8);
      if (bar % 8 == 4) s.bell(b, t0, 587.33, 0.16, dur: 1.4);
    }
  } else {
    final scale = _in;
    final heavy = kind == 2;
    for (var i = 0; i < beats; i++) {
      final t = i * spb;
      if (i % 4 == 0) s.taiko(b, t, 1.0, pitch: heavy ? 0.8 : 1.0);
      if (i % 4 == 2) s.taiko(b, t, 0.7, pitch: heavy ? 0.9 : 1.1);
      if (heavy && i % 2 == 1) s.taiko(b, t + spb * 0.5, 0.45, pitch: 1.3);
      s.tick(b, t + spb * 0.5, 0.25, freq: 2200, k: 80);
      // shamisen riff: eighth notes
      for (var h = 0; h < 2; h++) {
        final idx = (i * 2 + h);
        final deg = [0, 3, 5, 3, 7, 5, 3, 2][idx % 8] + (heavy ? 0 : 2);
        final note = scale[deg.clamp(0, scale.length - 1)] * (heavy ? 1.0 : 2.0);
        s.pluck(b, t + h * spb / 2, note, 0.35, 0.6, decay: 0.993, bright: 0.9);
      }
      if (i % 8 == 0) s.gong(b, t, heavy ? 0.5 : 0.3, base: 82.4, dur: 2.2);
      if (i % 4 == 0) s.pluck(b, t, scale[0], 0.8, 0.8, decay: 0.996, bright: 0.6);
    }
    for (var bar = 0; bar < beats ~/ 16; bar++) {
      s.flute(b, bar * 16 * spb + 4 * spb, scale[heavy ? 9 : 8], 3 * spb, 0.3);
      s.flute(b, bar * 16 * spb + 10 * spb, scale[heavy ? 10 : 9], 4 * spb, 0.3);
    }
  }
  return _wav(b.d, peak: 0.75);
}

/// Renders every sound. Keys: `sfx:<name>` and `music:<0|1|2>`. Pure function — safe to run in an isolate.
Map<String, Uint8List> buildAllAudio() {
  final s = _S();
  final out = <String, Uint8List>{};
  _buildSfx(s).forEach((k, v) => out['sfx:$k'] = v);
  for (var i = 0; i < 15; i++) {
    out['music:$i'] = _music(s, i);
  }
  return out;
}
