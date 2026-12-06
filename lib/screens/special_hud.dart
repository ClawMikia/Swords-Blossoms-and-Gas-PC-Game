import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../core/castle_data.dart';
import '../core/data.dart';
import '../core/game.dart';
import '../core/special_data.dart';
import '../core/special2_data.dart';
import '../ui/kit.dart';

/// Overlay of the Special Ops modes (messages, alarm, flash, compass, turret heat, air strike panel).
class SpecialHud extends StatelessWidget {
  final Game g;
  final Size screen;
  final double zoom;
  const SpecialHud({super.key, required this.g, required this.screen, required this.zoom});

  @override
  Widget build(BuildContext context) {
    final s = g.sp;
    if (s == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: Stack(children: [
        if (s.alarmT > 0)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [Colors.transparent, Color.fromRGBO(255, 40, 40, 0.10 + 0.14 * (0.5 + 0.5 * math.sin(g.clock * 8)))],
                  stops: const [0.55, 1.0],
                ),
              ),
            ),
          ),
        if (s.flashT > 0) Positioned.fill(child: ColoredBox(color: Color.fromRGBO(255, 255, 255, (s.flashT * 1.6).clamp(0.0, 0.8)))),
        if (s.msgT > 0 && s.msg.isNotEmpty)
          Positioned(
            top: 104,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                decoration: BoxDecoration(color: const Color(0xCC120A10), borderRadius: BorderRadius.circular(8), border: Border.all(color: s.msg.contains('DANGER') || s.msg.contains('ALARM') ? const Color(0xFFFF5A5A) : Pal.goldDim)),
                child: Text(s.msg, style: jp(16, color: s.msg.contains('DANGER') || s.msg.contains('ALARM') ? const Color(0xFFFF8A8A) : Pal.sakuraPale, weight: FontWeight.w600)),
              ),
            ),
          ),
        if (s.kind == 0 || s.kind == 3 || s.kind == 6 || s.kind == 7) _compass(s),
        if (s.kind == 3) Positioned(bottom: 76, left: 0, right: 0, child: Center(child: _shieldPanel(s))),
        if (s.kind == 5 || s.kind == 6) Positioned(bottom: 76, left: 0, right: 0, child: Center(child: _machinePanel(s))),
        if (s.kind == 7) Positioned(bottom: 76, left: 0, right: 0, child: Center(child: _tankGuardPanel(s))),
        if (s.kind == 9) Positioned(bottom: 76, left: 0, right: 0, child: Center(child: _castlePanel(s))),
        if (s.kind == 9 && s.suitMode) Positioned(bottom: 156, left: 0, right: 0, child: Center(child: _machinePanel(s))),
        if (s.kind == 1) Positioned(bottom: 76, left: 0, right: 0, child: Center(child: _turretPanel(s))),
        if (s.kind == 2) Positioned(bottom: 76, left: 0, right: 0, child: Center(child: _airPanel(s))),
      ]),
    );
  }

  // ───────── Panel Siege: arrow towards the nearest goal ─────────
  Widget _compass(SpecialState s) {
    double? tx, ty;
    final etk = s.kind == 7 ? escortTankOf(g) : null;
    if (etk != null && !etk.downed && (etk.x - g.player.x) * (etk.x - g.player.x) + (etk.y - g.player.y) * (etk.y - g.player.y) > 700 * 700) {
      tx = etk.x; // the tank is far behind: point to it first
      ty = etk.y;
    } else if (s.finalOpen) {
      tx = g.world.goalX;
      ty = g.world.goalY;
    } else {
      var best = 1e18;
      for (final p in s.panels) {
        if (p.on) continue;
        final d = (p.x - g.player.x) * (p.x - g.player.x) + (p.y - g.player.y) * (p.y - g.player.y);
        if (d < best) {
          best = d;
          tx = p.x;
          ty = p.y;
        }
      }
    }
    if (tx == null || ty == null) return const SizedBox.shrink();
    final dx = tx - g.player.x, dy = ty - g.player.y;
    final dist = math.sqrt(dx * dx + dy * dy);
    final onScreen = dx.abs() * zoom < screen.width / 2 - 40 && dy.abs() * zoom < screen.height / 2 - 40;
    if (onScreen && dist < 500) return const SizedBox.shrink();
    final ang = math.atan2(dy, dx);
    final cx = screen.width / 2 + math.cos(ang) * math.min(150.0, screen.height * 0.26);
    final cy = screen.height / 2 + math.sin(ang) * math.min(150.0, screen.height * 0.26);
    final col = s.finalOpen ? const Color(0xFF9CFFB0) : const Color(0xFFFFE08A);
    return Positioned(
      left: cx - 32,
      top: cy - 22,
      child: SizedBox(
        width: 64,
        height: 44,
        child: Column(children: [
          Transform.rotate(angle: ang, child: Icon(Icons.arrow_forward, color: col, size: 26)),
          Text('${(dist / 10).round()} m', style: jp(12, color: col, shadows: const [Shadow(color: Colors.black, blurRadius: 4)])),
        ]),
      ),
    );
  }

  // ───────── Riot Wall ─────────
  Widget _shieldPanel(SpecialState s) {
    final sd = kShields[s.loadout.clamp(0, kShields.length - 1).toInt()];
    final broken = s.shieldBroken > 0;
    final frac = s.shieldMax <= 0 ? 0.0 : (s.shieldHp / s.shieldMax).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xCC120A10), borderRadius: BorderRadius.circular(8), border: Border.all(color: broken ? const Color(0xFFFF4A4A) : Pal.goldDim)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${sd.kanji}  ${sd.name}', style: jp(13, color: broken ? const Color(0xFFFF8A8A) : Pal.sakuraPale, shadows: const [])),
        const SizedBox(height: 3),
        SBar(frac: broken ? 0 : frac, color: broken ? const Color(0xFFFF2A2A) : (frac < 0.3 ? const Color(0xFFFF9A3A) : const Color(0xFF6AC8FF)), width: 220, height: 10),
        Text(broken ? 'SHIELD BROKEN  ${s.shieldBroken.toStringAsFixed(1)} s' : 'Hold right mouse to raise  ·  it only covers the front', style: jp(10, color: Pal.sakuraPale, weight: FontWeight.w500, shadows: const [])),
      ]),
    );
  }

  // ───────── Iron Escort ─────────
  // ───────── Castle Defense ─────────
  Widget _castlePanel(SpecialState s) {
    final cd = kCastles[s.castleIdx];
    final c = castleOf(g);
    final frac = c == null || c.maxHp <= 0 ? 0.0 : math.max(0.0, math.min(1.0, c.hp / c.maxHp));
    final waveTxt = s.castleType == 0 ? 'Wave ${g.wave} / $kCastleWaves' : 'Wave ${g.wave}  ·  endless';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xCC120A10), borderRadius: BorderRadius.circular(8), border: Border.all(color: Pal.goldDim)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${cd.kanji}  ${cd.name}', style: jp(13, color: Pal.sakuraPale, shadows: const [])),
        const SizedBox(height: 3),
        SBar(frac: frac, color: frac < 0.3 ? const Color(0xFFFF4A4A) : Pal.jade, width: 300, height: 10, label: Text(c == null ? '' : '${c.hp.round()} / ${c.maxHp.round()}', style: jp(9, color: Colors.white, shadows: const []))),
        Text('$waveTxt  ·  ${s.turrets.length} towers  ·  walls -${(s.castleDmgRed * 100).round()}% damage', style: jp(10, color: Pal.sakuraPale, weight: FontWeight.w500, shadows: const [])),
      ]),
    );
  }

  Widget _tankGuardPanel(SpecialState s) {
    final tk = escortTankOf(g);
    final td = kTanks[s.loadout.clamp(0, kTanks.length - 1).toInt()];
    final frac = tk == null || tk.maxHp <= 0 ? 0.0 : (tk.hp / tk.maxHp).clamp(0.0, 1.0);
    final near = tk == null ? 0.0 : math.sqrt((tk.x - g.player.x) * (tk.x - g.player.x) + (tk.y - g.player.y) * (tk.y - g.player.y));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xCC120A10), borderRadius: BorderRadius.circular(8), border: Border.all(color: Pal.goldDim)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${td.kanji}  ${td.name}', style: jp(13, color: Pal.sakuraPale, shadows: const [])),
        const SizedBox(height: 3),
        SBar(frac: frac, color: frac < 0.3 ? const Color(0xFFFF4A4A) : Pal.jade, width: 260, height: 10, label: Text(tk == null ? '' : '${tk.hp.round()} / ${tk.maxHp.round()}', style: jp(9, color: Colors.white, shadows: const []))),
        Text(near > 900 ? 'The tank waits for you. Go back to it!' : 'Keep the zombies off the tank. It rolls while you are near.', style: jp(10, color: near > 900 ? const Color(0xFFFF8A8A) : Pal.sakuraPale, weight: FontWeight.w500, shadows: const [])),
      ]),
    );
  }

  // ───────── Mech Rampage / Tank Escort ─────────
  Widget _machinePanel(SpecialState s) {
    final isTank = s.kind == 6;
    final name = isTank ? kTanks[tankIndexFor(g, g.player)].name : kSuits[suitIndexFor(g, g.player)].name;
    final kanji = isTank ? kTanks[tankIndexFor(g, g.player)].kanji : kSuits[suitIndexFor(g, g.player)].kanji;
    final p = g.player;
    final frac = p.maxHp <= 0 ? 0.0 : (p.hp / p.maxHp).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xCC120A10), borderRadius: BorderRadius.circular(8), border: Border.all(color: Pal.goldDim)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$kanji  $name', style: jp(13, color: Pal.sakuraPale, shadows: const [])),
        const SizedBox(height: 3),
        SBar(frac: frac, color: frac < 0.3 ? const Color(0xFFFF4A4A) : Pal.jade, width: 240, height: 10, label: Text('${p.hp.round()} / ${p.maxHp.round()}', style: jp(9, color: Colors.white, shadows: const []))),
        Text(isTank ? 'Machine guns and cannon fire by themselves. Click: manual cannon.' : 'Your weapon never runs dry.', style: jp(10, color: Pal.sakuraPale, weight: FontWeight.w500, shadows: const [])),
      ]),
    );
  }

  // ───────── Turret Zone ─────────
  Widget _turretPanel(SpecialState s) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xAA120A10), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final t in s.turrets)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: SizedBox(
              width: 74,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${t.side < 0 ? 'W' : 'E'} ${t.def.kanji}', style: jp(11, color: t.over ? const Color(0xFFFF6A5A) : Pal.sakuraPale, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                SBar(frac: (t.heat / 100).clamp(0.0, 1.0), color: t.over ? const Color(0xFFFF2A2A) : (t.heat > 70 ? const Color(0xFFFF9A3A) : const Color(0xFFFFE08A)), width: 70, height: 8),
                Text(t.over ? 'OVERHEAT' : 'READY', style: jp(9, color: t.over ? const Color(0xFFFF6A5A) : Pal.jade, weight: FontWeight.w600, shadows: const [])),
              ]),
            ),
          ),
      ]),
    );
  }

  // ───────── Air Support ─────────
  Widget _airPanel(SpecialState s) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xCC120A10), borderRadius: BorderRadius.circular(8), border: Border.all(color: Pal.goldDim)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < kStrikes.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _strikeChip(s, i),
            ),
        ]),
        const SizedBox(height: 4),
        Text(
          s.airCpu
              ? 'CPU pilot  ·  ${kDoctrineNames[s.doctrine]}   —   ${App.keyLabel('support')}: call   ${App.keyLabel('supportNext')}: strike   ${App.keyLabel('supportDoc')}: doctrine'
              : 'You are the pilot  —  ${App.keyLabel('support')}: call at your aim   ${App.keyLabel('supportNext')}: next strike   ·   red ring = danger close',
          style: jp(11, color: Pal.sakuraPale, weight: FontWeight.w500, shadows: const []),
        ),
      ]),
    );
  }

  Widget _strikeChip(SpecialState s, int i) {
    final d = kStrikes[i];
    final cd = s.cd[i];
    final sel = s.sel == i;
    final ready = cd <= 0;
    final frac = ready ? 1.0 : (1 - cd / (d.cooldown * g.airCdMul)).clamp(0.0, 1.0);
    return Container(
      width: 104,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: sel ? Pal.crimson : Pal.inkLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: sel ? Pal.gold : Pal.goldDim, width: sel ? 2.2 : 1),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${d.kanji}  ${i + 1}', style: jp(12, color: ready ? Pal.paper : const Color(0xFF8A7A80), shadows: const [])),
        Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: jp(9.5, color: ready ? Pal.sakuraPale : const Color(0xFF8A7A80), weight: FontWeight.w500, shadows: const [])),
        const SizedBox(height: 2),
        SBar(frac: frac, color: ready ? Pal.jade : Pal.sakura, width: 90, height: 7),
        Text(ready ? 'READY' : '${cd.ceil()} s', style: jp(9, color: ready ? Pal.jade : Pal.sakura, shadows: const [])),
      ]),
    );
  }
}

