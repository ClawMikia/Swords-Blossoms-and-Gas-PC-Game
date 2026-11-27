import 'dart:io';

import 'save.dart';

/// Resolved quality tiers. The player picks a preset (Auto-detect, Low, Medium, High, Ultra);
/// Auto-detect resolves to one of these tiers from the first-launch benchmark.
enum GfxTier { low, medium, high, ultra }

/// Every tunable the renderer and the particle system read. One immutable profile per tier.
class GfxProfile {
  final String name, kanji, blurb;

  /// Hard ceiling on live particles (also limited by the cap the game screen passes in).
  final int particleCap;

  /// Chance (0..1) that a cosmetic particle is actually spawned. Rings and slash arcs are never dropped.
  final double particleDensity;

  /// Same, for smoke and gas wisps (the most numerous and most overdrawn particles).
  final double smokeDensity;

  /// Multiplier for the number of falling sakura petals (0 = none).
  final double petalScale;

  /// Stacked circles used by every glow (1..3).
  final int glowLayers;

  /// Soft halo behind glowing particles.
  final bool particleHalo;

  /// Campaign / Dawn Watch darkness: 0 = soft ambient lights only (no beams for allies, no blur),
  /// 1 = flashlight beams without blur, 2 = full blurred beams.
  final int darkness;

  /// Full-screen vignette gradient.
  final bool vignette;

  /// Gradient hurt flash; false = one flat translucent rectangle.
  final bool softOverlays;

  /// Scene resolution relative to the physical pixels (1 = native). HUD and cursor always stay native.
  final double renderScale;

  /// Frame cap in frames per second (0 = follow the display).
  final int fpsCap;

  /// The HUD minimap repaints every N frames.
  final int minimapEvery;

  /// Ground cache: 0 = draw every tile every frame (animated water and snow), 1 = cached vector pictures,
  /// 2 = cached textures (cheapest, animation frozen).
  final int groundCache;

  /// Extra margin (world units, split over both sides) around the camera before things are skipped.
  final double cullMargin;

  /// Maximum floating damage numbers drawn per frame.
  final int maxFloats;

  const GfxProfile({
    required this.name,
    required this.kanji,
    required this.blurb,
    required this.particleCap,
    required this.particleDensity,
    required this.smokeDensity,
    required this.petalScale,
    required this.glowLayers,
    required this.particleHalo,
    required this.darkness,
    required this.vignette,
    required this.softOverlays,
    required this.renderScale,
    required this.fpsCap,
    required this.minimapEvery,
    required this.groundCache,
    required this.cullMargin,
    required this.maxFloats,
  });
}

class Gfx {
  static const List<GfxProfile> profiles = [
    GfxProfile(
      name: 'Low',
      kanji: '低',
      blurb: 'For old or weak hardware. 30 FPS cap, 70% render resolution, far fewer particles and petals, '
          'simple glows, cached ground, no vignette, ambient-only lights in the dark.',
      particleCap: 350,
      particleDensity: 0.45,
      smokeDensity: 0.2,
      petalScale: 0.25,
      glowLayers: 1,
      particleHalo: false,
      darkness: 0,
      vignette: false,
      softOverlays: false,
      renderScale: 0.7,
      fpsCap: 30,
      minimapEvery: 4,
      groundCache: 2,
      cullMargin: 120,
      maxFloats: 14,
    ),
    GfxProfile(
      name: 'Medium',
      kanji: '中',
      blurb: 'Balanced. 60 FPS cap, 85% render resolution, reduced particles and petals, '
          'cached ground, flashlight beams without blur.',
      particleCap: 700,
      particleDensity: 0.6,
      smokeDensity: 0.4,
      petalScale: 0.4,
      glowLayers: 2,
      particleHalo: false,
      darkness: 1,
      vignette: true,
      softOverlays: true,
      renderScale: 0.85,
      fpsCap: 60,
      minimapEvery: 3,
      groundCache: 1,
      cullMargin: 140,
      maxFloats: 28,
    ),
    GfxProfile(
      name: 'High',
      kanji: '高',
      blurb: 'Nearly everything on at native resolution. 60 FPS cap, slightly thinned particles, animated ground.',
      particleCap: 1400,
      particleDensity: 0.85,
      smokeDensity: 0.7,
      petalScale: 0.7,
      glowLayers: 3,
      particleHalo: true,
      darkness: 2,
      vignette: true,
      softOverlays: true,
      renderScale: 1.0,
      fpsCap: 60,
      minimapEvery: 2,
      groundCache: 0,
      cullMargin: 150,
      maxFloats: 40,
    ),
    GfxProfile(
      name: 'Ultra',
      kanji: '極',
      blurb: 'Everything at full quality: native resolution, no frame cap (follows your display), '
          'all particles, all petals, full blurred flashlights.',
      particleCap: 2400,
      particleDensity: 1.0,
      smokeDensity: 1.0,
      petalScale: 1.0,
      glowLayers: 3,
      particleHalo: true,
      darkness: 2,
      vignette: true,
      softOverlays: true,
      renderScale: 1.0,
      fpsCap: 0,
      minimapEvery: 1,
      groundCache: 0,
      cullMargin: 160,
      maxFloats: 999,
    ),
  ];

