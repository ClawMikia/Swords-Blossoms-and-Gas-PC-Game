import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app.dart';
import '../core/data.dart';
import '../core/entities.dart';
import '../core/game.dart';
import '../core/round9_data.dart';
import '../core/round11_data.dart';
import '../render/minimap.dart';
import '../render/sprites.dart';
import '../ui/kit.dart';
import 'settings_screen.dart';
import 'special_hud.dart';

class GameHud extends StatelessWidget {
  final Game g;
  final Listenable frame;
  final Size screen;
  final double zoom;
  final bool mapOpen;
  final VoidCallback toggleMap, refresh, quit, retry, toCampaign;
  const GameHud({
    super.key,
    required this.g,
    required this.frame,
    required this.screen,
    required this.zoom,
    required this.mapOpen,
    required this.toggleMap,
    required this.refresh,
    required this.quit,
    required this.retry,
    required this.toCampaign,
  });

  @override
  Widget build(BuildContext context) {
    final viewWorld = Size(screen.width / zoom, screen.height / zoom);
    final playing = g.phase == Phase.playing;
    final mapW = math.min(240.0, screen.width * 0.22), mapH = mapW * 0.76;
    return Stack(children: [
      if (playing || g.phase == Phase.paused) ...[
        Positioned(left: 12, top: 12, child: _PlayerCard(g: g)),
        Positioned(left: 12, top: 128, child: _AllyColumn(g: g)),
        Positioned(
            top: 10, left: 0, right: 0, child: Center(child: _WaveBar(g: g))),
        Positioned(
            right: 12,
            top: 12,
            child: _ResourcePanel(
                g: g,
                onPause: () {
                  g.togglePause();
                  refresh();
                })),
        Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Center(child: _WeaponBar(g: g, refresh: refresh))),
        if (g.sentryEnabled)
          Positioned(bottom: 80, left: 0, right: 0, child: Center(child: _SentryBar(g: g, refresh: refresh))),
        if (!Platform.isAndroid)
          Positioned(
              left: 12,
              bottom: 12,
              child: MiniMap(
                  game: g,
                  repaint: frame,
                  viewWorld: viewWorld,
                  width: mapW,
                  height: mapH,
                  onExpand: toggleMap)),
        if (!Platform.isAndroid)
          Positioned(right: 12, bottom: 12, child: _HintBox(wolf: g.isWolf, special: g.isSpecial ? g.cfg.special : -1, sentries: g.sentryEnabled)),
        if (g.mechT > 0) Positioned(top: 62, left: 0, right: 0, child: IgnorePointer(child: Center(child: _MechBar(g: g)))),
        Positioned(right: 12, top: 118, child: _Toasts(g: g)),
        if (g.isSpecial) Positioned.fill(child: SpecialHud(g: g, screen: screen, zoom: zoom)),
        if (g.bannerT > 0) Positioned.fill(child: IgnorePointer(child: _WaveBanner(g: g))),
        Positioned(bottom: 92, left: 0, right: 0, child: IgnorePointer(child: Center(child: _RevivePrompt(g: g)))),
      ],
      if (mapOpen && playing)
        Positioned.fill(
          child: Shield(
            child: Container(
              color: const Color(0xBB000000),
              alignment: Alignment.center,
              child: SamuraiPanel(
                padding: const EdgeInsets.all(14),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('${g.world.map.kanji}  ${g.world.map.name}', style: jp(22, color: Pal.sakura)),
                    const SizedBox(width: 20),
                    Text(
                        Platform.isAndroid
                            ? 'Tap the map to rally your allies'
                            : 'Click anywhere to rally your allies  ·  wheel to zoom',
                        style:
                            jp(13, color: Pal.paper, weight: FontWeight.w500)),
                    const SizedBox(width: 20),
                    SamuraiButton(label: 'Close', kanji: '閉', hint: 'M', width: 160, height: 38, fontSize: 15, onTap: toggleMap),
                  ]),
                  const SizedBox(height: 10),
                  MiniMap(game: g, repaint: frame, viewWorld: viewWorld, width: screen.width * 0.7, height: screen.height * 0.68),
                ]),
              ),
            ),
          ),
        ),
      if (g.phase == Phase.levelUp) Positioned.fill(child: _LevelUpOverlay(g: g, refresh: refresh)),
      if (g.phase == Phase.shop) Positioned.fill(child: _ShopOverlay(g: g, refresh: refresh, screen: screen)),
      if (g.phase == Phase.paused) Positioned.fill(child: _PauseOverlay(g: g, refresh: refresh, quit: quit)),
      if (g.phase == Phase.gameOver) Positioned.fill(child: _GameOverOverlay(g: g, retry: retry, quit: g.isCampaign ? toCampaign : quit)),
      if (g.phase == Phase.stageClear) Positioned.fill(child: _StageClearOverlay(g: g, refresh: refresh)),
      if (g.phase == Phase.victory) Positioned.fill(child: _VictoryOverlay(g: g, toCampaign: toCampaign, quit: quit)),
      if (g.swapOpen) Positioned.fill(child: _SwapOverlay(g: g, refresh: refresh)),
    ]);
  }
}

// ───────────────────────── player / allies ─────────────────────────
class _PortraitPainter extends CustomPainter {
  final AvatarDef def;
  final int weapon;
  _PortraitPainter(this.def, this.weapon);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    drawAvatar(canvas, def, angle: -kHalfPi * 0.9, weapon: weapon, scale: size.width / 40);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PortraitPainter old) => old.def != def || old.weapon != weapon;
}

const double kHalfPi = 1.5707963;

class _PlayerCard extends StatelessWidget {
  final Game g;
  const _PlayerCard({required this.g});
  @override
  Widget build(BuildContext context) {
    final p = g.player;
    return SamuraiPanel(
      padding: const EdgeInsets.all(8),
      corners: false,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: Pal.indigo, borderRadius: BorderRadius.circular(6), border: Border.all(color: Pal.gold, width: 2)),
          child: CustomPaint(painter: _PortraitPainter(p.def, p.weaponId)),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('${p.def.kanji}  ${p.def.name}   Lv ${g.level}', style: jp(15, color: Pal.sakuraPale)),
          const SizedBox(height: 3),
          SBar(
            frac: p.hp / p.maxHp,
            color: p.poisonT > 0 ? const Color(0xFF8AD94A) : Pal.crimsonBright,
            width: 200,
            height: 16,
            label: Text('${p.hp.ceil()} / ${p.maxHp.round()}', style: jp(11, color: Colors.white)),
          ),
          const SizedBox(height: 3),
          SBar(frac: g.xp / g.xpNeed, color: const Color(0xFF6AC8FF), width: 200, height: 8),
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.bolt, size: 14, color: p.dashCd <= 0 ? Pal.gold : const Color(0xFF6A5A60)),
            SBar(frac: p.dashCd <= 0 ? 1 : 1 - p.dashCd / 1.3, color: Pal.gold, width: 52, height: 6),
            const SizedBox(width: 8),
            if (p.charms > 0) Text('狐×${p.charms} ', style: jp(13, color: Pal.sakura)),
            if (p.rageT > 0) _chip('怒', const Color(0xFFFF6A3A), p.rageT),
            if (p.hasteT > 0) _chip('風', const Color(0xFF6AC8FF), p.hasteT),
            if (p.shieldT > 0) _chip('盾', Pal.gold, p.shieldT),
          ]),
        ]),
      ]),
    );
  }

  Widget _chip(String k, Color c, double t) => Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.3), border: Border.all(color: c), borderRadius: BorderRadius.circular(4)),
        child: Text('$k ${t.ceil()}', style: jp(11, color: Colors.white)),
      );
}

