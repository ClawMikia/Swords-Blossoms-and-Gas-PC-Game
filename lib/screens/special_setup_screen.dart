import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/castle_data.dart';
import '../core/data.dart';
import '../core/game.dart';
import '../core/save.dart';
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
  static int mmap = 11, mloadout = 0; // Mecha Onslaught (main menu) remembers its own map and loadout (11 = first small map)
  static int cmap = 0, cloadout = 0; // Castle Defense (main menu): map (which also gives the type) and suit
}

final int _kMechaMode = SpecialKind.mecha.index;
final int _kCastleMode = SpecialKind.castle.index;

/// Blossom Trials: the seven special missions (solo with CPU allies; also playable online / LAN from Multiplayer).
class SpecialSetupScreen extends StatefulWidget {
  /// null: Blossom Trials (every mission except Mecha Onslaught). Set: only that mission is offered (Mecha Onslaught from the main menu).
  final int? onlyMode;
  const SpecialSetupScreen({super.key, this.onlyMode});
  @override
  State<SpecialSetupScreen> createState() => _SpecialSetupScreenState();
}

class _SpecialSetupScreenState extends State<SpecialSetupScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  int mode = _SpecPrefs.mode, map = _SpecPrefs.map, diff = _SpecPrefs.diff, avatar = 0, loadout = _SpecPrefs.loadout, gun = _SpecPrefs.gun;
  bool airCpu = _SpecPrefs.airCpu;
  final Map<int, World> _previews = {};
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _checkUnlock();
    if (!_locked) {
      final only = widget.onlyMode;
      if (only == _kCastleMode) {
        mode = only!;
        map = _SpecPrefs.cmap;
        loadout = _SpecPrefs.cloadout;
      } else if (only != null) {
        mode = only;
        map = _SpecPrefs.mmap;
        loadout = mechaLoadoutFor(map, _SpecPrefs.mloadout);
      } else if (mode == _kMechaMode || mode == _kCastleMode) {
        mode = 0;
        map = 0;
        loadout = 0;
      }
      final s = App.save;
      avatar = s.avatars.contains(_SpecPrefs.avatar) ? _SpecPrefs.avatar : (s.avatars.contains(s.lastAvatar) ? s.lastAvatar : 0);
    }
  }

  void _checkUnlock() {
    final only = widget.onlyMode;
    String? modeId;
    if (only != null && only == _kMechaMode) {
      modeId = SaveData.modeMechaOnslaught;
    } else if (only == null) {
      modeId = SaveData.modeBlossomTrials;
    }
    if (modeId != null && !App.save.isModeUnlocked(modeId)) {
      _locked = true;
      final req = App.save.getUnlockRequirement(modeId);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          App.audio.sfx('hurt', vol: 0.5);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            backgroundColor: Pal.crimson,
            content: Text('Locked — $req', style: jp(15)),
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

  World _preview() => _previews.putIfAbsent(mode * 4 + map, () => World(specialMap(mode, map)));

  List<int> get _modes => widget.onlyMode != null ? [widget.onlyMode!] : [for (var i = 0; i < kSpecialModes.length; i++) if (i != _kMechaMode && i != _kCastleMode) i];

  int get _mapCount => kSpecialMaps[mode].length;

  int get _ctype => castleTypeOfMap(map);

  /// Maps offered for the current mode, in menu order (Mecha Onslaught lists its three small maps first; Castle Defense lists the maps of the chosen type).
  List<int> get _mapList {
    if (mode == _kMechaMode) return kMechaMapOrder;
    if (mode == _kCastleMode) return castleMapsOfType(_ctype);
    return [for (var i = 0; i < _mapCount; i++) i];
  }

  /// Loadouts offered on the current map: Mecha Onslaught small maps = Survivor only, large maps = mechs only; Castle Defense = suits for the mech type only.
  List<int> get _loadoutList {
    if (mode == _kMechaMode) return mechaLoadoutsFor(map);
    if (mode == _kCastleMode) return _ctype == 2 ? [for (var i = 0; i < loadoutCount(mode); i++) i] : <int>[];
    if (mode >= 3) return [for (var i = 0; i < loadoutCount(mode); i++) i];
    return <int>[];
  }

  void _stepMap(int d) {
    final list = _mapList;
    final at = list.indexOf(map);
    _setMap(list[((at < 0 ? 0 : at) + d + list.length) % list.length]);
  }

  void _setMap(int m) {
    map = m;
    if (mode == _kMechaMode) loadout = mechaLoadoutFor(map, loadout);
    if (mode == _kCastleMode && _ctype != 2) loadout = 0;
  }

  void _stepMode(int d) {
    final list = _modes;
    if (list.length < 2) return;
    mode = list[(list.indexOf(mode) + d + list.length) % list.length];
    loadout = 0;
  }

  void _begin() {
    if (_locked) return;
    if (widget.onlyMode == null) {
      _SpecPrefs.mode = mode;
      _SpecPrefs.map = map;
      _SpecPrefs.loadout = loadout;
    } else if (widget.onlyMode == _kCastleMode) {
      _SpecPrefs.cmap = map;
      _SpecPrefs.cloadout = loadout;
    } else {
      _SpecPrefs.mmap = map;
      _SpecPrefs.mloadout = loadout;
    }
    _SpecPrefs.diff = diff;
    _SpecPrefs.avatar = avatar;
    _SpecPrefs.airCpu = airCpu;
    _SpecPrefs.gun = gun;
    App.save.lastDiff = diff;
    App.save.lastAvatar = avatar;
    App.persist();
    App.audio.stopMusic();
    Navigator.of(context).pushReplacement(shojiRoute(GameScreen(GameConfig(diff, avatar, 0, special: mode, smap: map, loadout: mode == _kMechaMode ? mechaLoadoutFor(map, loadout) : (mode == _kCastleMode && _ctype != 2 ? 0 : loadout), gun: gun, airCpu: mode == 2 && airCpu))));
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
        LogicalKeyboardKey.arrowLeft: () => setState(() => _stepMode(-1)),
        LogicalKeyboardKey.arrowRight: () => setState(() => _stepMode(1)),
        LogicalKeyboardKey.arrowUp: () => setState(() => _stepMap(-1)),
        LogicalKeyboardKey.arrowDown: () => setState(() => _stepMap(1)),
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
                  Flexible(child: Text(widget.onlyMode != null ? '${kSpecialModes[widget.onlyMode!].kanji}  ${kSpecialModes[widget.onlyMode!].name}' : '花の試練  Blossom Trials', style: jp(28, color: Pal.sakura, spacing: 2), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (widget.onlyMode == null) ...[
                      _section('Mission'),
                      Wrap(spacing: 10, runSpacing: 10, children: [
                        for (final i in _modes) _choice('${kSpecialModes[i].kanji}\n${kSpecialModes[i].name}', mode == i, () => setState(() {
                          mode = i;
                          loadout = 0;
                        }), width: 190),
                      ]),
                    ],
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
                    if (mode == _kCastleMode) ...[
                      _section('Type'),
                      Wrap(spacing: 10, runSpacing: 10, children: [
                        for (var t = 0; t < kCastleTypeCount; t++)
                          _choice('${kCastleTypeKanji[t]}\n${kCastleTypeNames[t]}', _ctype == t, () => setState(() => _setMap(castleMapsOfType(t).first)), width: 220),
                      ]),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('${kCastleTypeDesc[_ctype]}  Castle: ${kCastles[map.clamp(0, kCastles.length - 1).toInt()].name} — ${kCastles[map.clamp(0, kCastles.length - 1).toInt()].desc}', style: jp(13, color: Pal.sakuraPale, weight: FontWeight.w500)),
                      ),
                    ],
                    _section(mode == _kCastleMode ? 'Map and castle' : 'Map'),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      for (final i in _mapList) _choice(specialMap(mode, i).name, map == i, () => setState(() => _setMap(i)), width: 200),
                    ]),
                    if (_loadoutList.isNotEmpty) ...[
                      _section(loadoutKindName(mode)),
                      Wrap(spacing: 10, runSpacing: 10, children: [
                        for (final i in _loadoutList) _choice('${loadoutKanji(mode, i)}\n${loadoutName(mode, i)}', loadout == i, () => setState(() => loadout = i), width: 200),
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
                    Text('All Special Ops missions support online / LAN co-op (except Lone Wolf).', style: jp(12, color: Pal.goldDim, weight: FontWeight.w500)),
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
