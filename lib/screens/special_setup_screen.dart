import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/data.dart';
import '../core/game.dart';
import '../core/special_data.dart';
import '../core/special2_data.dart';
import '../core/world.dart';
import '../render/minimap.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';
import 'game_screen.dart';
import 'setup_screen.dart';

class _SpecPrefs {
  static int mode = 0, map = 0, diff = 1, avatar = -1, loadout = 0, gun = 0;
  static bool airCpu = false;
}

/// Blossom Trials: the seven special missions (solo with CPU allies; also playable online / LAN from Multiplayer).
class SpecialSetupScreen extends StatefulWidget {
  const SpecialSetupScreen({super.key});
  @override
  State<SpecialSetupScreen> createState() => _SpecialSetupScreenState();
}

class _SpecialSetupScreenState extends State<SpecialSetupScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  int mode = _SpecPrefs.mode, map = _SpecPrefs.map, diff = _SpecPrefs.diff, avatar = 0, loadout = _SpecPrefs.loadout, gun = _SpecPrefs.gun;
  bool airCpu = _SpecPrefs.airCpu;
  final Map<int, World> _previews = {};

  @override
  void initState() {
    super.initState();
    final s = App.save;
    avatar = s.avatars.contains(_SpecPrefs.avatar) ? _SpecPrefs.avatar : (s.avatars.contains(s.lastAvatar) ? s.lastAvatar : 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  World _preview() => _previews.putIfAbsent(mode * 4 + map, () => World(specialMap(mode, map)));

  void _begin() {
    _SpecPrefs.mode = mode;
    _SpecPrefs.map = map;
    _SpecPrefs.diff = diff;
    _SpecPrefs.avatar = avatar;
    _SpecPrefs.airCpu = airCpu;
    _SpecPrefs.loadout = loadout;
    _SpecPrefs.gun = gun;
    App.save.lastDiff = diff;
    App.save.lastAvatar = avatar;
    App.persist();
    App.audio.stopMusic();
    Navigator.of(context).pushReplacement(shojiRoute(GameScreen(GameConfig(diff, avatar, 0, special: mode, smap: map, loadout: loadout, gun: gun, airCpu: mode == 2 && airCpu))));
  }

  Widget _section(String t) => Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 8), child: Text(t, style: jp(18, color: Pal.gold, spacing: 2)));

  Widget _choice(String label, bool sel, VoidCallback onTap, {double width = 150}) {
    return GestureDetector(
      onTap: () {
        App.audio.sfx('click');
        onTap();
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? Pal.crimson : Pal.inkLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? Pal.gold : Pal.goldDim, width: sel ? 2.5 : 1.2),
          ),
          child: Text(label, textAlign: TextAlign.center, style: jp(14, color: Pal.paper)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final md = kSpecialModes[mode];
    final mp = specialMap(mode, map);
    final timed = mode == 0 || mode == 3 || mode == 6 || mode == 7; // clear-time record
    final best = timed ? (App.save.spec['t$mode-$map'] ?? 0) : App.save.specBest(mode, map);
    return KeyNav(
      keys: {
        LogicalKeyboardKey.arrowLeft: () => setState(() {
              mode = (mode + kSpecialModes.length - 1) % kSpecialModes.length;
              loadout = 0;
            }),
        LogicalKeyboardKey.arrowRight: () => setState(() {
              mode = (mode + 1) % kSpecialModes.length;
              loadout = 0;
            }),
        LogicalKeyboardKey.arrowUp: () => setState(() => map = (map + 3) % 4),
        LogicalKeyboardKey.arrowDown: () => setState(() => map = (map + 1) % 4),
        LogicalKeyboardKey.digit1: () => setState(() => diff = 0),
        LogicalKeyboardKey.digit2: () => setState(() => diff = 1),
        LogicalKeyboardKey.digit3: () => setState(() => diff = 2),
        LogicalKeyboardKey.enter: _begin,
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
                  const SizedBox(width: 16),
                  Flexible(child: Text('花の試練  Blossom Trials', style: jp(28, color: Pal.sakura, spacing: 2), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _section('Mission'),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      for (var i = 0; i < kSpecialModes.length; i++) _choice('${kSpecialModes[i].kanji}\n${kSpecialModes[i].name}', mode == i, () => setState(() {
                        mode = i;
                        loadout = 0;
                      }), width: 190),
                    ]),
                    const SizedBox(height: 10),
                    SamuraiPanel(
                      padding: const EdgeInsets.all(12),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(
                          width: 230,
                          height: 160,
                          child: ClipRRect(borderRadius: BorderRadius.circular(4), child: CustomPaint(painter: MapPreviewPainter(_preview()))),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${md.kanji}  ${md.name}', style: jp(20, color: Pal.sakuraPale)),
                            Text(md.tagline, style: jp(14, color: Pal.gold, weight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Text(md.rules, style: jp(13, color: Pal.paper, weight: FontWeight.w500, height: 1.3)),
                            const SizedBox(height: 6),
                            Text('${mp.kanji}  ${mp.name}   ·   ${timed ? (best > 0 ? 'Best clear $best s' : 'Not cleared yet') : (mode == 4 ? (best > 0 ? 'Longest run $best s' : 'No record yet') : (best > 0 ? 'Best wave $best' : 'No record yet'))}', style: jp(13, color: Pal.jade, weight: FontWeight.w600)),
                          ]),
                        ),
                      ]),
                    ),
                    _section('Map'),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      for (var i = 0; i < 4; i++) _choice(specialMap(mode, i).name, map == i, () => setState(() => map = i), width: 200),
                    ]),
                    if (mode >= 3) ...[
                      _section(loadoutKindName(mode)),
                      Wrap(spacing: 10, runSpacing: 10, children: [
                        for (var i = 0; i < loadoutCount(mode); i++) _choice('${loadoutKanji(mode, i)}\n${loadoutName(mode, i)}', loadout == i, () => setState(() => loadout = i), width: 200),
                      ]),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(loadoutDesc(mode, loadout), style: jp(13, color: Pal.sakuraPale, weight: FontWeight.w500)),
                      ),
                    ],
                    if (mode == 4) ...[
                      _section('Your gun (everybody carries only this one ranged weapon)'),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final wi in kRoadGuns) _choice(kWeapons[wi].name, gun == wi, () => setState(() => gun = wi), width: 190),
                      ]),
                    ],
                    if (mode == 2) ...[
                      _section('Air pilot'),
                      Wrap(spacing: 10, runSpacing: 10, children: [
                        _choice('You call the strikes', !airCpu, () => setState(() => airCpu = false), width: 220),
                        _choice('CPU pilot (you choose options)', airCpu, () => setState(() => airCpu = true), width: 260),
                      ]),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(airCpu ? 'The CPU pilot picks the targets. You select the strike (H) and the doctrine (J), then call (G).' : 'Aim with the mouse / right stick, press G to call the selected strike, H to change the strike.', style: jp(13, color: Pal.sakuraPale, weight: FontWeight.w500)),
                      ),
                    ],
                    _section('Difficulty'),
                    Row(children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(child: Padding(padding: EdgeInsets.only(right: i < 2 ? 10 : 0), child: DiffCard(index: i, selected: diff == i, onTap: () => setState(() => diff = i)))),
                    ]),
                    _section('Your hero'),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      for (var i = 0; i < kAvatars.length; i++)
                        if (App.save.avatars.contains(i))
                          AvatarCard(index: i, anim: _anim, selected: avatar == i, unlocked: true, onTap: () => setState(() => avatar = i)),
                    ]),
                    const SizedBox(height: 10),
                    Text(Platform.isAndroid ? 'Friends can join online or over LAN from the Multiplayer menu.' : 'Friends can join online or over LAN from the Multiplayer menu (Panel Siege, Turret Zone and Air Support are co-op).', style: jp(12, color: Pal.goldDim, weight: FontWeight.w500)),
                    const SizedBox(height: 16),
                    Center(child: SamuraiButton(label: 'Begin', kanji: '出陣', primary: true, width: 320, height: 60, fontSize: 20, onTap: _begin)),
                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
