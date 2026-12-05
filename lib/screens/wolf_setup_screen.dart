import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/data.dart';
import '../core/game.dart';
import '../core/save.dart';
import '../core/wolf_data.dart';
import '../render/minimap.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';
import 'game_screen.dart';
import 'setup_screen.dart';

const List<LogicalKeyboardKey> _kDigits = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
  LogicalKeyboardKey.digit0,
];

String _fmtTime(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

/// Lone Wolf 独狼: pick one of ten solo sub-modes and your samurai. No allies.
class WolfSetupScreen extends StatefulWidget {
  const WolfSetupScreen({super.key});
  @override
  State<WolfSetupScreen> createState() => _WolfSetupScreenState();
}

class _WolfSetupScreenState extends State<WolfSetupScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  int mode = 0, avatar = 0;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _checkUnlock();
    if (!_locked) {
      final s = App.save;
      mode = s.lastWolf.clamp(0, kWolfModes.length - 1);
      avatar = s.avatars.contains(s.lastAvatar) ? s.lastAvatar : 0;
    }
  }

  void _checkUnlock() {
    if (!App.save.isModeUnlocked(SaveData.modeLoneWolf)) {
      _locked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          App.audio.sfx('hurt', vol: 0.5);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            backgroundColor: Pal.crimson,
            content: Text('Locked — ${App.save.getUnlockRequirement(SaveData.modeLoneWolf)}', style: jp(15)),
            duration: const Duration(seconds: 3),
          ));
          Navigator.of(context).pop();
        }
      });
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _pick(int i) {
    App.audio.sfx('click');
    setState(() => mode = i);
  }

  void _stepMode(int d) {
    setState(() => mode = (mode + d + kWolfModes.length) % kWolfModes.length);
    App.audio.sfx('hover', vol: 0.4);
  }

  void _stepAvatar(int d) {
    final owned = [for (var i = 0; i < kAvatars.length; i++) if (App.save.avatars.contains(i)) i];
    if (owned.isEmpty) return;
    final at = owned.indexOf(avatar);
    setState(() => avatar = owned[((at < 0 ? 0 : at) + d + owned.length) % owned.length]);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg, style: jp(15)), backgroundColor: Pal.crimson, duration: const Duration(seconds: 2)));
  }

  void _unlockAvatar(int i) {
    final s = App.save;
    final cost = kAvatars[i].cost;
    if (s.honor < cost) {
      App.audio.sfx('hurt', vol: 0.6);
      _toast('Not enough honor — you need $cost (you have ${s.honor}).');
      return;
    }
    setState(() {
      s.honor -= cost;
      s.avatars.add(i);
      avatar = i;
    });
    App.audio.sfx('buy');
    App.persist();
  }

  void _begin() {
    final s = App.save;
    s.lastWolf = mode;
    s.lastAvatar = avatar;
    App.persist();
    App.audio.stopMusic();
    Navigator.of(context).pushReplacement(shojiRoute(GameScreen(GameConfig(1, avatar, mode, wolf: mode))));
  }

  Widget _modeCard(int i) {
    final d = kWolfModes[i];
    final sel = i == mode;
    final s = App.save;
    final wins = s.wolfWins[d.id] ?? 0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => _pick(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          transform: Matrix4.translationValues(sel ? 4.0 : 0.0, 0, 0),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [sel ? Pal.sakura.withValues(alpha: 0.28) : Pal.inkLight, Pal.ink]),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? Pal.sakura : Pal.goldDim, width: sel ? 3 : 1.4),
            boxShadow: [BoxShadow(color: sel ? Pal.sakura.withValues(alpha: 0.4) : const Color(0x44000000), blurRadius: sel ? 14 : 4)],
          ),
          child: Row(children: [
            SizedBox(width: 92, child: Text(d.kanji, maxLines: 1, overflow: TextOverflow.ellipsis, style: jp(d.kanji.length > 4 ? 13 : (d.kanji.length > 3 ? 15 : 19), color: sel ? Pal.sakura : Pal.gold))),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.name, style: jp(16, color: Pal.sakuraPale)),
                Text(d.tagline, style: jp(11, color: Pal.paper, weight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            if (wins > 0) Padding(padding: const EdgeInsets.only(right: 8), child: Text('★$wins', style: jp(13, color: Pal.gold))),
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border.all(color: Pal.goldDim), borderRadius: BorderRadius.circular(4)),
              child: Text(i == 9 ? '0' : '${i + 1}', style: jp(12, color: Pal.goldDim)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _details() {
    final d = kWolfModes[mode];
    final s = App.save;
    final best = s.wolfBest[d.id];
    final bt = s.wolfBestTime[d.id];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SamuraiPanel(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 170,
            width: double.infinity,
            child: ClipRRect(borderRadius: BorderRadius.circular(4), child: CustomPaint(painter: MapPreviewPainter(wolfWorld(mode)))),
          ),
          const SizedBox(height: 10),
          Text('${d.kanji}  ${d.name}', style: jp(22, color: Pal.sakura)),
          Text(kWolfMaps[mode].name, style: jp(13, color: Pal.goldDim, weight: FontWeight.w500)),
          const SizedBox(height: 6),
          Text(d.rules, style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
          const SizedBox(height: 8),
          Wrap(spacing: 14, runSpacing: 2, children: [
            if (d.waves > 0) Text('Waves: ${d.waves}', style: jp(13, color: Pal.sakuraPale)),
            if (d.time > 0) Text(d.kind == WolfKind.dawn || d.kind == WolfKind.gas ? 'Survive: ${_fmtTime(d.time.round())}' : 'Time: ${_fmtTime(d.time.round())}', style: jp(13, color: Pal.sakuraPale)),
            if (d.goal > 0 && d.waves == 0) Text('Goal: ${d.goal}', style: jp(13, color: Pal.sakuraPale)),
            Text('Honor base: ${(d.honorBase * 1.5).round()}', style: jp(13, color: Pal.gold)),
          ]),
          const SizedBox(height: 6),
          Text(
            'Best score: ${best ?? '—'}${d.timed ? '   ·   Best time: ${bt == null ? '—' : _fmtTime(bt)}' : ''}   ·   Wins: ${s.wolfWins[d.id] ?? 0}',
            style: jp(14, color: Pal.gold),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      const SectionTitle('侍', 'Choose your Samurai'),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (var i = 0; i < kAvatars.length; i++)
          AvatarCard(
            index: i,
            anim: _anim,
            selected: avatar == i,
            unlocked: App.save.avatars.contains(i),
            onTap: () {
              if (App.save.avatars.contains(i)) {
                App.audio.sfx('click');
                setState(() => avatar = i);
              } else {
                _unlockAvatar(i);
              }
            },
          ),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final d = kWolfModes[mode];
    return KeyNav(
      keys: {
        LogicalKeyboardKey.arrowUp: () => _stepMode(-1),
        LogicalKeyboardKey.arrowDown: () => _stepMode(1),
        LogicalKeyboardKey.arrowLeft: () => _stepAvatar(-1),
        LogicalKeyboardKey.arrowRight: () => _stepAvatar(1),
        for (var i = 0; i < _kDigits.length; i++) _kDigits[i]: () => _pick(i),
      },
      child: Scaffold(
        body: MenuBackdrop(
          dim: true,
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                child: Row(children: [
                  SamuraiButton(label: 'Back', kanji: '戻', width: 170, height: 44, fontSize: 17, hotkey: LogicalKeyboardKey.escape, onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 18),
                  Flexible(child: Text('独狼  Lone Wolf', style: jp(28, color: Pal.sakura, spacing: 2), overflow: TextOverflow.ellipsis)),
                  const Spacer(),
                  Text('Honor ${App.save.honor}', style: jp(18, color: Pal.gold)),
                ]),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  final left = SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SectionTitle(
                              '独',
                              Platform.isAndroid
                                  ? 'Alone against the dead'
                                  : 'Alone against the dead  (1-9, 0 or ↑/↓)'),
                          const SizedBox(height: 10),
                          for (var i = 0; i < kWolfModes.length; i++)
                            _modeCard(i),
                        ]),
                  );
                  final right = SingleChildScrollView(padding: const EdgeInsets.all(14), child: _details());
                  if (c.maxWidth >= 1000) {
                    return Row(children: [Expanded(flex: 9, child: left), Expanded(flex: 11, child: right)]);
                  }
                  return SingleChildScrollView(child: Column(children: [left, right]));
                }),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: const BoxDecoration(color: Color(0xCC120A10), border: Border(top: BorderSide(color: Pal.gold, width: 2))),
                child: Row(children: [
                  Expanded(
                    child: Text(
                      '${d.kanji} ${d.name}   ·   ${kAvatars[avatar].kanji} ${kAvatars[avatar].name}${Platform.isAndroid ? '' : '   ·   ←/→ samurai'}',
                      style: jp(16,
                          color: Pal.sakuraPale, weight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SamuraiButton(label: 'Begin', kanji: '開始', primary: true, width: 300, height: 54, fontSize: 21, hotkey: LogicalKeyboardKey.enter, onTap: _begin),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
