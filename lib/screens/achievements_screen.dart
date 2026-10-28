import 'package:flutter/material.dart';

import '../app.dart';
import '../core/data.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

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
                SamuraiButton(label: 'Back', kanji: '戻', width: 140, height: 44, fontSize: 17, onTap: () => Navigator.of(context).pop()),
                const SizedBox(width: 18),
                Text('功績  Achievements', style: jp(28, color: Pal.sakura, spacing: 2)),
                const Spacer(),
                Text('${s.ach.length} / ${kAchievements.length}', style: jp(22, color: Pal.gold)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Runs ${s.runs}   ·   Zombies defeated ${s.totalKills}   ·   Best wave ${s.bestWaveAll}   ·   Maps unlocked ${s.unlockedMaps}/25', style: jp(14, color: Pal.sakuraPale, weight: FontWeight.w500)),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Wrap(spacing: 12, runSpacing: 12, children: [
                  for (var i = 0; i < kAchievements.length; i++)
                    Appear(
                      delayMs: 50 * i,
                      child: _AchCard(def: kAchievements[i], done: s.ach.contains(kAchievements[i].id)),
                    ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _AchCard extends StatelessWidget {
  final AchDef def;
  final bool done;
  const _AchCard({required this.def, required this.done});
  @override
  Widget build(BuildContext context) {
    return SamuraiPanel(
      width: 300,
      tint: done ? const Color(0xFF3A1A24) : null,
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: done ? [Pal.gold, Pal.crimson] : const [Color(0xFF3A3238), Color(0xFF1B1016)]),
            border: Border.all(color: done ? Pal.sakura : Pal.goldDim, width: 2),
            boxShadow: done ? [BoxShadow(color: Pal.sakura.withValues(alpha: 0.5), blurRadius: 14)] : null,
          ),
          child: Text(def.kanji, style: jp(28, color: done ? Colors.white : const Color(0xFF6A5A60))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(def.name, style: jp(16, color: done ? Pal.sakura : const Color(0xFF9A8A90))),
            Text(def.desc, style: jp(12, color: done ? Pal.paper : const Color(0xFF7A6A70), weight: FontWeight.w500)),
          ]),
        ),
        if (done) const Icon(Icons.check_circle, color: Pal.jade, size: 20),
      ]),
    );
  }
}
