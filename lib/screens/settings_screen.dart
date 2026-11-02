import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../platform/display.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _listening;
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    Hotkeys.suspended = false;
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (_listening == null || e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    setState(() {
      if (k != LogicalKeyboardKey.escape || _listening == 'pause') {
        App.save.keys[_listening!] = k.keyId;
        App.persist();
      }
      _listening = null;
    });
    App.audio.sfx('click');
    return KeyEventResult.handled;
  }

  Widget _displayPanel() {
    final s = App.save;
    if (!Display.supported) {
      return SamuraiPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionTitle('画', 'Display'),
          const SizedBox(height: 8),
          Text('Fullscreen, window size and mouse lock are available on Windows.', style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
        ]),
      );
    }
    final list = Display.availableResolutions();
    return SamuraiPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('画', 'Display'),
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 10, children: [
          SamuraiButton(
            label: 'Fullscreen',
            kanji: '全',
            width: 220,
            height: 42,
            fontSize: 16,
            primary: Display.fullscreen,
            hint: 'F11',
            onTap: () => setState(() {
              Display.setFullscreen(true);
              s.fullscreen = true;
              App.persist();
            }),
          ),
          SamuraiButton(
            label: 'Windowed',
            kanji: '窓',
            width: 220,
            height: 42,
            fontSize: 16,
            primary: !Display.fullscreen,
            onTap: () => setState(() {
              Display.setFullscreen(false);
              s.fullscreen = false;
              if (s.resW > 0) Display.setWindowed(s.resW, s.resH);
              App.persist();
            }),
          ),
        ]),
        const SizedBox(height: 12),
        Text('Window resolution (client area, pixels). Fullscreen uses your desktop resolution.', style: jp(12, color: Pal.paper, weight: FontWeight.w500)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in list)
            SamuraiButton(
              label: '${r.$1} x ${r.$2}',
              width: 170,
              height: 38,
              fontSize: 14,
              primary: !Display.fullscreen && s.resW == r.$1 && s.resH == r.$2,
              onTap: () => setState(() => Display.chooseResolution(r.$1, r.$2)),
            ),
        ]),
        const SizedBox(height: 12),
        SamuraiButton(
          label: s.lockCursor ? 'Keep mouse in the window: ON' : 'Keep mouse in the window: OFF',
          kanji: '鼠',
          width: 400,
          height: 40,
          fontSize: 15,
          primary: s.lockCursor,
          onTap: () => setState(() {
            s.lockCursor = !s.lockCursor;
            App.persist();
          }),
        ),
        const SizedBox(height: 4),
        Text('With two or more monitors the pointer stays inside the game while it is focused. The title bar stays reachable.', style: jp(11, color: Pal.goldDim, weight: FontWeight.w500)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = App.save;
    Hotkeys.suspended = !Platform.isAndroid &&
        _listening != null; // no shortcuts while a key is being rebound
    return Scaffold(
      body: Focus(
        focusNode: _focus,
        autofocus: !Platform.isAndroid,
        canRequestFocus: !Platform.isAndroid,
        onKeyEvent: Platform.isAndroid ? null : _onKey,
        child: MenuBackdrop(
          dim: true,
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                child: Row(children: [
                  SamuraiButton(
                      label: 'Back',
                      kanji: '戻',
                      width: 170,
                      height: 44,
                      fontSize: 17,
                      hotkey: LogicalKeyboardKey.escape,
                      onTap: () {
                        App.persist();
                        Navigator.of(context).pop();
                      }),
                  const SizedBox(width: 18),
                  Text('設定  Settings', style: jp(28, color: Pal.sakura, spacing: 2)),
                  const SizedBox(width: 14),
                  Flexible(child: Text('S.A.O (鞘.桜.汚)  ·  Swords, Blossoms, and Gas', style: jp(12, color: Pal.goldDim, weight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(children: [
                        SamuraiPanel(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const SectionTitle('音', 'Sound'),
                            const SizedBox(height: 8),
                            VolumeSliders(onChanged: () => setState(() {})),
                          ]),
                        ),
                        const SizedBox(height: 16),
                        if (!Platform.isAndroid) ...[
                          _displayPanel(),
                          const SizedBox(height: 16),
                          SamuraiPanel(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SectionTitle('鍵', 'Key bindings'),
                                  const SizedBox(height: 6),
                                  Text(
                                      'Click an action, then press the new key. Mouse: aim, left button fires, right button pings allies, wheel switches weapon.',
                                      style: jp(12,
                                          color: Pal.paper,
                                          weight: FontWeight.w500)),
                                  const SizedBox(height: 10),
                                  for (final a in Keys.actions)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 3),
                                      child: Row(children: [
                                        Expanded(
                                            child: Text(Keys.labels[a]!,
                                                style: jp(16,
                                                    color: Pal.sakuraPale))),
                                        SamuraiButton(
                                          label: _listening == a
                                              ? 'Press a key…'
                                              : App.keyLabel(a),
                                          width: 200,
                                          height: 38,
                                          fontSize: 15,
                                          primary: _listening == a,
                                          onTap: () => setState(() {
                                            _listening = a;
                                            _focus.requestFocus();
                                          }),
                                        ),
                                      ]),
                                    ),
                                  const SizedBox(height: 10),
                                  SamuraiButton(
                                    label: 'Reset to defaults',
                                    kanji: '初',
                                    width: 300,
                                    height: 42,
                                    fontSize: 16,
                                    hotkey: LogicalKeyboardKey.keyR,
                                    onTap: () => setState(() {
                                      s.keys = Keys.defaults();
                                      App.persist();
                                    }),
                                  ),
                                ]),
                          ),
                        ] else
                          SamuraiPanel(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SectionTitle('操', 'Touch controls'),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Move with the left joystick. Aim and attack with the right joystick. Use the action buttons for dash, strike, reload, revive, map and pause.',
                                    style: jp(14,
                                        color: Pal.paper,
                                        weight: FontWeight.w500),
                                  ),
                                ]),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Sound / music sliders, reused by the pause menu.
class VolumeSliders extends StatelessWidget {
  final VoidCallback onChanged;
  const VolumeSliders({super.key, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final s = App.save;
    Widget row(String label, double v, void Function(double) set, {VoidCallback? end}) => Row(children: [
          SizedBox(width: 130, child: Text(label, style: jp(16, color: Pal.sakuraPale))),
          Expanded(child: Slider(value: v, onChanged: set, onChangeEnd: (_) => end?.call())),
          SizedBox(width: 44, child: Text('${(v * 100).round()}%', style: jp(14, color: Pal.gold))),
        ]);
    return Column(children: [
      row('Sound effects', s.sfxVol, (v) {
        s.sfxVol = v;
        App.audio.setVolumes(sfx: v);
        onChanged();
      }, end: () {
        App.audio.sfx('coin');
        App.persist();
      }),
      row('Music', s.musicVol, (v) {
        s.musicVol = v;
        App.audio.setVolumes(music: v);
        onChanged();
      }, end: App.persist),
    ]);
  }
}
