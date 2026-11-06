import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/quests.dart';
import '../render/quest_icons.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';

/// 20 daily, 40 weekly, 100 monthly and 500 yearly quests. Rewards are paid in Honor.
class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key});
  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  QuestPeriod _tab = QuestPeriod.daily;
  bool _hideClaimed = false;

  @override
  void initState() {
    super.initState();
    Quests.refresh(App.save);
  }

  void _claim(QuestDef q) {
    setState(() => Quests.claim(App.save, q));
    App.audio.sfx('buy');
    App.persist();
  }

  void _claimAll() {
    final got = Quests.claimAll(App.save, _tab);
    if (got > 0) {
      App.audio.sfx('buy');
      App.persist();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Pal.indigo, content: Text('+$got honor claimed', style: jp(15))));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = App.save;
    var list = Quests.of(_tab);
    if (_hideClaimed) list = [for (final q in list) if (!Quests.claimed(s, q)) q];
    final ready = Quests.claimable(s, _tab);
    return Scaffold(
      body: MenuBackdrop(
        dim: true,
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
              child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 16, runSpacing: 8, children: [
                SamuraiButton(label: 'Back', kanji: '戻', width: 170, height: 44, fontSize: 17, hotkey: LogicalKeyboardKey.escape, onTap: () => Navigator.of(context).pop()),
                Text('任務  Quests', style: jp(28, color: Pal.sakura, spacing: 2)),
                Text('Honor  ${s.honor}', style: jp(22, color: Pal.gold)),
              ]),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                children: [
                  for (final p in QuestPeriod.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${kQuestPeriodNames[p.index]}  (${kQuestCounts[p.index]})${Quests.claimable(s, p) > 0 ? '  •${Quests.claimable(s, p)}' : ''}', style: jp(14, color: _tab == p ? Pal.ink : Pal.paper, weight: FontWeight.w600)),
                        selected: _tab == p,
                        selectedColor: Pal.gold,
                        backgroundColor: Pal.inkLight,
                        onSelected: (_) => setState(() => _tab = p),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
              child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 14, runSpacing: 6, children: [
                Text('Resets in: ${Quests.remainingText(_tab)}', style: jp(14, color: Pal.sakuraPale, weight: FontWeight.w500)),
                Text('Progress is counted when a run ends.', style: jp(13, color: Pal.paper, weight: FontWeight.w400)),
                FilterChip(
                  label: Text('Hide claimed', style: jp(12, color: _hideClaimed ? Pal.ink : Pal.paper, weight: FontWeight.w600)),
                  selected: _hideClaimed,
                  selectedColor: Pal.gold,
                  backgroundColor: Pal.inkLight,
                  onSelected: (v) => setState(() => _hideClaimed = v),
                ),
                if (ready > 0) SamuraiButton(label: 'Claim all ($ready)', kanji: '受', width: 220, height: 40, fontSize: 15, onTap: _claimAll),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                itemCount: list.length,
                itemExtent: 92,
                itemBuilder: (_, i) {
                  final q = list[i];
                  final prog = Quests.progress(s, q);
                  final done = prog >= q.target;
                  final claimed = Quests.claimed(s, q);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SamuraiPanel(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(children: [
                        Opacity(opacity: claimed ? 0.55 : 1, child: QuestIcon(quest: q, size: 62, done: done)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('#${q.number}  ${q.name}', style: jp(16, color: Pal.sakuraPale), maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(q.desc, style: jp(12, color: Pal.paper, weight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            SBar(frac: q.target == 0 ? 0 : prog / q.target, color: done ? Pal.jade : Pal.sakura, width: 220, height: 10, label: Text('${fmtNum(prog)} / ${fmtNum(q.target)}', style: jp(9, color: Colors.white))),
                          ]),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 150,
                          child: claimed
                              ? Text('Claimed', textAlign: TextAlign.center, style: jp(14, color: Pal.goldDim))
                              : SamuraiButton(label: done ? '+${fmtNum(q.reward)}' : '${fmtNum(q.reward)} honor', kanji: done ? '受' : '賞', width: 150, height: 40, fontSize: 14, onTap: done ? () => _claim(q) : null),
                        ),
                      ]),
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
