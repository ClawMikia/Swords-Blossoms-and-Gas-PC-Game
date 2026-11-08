import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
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
import 'multiplayer_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';
import 'wolf_setup_screen.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});
  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  static const String _title = 'S.A.O';

  @override
  void initState() {
    super.initState();
    App.audio.playMusic(0);
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  void _go(Widget page) => Navigator.of(context).push(shojiRoute(page)).then((_) {
        if (mounted) {
          App.audio.playMusic(0);
          setState(() {});
        }
      });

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
                    Appear(
                        delayMs: 1075,
                        child: SamuraiButton(
                            label: 'Survival Waves',
                            kanji: '出陣',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.digit2,
                            onTap: () => _go(const SetupScreen()))),
                    Appear(
                        delayMs: 1112,
                        child: SamuraiButton(
                            label: 'Zombie City',
                            kanji: '屍街',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.digit3,
                            onTap: () => _go(const CitySetupScreen()))),
                    Appear(
                        delayMs: 1131,
                        child: SamuraiButton(
                            label: 'Lone Wolf',
                            kanji: '独狼',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.digit4,
                            onTap: () => _go(const WolfSetupScreen()))),
                    Appear(
                        delayMs: 1120,
                        child: SamuraiButton(
                            label: 'Blossom Trials',
                            kanji: '試',
                            width: 300,
                            height: 64,
                            fontSize: 19,
                            hotkey: LogicalKeyboardKey.keyP,
                            onTap: () => _go(const SpecialSetupScreen()))),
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
                              onTap: () => exit(0))),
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
