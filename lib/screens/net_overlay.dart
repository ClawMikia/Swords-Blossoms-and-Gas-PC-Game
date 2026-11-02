import 'package:flutter/material.dart';

import '../core/city_game.dart';
import '../ui/kit.dart';

class RosterEntry {
  final String name;
  final double frac; // 0..1 health, negative = not shown
  final bool down;
  final String extra;
  const RosterEntry(this.name, this.frac, this.down, {this.extra = ''});
}

/// Small strip with every human player (and a match timer in the city), always visible during a multiplayer game.
class NetRoster extends StatelessWidget {
  final List<RosterEntry> entries;
  final String? timer;
  const NetRoster({super.key, required this.entries, this.timer});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(spacing: 6, runSpacing: 4, alignment: WrapAlignment.center, children: [
            if (timer != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xCC000000), borderRadius: BorderRadius.circular(6), border: Border.all(color: Pal.gold, width: 1.2)),
                child: Text(timer!, style: jp(14, color: Pal.gold)),
              ),
            for (final e in entries)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xAA000000), borderRadius: BorderRadius.circular(6), border: Border.all(color: e.down ? Pal.crimsonBright : Pal.goldDim, width: 1)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(e.name, style: jp(12, color: e.down ? Pal.crimsonBright : Pal.paper)),
                  if (e.frac >= 0) ...[
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 46,
                      height: 6,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(value: e.down ? 0 : e.frac.clamp(0.0, 1.0), backgroundColor: const Color(0xFF3A2A30), color: e.frac > 0.35 ? Pal.jade : Pal.crimsonBright),
                      ),
                    ),
                  ],
                  if (e.extra.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(e.extra, style: jp(12, color: Pal.gold)),
                  ],
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Full-screen message with optional scoreboard and buttons (used by guests while the host is busy, and for results).
class NetModal extends StatelessWidget {
  final String title, body;
  final List<PvpRow>? board;
  final List<Widget> actions;
  const NetModal({super.key, required this.title, required this.body, this.board, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: const Color(0xB0000000),
        alignment: Alignment.center,
        child: SamuraiPanel(
          width: 460,
          padding: const EdgeInsets.all(22),
          child: SizedBox(
            width: double.infinity,
            child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: [
            Text(title, textAlign: TextAlign.center, style: jp(26, color: Pal.gold)),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: Text(body, textAlign: TextAlign.center, style: jp(15, color: Pal.sakuraPale, weight: FontWeight.w500))),
            if (board != null && board!.isNotEmpty) ...[
              const SizedBox(height: 14),
              for (var i = 0; i < board!.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    SizedBox(width: 26, child: Text('${i + 1}.', style: jp(15, color: Pal.gold))),
                    Expanded(child: Text(board![i].name + (board![i].me ? '  (you)' : ''), style: jp(15, color: board![i].me ? Pal.jade : Pal.paper))),
                    Text('${board![i].frags} frags', style: jp(14, color: Pal.gold)),
                    const SizedBox(width: 10),
                    Text('${board![i].deaths} deaths', style: jp(13, color: Pal.sakura, weight: FontWeight.w500)),
                  ]),
                ),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 18),
              Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.center, children: actions),
            ],
          ]),
          ),
        ),
      ),
    );
  }
}