/// Top-centre bar of Panel Siege (the endless modes use the normal wave bar).
class SiegeBar extends StatelessWidget {
  final Game g;
  const SiegeBar({super.key, required this.g});
  @override
  Widget build(BuildContext context) {
    final s = g.sp!;
    final total = s.panels.length, n = s.activated;
    final alarm = s.alarmT > 0;
    return SamuraiPanel(
      corners: false,
      tint: alarm ? const Color(0xFF4A1020) : null,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${g.world.map.kanji}  ${g.world.map.name}  ·  ${kDiffs[g.cfg.diff].name}', style: jp(12, color: Pal.goldDim, weight: FontWeight.w600)),
        Text(
          s.finalOpen ? '脱出  REACH THE FINAL POINT' : '制御盤  PANELS  $n / $total',
          style: jp(18, color: alarm ? const Color(0xFFFF8A8A) : (s.finalOpen ? Pal.jade : Pal.sakura), spacing: 1),
        ),
        const SizedBox(height: 3),
        SBar(
            frac: total == 0 ? 0 : (s.finalOpen ? math.min(1.0, s.finalHold / 6) : n / total),
            color: s.finalOpen ? Pal.jade : (alarm ? Pal.crimsonBright : Pal.sakura),
            width: 300,
            height: 12,
            label: Text(s.finalOpen ? 'Hold the point  ${s.finalHold.toStringAsFixed(1)} s' : 'Horde size  ${g.zombies.length} / ${s.crowd}', style: jp(10, color: Colors.white))),
      ]),
    );
  }
}

