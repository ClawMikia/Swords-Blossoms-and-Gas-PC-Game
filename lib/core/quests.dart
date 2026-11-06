// Quests: 20 daily, 40 weekly, 100 monthly, 500 yearly. Pure Dart.
// Progress is added when a run ends (win or loss). Every quest has its own procedural icon (see render/quest_icons.dart).
import 'dart:math' as math;

import 'save.dart';

enum QuestPeriod { daily, weekly, monthly, yearly }

const List<String> kQuestPeriodNames = ['Daily', 'Weekly', 'Monthly', 'Yearly'];
const List<String> kQuestPeriodLetters = ['d', 'w', 'm', 'y'];
const List<int> kQuestCounts = [20, 40, 100, 500];

/// Order matters: it is also the glyph index of the icon painter.
const List<String> kQuestMetrics = ['kills', 'melee', 'burn', 'boss', 'revives', 'hordes', 'waves', 'coins', 'runs', 'panels', 'turret', 'air', 'strikes', 'wins'];

const Map<String, String> _verb = {
  'kills': 'Defeat {n} zombies',
  'melee': 'Defeat {n} zombies with melee',
  'burn': 'Burn down {n} zombies',
  'boss': 'Defeat {n} boss zombies',
  'revives': 'Revive downed allies {n} times',
  'hordes': 'Survive {n} campaign hordes',
  'waves': 'Reach {n} waves or stages in total',
  'coins': 'Collect {n} coins',
  'runs': 'Finish {n} runs',
  'panels': 'Activate {n} control panels (Panel Siege)',
  'turret': 'Get {n} turret kills (Turret Zone)',
  'air': 'Get {n} air strike kills (Air Support)',
  'strikes': 'Call in {n} air strikes (Air Support)',
  'wins': 'Win {n} missions or stages',
};

const Map<String, String> _title = {
  'kills': 'Reaper',
  'melee': 'Blade Dancer',
  'burn': 'Pyromancer',
  'boss': 'Oni Hunter',
  'revives': 'Lifeline',
  'hordes': 'Horde Breaker',
  'waves': 'Wave Rider',
  'coins': 'Coin Collector',
  'runs': 'Road Warrior',
  'panels': 'Technician',
  'turret': 'Gunner',
  'air': 'Sky Marshal',
  'strikes': 'Forward Observer',
  'wins': 'Mission Closer',
};

const List<String> _tierName = [
  'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII', 'XIII', 'XIV', 'XV', 'XVI', 'XVII', 'XVIII',
  'XIX', 'XX', 'XXI', 'XXII', 'XXIII', 'XXIV', 'XXV', 'XXVI', 'XXVII', 'XXVIII', 'XXIX', 'XXX', 'XXXI', 'XXXII', 'XXXIII', 'XXXIV', 'XXXV', 'XXXVI'
];

class QuestDef {
  final String id, name, desc, metric;
  final QuestPeriod period;
  final int target, reward, tier, number; // number: 1-based index inside its period
  const QuestDef(this.id, this.name, this.desc, this.metric, this.period, this.target, this.reward, this.tier, this.number);
  int get metricIndex => kQuestMetrics.indexOf(metric);
}

const Map<String, int> _base = {
  'kills': 60, 'melee': 25, 'burn': 20, 'boss': 1, 'revives': 3, 'hordes': 1, 'waves': 8,
  'coins': 400, 'runs': 2, 'panels': 3, 'turret': 40, 'air': 30, 'strikes': 5, 'wins': 1,
};
const Set<String> _rare = {'boss', 'hordes', 'panels', 'wins', 'revives'};

int _nice(double v) {
  if (v < 10) return math.max(1, v.round());
  final mag = math.pow(10, (math.log(v) / math.ln10).floor() - 1).toDouble();
  return ((v / mag).round() * mag).round();
}