class _AllyColumn extends StatelessWidget {
  final Game g;
  const _AllyColumn({required this.g});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final a in g.allies)
        if (!identical(a, castleOf(g)))
        Container(
          width: 214,
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xCC1B1016),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: a.downed ? const Color(0xFFFF6A6A) : Pal.goldDim, width: 1.5),
          ),
          child: Row(children: [
            SizedBox(width: 30, height: 30, child: CustomPaint(painter: _PortraitPainter(a.def, a.weapon))),
            const SizedBox(width: 6),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${a.def.kanji} ${a.def.name}${a.downed ? '  — DOWN' : ''}', style: jp(11, color: a.downed ? const Color(0xFFFF8A8A) : Pal.paper)),
                const SizedBox(height: 2),
                a.downed
                    ? SBar(frac: a.reviveProg, color: Pal.jade, width: 160, height: 7)
                    : SBar(frac: a.hp / a.maxHp, color: const Color(0xFF6AC8FF), width: 160, height: 7),
              ]),
            ),
          ]),
        ),
    ]);
  }
}

class _WaveBar extends StatelessWidget {
  final Game g;
  const _WaveBar({required this.g});
  @override
  Widget build(BuildContext context) {
    if (g.isCampaign) return _campaignBar();
    if (g.isWolf) return _wolfBar();
    if (g.isSpecial && g.cfg.special == 0) return SiegeBar(g: g);
    if (g.isSpecial && (g.cfg.special == 3 || g.cfg.special == 4 || g.cfg.special == 6 || g.cfg.special == 7)) return GoalBar(g: g);
    final left = g.zombiesLeft;
    final frac = g.waveTotal == 0 ? 0.0 : 1 - left / g.waveTotal;
    return SamuraiPanel(
      corners: false,
      tint: g.bossWave ? const Color(0xFF4A1020) : null,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${g.bossWave ? '鬼  BOSS  ' : ''}第${g.wave}波   WAVE ${g.wave}   ·   ${kDiffs[g.cfg.diff].kanji} ${kDiffs[g.cfg.diff].name}', style: jp(17, color: g.bossWave ? const Color(0xFFFF8A8A) : Pal.sakura, spacing: 1)),
        const SizedBox(height: 4),
        SBar(frac: frac, color: g.bossWave ? Pal.crimsonBright : Pal.sakura, width: 280, height: 12, label: Text('Foes left $left', style: jp(10, color: Colors.white))),
      ]),
    );
  }

  Widget _wolfBar() {
    final h = g.wolfHud();
    final danger = h.danger;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SamuraiPanel(
        corners: false,
        tint: danger ? const Color(0xFF4A1020) : null,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(h.title, style: jp(15, color: Pal.goldDim, spacing: 1)),
          Text(h.line1, style: jp(19, color: danger ? const Color(0xFFFF8A8A) : Pal.sakura, spacing: 1)),
          if (h.line2.isNotEmpty) Text(h.line2, style: jp(12, color: Pal.paper, weight: FontWeight.w500)),
          const SizedBox(height: 4),
          SBar(frac: h.frac, color: danger ? Pal.crimsonBright : Pal.sakura, width: 300, height: 12, label: Text(h.bar, style: jp(10, color: Colors.white))),
        ]),
      ),
      if (h.alert.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(h.alert, style: jp(16, color: const Color(0xFFFF8A8A), spacing: 1)),
        ),
    ]);
  }

  Widget _campaignBar() {
    final sd = g.stageDef!;
    final cd = g.campDef!;
    final title = '${cd.kanji}  ${sd.kanji}  ${sd.name}';
    if (g.finalStand) {
      final left = g.zombiesLeft;
      final frac = g.waveTotal == 0 ? 0.0 : 1 - left / g.waveTotal;
      return SamuraiPanel(
        corners: false,
        tint: const Color(0xFF4A1020),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: jp(15, color: Pal.sakuraPale)),
          Text('最終波  FINAL STAND  ·  WAVE ${g.wave} / 3', style: jp(17, color: const Color(0xFFFF8A8A), spacing: 1)),
          const SizedBox(height: 4),
          SBar(frac: frac, color: Pal.crimsonBright, width: 300, height: 12, label: Text('Foes left $left', style: jp(10, color: Colors.white))),
        ]),
      );
    }
    final horde = g.hordeActive;
    final allies = g.allies.where((a) => !a.downed).toList();
    final inRoom = allies.where((a) => g.world.inSafeRoom(a.x, a.y)).length;
    return SamuraiPanel(
      corners: false,
      tint: horde ? const Color(0xFF4A1020) : null,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${cd.name}  ·  Stage ${g.cfg.stage + 1}/${cd.stageCount}', style: jp(12, color: Pal.goldDim, weight: FontWeight.w600)),
        Text(title, style: jp(16, color: Pal.sakura)),
        const SizedBox(height: 3),
        Text(
          horde ? '屍の群れ  HORDE!  ${g.hordeWarnT > 0 ? 'incoming…' : 'foes ${g.zombiesLeft}'}' : '安全  Safe room ${(g.safeRoomDistance / 10).round()} m  ·  allies inside $inRoom/${allies.length}',
          style: jp(14, color: horde ? const Color(0xFFFF8A8A) : Pal.jade),
        ),
        const SizedBox(height: 3),
        if (g.roomTimer > 0)
          SBar(frac: g.roomTimer / Game.roomHold, color: Pal.jade, width: 280, height: 10, label: Text('Securing the room…', style: jp(10, color: Colors.white))),
      ]),
    );
  }
}

String _clock(double t) {
  final s = t.floor();
  return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}

