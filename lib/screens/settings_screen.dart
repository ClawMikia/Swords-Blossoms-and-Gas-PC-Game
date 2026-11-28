import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/gfx.dart';
import '../core/save_backup.dart';
import '../platform/backup_io.dart';
import '../platform/display.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';
import 'gfx_benchmark.dart';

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

  bool _busy = false;
  String? _status;
  Color _statusColor = Pal.paper;

  void _setStatus(String msg, Color color) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = msg;
      _statusColor = color;
    });
  }

  Future<void> _exportBackup() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final where = await BackupIO.exportBackup();
      if (where == null) {
        _setStatus('Export cancelled.', Pal.paper);
      } else {
        _setStatus('Backup saved: $where', Pal.jade);
      }
    } catch (e) {
      _setStatus('Export failed: $e', Pal.crimsonBright);
    }
  }

  Future<void> _importBackup() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    BackupInfo? info;
    try {
      info = await BackupIO.pickBackup();
    } on BackupException catch (e) {
      _setStatus(e.message, Pal.crimsonBright);
      return;
    } catch (e) {
      _setStatus('Import failed: $e', Pal.crimsonBright);
      return;
    }
    if (!mounted) return;
    if (info == null) {
      _setStatus('Import cancelled.', Pal.paper);
      return;
    }
    setState(() => _busy = false);
    final mode = await _askImportMode(info);
    if (mode == null) {
      _setStatus('Import cancelled.', Pal.paper);
      return;
    }
    try {
      BackupIO.apply(info, mode);
      _setStatus(mode == ImportMode.merge ? 'Backup merged into your current progress.' : 'Backup restored. Your progress was replaced.', Pal.jade);
    } catch (e) {
      _setStatus('Import failed: $e', Pal.crimsonBright);
    }
  }

  Future<ImportMode?> _askImportMode(BackupInfo info) async {
    final d = info.data;
    final when = info.created == null ? 'unknown date' : info.created!.toLocal().toString().substring(0, 16);
    final from = info.device == 'android' ? 'Android' : 'Desktop';
    Hotkeys.suspended = true;
    final r = await showDialog<ImportMode>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SamuraiPanel(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle('入', 'Import backup'),
                const SizedBox(height: 8),
                Text('From: $from  ·  saved $when  ·  game v${info.gameVersion}', style: jp(13, color: Pal.goldDim, weight: FontWeight.w500)),
                const SizedBox(height: 6),
                Text('Honor ${d.honor}  ·  Runs ${d.runs}  ·  Kills ${d.totalKills}  ·  Best wave ${d.bestWaveAll}', style: jp(15, color: Pal.sakuraPale)),
                const SizedBox(height: 12),
                Text('Replace: this device gets exactly the progress in the backup (your current progress is overwritten).', style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text('Merge: keeps the best of both saves (highest counters, waves, stages, dojo levels, unlocks).', style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text('A safety copy of your current save is kept as save.json.bak.', style: jp(12, color: Pal.goldDim, weight: FontWeight.w500)),
                const SizedBox(height: 14),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  SamuraiButton(label: 'Replace', kanji: '替', width: 170, height: 42, fontSize: 16, primary: true, onTap: () => Navigator.of(ctx).pop(ImportMode.replace)),
                  SamuraiButton(label: 'Merge', kanji: '合', width: 170, height: 42, fontSize: 16, onTap: () => Navigator.of(ctx).pop(ImportMode.merge)),
                  SamuraiButton(label: 'Cancel', kanji: '戻', width: 170, height: 42, fontSize: 16, onTap: () => Navigator.of(ctx).pop()),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
    Hotkeys.suspended = false;
    return r;
  }

  Widget _graphicsPanel() {
    final cur = Gfx.preset; // 0 = Auto-detect, 1..4 = Low..Ultra
    final shown = Gfx.p;
    final measured = Gfx.benchmarkTier;
    Widget choice(int v, String label, String kanji) => SamuraiButton(
          label: label,
          kanji: kanji,
          width: 190,
          height: 42,
          fontSize: 16,
          primary: cur == v,
          onTap: () => setState(() {
            Gfx.setPreset(v);
            App.persist();
          }),
        );
    return SamuraiPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('映', 'Graphics'),
        const SizedBox(height: 8),
        Text(
          'Pick a preset for your hardware. It changes frame cap, render resolution, particles, falling petals, glows, '
          'flashlight darkness, minimap refresh and ground caching. Changes apply at once; falling petals are re-created when a new game starts.',
          style: jp(13, color: Pal.paper, weight: FontWeight.w500),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          choice(0, 'Auto-detect', '自'),
          choice(1, 'Low', '低'),
          choice(2, 'Medium', '中'),
          choice(3, 'High', '高'),
          choice(4, 'Ultra', '極'),
        ]),
        const SizedBox(height: 10),
        Text(
          cur == 0
              ? 'Auto-detect is using: ${shown.name}${measured == null ? ' (estimate until the benchmark has run)' : ' (benchmark result)'}'
              : 'Selected: ${shown.name}',
          style: jp(14, color: Pal.gold),
        ),
        const SizedBox(height: 4),
        Text(shown.blurb, style: jp(12, color: Pal.paper, weight: FontWeight.w500)),
        const SizedBox(height: 10),
        SamuraiButton(
          label: 'Run benchmark again',
          kanji: '測',
          width: 320,
          height: 40,
          fontSize: 15,
          onTap: () async {
            await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const GfxBenchmarkScreen()));
            if (mounted) setState(() {});
          },
        ),
      ]),
    );
  }

  Widget _autoSwitch(String label, String kanji, bool on, String help, void Function(bool) set) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SamuraiButton(
        label: '$label: ${on ? 'ON' : 'OFF'}',
        kanji: kanji,
        width: 460,
        height: 42,
        fontSize: 15,
        primary: on,
        onTap: () => setState(() {
          set(!on);
          App.persist();
        }),
      ),
      const SizedBox(height: 2),
      Text(help, style: jp(11, color: Pal.goldDim, weight: FontWeight.w500)),
      const SizedBox(height: 10),
    ]);
  }

  Widget _autoPanel() {
    final s = App.save;
    return SamuraiPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('自', 'Automation'),
        const SizedBox(height: 8),
        Text('Three separate switches. They apply in every game mode and are saved on this device.', style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
        const SizedBox(height: 10),
        _autoSwitch('Random blessing', '祝', s.autoBlessing, 'On level-up the game picks one of the three offered blessings at random, so the choice screen never opens.', (v) => s.autoBlessing = v),
        _autoSwitch('Random weapon replace', '替', s.autoWeaponSwap, 'When all weapon slots are full and you pick up a weapon crate, a random weapon (never the one in your hands) is replaced instead of asking you.', (v) => s.autoWeaponSwap = v),
        _autoSwitch('Random supplies', '品', s.autoSupplies, 'When the supply shop opens, random affordable supplies are bought until your coins run out. Weapons are never bought automatically.', (v) => s.autoSupplies = v),
      ]),
    );
  }

  Widget _backupPanel() {
    return SamuraiPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('保', 'Backup save'),
        const SizedBox(height: 8),
        Text(
          'Export your whole save (progress, upgrades, quests, unlocks and settings) to a .sbgsave file, and import it on this or another device. '
          'The same file works on Windows and Android in both directions.',
          style: jp(13, color: Pal.paper, weight: FontWeight.w500),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          SamuraiButton(label: 'Export backup', kanji: '出', width: 250, height: 44, fontSize: 16, primary: true, onTap: _busy ? null : _exportBackup),
          SamuraiButton(label: 'Import backup', kanji: '入', width: 250, height: 44, fontSize: 16, onTap: _busy ? null : _importBackup),
        ]),
        if (_status != null) ...[
          const SizedBox(height: 10),
          Text(_status!, style: jp(13, color: _statusColor, weight: FontWeight.w600)),
        ],
      ]),
    );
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
                        _graphicsPanel(),
                        const SizedBox(height: 16),
                        _autoPanel(),
                        const SizedBox(height: 16),
                        _backupPanel(),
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
