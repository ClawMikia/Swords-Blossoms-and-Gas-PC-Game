import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/city_data.dart';
import '../core/city_game.dart';
import '../core/data.dart';
import '../core/save.dart';
import '../render/city_painter.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';
import 'city_screen.dart';

/// Remembers the last choices while the app is open.
class _CityPrefs {
  static int zombie = 0, allies = 2, city = 0, diff = 1;
}

class CitySetupScreen extends StatefulWidget {
  const CitySetupScreen({super.key});
  @override
  State<CitySetupScreen> createState() => _CitySetupScreenState();
}

class _CitySetupScreenState extends State<CitySetupScreen> {
  int zombie = _CityPrefs.zombie, allies = _CityPrefs.allies, city = _CityPrefs.city, diff = _CityPrefs.diff;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _checkUnlock();
  }

  void _checkUnlock() {
    if (!App.save.isModeUnlocked(SaveData.modeZombieCity)) {
      _locked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          App.audio.sfx('hurt', vol: 0.5);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            backgroundColor: Pal.crimson,
            content: Text('Locked — ${App.save.getUnlockRequirement(SaveData.modeZombieCity)}', style: jp(15)),
            duration: const Duration(seconds: 3),
          ));
          Navigator.of(context).pop();
        }
      });
    }
  }

  void _begin() {
    if (_locked) return;
    _CityPrefs.zombie = zombie;
    _CityPrefs.allies = allies;
    _CityPrefs.city = city;
    _CityPrefs.diff = diff;
    App.audio.stopMusic();
    Navigator.of(context).pushReplacement(shojiRoute(CityScreen(CityConfig(zombie, allies, city, diff))));
  }

  void _stepZombie(int d) => setState(() => zombie = (zombie + d + kCityZombies.length) % kCityZombies.length);
  void _stepCity(int d) => setState(() => city = (city + d + kCities.length) % kCities.length);

  Widget _stat(String label, double frac, Color color, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        SizedBox(width: 104, child: Text(label, style: jp(12, color: Pal.sakuraPale, weight: FontWeight.w500))),
        SBar(frac: frac.clamp(0.04, 1.0).toDouble(), color: color, width: 150, height: 10),
        const SizedBox(width: 8),
        Text(value, style: jp(12, color: Pal.paper, weight: FontWeight.w500)),
      ]),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
        child: Text(title, style: jp(18, color: Pal.gold, spacing: 2)),
      );

  Widget _choice(String label, bool sel, VoidCallback onTap, {double width = 90}) {
    return GestureDetector(
      onTap: () {
        App.audio.sfx('click');
        onTap();
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? Pal.crimson : Pal.inkLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? Pal.gold : Pal.goldDim, width: sel ? 2.5 : 1.2),
          ),
          child: Text(label, style: jp(15, color: Pal.paper)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final zd = kCityZombies[zombie];
    final cd = kCities[city];
    return KeyNav(
      keys: {
        LogicalKeyboardKey.arrowLeft: () => _stepZombie(-1),
        LogicalKeyboardKey.arrowRight: () => _stepZombie(1),
        LogicalKeyboardKey.arrowUp: () => _stepCity(-1),
        LogicalKeyboardKey.arrowDown: () => _stepCity(1),
        LogicalKeyboardKey.digit1: () => setState(() => diff = 0),
        LogicalKeyboardKey.digit2: () => setState(() => diff = 1),
        LogicalKeyboardKey.digit3: () => setState(() => diff = 2),
        LogicalKeyboardKey.keyQ: () => setState(() => allies = (allies + 3) % 4),
        LogicalKeyboardKey.keyE: () => setState(() => allies = (allies + 1) % 4),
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
                  Text('屍の街  Zombie City', style: jp(28, color: Pal.sakura, spacing: 2)),
                  const SizedBox(width: 14),
                  Expanded(child: Text('You are the zombie. Spread the infection, outrun the law.', style: jp(14, color: Pal.sakuraPale, weight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _section(Platform.isAndroid
                            ? 'Choose your zombie'
                            : 'Choose your zombie   (← →)'),
                        Wrap(spacing: 10, runSpacing: 10, children: [
                          for (var i = 0; i < kCityZombies.length; i++)
                            _ZombieCard(
                              def: kCityZombies[i],
                              selected: i == zombie,
                              onTap: () => setState(() => zombie = i),
                            ),
                        ]),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              color: const Color(0xAA120A10),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Pal.goldDim)),
                          child: Wrap(
                              spacing: 36,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('${zd.kanji}  ${zd.name}',
                                          style: jp(22, color: Pal.sakura)),
                                      Text(zd.title,
                                          style: jp(14,
                                              color: Pal.gold,
                                              weight: FontWeight.w500)),
                                      const SizedBox(height: 4),
                                      SizedBox(
                                          width: 300,
                                          child: Text(zd.desc,
                                              style: jp(14,
                                                  color: Pal.paper,
                                                  weight: FontWeight.w500))),
                                    ]),
                                Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _stat('Health', zd.hp / 300, Pal.jade,
                                          '${zd.hp.round()}'),
                                      _stat('Speed', zd.speed / 220, Pal.gold,
                                          '${zd.speed.round()}'),
                                      _stat(
                                          'Bad breath',
                                          zd.breath / 60,
                                          const Color(0xFF8AD94A),
                                          '${zd.breath.round()}/s'),
                                      _stat(
                                          'Breath range',
                                          zd.breathRange / 280,
                                          const Color(0xFF8AD94A),
                                          '${zd.breathRange.round()}'),
                                    ]),
                                Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _stat(
                                          'Burst radius',
                                          zd.burstRadius / 240,
                                          Pal.sakura,
                                          '${zd.burstRadius.round()}'),
                                      _stat('Burst damage', zd.burstDmg / 100,
                                          Pal.sakura, '${zd.burstDmg.round()}'),
                                      _stat(
                                          'Burst cooldown',
                                          (12 - zd.burstCd) / 8,
                                          Pal.crimsonBright,
                                          '${zd.burstCd.toStringAsFixed(1)}s'),
                                      _stat(
                                          'Regeneration',
                                          zd.regen / 4,
                                          Pal.jade,
                                          '${zd.regen.toStringAsFixed(1)}/s'),
                                    ]),
                              ]),
                        ),
                        _section(Platform.isAndroid
                            ? 'Zombie allies'
                            : 'Zombie allies   (Q / E)'),
                        Row(children: [
                          for (var i = 0; i < 4; i++) ...[
                            _choice(
                                i == 0
                                    ? 'Alone'
                                    : '$i ally${i > 1 ? 'ies' : ''}'
                                        .replaceAll('allyies', 'allies'),
                                allies == i,
                                () => setState(() => allies = i),
                                width: 110),
                            const SizedBox(width: 10),
                          ],
                          Text('Allies are random zombies from the other nine.',
                              style: jp(13,
                                  color: Pal.sakuraPale,
                                  weight: FontWeight.w500)),
                        ]),
                        _section(Platform.isAndroid ? 'City' : 'City   (↑ ↓)'),
                        Wrap(spacing: 10, runSpacing: 10, children: [
                          for (var i = 0; i < kCities.length; i++)
                            _choice('${kCities[i].kanji}  ${kCities[i].name}',
                                i == city, () => setState(() => city = i),
                                width: 230),
                        ]),
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(cd.desc,
                              style: jp(14,
                                  color: Pal.paper, weight: FontWeight.w500)),
                        ),
                        _section(Platform.isAndroid
                            ? 'Difficulty'
                            : 'Difficulty   (1 / 2 / 3)'),
                        Row(children: [
                          for (var i = 0; i < 3; i++) ...[
                            _choice('${kDiffs[i].kanji}  ${kDiffs[i].name}',
                                diff == i, () => setState(() => diff = i),
                                width: 130),
                            const SizedBox(width: 10),
                          ],
                          Text(
                              'Higher wanted levels make the law harder on every difficulty.',
                              style: jp(13,
                                  color: Pal.sakuraPale,
                                  weight: FontWeight.w500)),
                        ]),
                        const SizedBox(height: 16),
                      ]),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: const BoxDecoration(color: Color(0xCC120A10), border: Border(top: BorderSide(color: Pal.gold, width: 2))),
                child: Row(children: [
                  Expanded(
                    child: Text(
                      '${zd.kanji} ${zd.name}   ·   ${allies == 0 ? 'alone' : '$allies zombie ${allies == 1 ? 'ally' : 'allies'}'}   ·   ${cd.kanji} ${cd.name}   ·   ${kDiffs[diff].name}',
                      style: jp(16, color: Pal.sakuraPale, weight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SamuraiButton(label: 'Infect the City', kanji: '感染', primary: true, width: 360, height: 54, fontSize: 21, hotkey: LogicalKeyboardKey.enter, onTap: _begin),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ZombieCard extends StatefulWidget {
  final CityZombieDef def;
  final bool selected;
  final VoidCallback onTap;
  const _ZombieCard({required this.def, required this.selected, required this.onTap});
  @override
  State<_ZombieCard> createState() => _ZombieCardState();
}

class _ZombieCardState extends State<_ZombieCard> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        App.audio.sfx('hover', vol: 0.4);
        setState(() => hover = true);
      },
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        onTap: () {
          App.audio.sfx('click');
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 136,
          transform: Matrix4.translationValues(0, sel ? -4.0 : (hover ? -2.0 : 0.0), 0),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [sel ? const Color(0xFF3A5A2A) : Pal.inkLight, Pal.ink], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? Pal.gold : Pal.goldDim, width: sel ? 3 : 1.3),
            boxShadow: [BoxShadow(color: sel ? const Color(0x668AD94A) : const Color(0x55000000), blurRadius: sel ? 16 : 5)],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(width: 90, height: 78, child: CustomPaint(painter: _PersonPreview(widget.def.style))),
            Text(widget.def.kanji, style: jp(22, color: Pal.sakura)),
            Text(widget.def.name, style: jp(11, color: Pal.paper, weight: FontWeight.w500), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}

class _PersonPreview extends CustomPainter {
  final PersonStyle style;
  _PersonPreview(this.style);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    drawPerson(canvas, style, angle: 1.5708, zombie: true, scale: 2.5, walk: 0.8);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PersonPreview oldDelegate) => oldDelegate.style != style;
}