class _ResourcePanel extends StatelessWidget {
  final Game g;
  final VoidCallback onPause;
  const _ResourcePanel({required this.g, required this.onPause});
  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SamuraiPanel(
        corners: false,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
          Text('両  ${g.coins}', style: jp(18, color: Pal.gold)),
          Text('討  ${g.kills}      点  ${g.score}', style: jp(13, color: Pal.paper, weight: FontWeight.w600)),
          Text('${g.world.map.kanji}  ${_clock(g.time)}', style: jp(12, color: Pal.sakuraPale, weight: FontWeight.w500)),
        ]),
      ),
      const SizedBox(width: 8),
      SamuraiButton(label: 'Pause', kanji: '休', hint: 'Esc', width: 140, height: 42, fontSize: 15, onTap: onPause),
    ]);
  }
}

class _WeaponBar extends StatelessWidget {
  final Game g;
  final VoidCallback refresh;
  const _WeaponBar({required this.g, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final p = g.player;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < p.weapons.length; i++)
          Builder(builder: (_) {
            final wi = p.weapons[i];
            final w = kWeapons[wi];
            final sel = i == p.cur;
            final mag = p.mag[wi] ?? 0;
            final inf = w.infiniteAmmo;
            final slot = AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: sel ? 118 : 50,
              padding: const EdgeInsets.all(4),
              transform: Matrix4.translationValues(0, sel ? -6 : 0, 0),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [sel ? Pal.crimson : Pal.inkLight, Pal.ink]),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: sel ? Pal.sakura : Pal.goldDim, width: sel ? 2.5 : 1.2),
                boxShadow: sel ? [BoxShadow(color: Pal.sakura.withValues(alpha: 0.4), blurRadius: 12)] : null,
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Text('${i + 1}', style: jp(10, color: Pal.goldDim)),
                  const SizedBox(width: 2),
                  // FittedBox keeps multi-character kanji inside the slot (this row used to overflow by up to 12 px)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(w.kanji, style: jp(sel ? 20 : 15, color: Color(w.color)))),
                    ),
                  ),
                ]),
                if (sel) Text(w.name, style: jp(10, color: Pal.paper, weight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                if (sel || !inf) Text(sel && p.reloadT > 0 ? 'RELOAD' : (inf ? '∞' : (w.limited ? '×$mag' : '$mag/${w.mag}')), style: jp(sel ? 12 : 10, color: (!inf && mag == 0) ? const Color(0xFFFF6A6A) : Pal.gold)),
                if (sel && !inf)
                  SBar(
                      frac: p.reloadT > 0 ? 1 - p.reloadT / (w.reload * p.reloadMul) : mag / (w.limited ? w.limitedCap : w.mag),
                      color: p.reloadT > 0 ? const Color(0xFF6AC8FF) : Pal.gold,
                      width: 100,
                      height: 5),
              ]),
            );
            return Platform.isAndroid && g.phase == Phase.playing
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      g.selectWeapon(i);
                      refresh();
                    },
                    child: slot,
                  )
                : slot;
          }),
      ]),
    );
  }
}

class _HintBox extends StatelessWidget {
  final bool wolf, sentries;
  final int special;
  const _HintBox({this.wolf = false, this.special = -1, this.sentries = false});
  @override
  Widget build(BuildContext context) {
    if (special >= 0) {
      final extra = special == 0
          ? 'Hold ${App.keyLabel('interact')} at a panel to switch it on'
          : (special == 2
              ? '${App.keyLabel('support')}: call strike  ·  ${App.keyLabel('supportNext')}: next strike'
              : (special == 3
                  ? 'Hold right mouse: raise the riot shield'
                  : (special == 4 ? 'Shoot the raiders, protect the vehicle' : (special == 5 ? 'Your suit weapon never runs dry' : (special == 6 ? 'Cannon and MGs fire automatically' : (special == 7 ? 'Guard the tank, stay close to it' : (special == 9 ? 'Hold the castle: its towers fire on their own' : (special == 8 ? 'Defeat the mecha boss' : 'Stay near the turrets, they overheat'))))))));
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: const Color(0x99120A10), borderRadius: BorderRadius.circular(6)),
        child: Text(
          'Click: fire  ·  Right-click: rally allies\n${App.keyLabel('dash')}: dash  ·  ${App.keyLabel('melee')}: melee  ·  ${App.keyLabel('reload')}: reload  ·  ${App.keyLabel('interact')}: interact\n$extra\n${App.keyLabel('prevWeapon')}/${App.keyLabel('nextWeapon')}: weapon  ·  ${App.keyLabel('map')}: map  ·  ${App.keyLabel('pause')}: pause',
          textAlign: TextAlign.right,
          style: jp(11, color: Pal.sakuraPale, weight: FontWeight.w500, shadows: const []),
        ),
      );
    }
    if (wolf) {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: const Color(0x99120A10), borderRadius: BorderRadius.circular(6)),
        child: Text(
          'Click: attack  ·  Right-click: guard (Aiki Bokken)\n${App.keyLabel('dash')}: dash  ·  ${App.keyLabel('melee')}: melee  ·  ${App.keyLabel('reload')}: reload  ·  ${App.keyLabel('build')}: barricade\nIaido: hold click, release to draw\n${App.keyLabel('prevWeapon')}/${App.keyLabel('nextWeapon')}: weapon  ·  ${App.keyLabel('map')}: map  ·  ${App.keyLabel('pause')}: pause',
          textAlign: TextAlign.right,
          style: jp(11, color: Pal.sakuraPale, weight: FontWeight.w500, shadows: const []),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: const Color(0x99120A10), borderRadius: BorderRadius.circular(6)),
      child: Text(
        'Click: fire  ·  Right-click: rally allies\n${App.keyLabel('dash')}: dash  ·  ${App.keyLabel('melee')}: melee  ·  ${App.keyLabel('reload')}: reload  ·  ${App.keyLabel('interact')}: revive${sentries ? '\n${App.keyLabel('build')}: sentry mode (place / repair)' : ''}\n${App.keyLabel('prevWeapon')}/${App.keyLabel('nextWeapon')}: weapon  ·  ${App.keyLabel('map')}: map  ·  ${App.keyLabel('pause')}: pause',
        textAlign: TextAlign.right,
        style: jp(11, color: Pal.sakuraPale, weight: FontWeight.w500, shadows: const []),
      ),
    );
  }
}

class _RevivePrompt extends StatelessWidget {
  final Game g;
  const _RevivePrompt({required this.g});
  @override
  Widget build(BuildContext context) {
    Ally? near;
    for (final a in g.allies) {
      if (a.downed && (a.x - g.player.x) * (a.x - g.player.x) + (a.y - g.player.y) * (a.y - g.player.y) < 90 * 90) near = a;
    }
    if (near == null) return const SizedBox.shrink();
    return SamuraiPanel(
      corners: false,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(
            Platform.isAndroid
                ? 'Hold Revive to help ${near.def.name}'
                : 'Hold [${App.keyLabel('interact')}] to revive ${near.def.name}',
            style: jp(16, color: Pal.jade)),
        const SizedBox(height: 4),
        SBar(frac: near.reviveProg, color: Pal.jade, width: 200, height: 8),
      ]),
    );
  }
}

