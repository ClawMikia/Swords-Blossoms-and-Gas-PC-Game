import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/data.dart';
import '../core/game.dart';
import '../core/round9_data.dart';
import '../core/save.dart';
import '../render/minimap.dart';
import '../render/sprites.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';
import 'game_screen.dart';

const List<String> kLayoutNames = [
  'Open field',
  'Courtyard gates',
  'Crossroads',
  'Corner bastions',
  'Pillar grid',
  'Switchback lanes',
  'Four chambers',
  'Scattered ramparts',
];

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  int diff = 0, avatar = 0, map = 0;
  late final List<int> _sentryPick = [...App.save.sentryPick]; // exactly 5 sentry types go into a Survival run
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _checkUnlock();
    if (!_locked) {
      final s = App.save;
      diff = s.lastDiff.clamp(0, 2);
      avatar = s.avatars.contains(s.lastAvatar) ? s.lastAvatar : 0;
      map = s.mapUnlocked(s.lastMap) ? s.lastMap : 0;
    }
  }

  void _checkUnlock() {
    if (!App.save.isModeUnlocked(SaveData.modeSurvival)) {
      _locked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          App.audio.sfx('hurt', vol: 0.5);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            backgroundColor: Pal.crimson,
            content: Text('Locked — ${App.save.getUnlockRequirement(SaveData.modeSurvival)}', style: jp(15)),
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

  void _toast(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: jp(15)),
      backgroundColor: Pal.crimson,
      duration: const Duration(seconds: 2),
    ));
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
    if (_locked) return;
    final s = App.save;
    s.lastDiff = diff;
    s.lastAvatar = avatar;
    s.lastMap = map;
    s.sentryPick = [..._sentryPick];
    App.persist();
    App.audio.stopMusic();
    Navigator.of(context).pushReplacement(shojiRoute(GameScreen(GameConfig(diff, avatar, map))));
  }

  /// Keyboard: ←/→ cycle through your unlocked samurai.
  void _stepAvatar(int d) {
    final owned = [for (var i = 0; i < kAvatars.length; i++) if (App.save.avatars.contains(i)) i];
    if (owned.isEmpty) return;
    final at = owned.indexOf(avatar);
    setState(() => avatar = owned[((at < 0 ? 0 : at) + d + owned.length) % owned.length]);
  }

  /// Keyboard: ↑/↓ cycle through unlocked maps.
  void _stepMap(int d) {
    final s = App.save;
    final owned = [for (var i = 0; i < kMaps.length; i++) if (s.mapUnlocked(i)) i];
    if (owned.isEmpty) return;
    final at = owned.indexOf(map);
    setState(() => map = owned[((at < 0 ? 0 : at) + d + owned.length) % owned.length]);
  }

  void _toggleSentry(int i) {
    setState(() {
      if (_sentryPick.contains(i)) {
        _sentryPick.remove(i);
      } else if (_sentryPick.length >= kSentrySlots) {
        _toast('Only $kSentrySlots sentry types per battle: tap a selected one to drop it first.');
      } else {
        _sentryPick.add(i);
      }
    });
  }

  Widget _sentryPicker() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        'Choose exactly $kSentrySlots (${_sentryPick.length}/$kSentrySlots). In battle press B, pick a slot and place it anywhere on the map. '
        'Sentries shoot zombies by themselves; zombies can destroy them.',
        style: jp(12, color: Pal.paper, weight: FontWeight.w500),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [for (var i = 0; i < kSentryDefs.length; i++) _sentryChip(i)]),
    ]);
  }

  Widget _sentryChip(int i) {
    final d = kSentryDefs[i];
    final on = _sentryPick.contains(i);
    return GestureDetector(
      onTap: () => _toggleSentry(i),
      child: Container(
        width: 222,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: on ? const Color(0x553A1A24) : const Color(0x33000000),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: on ? Pal.gold : Pal.goldDim, width: on ? 3 : 1),
        ),
        child: Row(children: [
          Text(d.kanji, style: jp(24, color: Color(d.color))),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.name, style: jp(12, color: Pal.paper), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(d.desc, style: jp(10, color: Pal.sakuraPale, weight: FontWeight.w500), maxLines: 2, overflow: TextOverflow.ellipsis),
              Text('HP ${d.hp.round()} · range ${d.range.round()}', style: jp(10, color: Pal.gold, weight: FontWeight.w500)),
            ]),
          ),
          if (on) const Icon(Icons.check_circle, color: Pal.gold, size: 18),
        ]),
      ),
    );
  }

  // ───────── difficulty ─────────
  Widget _difficulty() {
    return Row(children: [
      for (var i = 0; i < 3; i++)
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 2 ? 10 : 0),
            child: DiffCard(index: i, selected: diff == i, onTap: () => setState(() => diff = i)),
          ),
        ),
    ]);
  }

  // ───────── avatars ─────────
  Widget _avatars() {
    return Wrap(spacing: 10, runSpacing: 10, children: [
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
    ]);
  }

  // ───────── maps ─────────
  Widget _maps() {
    final s = App.save;
    final m = kMaps[map];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SamuraiPanel(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          SizedBox(
            width: 210,
            height: 150,
            child: ClipRRect(borderRadius: BorderRadius.circular(4), child: CustomPaint(painter: MapPreviewPainter(previewWorld(map)))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${m.kanji}  ${m.name}', style: jp(20, color: Pal.sakura)),
              const SizedBox(height: 6),
              Text('Map ${m.index + 1} of 25  ·  ${kLayoutNames[m.layout]}', style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
              Text('${m.width.toInt()} × ${m.height.toInt()}  ·  ${kWalls[m.wallStyle].name}', style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
              const SizedBox(height: 6),
              Text('Best wave here: ${s.bestWave[map]}', style: jp(14, color: Pal.gold)),
              if (m.night > 0.3) Text('Night map — limited sight', style: jp(12, color: const Color(0xFF9FB8FF), weight: FontWeight.w500)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < kMaps.length; i++)
          _MapCard(
            index: i,
            selected: map == i,
            unlocked: s.mapUnlocked(i),
            onTap: () {
              if (s.mapUnlocked(i)) {
                App.audio.sfx('click');
                setState(() => map = i);
              } else {
                App.audio.sfx('hurt', vol: 0.5);
                _toast('Reach wave ${kMaps[i].unlockWave} on "${kMaps[i - 1].name}" to unlock this map.');
              }
            },
          ),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return KeyNav(
      keys: {
        LogicalKeyboardKey.arrowLeft: () => _stepAvatar(-1),
        LogicalKeyboardKey.arrowRight: () => _stepAvatar(1),
        LogicalKeyboardKey.arrowUp: () => _stepMap(-1),
        LogicalKeyboardKey.arrowDown: () => _stepMap(1),
        LogicalKeyboardKey.digit1: () => setState(() => diff = 0),
        LogicalKeyboardKey.digit2: () => setState(() => diff = 1),
        LogicalKeyboardKey.digit3: () => setState(() => diff = 2),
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
                Text('出陣  Prepare for Battle', style: jp(28, color: Pal.sakura, spacing: 2)),
                const Spacer(),
                Text('Honor ${App.save.honor}', style: jp(18, color: Pal.gold)),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                final left = SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SectionTitle('難', 'Difficulty'),
                    const SizedBox(height: 10),
                    _difficulty(),
                    const SizedBox(height: 20),
                    const SectionTitle('侍', 'Choose your Samurai'),
                    const SizedBox(height: 10),
                    _avatars(),
                    const SizedBox(height: 20),
                    const SectionTitle('砲', 'Sentries (Survival)'),
                    const SizedBox(height: 10),
                    _sentryPicker(),
                  ]),
                );
                final right = SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SectionTitle('地', 'Battlefield'),
                    const SizedBox(height: 10),
                    _maps(),
                  ]),
                );
                if (c.maxWidth >= 1000) {
                  return Row(children: [Expanded(flex: 11, child: left), Expanded(flex: 10, child: right)]);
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
                    '${kDiffs[diff].kanji} ${kDiffs[diff].name}   ·   ${kAvatars[avatar].kanji} ${kAvatars[avatar].name}   ·   ${kMaps[map].kanji} ${kMaps[map].name}',
                    style: jp(16, color: Pal.sakuraPale, weight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SamuraiButton(label: 'Begin Battle', kanji: '開始', primary: true, width: 330, height: 54, fontSize: 21, hotkey: LogicalKeyboardKey.enter, onTap: _sentryPick.length == kSentrySlots ? _begin : null),
              ]),
            ),
          ]),
        ),
      ),
    ));
  }
}

