import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/data.dart';
import '../core/dojo_extra.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';

/// Permanent upgrades bought with Honor earned in battle.
class DojoScreen extends StatefulWidget {
  const DojoScreen({super.key});
  @override
  State<DojoScreen> createState() => _DojoScreenState();
}

class _DojoScreenState extends State<DojoScreen> {
  String _cat = 'All';

  List<DojoDef> get _visible {
    if (_cat == 'All') return kDojoAll;
    if (_cat == 'Core') return kDojo;
    final out = <DojoDef>[];
    for (var i = 0; i < kDojoExtra.length; i++) {
      if (kDojoCategoryOf[i] == _cat) out.add(kDojoExtra[i]);
    }
    return out;
  }

  List<String> get _cats => ['All', 'Core', ...{...kDojoCategoryOf}];

  void _buy(DojoDef d) {
    final s = App.save;
    final lvl = s.dojoLevel(d.id);
    if (lvl >= d.max) return;
    final cost = d.costFor(lvl);
    if (s.honor < cost) {
      App.audio.sfx('hurt', vol: 0.6);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Pal.crimson, content: Text('Not enough honor — need $cost.', style: jp(15))));
      return;
    }
    setState(() {
      s.honor -= cost;
      s.dojo[d.id] = lvl + 1;
    });
    App.audio.sfx('buy');
    App.persist();
  }

  @override
  Widget build(BuildContext context) {
    final s = App.save;
    return Scaffold(
      body: MenuBackdrop(
        dim: true,
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
              child: Row(children: [
                SamuraiButton(label: 'Back', kanji: '戻', width: 170, height: 44, fontSize: 17, hotkey: LogicalKeyboardKey.escape, onTap: () => Navigator.of(context).pop()),
                const SizedBox(width: 18),
                Text('道場  The Dojo', style: jp(28, color: Pal.sakura, spacing: 2)),
                const Spacer(),
                Text('Honor  ${s.honor}', style: jp(22, color: Pal.gold)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Align(alignment: Alignment.centerLeft, child: Text('Honor is earned at the end of every run. Training here is permanent.  ${kDojoAll.length} trainings in total.', style: jp(14, color: Pal.sakuraPale, weight: FontWeight.w500))),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                children: [
                  for (final c in _cats)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c, style: jp(13, color: _cat == c ? Pal.ink : Pal.paper, weight: FontWeight.w600)),
                        selected: _cat == c,
                        selectedColor: Pal.gold,
                        backgroundColor: Pal.inkLight,
                        onSelected: (_) => setState(() => _cat = c),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(18),
                itemCount: _visible.length,
                itemBuilder: (_, i) {
                  final d = _visible[i];
                  final lvl = s.dojoLevel(d.id);
                  final maxed = lvl >= d.max;
                  final cost = d.costFor(lvl);
                  return Appear(
                    delayMs: i < 8 ? 80 * i : 0,
                    from: const Offset(0.1, 0),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SamuraiPanel(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(children: [
                          Container(
                            width: 58,
                            height: 58,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: Pal.crimson, borderRadius: BorderRadius.circular(6), border: Border.all(color: Pal.gold, width: 2)),
                            child: Text(d.kanji, style: jp(34, color: Pal.paper)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(d.name, style: jp(19, color: Pal.sakuraPale)),
                              Text(d.desc, style: jp(13, color: Pal.paper, weight: FontWeight.w500)),
                              const SizedBox(height: 6),
                              Row(children: [
                                for (var k = 0; k < d.max; k++)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    margin: const EdgeInsets.only(right: 4),
                                    width: 16,
                                    height: 8,
                                    decoration: BoxDecoration(color: k < lvl ? Pal.sakura : const Color(0xFF3A2A30), borderRadius: BorderRadius.circular(4)),
                                  ),
                                const SizedBox(width: 8),
                                Text('Lv $lvl / ${d.max}', style: jp(12, color: Pal.gold, weight: FontWeight.w600)),
                              ]),
                            ]),
                          ),
                          SamuraiButton(
                            label: maxed ? 'Mastered' : 'Train  $cost',
                            kanji: maxed ? '極' : '修',
                            width: 230,
                            height: 46,
                            fontSize: 16,
                            hotkey: i < 10 ? const [LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit2, LogicalKeyboardKey.digit3, LogicalKeyboardKey.digit4, LogicalKeyboardKey.digit5, LogicalKeyboardKey.digit6, LogicalKeyboardKey.digit7, LogicalKeyboardKey.digit8, LogicalKeyboardKey.digit9, LogicalKeyboardKey.digit0][i] : null,
                            onTap: maxed ? null : () => _buy(d),
                          ),
                        ]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