class _Toasts extends StatelessWidget {
  final Game g;
  const _Toasts({required this.g});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final t in g.toasts)
        TweenAnimationBuilder<double>(
          key: ObjectKey(t),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Opacity(
            opacity: (v * (t.life < 0.6 ? t.life / 0.6 : 1.0)).clamp(0.0, 1.0),
            child: Transform.translate(offset: Offset((1 - v) * 80, 0), child: child),
          ),
          child: Container(
            width: 290,
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xEE3A1A24), Color(0xEE1B1016)]),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Pal.gold, width: 1.6),
            ),
            child: Row(children: [
              Text(t.kanji, style: jp(30, color: Pal.sakura)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.title, style: jp(14, color: Pal.gold), maxLines: 2),
                  Text(t.sub, style: jp(11, color: Pal.paper, weight: FontWeight.w500), maxLines: 2),
                ]),
              ),
            ]),
          ),
        ),
    ]);
  }
}

class _WaveBanner extends StatelessWidget {
  final Game g;
  const _WaveBanner({required this.g});
  @override
  Widget build(BuildContext context) {
    const total = 3.2;
    final t = (total - g.bannerT).clamp(0.0, 3.2);
    final inT = Curves.easeOutBack.transform((t / 0.6).clamp(0.0, 1.0));
    final outT = (g.bannerT / 0.8).clamp(0.0, 1.0);
    final boss = g.bannerBoss;
    final big = g.bannerTitle.length > 4 ? 64.0 : 96.0;
    return Center(
      child: Opacity(
        opacity: outT,
        child: Transform.scale(
          scale: 0.6 + 0.4 * inT,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(g.bannerTitle, style: jp(big, color: boss ? const Color(0xFFFF5A5A) : Pal.sakura, weight: FontWeight.w900, shadows: [Shadow(color: boss ? Colors.red : Pal.sakura, blurRadius: 30)])),
            Text(g.bannerSub, style: jp(28, color: Pal.paper, spacing: 6)),
          ]),
        ),
      ),
    );
  }
}

class _WeaponPreview extends StatelessWidget {
  final int wi;
  const _WeaponPreview({required this.wi});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 28,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: ClipRect(
          child: CustomPaint(
            size: const Size(44, 24),
            painter: _WeaponPreviewPainter(wi: wi),
          ),
        ),
      ),
    );
  }
}

class _WeaponPreviewPainter extends CustomPainter {
  final int wi;
  _WeaponPreviewPainter({required this.wi});
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.translate(size.width / 2, size.height / 2);
    drawWeapon(c, wi);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _WeaponPreviewPainter old) => old.wi != wi;
}

// ───────────────────────── overlays ─────────────────────────
class _Dim extends StatelessWidget {
  final Widget child;
  const _Dim({required this.child});
  @override
  Widget build(BuildContext context) => Shield(child: Container(color: const Color(0xCC0A0508), alignment: Alignment.center, child: child));
}

class _LevelUpOverlay extends StatefulWidget {
  final Game g;
  final VoidCallback refresh;
  const _LevelUpOverlay({required this.g, required this.refresh});
  @override
  State<_LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<_LevelUpOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..forward();
  int _hover = -1;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.g;
    return _Dim(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('レベルアップ', style: jp(26, color: Pal.gold, spacing: 6)),
        Text('Level ${g.level} — choose a blessing', style: jp(30, color: Pal.sakura)),
        const SizedBox(height: 22),
        AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < g.upgradeChoices.length; i++)
              Builder(builder: (_) {
                final t = Curves.easeOutBack.transform(Interval(i * 0.15, 0.55 + i * 0.15).transform(_c.value));
                final u = kUpgrades.firstWhere((x) => x.id == g.upgradeChoices[i]);
                final stack = g.stacks[u.id] ?? 0;
                final hov = _hover == i;
                return Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 60 - (hov ? 8 : 0)),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      onEnter: (_) {
                        App.audio.sfx('hover', vol: 0.5);
                        setState(() => _hover = i);
                      },
                      onExit: (_) => setState(() => _hover = -1),
                      child: GestureDetector(
                        onTap: () {
                          g.chooseUpgrade(i);
                          widget.refresh();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 220,
                          height: 290,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [hov ? const Color(0xFF6A1A2A) : Pal.inkLight, Pal.ink]),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: hov ? Pal.sakura : Pal.gold, width: hov ? 3 : 2),
                            boxShadow: [BoxShadow(color: hov ? Pal.sakura.withValues(alpha: 0.6) : const Color(0x99000000), blurRadius: hov ? 28 : 12)],
                          ),
                          child: Column(children: [
                            Text('${i + 1}', style: jp(16, color: Pal.goldDim)),
                            Text(u.kanji, style: jp(72, color: Pal.sakura)),
                            SizedBox(width: 188, child: FittedBox(fit: BoxFit.scaleDown, child: Text(u.name, textAlign: TextAlign.center, style: jp(20, color: Pal.paper)))),
                            const SizedBox(height: 6),
                            // long descriptions shrink to fit instead of overflowing the card
                            Expanded(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(width: 188, child: Text(u.desc, textAlign: TextAlign.center, style: jp(15, color: Pal.sakuraPale, weight: FontWeight.w500))),
                                ),
                              ),
                            ),
                            Text('Rank $stack → ${stack + 1}', style: jp(13, color: Pal.gold)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ]),
        ),
        const SizedBox(height: 16),
        Text(
            Platform.isAndroid ? 'Tap a blessing to choose' : 'Press 1, 2 or 3',
            style: jp(14, color: Pal.paper, weight: FontWeight.w500)),
      ]),
    );
  }
}

class _ShopOverlay extends StatelessWidget {
  final Game g;
  final VoidCallback refresh;
  final Size screen;
  const _ShopOverlay({required this.g, required this.refresh, required this.screen});

  // keyboard cursors scroll their list (97 weapons and up to 48 supplies no longer fit on screen)
  static final ScrollController _wScroll = ScrollController();
  static final ScrollController _sScroll = ScrollController();
  static int _lastW = -2, _lastS = -2;
  static const List<String> _supplyGroups = ['Core', 'Player', 'Weapon class', 'Allies', 'Sentries (Survival)', 'Utility', 'Castle', 'Sky Mechs (endless modes, 60 s)'];

