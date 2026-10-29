import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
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

  @override
  Widget build(BuildContext context) {
    final s = App.save;
    Hotkeys.suspended = _listening != null; // no shortcuts while a key is being rebound
    return Scaffold(
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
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
                        SamuraiPanel(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const SectionTitle('鍵', 'Key bindings'),
                            const SizedBox(height: 6),
                            Text('Click an action, then press the new key. Mouse: aim, left button fires, right button pings allies, wheel switches weapon.', style: jp(12, color: Pal.paper, weight: FontWeight.w500)),
                            const SizedBox(height: 10),
                            for (final a in Keys.actions)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Row(children: [
                                  Expanded(child: Text(Keys.labels[a]!, style: jp(16, color: Pal.sakuraPale))),
                                  SamuraiButton(
                                    label: _listening == a ? 'Press a key…' : App.keyLabel(a),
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