class DiffCard extends StatefulWidget {
  final int index;
  final bool selected;
  final VoidCallback onTap;
  const DiffCard({required this.index, required this.selected, required this.onTap});
  @override
  State<DiffCard> createState() => _DiffCardState();
}

class _DiffCardState extends State<DiffCard> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final d = kDiffs[widget.index];
    final colors = [Pal.jade, Pal.gold, Pal.crimsonBright];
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
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, sel ? -4.0 : (hover ? -2.0 : 0.0), 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [sel ? colors[widget.index].withValues(alpha: 0.35) : Pal.inkLight, Pal.ink]),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? colors[widget.index] : Pal.goldDim, width: sel ? 3 : 1.5),
            boxShadow: [BoxShadow(color: sel ? colors[widget.index].withValues(alpha: 0.5) : const Color(0x55000000), blurRadius: sel ? 20 : 6)],
          ),
          child: Column(children: [
            Text(d.kanji, style: jp(48, color: colors[widget.index])),
            Text(d.name, style: jp(20)),
            const SizedBox(height: 2),
            Text(d.sub, textAlign: TextAlign.center, style: jp(12, color: Pal.sakuraPale, weight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text('Foes ×${d.count.toStringAsFixed(1)} · HP ×${d.hp.toStringAsFixed(2)}', style: jp(11, color: Pal.paper, weight: FontWeight.w500)),
            Text('Honor ×${d.honor.toStringAsFixed(1)} · Coins ×${d.coin.toStringAsFixed(1)}', style: jp(11, color: Pal.gold, weight: FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}

class _AvatarPreviewPainter extends CustomPainter {
  final AvatarDef def;
  final Animation<double> anim;
  _AvatarPreviewPainter(this.def, this.anim) : super(repaint: anim);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    final t = anim.value * 6.2832;
    drawAvatar(canvas, def, angle: -0.6, walk: t * 4, weapon: def.startWeapon, scale: 2.0);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AvatarPreviewPainter old) => old.def != def;
}

class AvatarCard extends StatefulWidget {
  final int index;
  final Animation<double> anim;
  final bool selected, unlocked;
  final VoidCallback onTap;
  const AvatarCard({required this.index, required this.anim, required this.selected, required this.unlocked, required this.onTap});
  @override
  State<AvatarCard> createState() => _AvatarCardState();
}

class _AvatarCardState extends State<AvatarCard> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final d = kAvatars[widget.index];
    final sel = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        App.audio.sfx('hover', vol: 0.4);
        setState(() => hover = true);
      },
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          transform: Matrix4.translationValues(0, sel ? -4.0 : (hover ? -2.0 : 0.0), 0),
          width: 158,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(Pal.inkLight, Color(d.kimono), sel ? 0.4 : 0.15)!, Pal.ink]),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? Pal.sakura : Pal.goldDim, width: sel ? 3 : 1.5),
            boxShadow: [BoxShadow(color: sel ? Pal.sakura.withValues(alpha: 0.5) : const Color(0x55000000), blurRadius: sel ? 18 : 6)],
          ),
          child: Column(children: [
            SizedBox(
              height: 86,
              child: Stack(alignment: Alignment.center, children: [
                CustomPaint(size: const Size(120, 86), painter: _AvatarPreviewPainter(d, widget.anim)),
                if (!widget.unlocked) Container(color: const Color(0xAA000000), child: const Center(child: Icon(Icons.lock, color: Pal.gold, size: 32))),
              ]),
            ),
            Text('${d.kanji}  ${d.name}', style: jp(15, color: Pal.sakuraPale)),
            Text(d.title, style: jp(11, color: Pal.paper, weight: FontWeight.w500)),
            const SizedBox(height: 4),
            _stat('HP', d.hp / 170, Pal.jade),
            _stat('SPD', d.speed / 1.25, const Color(0xFF6AC8FF)),
            _stat('DMG', d.dmg / 1.25, Pal.crimsonBright),
            _stat('ROF', d.rate / 1.2, Pal.gold),
            const SizedBox(height: 3),
            Text(kWeapons[d.startWeapon].name, style: jp(10, color: Pal.goldDim, weight: FontWeight.w600), overflow: TextOverflow.ellipsis),
            if (!widget.unlocked) Text('Unlock · ${d.cost} honor', style: jp(12, color: Pal.gold)),
          ]),
        ),
      ),
    );
  }

  Widget _stat(String l, double f, Color c) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(children: [
          SizedBox(width: 30, child: Text(l, style: jp(9, color: Pal.paper, weight: FontWeight.w600))),
          Expanded(child: SBar(frac: f, color: c, height: 7, width: 100)),
        ]),
      );
}