/// Result card of the Special Ops modes (win and loss).
class SpecialResult extends StatelessWidget {
  final Game g;
  final VoidCallback retry, quit;
  const SpecialResult({super.key, required this.g, required this.retry, required this.quit});

  Widget _row(String l, String v, {bool hi = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Text(l, style: jp(16, color: Pal.paper, weight: FontWeight.w500)),
          const Spacer(),
          Text(v, style: jp(19, color: hi ? Pal.gold : Pal.sakuraPale)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = g.sp!;
    final sum = g.summary;
    final win = g.phase == Phase.victory;
    final md = kSpecialModes[g.cfg.special];
    String fmtTime(double t) => '${(t ~/ 60)}:${(t % 60).floor().toString().padLeft(2, '0')}';
    return Container(
      color: const Color(0xAA000000),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        child: SizedBox(
          width: 580,
          child: SamuraiPanel(
            padding: const EdgeInsets.all(24),
            tint: win ? const Color(0xFF123A24) : const Color(0xFF3A1020),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(win ? '任務完了' : '敗北', style: jp(72, color: win ? Pal.jade : const Color(0xFFFF5A5A), spacing: 8)),
              Text(win ? 'Mission accomplished' : 'The blossoms fall…', style: jp(22, color: Pal.sakura)),
              Text('${md.kanji}  ${md.name}  ·  ${g.world.map.name}', style: jp(14, color: Pal.goldDim, weight: FontWeight.w600)),
              const SizedBox(height: 14),
              if (s.kind == 0)
                _row('Panels activated', '${s.activated} / ${s.panels.length}')
              else if (s.kind == 3 || s.kind == 6 || s.kind == 7)
                _row('Distance covered', '${sum?.wave ?? (s.progress * 100).round()} %')
              else if (s.kind == 4)
                _row('Vehicle', '${s.vHp.round()} / ${s.vMax.round()}')
              else
                _row('Wave reached', '${sum?.wave ?? g.wave}'),
              _row('Time', fmtTime(s.t)),
              _row('Zombies defeated', '${sum?.kills ?? g.kills}'),
              if (s.kind == 1) _row('Turret kills', '${s.turretKills}'),
              if (s.kind == 2) ...[
                _row('Air strikes called', '${s.strikesCalled}'),
                _row('Air strike kills', '${s.airKills}'),
                _row('Danger close hits on survivors', '${s.friendly}'),
              ],
              _row('Score', '${sum?.score ?? g.score}'),
              _row('Honor earned', '+${sum?.honor ?? 0}', hi: true),
              if (sum?.newBest ?? false) Padding(padding: const EdgeInsets.only(top: 8), child: Text('★ New best wave on this map ★', style: jp(16, color: Pal.gold))),
              const SizedBox(height: 18),
              Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 10, children: [
                SamuraiButton(label: win ? 'Play again' : 'Fight again', kanji: '再', primary: true, hint: 'R', width: 250, onTap: retry),
                SamuraiButton(label: 'Title', kanji: '戻', hint: 'T', width: 200, onTap: quit),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}


/// Top-centre bar of Riot Wall, Road Rage Escape and Tank Escort.
class GoalBar extends StatelessWidget {
  final Game g;
  const GoalBar({super.key, required this.g});

  String _mmss(double t) {
    final s = t.ceil().clamp(0, 99999).toInt();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = g.sp!;
    final md = kSpecialModes[g.cfg.special];
    final isRoad = s.kind == 4;
    final frac = isRoad ? (s.vMax <= 0 ? 0.0 : (s.vHp / s.vMax).clamp(0.0, 1.0)) : s.progress;
    final title = isRoad ? '${md.kanji}  ESCAPE IN  ${_mmss(s.timeLeft)}' : '${md.kanji}  ${(s.progress * 100).round()} % TO THE DESTINATION';
    return SamuraiPanel(
      corners: false,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${g.world.map.kanji}  ${g.world.map.name}  ·  ${kDiffs[g.cfg.diff].name}', style: jp(12, color: Pal.goldDim, weight: FontWeight.w600)),
        Text(title, style: jp(18, color: isRoad && s.timeLeft < 30 ? const Color(0xFFFF8A8A) : Pal.sakura, spacing: 1)),
        const SizedBox(height: 3),
        SBar(
            frac: frac,
            color: isRoad ? (frac < 0.3 ? const Color(0xFFFF4A4A) : Pal.jade) : Pal.sakura,
            width: 300,
            height: 12,
            label: Text(isRoad ? 'Vehicle  ${s.vHp.round()} / ${s.vMax.round()}' : 'Horde  ${g.zombies.length}', style: jp(10, color: Colors.white))),
      ]),
    );
  }
}
