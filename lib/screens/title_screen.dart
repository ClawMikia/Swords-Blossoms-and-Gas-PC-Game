import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import '../app.dart';
import '../core/gfx.dart';
import '../core/save.dart';
import '../core/special_data.dart';
import '../platform/display.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';
import 'achievements_screen.dart';
import 'info_screens.dart';
import 'quests_screen.dart';
import 'special_setup_screen.dart';
import 'campaign_screen.dart';
import 'city_setup_screen.dart';
import 'dojo_screen.dart';
import 'gfx_benchmark.dart';
import 'multiplayer_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';
import 'wolf_setup_screen.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});
  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen>
    with TickerProviderStateMixin, WindowListener {
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  static const String _title = 'S.A.O';
  bool _confirmingLeave = false;

  // Game mode IDs for unlock checking
  static const String _modeSurvival = SaveData.modeSurvival;
  static const String _modeZombieCity = SaveData.modeZombieCity;
  static const String _modeLoneWolf = SaveData.modeLoneWolf;
  static const String _modeBlossomTrials = SaveData.modeBlossomTrials;
  static const String _modeMechaOnslaught = SaveData.modeMechaOnslaught;

  bool _isModeUnlocked(String modeId) => App.save.isModeUnlocked(modeId);
  String _getUnlockReq(String modeId) => App.save.getUnlockRequirement(modeId);

  Widget _modeButton({
    required String label,
    required String kanji,
    required String modeId,
    required VoidCallback onTap,
    LogicalKeyboardKey? hotkey,
    bool primary = false,
  }) {
    final unlocked = _isModeUnlocked(modeId);
    final req = unlocked ? null : _getUnlockReq(modeId);
    return Appear(
      delayMs: 1000,
      child: SamuraiButton(
        label: unlocked ? label : '$label (Locked)',
        kanji: unlocked ? kanji : '鎖',
        primary: primary && unlocked,
        width: 300,
        height: 64,
        fontSize: 19,
        hotkey: hotkey,
        onTap: unlocked
            ? onTap
            : () {
                App.audio.sfx('hurt', vol: 0.5);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  backgroundColor: Pal.crimson,
                  content: Text('Locked — $req', style: jp(15)),
                  duration: const Duration(seconds: 3),
                ));
              },
      ),
    );
  }

  bool get _hasDesktopWindow =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  @override
  void initState() {
    super.initState();
    App.audio.playMusic(0);
    // first launch with Auto-detect: measure this device once and pick the preset
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Gfx.needsBenchmark) {
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const GfxBenchmarkScreen()));
      }
    });
    if (_hasDesktopWindow) {
      windowManager.addListener(this);
      unawaited(windowManager.setPreventClose(true));
    }
  }

  @override
  void dispose() {
    if (_hasDesktopWindow) {
      windowManager.removeListener(this);
    }
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  void _go(Widget page) async {
    if (_hasDesktopWindow) await windowManager.setPreventClose(false);
    if (!mounted) return;
    Navigator.of(context).push(shojiRoute(page)).then((_) async {
      if (mounted) {
        if (_hasDesktopWindow) await windowManager.setPreventClose(true);
        App.audio.playMusic(0);
        setState(() {});
      }
    });
  }

  @override
  void onWindowClose() => _confirmLeave();

  Future<void> _confirmLeave() async {
    if (!mounted || _confirmingLeave) return;
    _confirmingLeave = true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        alignment: Alignment.center,
        child: SamuraiPanel(
          width: 440,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: double.infinity,
                child: Text('Leave the game?', style: jp(26, color: Pal.gold), textAlign: TextAlign.center),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Text(
                  'Are you sure you want to quit?',
                  textAlign: TextAlign.center,
                  style: jp(17, color: Pal.paper, weight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  SamuraiButton(
                    label: 'Stay',
                    kanji: '戻',
                    width: 150,
                    height: 48,
                    fontSize: 17,
                    onTap: () => Navigator.of(dialogContext).pop(false),
                  ),
                  SamuraiButton(
                    label: 'Leave',
                    kanji: '退出',
                    width: 150,
                    height: 48,
                    fontSize: 17,
                    onTap: () => Navigator.of(dialogContext).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    _confirmingLeave = false;
    if (leave == true) {
      if (_hasDesktopWindow) {
        await windowManager.setPreventClose(false);
        await windowManager.close();
      } else {
        exit(0);
      }
    }
  }

  Widget _titleLetters() {
    final chars = _title.split('');
    return AnimatedBuilder(
      animation: Listenable.merge([_intro, _loop]),
      builder: (_, __) {
        return ShaderMask(
          shaderCallback: (r) {
            final s = _loop.value;
            return LinearGradient(
              begin: Alignment(-1 + s * 2, 0),
              end: Alignment(s * 2, 0),
              colors: const [Pal.sakura, Colors.white, Pal.gold, Pal.sakura],
              stops: const [0, 0.35, 0.65, 1],
              tileMode: TileMode.mirror,
            ).createShader(r);
          },
          blendMode: BlendMode.srcIn,
          child: Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < chars.length; i++)
                Builder(builder: (_) {
                  final t = Curves.easeOutBack.transform(((_intro.value * 2.2 - i * 0.045)).clamp(0.0, 1.0));
                  return Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, (1 - t) * -40),
                      child: Text(chars[i] == ' ' ? '\u00A0' : chars[i], style: jp(104, color: Colors.white, weight: FontWeight.w900, spacing: 6)),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = App.save;
    return Scaffold(
      body: MenuBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Appear(delayMs: 100, from: const Offset(0, -0.3), child: Image.asset('assets/app_icon.png', height: 120, filterQuality: FilterQuality.medium)),
                const SizedBox(height: 4),
                Appear(
                  delayMs: 200,
                  from: const Offset(0, -0.3),
                  child: AnimatedBuilder(
                    animation: _loop,
                    builder: (_, __) => Text('鞘  ·  桜  ·  汚', style: jp(34, color: Pal.gold, spacing: 12, shadows: [Shadow(color: Pal.sakura.withValues(alpha: 0.5 + 0.4 * math.sin(_loop.value * 6.28)), blurRadius: 18)])),
                  ),
                ),
                const SizedBox(height: 6),
                _titleLetters(),
                const SizedBox(height: 4),
                Appear(delayMs: 1500, child: Text('Swords, Blossoms, and Gas', style: jp(22, color: Pal.sakuraPale, weight: FontWeight.w500, spacing: 3))),
                const SizedBox(height: 34),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    Appear(
                        delayMs: 1000,
                        child: SamuraiButton(
                            label: 'Campaign',
                            kanji: '戦役',
                            primary: true,
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.digit1,
                            onTap: () => _go(const CampaignScreen()))),
                    _modeButton(
                      label: 'Survival Waves',
                      kanji: '出陣',
                      modeId: _modeSurvival,
                      onTap: () => _go(const SetupScreen()),
                      hotkey: LogicalKeyboardKey.digit2,
                    ),
                    _modeButton(
                      label: 'Zombie City',
                      kanji: '屍街',
                      modeId: _modeZombieCity,
                      onTap: () => _go(const CitySetupScreen()),
                      hotkey: LogicalKeyboardKey.digit3,
                    ),
                    _modeButton(
                      label: 'Lone Wolf',
                      kanji: '独狼',
                      modeId: _modeLoneWolf,
                      onTap: () => _go(const WolfSetupScreen()),
                      hotkey: LogicalKeyboardKey.digit4,
                    ),
                    _modeButton(
                      label: 'Blossom Trials',
                      kanji: '試',
                      modeId: _modeBlossomTrials,
                      onTap: () => _go(const SpecialSetupScreen()),
                      hotkey: LogicalKeyboardKey.keyP,
                    ),
                    _modeButton(
                      label: 'Mecha Onslaught',
                      kanji: '巨神',
                      modeId: _modeMechaOnslaught,
                      onTap: () => _go(SpecialSetupScreen(onlyMode: SpecialKind.mecha.index)),
                      hotkey: LogicalKeyboardKey.keyO,
                    ),
                    _modeButton(
                      label: 'Castle Defense',
                      kanji: '城',
                      modeId: 'castle_defense',
                      onTap: () => _go(SpecialSetupScreen(onlyMode: SpecialKind.castle.index)),
                      hotkey: LogicalKeyboardKey.keyK,
                    ),
                    Appear(
                        delayMs: 1140,
                        child: SamuraiButton(
                            label: 'Multiplayer  (LAN / Online)',
                            kanji: '協',
                            width: 300,
                            height: 64,
                            fontSize: 17,
                            hotkey: LogicalKeyboardKey.keyM,
                            onTap: () => _go(const MultiplayerScreen()))),
                    Appear(
                        delayMs: 1150,
                        child: SamuraiButton(
                            label: 'Dojo  (Upgrades)',
                            kanji: '道場',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.digit5,
                            onTap: () => _go(const DojoScreen()))),
                    Appear(
                        delayMs: 1160,
                        child: SamuraiButton(
                            label: 'Quests',
                            kanji: '任務',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.keyQ,
                            onTap: () => _go(const QuestsScreen()))),
                    Appear(
                        delayMs: 1170,
                        child: SamuraiButton(
                            label: 'How to Play',
                            kanji: '手引',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.keyH,
                            onTap: () => _go(const HowToPlayScreen()))),
                    Appear(
                        delayMs: 1180,
                        child: SamuraiButton(
                            label: 'About the Game',
                            kanji: '概要',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.keyI,
                            onTap: () => _go(const AboutScreen()))),
                    Appear(
                        delayMs: 1300,
                        child: SamuraiButton(
                            label: 'Achievements',
                            kanji: '功績',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.digit6,
                            onTap: () => _go(const AchievementsScreen()))),
                    Appear(
                        delayMs: 1450,
                        child: SamuraiButton(
                            label: 'Settings',
                            kanji: '設定',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.digit7,
                            onTap: () => _go(const SettingsScreen()))),
                    if (!Platform.isAndroid) ...[
                      Appear(
                          delayMs: 1550,
                          child: SamuraiButton(
                              label: Display.fullscreen
                                  ? 'Windowed'
                                  : 'Fullscreen',
                              kanji: '画面',
                              width: 300,
                              height: 64,
                              fontSize: 19,
                              hotkey: LogicalKeyboardKey.digit8,
                              onTap: () {
                                Display.toggleFullscreen();
                                setState(() {});
                              })),
                      Appear(
                          delayMs: 1600,
                          child: SamuraiButton(
                              label: 'Leave',
                              kanji: '退出',
                              width: 300,
                              height: 64,
                              fontSize: 19,
                              hotkey: LogicalKeyboardKey.digit9,
                              onTap: _confirmLeave)),
                    ],
                  ],
                ),
                const SizedBox(height: 26),
                Appear(
                  delayMs: 1800,
                  child: Text('Honor ${s.honor}   ·   Best wave ${s.bestWaveAll}   ·   Maps ${s.unlockedMaps}/25   ·   Achievements ${s.ach.length}', style: jp(14, color: Pal.gold, weight: FontWeight.w500)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