  Widget _groupTitle(String t) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 2),
        child: Text('— $t —', style: jp(12, color: Pal.gold, weight: FontWeight.w500, spacing: 1)),
      );

  String? _weaponGroup(int wi) {
    if (wi == 0) return 'Original arsenal';
    if (wi == kMgStart) return 'Machine guns';
    if (wi == kLmgStart) return 'Light machine guns';
    if (wi == kHmgStart) return 'Heavy machine guns';
    if (wi == kToxicStart) return 'Stronger toxic sprays';
    if (wi == kFlameStart) return 'Stronger flamethrowers';
    if (wi == kGatlingStart) return 'Gatling guns';
    if (wi == kNunchakuStart) return 'Nunchaku (heavy melee)';
    if (wi == kSamuraiStart) return 'Samurai swords';
    if (wi == kNinjaStart) return 'Ninja swords';
    if (wi == kTorchStart) return 'Burning torches';
    if (wi == kPitchforkStart) return 'Pitchforks';
    return null;
  }

  void _followCursors(List<int> shown, List<ShopItem> items) {
    if (_lastW != g.shopCursor) {
      _lastW = g.shopCursor;
      final at = shown.indexOf(g.shopCursor);
      if (at >= 0) {
        var headings = 0;
        for (var k = 0; k <= at; k++) {
          if (_weaponGroup(shown[k]) != null) headings++;
        }
        final target = at * 78.0 + headings * 26.0;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_wScroll.hasClients) _wScroll.animateTo(math.max(0.0, math.min(_wScroll.position.maxScrollExtent, target - 160)), duration: const Duration(milliseconds: 120), curve: Curves.easeOut);
        });
      }
    }
    if (_lastS != g.supplyCursor) {
      _lastS = g.supplyCursor;
      final target = g.supplyCursor * 70.0 + (items.isEmpty ? 0 : (g.supplyCursor < items.length ? items[g.supplyCursor].cat : 0) * 26.0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_sScroll.hasClients) _sScroll.animateTo(math.max(0.0, math.min(_sScroll.position.maxScrollExtent, target - 120)), duration: const Duration(milliseconds: 120), curve: Curves.easeOut);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = g.player;
    final shownWeapons = [for (var wi = 0; wi < kWeapons.length; wi++) if (g.weaponAllowed(wi)) wi];
    final supplies = g.shopItems;
    final isMechaMode = g.isSpecial && g.sp?.kind == 8;
    final castle = g.isSpecial && g.sp?.kind == 9;
    // mechs (Mecha Onslaught pilots, Castle Defense suits) carry one fixed weapon, so only supplies are sold; survivors on foot also buy weapons
    final mecha = g.isSpecial && ((g.sp?.kind == 8 && !g.mechaOnFoot) || (castle && g.sp!.suitMode));
    _followCursors(shownWeapons, supplies);
    return _Dim(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1080, maxHeight: screen.height * 0.94),
        child: SamuraiPanel(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Text('勝', style: jp(40, color: Pal.gold)),
              const SizedBox(width: 12),
              Text(castle ? (g.wave == 0 ? 'Castle Defense — Pre-battle Supply Cache' : 'Wave ${g.wave} cleared — Castle Supply Cache') : isMechaMode ? 'Mecha Onslaught — Supply Cache' : (g.stageDone ? 'Stage cleared — Supply Cache' : 'Wave ${g.wave} cleared — Merchant of Calm'), style: jp(24, color: Pal.sakura)),
              const Spacer(),
              Text('両 ${g.coins}', style: jp(26, color: Pal.gold)),
            ]),
            const SizedBox(height: 10),
            Expanded(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (!mecha) ...[
                  Expanded(
                    child: ListView(controller: _wScroll, children: [
                      const SectionTitle('武', 'Arsenal'),
                      const SizedBox(height: 6),
                      for (final wi in shownWeapons) ...[
                        if (_weaponGroup(wi) != null) _groupTitle(_weaponGroup(wi)!),
                        _weaponRow(wi, p),
                      ],
                    ]),
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: ListView(controller: _sScroll, children: [
                    const SectionTitle('品', 'Supplies (50 levels each)'),
                    const SizedBox(height: 6),
                    for (var si = 0; si < supplies.length; si++) ...[
                      if (si == 0 || supplies[si].cat != supplies[si - 1].cat) _groupTitle(_supplyGroups[supplies[si].cat.clamp(0, _supplyGroups.length - 1).toInt()]),
                      _itemRow(supplies[si], si),
                    ],
                    const SizedBox(height: 10),
                    if (!g.isWolf) const SectionTitle('仲', 'Allies'),
                    const SizedBox(height: 6),
                    for (final a in g.allies)
                      if (!identical(a, castleOf(g)))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(children: [
                          Text('${a.def.kanji} ${a.def.name}', style: jp(14, color: a.downed ? const Color(0xFFFF8A8A) : Pal.paper)),
                          const Spacer(),
                          Text(a.downed ? 'FALLEN' : '${a.hp.ceil()} / ${a.maxHp.ceil()} HP', style: jp(13, color: a.downed ? const Color(0xFFFF8A8A) : Pal.jade)),
                        ]),
                      ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(
                Platform.isAndroid
                    ? (mecha ? 'Tap supplies to buy' : 'Tap weapons or supplies to buy and equip')
                    : (mecha ? '←/→ pick supply  ·  V buy supply  ·  1-9 first supplies  ·  Enter start battle' : '↑/↓ pick weapon  ·  B buy / equip  ·  ←/→ pick supply  ·  V buy supply  ·  1-9 first supplies  ·  Enter next wave'),
                style: jp(12, color: Pal.paper, weight: FontWeight.w500),
              ),
              const SizedBox(width: 14),
              SamuraiButton(
                label: isMechaMode ? 'Start Battle' : (g.stageDone ? 'Next Stage' : 'Begin Wave ${g.wave + 1}'),
                kanji: '進',
                primary: true,
                hint: 'Enter',
                width: 340,
                height: 54,
                fontSize: 20,
                onTap: () {
                  g.nextWave();
                  refresh();
                },
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _weaponRow(int wi, Player p) {
    final w = kWeapons[wi];
    final owned = g.ownsWeapon(wi);
    final equipped = owned && p.weapons[p.cur] == wi;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Container(
        padding: const EdgeInsets.only(left: 6, right: 8, top: 8, bottom: 8),
        decoration: BoxDecoration(color: equipped ? const Color(0x553A1A24) : const Color(0x33000000), borderRadius: BorderRadius.circular(6), border: Border.all(color: g.shopCursor == wi ? Pal.gold : (equipped ? Pal.sakura : Pal.goldDim), width: g.shopCursor == wi ? 3 : 1)),
        child: Row(children: [
          _WeaponPreview(wi: wi),
          Container(width: 1, height: 28, color: Pal.goldDim),
          const SizedBox(width: 20),
          Text(w.kanji, style: jp(24, color: Color(w.color))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: double.infinity, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(w.name, style: jp(13, color: Pal.paper)))),
              Text(w.desc, style: jp(10, color: Pal.sakuraPale, weight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                  w.limited
                      ? 'Limited · stock ${p.mag[wi] ?? 0}/${w.limitedCap} · refill +${w.mag} for ${w.refillCost}'
                      : 'DMG ${w.damage.round()}${w.pellets > 1 ? '×${w.pellets}' : ''} · ${w.rate.toStringAsFixed(1)}/s · mag ${w.mag}${w.homing > 0 ? ' · homing' : ''}',
                  style: jp(10, color: Pal.gold, weight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          if (owned && w.limited) ...[
            Row(mainAxisSize: MainAxisSize.min, children: [
              SamuraiButton(
                label: g.canRefill(wi) ? 'Refill ${w.refillCost}' : 'Full',
                kanji: g.canRefill(wi) ? '補' : '',
                hint: g.shopCursor == wi ? 'B' : null,
                width: g.shopCursor == wi ? 130 : 110,
                height: 34,
                fontSize: 13,
                onTap: g.canRefill(wi) && g.coins >= w.refillCost
                    ? () {
                        g.refillWeapon(wi);
                        refresh();
                      }
                    : null,
              ),
              const SizedBox(width: 6),
              _soundButton(wi),
            ]),
            const SizedBox(height: 4),
            Row(mainAxisSize: MainAxisSize.min, children: [
              SamuraiButton(
                label: equipped ? 'Equipped' : 'Equip',
                width: g.shopCursor == wi ? 130 : 110,
                height: 34,
                fontSize: 13,
                onTap: equipped
                    ? null
                    : () {
                        g.selectWeapon(p.weapons.indexOf(wi));
                        refresh();
                      },
              ),
              const SizedBox(width: 6),
              _soundButton(wi),
            ]),
          ] else ...[
            Row(mainAxisSize: MainAxisSize.min, children: [
              SamuraiButton(
                label: owned ? (equipped ? 'Equipped' : 'Equip') : '${w.cost}',
                kanji: owned ? '' : '両',
                hint: g.shopCursor == wi ? 'B' : null,
                width: g.shopCursor == wi ? 124 : 102,
                height: 38,
                fontSize: 14,
                onTap: equipped
                    ? null
                    : owned
                        ? () {
                            g.selectWeapon(p.weapons.indexOf(wi));
                            refresh();
                          }
                        : (g.coins >= w.cost
                            ? () {
                                g.buyWeapon(wi);
                                refresh();
                              }
                            : null),
              ),
              const SizedBox(width: 6),
              _soundButton(wi),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _soundButton(int wi) => SamuraiButton(
        label: '♪',
        kanji: '',
        width: 48,
        height: 34,
        fontSize: 13,
        onTap: () =>
            App.audio.sfx('shoot_${kWeapons[wi].sfx}', repeatOnce: true),
      );

  Widget _itemRow(ShopItem it, int index) {
    final times = g.bought[it.id] ?? 0;
    final maxed = it.max > 0 && times >= it.max;
    final cur = index == g.supplyCursor && !Platform.isAndroid;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: const Color(0x33000000), borderRadius: BorderRadius.circular(6), border: Border.all(color: cur ? Pal.gold : Pal.goldDim, width: cur ? 3 : 1)),
        child: Row(children: [
          Text(it.kanji, style: jp(28, color: Pal.sakura)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(it.cat == 7 ? '${it.name}  ×$times used' : '${it.name}  Lv $times/${it.max}', style: jp(15, color: Pal.paper)),
              Text(it.desc, style: jp(11, color: Pal.sakuraPale, weight: FontWeight.w500)),
            ]),
          ),
          SamuraiButton(
            label: maxed ? 'Max' : '${g.priceOf(it.id)}',
            kanji: maxed ? '' : '両',
            hint: index < 9 ? '${index + 1}' : null,
            width: 150,
            height: 38,
            fontSize: 14,
            onTap: g.canBuy(it.id)
                ? () {
                    g.buy(it.id);
                    refresh();
                  }
                : null,
          ),
        ]),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  final Game g;
  final VoidCallback refresh, quit;
  const _PauseOverlay({required this.g, required this.refresh, required this.quit});
  @override
  Widget build(BuildContext context) {
    return _Dim(
      child: SizedBox(
        width: 520,
        child: SamuraiPanel(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('休', style: jp(60, color: Pal.gold)),
            Text('Paused', style: jp(28, color: Pal.sakura, spacing: 4)),
            Text('S.A.O (鞘.桜.汚)  ·  Swords, Blossoms, and Gas', style: jp(12, color: Pal.goldDim, weight: FontWeight.w500, spacing: 1)),
            const SizedBox(height: 14),
            VolumeSliders(onChanged: refresh),
            const SizedBox(height: 14),
            SamuraiButton(
              label: 'Resume',
              kanji: '続',
              primary: true,
              hint: 'Enter',
              width: 340,
              onTap: () {
                g.togglePause();
                refresh();
              },
            ),
            const SizedBox(height: 10),
            SamuraiButton(
              label: 'End run (claim honor)',
              kanji: '終',
              hint: 'X',
              width: 340,
              onTap: () {
                g.abandon();
                refresh();
              },
            ),
            const SizedBox(height: 10),
            SamuraiButton(label: 'Quit to title', kanji: '退', hint: 'T', width: 340, onTap: quit),
          ]),
        ),
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  final Game g;
  final VoidCallback retry, quit;
  const _GameOverOverlay({required this.g, required this.retry, required this.quit});
  @override
  Widget build(BuildContext context) {
    final s = g.summary;
    if (g.isWolf) return _WolfResult(g: g, retry: retry, quit: quit);
    if (g.isSpecial) return SpecialResult(g: g, retry: retry, quit: quit);
    return _Dim(
      child: Appear(
        from: const Offset(0, 0.2),
        child: SizedBox(
          width: 560,
          child: SamuraiPanel(
            padding: const EdgeInsets.all(24),
            tint: const Color(0xFF3A1020),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('敗北', style: jp(80, color: const Color(0xFFFF5A5A), spacing: 10)),
              Text(g.isCampaign ? 'The road ends here… for now.' : 'The blossoms fall…', style: jp(22, color: Pal.sakura)),
              const SizedBox(height: 16),
              _row(g.isCampaign ? 'Stage' : 'Wave reached', '${s?.wave ?? g.wave}'),
              _row('Zombies defeated', '${s?.kills ?? g.kills}'),
              _row('Score', '${s?.score ?? g.score}'),
              _row('Coins collected', '${s?.coins ?? g.coinsCollected}'),
              _row('Honor earned', '+${s?.honor ?? 0}', hi: true),
              if (s?.newBest ?? false) Padding(padding: const EdgeInsets.only(top: 8), child: Text('★ New best wave on this map ★', style: jp(16, color: Pal.gold))),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SamuraiButton(label: g.isCampaign ? 'Retry stage' : 'Fight again', kanji: '再', primary: true, hint: 'R', width: 270, onTap: retry),
                const SizedBox(width: 14),
                SamuraiButton(label: g.isCampaign ? 'Campaign' : 'Title', kanji: '戻', hint: 'T', width: 220, onTap: quit),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _row(String l, String v, {bool hi = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Text(l, style: jp(17, color: Pal.paper, weight: FontWeight.w500)),
          const Spacer(),
          Text(v, style: jp(20, color: hi ? Pal.gold : Pal.sakuraPale)),
        ]),
      );
}

class _StageClearOverlay extends StatelessWidget {
  final Game g;
  final VoidCallback refresh;
  const _StageClearOverlay({required this.g, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final sd = g.stageDef!;
    final s = g.summary;
    return _Dim(
      child: Appear(
        from: const Offset(0, 0.2),
        child: SizedBox(
          width: 580,
          child: SamuraiPanel(
            padding: const EdgeInsets.all(24),
            tint: const Color(0xFF123A2A),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('突破', style: jp(80, color: Pal.jade, spacing: 10)),
              Text('STAGE CLEAR', style: jp(26, color: Pal.sakura, spacing: 6)),
              const SizedBox(height: 6),
              Text('${sd.kanji}  ${sd.name}', style: jp(20, color: Pal.paper)),
              Text('The survivors reach the safe room.', style: jp(14, color: Pal.sakuraPale, weight: FontWeight.w500)),
              const SizedBox(height: 14),
              _line('Zombies defeated', '${s?.kills ?? g.kills}'),
              _line('Coins collected', '${s?.coins ?? g.coinsCollected}'),
              _line('Hordes survived', '${g.hordesSurvived}'),
              _line('Honor earned', '+${s?.honor ?? 0}', hi: true),
              const SizedBox(height: 18),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SamuraiButton(
                    label: 'Supply cache',
                    kanji: '品',
                    primary: true,
                    hint: 'Enter',
                    width: 258,
                    onTap: () {
                      g.openStageShop();
                      refresh();
                    }),
                const SizedBox(width: 14),
                SamuraiButton(
                    label: 'Next stage',
                    kanji: '進',
                    hint: 'N',
                    width: 236,
                    onTap: () {
                      g.requestNextStage();
                      refresh();
                    }),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _line(String l, String v, {bool hi = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Text(l, style: jp(17, color: Pal.paper, weight: FontWeight.w500)),
          const Spacer(),
          Text(v, style: jp(20, color: hi ? Pal.gold : Pal.sakuraPale)),
        ]),
      );
}

class _VictoryOverlay extends StatelessWidget {
  final Game g;
  final VoidCallback toCampaign, quit;
  const _VictoryOverlay({required this.g, required this.toCampaign, required this.quit});
  @override
  Widget build(BuildContext context) {
    final s = g.summary;
    if (g.isWolf) return _WolfResult(g: g, retry: () => toCampaign(), quit: quit, victory: true);
    if (g.isSpecial) return SpecialResult(g: g, retry: () => toCampaign(), quit: quit);
    final cd = g.campDef!;
    return _Dim(
      child: Appear(
        from: const Offset(0, 0.2),
        child: SizedBox(
          width: 620,
          child: SamuraiPanel(
            padding: const EdgeInsets.all(26),
            tint: const Color(0xFF3A2A10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('勝利', style: jp(96, color: Pal.gold, spacing: 12, shadows: [Shadow(color: Pal.sakura, blurRadius: 30)])),
              Text('VICTORY', style: jp(30, color: Pal.sakura, spacing: 10)),
              const SizedBox(height: 6),
              Text('${cd.kanji}  ${cd.name}', style: jp(22, color: Pal.paper)),
              Text('Three waves broke against your line. The campaign is complete!', textAlign: TextAlign.center, style: jp(14, color: Pal.sakuraPale, weight: FontWeight.w500)),
              const SizedBox(height: 14),
              Row(children: [Text('Zombies defeated', style: jp(17, color: Pal.paper, weight: FontWeight.w500)), const Spacer(), Text('${s?.kills ?? g.kills}', style: jp(20, color: Pal.sakuraPale))]),
              Row(children: [Text('Honor earned', style: jp(17, color: Pal.paper, weight: FontWeight.w500)), const Spacer(), Text('+${s?.honor ?? 0}', style: jp(20, color: Pal.gold))]),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SamuraiButton(label: 'Campaigns', kanji: '戦', primary: true, hint: 'Enter', width: 262, onTap: toCampaign),
                const SizedBox(width: 14),
                SamuraiButton(label: 'Title', kanji: '戻', hint: 'T', width: 220, onTap: quit),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Result card for Lone Wolf wins and losses.
class _WolfResult extends StatelessWidget {
  final Game g;
  final VoidCallback retry, quit;
  final bool victory;
  const _WolfResult({required this.g, required this.retry, required this.quit, this.victory = false});
  @override
  Widget build(BuildContext context) {
    final w = g.wolf!;
    final win = w.win;
    return _Dim(
      child: Appear(
        from: const Offset(0, 0.2),
        child: SizedBox(
          width: 600,
          child: SamuraiPanel(
            padding: const EdgeInsets.all(24),
            tint: win ? const Color(0xFF3A2A10) : const Color(0xFF3A1020),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(win ? '勝利' : '敗北', style: jp(80, color: win ? Pal.gold : const Color(0xFFFF5A5A), spacing: 10)),
              Text(w.headline, style: jp(20, color: Pal.sakura), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(w.sub, textAlign: TextAlign.center, style: jp(14, color: Pal.sakuraPale, weight: FontWeight.w500)),
              const SizedBox(height: 14),
              for (final r in w.rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Text(r.$1, style: jp(17, color: Pal.paper, weight: FontWeight.w500)),
                    const Spacer(),
                    Text(r.$2, style: jp(20, color: (r.$1 == 'Honor' || r.$1 == 'Rank') ? Pal.gold : Pal.sakuraPale)),
                  ]),
                ),
              if (w.newBest) Padding(padding: const EdgeInsets.only(top: 8), child: Text('★ New best score ★', style: jp(16, color: Pal.gold))),
              const SizedBox(height: 18),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SamuraiButton(label: 'Fight again', kanji: '再', primary: true, hint: victory ? 'Enter / R' : 'R', width: 270, onTap: retry),
                const SizedBox(width: 14),
                SamuraiButton(label: 'Title', kanji: '戻', hint: 'T', width: 220, onTap: quit),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Inventory is full (9 weapons): pick an owned weapon to swap out, or leave the new one behind.
class _SwapOverlay extends StatelessWidget {
  final Game g;
  final VoidCallback refresh;
  const _SwapOverlay({required this.g, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final nw = kWeapons[g.swapWeapon];
    final p = g.player;
    return _Dim(
      child: Appear(
        from: const Offset(0, 0.15),
        child: SizedBox(
          width: 640,
          child: SamuraiPanel(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Inventory full  (${p.weapons.length} / ${Game.kMaxWeapons})', style: jp(22, color: Pal.sakura)),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(nw.kanji, style: jp(34, color: Pal.gold)),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(nw.name, style: jp(18, color: Pal.sakuraPale), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(g.swapPrice > 0 ? '${nw.desc}  (${g.swapPrice} coins)' : nw.desc, style: jp(12, color: Pal.paper, weight: FontWeight.w500), maxLines: 3, overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              Text(
                  Platform.isAndroid
                      ? 'Tap a weapon to swap it out, or leave it'
                      : 'Choose a weapon to swap out  (1-9), or leave it',
                  style: jp(14, color: Pal.goldDim, weight: FontWeight.w500)),
              const SizedBox(height: 10),
              Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 0; i < p.weapons.length; i++)
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () {
                            g.resolveSwap(i);
                            refresh();
                          },
                          child: Container(
                            width: 188,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                  colors: [Pal.inkLight, Pal.ink]),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: i == p.cur ? Pal.sakura : Pal.goldDim,
                                  width: i == p.cur ? 2.5 : 1.4),
                            ),
                            child: Row(children: [
                              Text(kWeapons[p.weapons[i]].kanji,
                                  style: jp(18, color: Pal.gold)),
                              const SizedBox(width: 6),
                              Expanded(
                                  child: Text(kWeapons[p.weapons[i]].name,
                                      style: jp(12, color: Pal.sakuraPale),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis)),
                              Text('${i + 1}',
                                  style: jp(12, color: Pal.goldDim)),
                            ]),
                          ),
                        ),
                      ),
                  ]),
              const SizedBox(height: 14),
              SamuraiButton(
                  label: 'Leave it',
                  kanji: '置',
                  hint: 'X',
                  width: 260,
                  onTap: () {
                    g.resolveSwap(-1);
                    refresh();
                  }),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Survival only: the five chosen sentry types. Tap a slot (or press 1-5 in sentry mode) to select it, then Place / Repair.
class _SentryBar extends StatelessWidget {
  final Game g;
  final VoidCallback refresh;
  const _SentryBar({required this.g, required this.refresh});

  Widget _slot(int i) {
    final d = kSentryDefs[g.sentryTypes[i]];
    final s = g.sentryAt(i);
    final cd = g.sentryCd[i];
    final sel = g.sentrySel == i;
    final frac = s == null ? 0.0 : (s.hp / s.maxHp).clamp(0.0, 1.0).toDouble();
    return GestureDetector(
      onTap: () {
        g.sentrySelect(i);
        refresh();
      },
      child: Container(
        width: 62,
        height: 62,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: const Color(0xCC120A10),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: sel && g.sentryMode ? Pal.gold : (sel ? Pal.sakura : Pal.goldDim), width: sel ? 3 : 1),
        ),
        child: Stack(children: [
          Positioned(left: 4, top: 2, child: Text('${i + 1}', style: jp(11, color: Pal.sakuraPale))),
          Center(child: Text(d.kanji, style: jp(20, color: s != null ? Color(d.color) : (cd > 0 ? const Color(0x66FFFFFF) : const Color(0xCCFFFFFF))))),
          if (s != null)
            Positioned(
                left: 5,
                right: 5,
                bottom: 5,
                child: Container(height: 5, color: const Color(0xAA000000), alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: frac, child: Container(color: frac > 0.5 ? const Color(0xFF7AE0A0) : (frac > 0.25 ? const Color(0xFFFFD35A) : const Color(0xFFFF6A6A)))))),
          if (s == null && cd > 0) Positioned(right: 4, bottom: 2, child: Text('${cd.ceil()}s', style: jp(12, color: const Color(0xFFFF9A6A)))),
        ]),
      ),
    );
  }

  Widget _btn(String label, Color c, VoidCallback onTap) => GestureDetector(
        onTap: () {
          onTap();
          refresh();
        },
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(color: const Color(0xCC120A10), borderRadius: BorderRadius.circular(6), border: Border.all(color: c, width: 2)),
          child: Text(label, textAlign: TextAlign.center, style: jp(13, color: c)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final sel = g.sentryAt(g.sentrySel);
    final repairCost = sel == null ? 0 : g.sentryRepairCost(sel);
    final name = kSentryDefs[g.sentryTypes[g.sentrySel]].name;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (g.sentryMode)
        Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          color: const Color(0xAA000000),
          child: Text(
              Platform.isAndroid
                  ? 'SENTRY MODE  $name: aim, then tap Place'
                  : 'SENTRY MODE  $name  -  click or Enter: place  -  1-5: select  -  F: repair  -  B: exit',
              style: jp(12, color: Pal.gold, weight: FontWeight.w500)),
        ),
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < kSentrySlots; i++) _slot(i),
        _btn('PLACE\n${Platform.isAndroid ? '' : '(B)'}', Pal.gold, () {
          g.sentryMode = true;
          g.sentryPlace();
        }),
        _btn(repairCost > 0 ? 'REPAIR\n$repairCost coins' : 'REPAIR', repairCost > 0 ? const Color(0xFF9CFFB0) : Pal.goldDim, () => g.sentryRepair(g.sentrySel)),
      ]),
    ]);
  }
}

/// Flight time and salvo readiness of the Sky Mech supply.
class _MechBar extends StatelessWidget {
  final Game g;
  const _MechBar({required this.g});
  @override
  Widget build(BuildContext context) {
    final rocket = g.mechKind == 1;
    final ready = g.mechCd <= 0;
    final col = rocket ? const Color(0xFFFF9A5A) : const Color(0xFF9FE8FF);
    return Container(
      width: 320,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xAA0A0508), borderRadius: BorderRadius.circular(8), border: Border.all(color: col, width: 1.5)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Text(rocket ? '翔 Rocket Mech' : '空 Missile Mech', style: jp(13, color: col)),
          const Spacer(),
          Text('${g.mechT.ceil()}s', style: jp(15, color: g.mechT < 10 ? const Color(0xFFFF8A8A) : Pal.gold)),
        ]),
        const SizedBox(height: 3),
        ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: (g.mechT / kMechSeconds).clamp(0.0, 1.0).toDouble(), minHeight: 6, backgroundColor: const Color(0x55000000), color: col)),
        const SizedBox(height: 3),
        Text(ready ? 'FIRE: ${rocket ? '15 homing rockets' : '20 homing missiles'} ready' : 'Reloading…  ${g.mechCd.toStringAsFixed(1)}s', style: jp(11, color: ready ? Pal.jade : Pal.paper, weight: FontWeight.w500)),
      ]),
    );
  }
}