List<QuestDef> _build() {
  final out = <QuestDef>[];
  for (var p = 0; p < 4; p++) {
    final per = QuestPeriod.values[p];
    for (var i = 0; i < kQuestCounts[p]; i++) {
      final metric = kQuestMetrics[(i + p * 3) % kQuestMetrics.length];
      final tier = i ~/ kQuestMetrics.length;
      final rare = _rare.contains(metric);
      final mult = const [1.0, 5.0, 18.0, 120.0][p] * (rare ? (p == 0 ? 1.0 : (p == 1 ? 0.6 : (p == 2 ? 0.45 : 0.28))) : 1.0);
      final g = rare ? 0.3 : 0.55;
      final target = _nice(_base[metric]! * mult * (1 + tier * g));
      final reward = const [35, 160, 650, 2600][p] + tier * const [10, 38, 95, 420][p] + (metric == 'boss' || metric == 'wins' ? const [20, 60, 150, 600][p] : 0);
      final desc = _verb[metric]!.replaceAll('{n}', _fmt(target));
      final name = '${_title[metric]} ${_tierName[tier.clamp(0, _tierName.length - 1).toInt()]}';
      out.add(QuestDef('${kQuestPeriodLetters[p]}$i', name, desc, metric, per, target, reward, tier, i + 1));
    }
  }
  return out;
}

String _fmt(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

String fmtNum(int n) => _fmt(n);

class Quests {
  static final List<QuestDef> all = _build();

  static List<QuestDef> of(QuestPeriod p) => [for (final q in all) if (q.period == p) q];

  static String periodId(QuestPeriod p, DateTime now) {
    String two(int v) => v.toString().padLeft(2, '0');
    switch (p) {
      case QuestPeriod.daily:
        return '${now.year}-${two(now.month)}-${two(now.day)}';
      case QuestPeriod.weekly:
        final mon = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
        return '${mon.year}-${two(mon.month)}-${two(mon.day)}';
      case QuestPeriod.monthly:
        return '${now.year}-${two(now.month)}';
      case QuestPeriod.yearly:
        return '${now.year}';
    }
  }

  static DateTime nextReset(QuestPeriod p, DateTime now) {
    switch (p) {
      case QuestPeriod.daily:
        return DateTime(now.year, now.month, now.day + 1);
      case QuestPeriod.weekly:
        return DateTime(now.year, now.month, now.day + (8 - now.weekday));
      case QuestPeriod.monthly:
        return DateTime(now.year, now.month + 1, 1);
      case QuestPeriod.yearly:
        return DateTime(now.year + 1, 1, 1);
    }
  }

  static String remainingText(QuestPeriod p, [DateTime? now]) {
    final n = now ?? DateTime.now();
    final d = nextReset(p, n).difference(n);
    if (d.inDays >= 2) return '${d.inDays} days left';
    if (d.inHours >= 1) return '${d.inHours} h ${d.inMinutes % 60} min left';
    return '${math.max(1, d.inMinutes)} min left';
  }

  /// Clears the progress of every period that has rolled over since it was last seen.
  static void refresh(SaveData s, [DateTime? now]) {
    final n = now ?? DateTime.now();
    for (var p = 0; p < 4; p++) {
      final per = QuestPeriod.values[p];
      final id = periodId(per, n);
      final letter = kQuestPeriodLetters[p];
      if (s.questStamp[letter] == id) continue;
      s.questProg.removeWhere((k, _) => k.startsWith(letter));
      s.questClaimed.removeWhere((k) => k.startsWith(letter));
      s.questStamp[letter] = id;
    }
  }

  /// Adds the totals of one finished run to every quest that tracks them.
  static void recordRun(SaveData s, Map<String, int> stats) {
    refresh(s);
    for (final q in all) {
      final add = stats[q.metric] ?? 0;
      if (add <= 0 || s.questClaimed.contains(q.id)) continue;
      final cur = s.questProg[q.id] ?? 0;
      s.questProg[q.id] = math.min(q.target, cur + add);
    }
  }

  static int progress(SaveData s, QuestDef q) => math.min(q.target, s.questProg[q.id] ?? 0);
  static bool complete(SaveData s, QuestDef q) => progress(s, q) >= q.target;
  static bool claimed(SaveData s, QuestDef q) => s.questClaimed.contains(q.id);
  static int claimable(SaveData s, [QuestPeriod? p]) {
    var n = 0;
    for (final q in all) {
      if (p != null && q.period != p) continue;
      if (complete(s, q) && !claimed(s, q)) n++;
    }
    return n;
  }

  static bool claim(SaveData s, QuestDef q) {
    if (!complete(s, q) || claimed(s, q)) return false;
    s.questClaimed.add(q.id);
    s.honor += q.reward;
    s.honorEarned += q.reward;
    return true;
  }

  static int claimAll(SaveData s, QuestPeriod p) {
    var total = 0;
    for (final q in of(p)) {
      if (claim(s, q)) total += q.reward;
    }
    return total;
  }
}