  static SaveData Function()? _saveGetter;

  /// Picture.toImageSync (per-frame render scaling, texture-cached ground) is only used on Android. On Windows the GL context
  /// was lost with it, so desktop always draws at native resolution and caches the ground as vector pictures instead.
  static final bool textureTricks = Platform.isAndroid;

  /// The profile currently in force. Read this from painters and emitters.
  static GfxProfile p = profiles[GfxTier.medium.index];
  static GfxTier tier = GfxTier.medium;

  /// Call once after the save is loaded. [getSave] is a closure so an imported backup (which replaces the
  /// SaveData object) is always seen.
  static void init(SaveData Function() getSave) {
    _saveGetter = getSave;
    _resolve();
  }

  static SaveData? get _save => _saveGetter?.call();

  /// 0 = Auto-detect, 1 = Low, 2 = Medium, 3 = High, 4 = Ultra.
  static int get preset => _save?.gfxPreset ?? 0;
  static bool get isAuto => preset == 0;

  /// True on the first launch with Auto-detect selected (or after the player asked to re-run it).
  static bool get needsBenchmark {
    final s = _save;
    return s != null && s.gfxPreset == 0 && !s.gfxBenched;
  }

  static GfxTier? get benchmarkTier {
    final s = _save;
    if (s == null || !s.gfxBenched || s.gfxAutoTier < 0 || s.gfxAutoTier >= GfxTier.values.length) return null;
    return GfxTier.values[s.gfxAutoTier];
  }

  static void setPreset(int v) {
    final s = _save;
    if (s == null) return;
    s.gfxPreset = v.clamp(0, 4).toInt();
    _resolve();
  }

  static void recordBenchmark(GfxTier t) {
    final s = _save;
    if (s == null) return;
    s.gfxAutoTier = capByHardware(t).index;
    s.gfxBenched = true;
    _resolve();
  }

  static void _resolve() {
    final s = _save;
    final pre = s?.gfxPreset ?? 0;
    GfxTier t;
    if (pre >= 1 && pre <= 4) {
      t = GfxTier.values[pre - 1];
    } else {
      t = benchmarkTier ?? defaultGuess();
    }
    tier = t;
    p = profiles[t.index];
  }

  /// Used until the benchmark has run.
  static GfxTier defaultGuess() {
    final cores = Platform.numberOfProcessors;
    if (Platform.isAndroid) return cores <= 4 ? GfxTier.low : GfxTier.medium;
    if (cores <= 2) return GfxTier.low;
    return cores <= 4 ? GfxTier.medium : GfxTier.high;
  }

  /// A weak CPU can't be rescued by a fast GPU: the game logic and the Dart-side drawing run on it.
  static GfxTier capByHardware(GfxTier t) {
    final cores = Platform.numberOfProcessors;
    GfxTier cap = GfxTier.ultra;
    if (cores <= 2) {
      cap = GfxTier.medium;
    } else if (cores <= 4) {
      cap = GfxTier.high;
    }
    return t.index > cap.index ? cap : t;
  }

  /// Maps the benchmark's per-frame cost (milliseconds, see GfxBenchmarkScreen) to a tier.
  /// These thresholds are first-guess constants: tune them on real devices.
  static GfxTier tierForCost(double ms) {
    if (ms <= 4.5) return GfxTier.ultra;
    if (ms <= 8.0) return GfxTier.high;
    if (ms <= 13.0) return GfxTier.medium;
    return GfxTier.low;
  }
}

/// Frame-rate limiter for a Ticker callback. Call [shouldRun] at the top of the tick and return when it is false.
class FramePacer {
  Duration _due = Duration.zero;

  bool shouldRun(Duration elapsed) {
    final cap = Gfx.p.fpsCap;
    if (cap <= 0) {
      _due = elapsed;
      return true;
    }
    // 2 ms tolerance: vsync timestamps jitter, and without it a 60 FPS cap on a 60 Hz display would drop to 30.
    if (elapsed + const Duration(milliseconds: 2) < _due) return false;
    final step = Duration(microseconds: (1000000 / cap).round());
    var next = _due + step;
    if (next <= elapsed) next = elapsed + step; // fell behind: do not try to catch up
    _due = next;
    return true;
  }
}