class _MapCard extends StatefulWidget {
  final int index;
  final bool selected, unlocked;
  final VoidCallback onTap;
  const _MapCard({required this.index, required this.selected, required this.unlocked, required this.onTap});
  @override
  State<_MapCard> createState() => _MapCardState();
}

class _MapCardState extends State<_MapCard> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final m = kMaps[widget.index];
    final sel = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          transform: Matrix4.translationValues(0, hover || sel ? -3.0 : 0.0, 0),
          width: 118,
          decoration: BoxDecoration(
            color: Pal.ink,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: sel ? Pal.sakura : Pal.goldDim, width: sel ? 3 : 1.4),
            boxShadow: [BoxShadow(color: sel ? Pal.sakura.withValues(alpha: 0.5) : const Color(0x44000000), blurRadius: sel ? 14 : 4)],
          ),
          child: Column(children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              child: SizedBox(
                height: 72,
                width: double.infinity,
                child: Stack(fit: StackFit.expand, children: [
                  CustomPaint(painter: MapPreviewPainter(previewWorld(widget.index))),
                  if (!widget.unlocked) Container(color: const Color(0xBB000000), child: const Icon(Icons.lock, color: Pal.gold, size: 24)),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 3),
              child: Text('${widget.index + 1}. ${m.name}', maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: jp(10, color: widget.unlocked ? Pal.paper : const Color(0xFF8A8078), weight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }
}
