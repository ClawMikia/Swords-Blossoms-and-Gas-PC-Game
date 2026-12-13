import '../remote/remote_bridge.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../net/net_launch.dart';
import '../net/net_session.dart';
import 'net_overlay.dart';
import '../core/city_data.dart';
import '../core/city_game.dart';
import '../core/gfx.dart';
import '../core/math.dart';
import '../core/particles.dart';
import '../render/city_painter.dart';
import '../render/sprites.dart';
import '../ui/kit.dart';
import '../ui/touch_controls.dart';
import 'title_screen.dart';

class CityScreen extends StatefulWidget {
  final CityConfig cfg;
  final NetSession? net; // multiplayer session (PvP city)
  const CityScreen(this.cfg, {this.net, super.key});
  @override
  State<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends State<CityScreen>
    with SingleTickerProviderStateMixin {
  late final CityGame game = CityGame(
    widget.cfg,
    particleCap: Platform.isAndroid ? 900 : ParticleSystem.defaultCap,
    mirror: widget.net?.isGuest ?? false,
  );
  late final Ticker _ticker;
  final FramePacer _pacer = FramePacer(); // graphics preset frame cap
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final ValueNotifier<int> _hud = ValueNotifier(0);
  final ValueNotifier<Offset> _mouse = ValueNotifier(Offset.zero);
  final FocusNode _focus = FocusNode();
  Duration _last = Duration.zero;
  Size _size = const Size(1280, 720);
  bool _firing = false, _leaving = false, _rewarded = false;
  bool _interacting = false;
  Offset _touchMove = Offset.zero;
  int _counter = 0;
  CityPhase _lastPhase = CityPhase.playing;
  bool _guestMenu = false;
  String? _netClosed;

  @override
  void initState() {
    super.initState();
    _mouse.value = Offset(_size.width / 2 + 80, _size.height / 2);
    _ticker = createTicker(_tick)..start();
    App.audio.playMusic(3);
    _netInit();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focus.dispose();
    _frame.dispose();
    _hud.dispose();
    _mouse.dispose();
    App.persist();
    super.dispose();
  }

  double get _zoom => CityPainter.zoomFor(_size, game.world.w, game.world.h);

  /// Android sticks and buttons show only while the run is live and nothing covers it.
  bool get _touchShown =>
      game.phase == CityPhase.playing &&
      !_guestMenu &&
      _netClosed == null;

  void _readKeys() {
    final i = game.input;
    if (Platform.isAndroid) {
      i.up = _touchMove.dy < -0.15;
      i.down = _touchMove.dy > 0.15;
      i.left = _touchMove.dx < -0.15;
      i.right = _touchMove.dx > 0.15;
      i.interact = _interacting;
    } else {
      final kb = HardwareKeyboard.instance;
      bool down(String a, LogicalKeyboardKey alt) =>
          kb.isLogicalKeyPressed(App.key(a)) || kb.isLogicalKeyPressed(alt);
      i.up = down('up', LogicalKeyboardKey.arrowUp);
      i.down = down('down', LogicalKeyboardKey.arrowDown);
      i.left = down('left', LogicalKeyboardKey.arrowLeft);
      i.right = down('right', LogicalKeyboardKey.arrowRight);
      i.interact = kb.isLogicalKeyPressed(App.key('interact'));
    }
    i.fire = _firing && game.phase == CityPhase.playing;
  }

  void _tick(Duration elapsed) {
    if (!_pacer.shouldRun(elapsed)) return;
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) dt = 1 / 60;
    if (dt > 0.05) dt = 0.05;
    game.viewW = _size.width / _zoom;
    game.viewH = _size.height / _zoom;
    if (Platform.isAndroid && !_touchShown) {
      // a stick removed mid-drag never reports its release
      _touchMove = Offset.zero;
      _firing = false;
      _interacting = false;
    }
    _readKeys();
    final z = _zoom;
    RemoteBridge.drive(game.input, _mouse, _size);
    RemoteBridge.overlay = game.phase != CityPhase.playing || _guestMenu;
    final m = _mouse.value;
    game.aimX = game.camX + (m.dx - _size.width / 2) / z;
    game.aimY = game.camY + (m.dy - _size.height / 2) / z;
    game.update(dt);
    _netTick(dt);
    final p = game.player;
    for (final e in game.sfx) {
      final d = distD(e.x, e.y, p.x, p.y);
      final att = (1 - d / 1100).clamp(0.1, 1.0).toDouble();
      App.audio.sfx(e.name, vol: e.vol * att);
    }
    game.sfx.clear();
    if (game.phase == CityPhase.gameOver && _lastPhase != CityPhase.gameOver) {
      App.audio.stopMusic();
      _firing = false;
      if (!_rewarded) {
        _rewarded = true;
        final s = App.save;
        s.honor += game.honor;
        s.honorEarned += game.honor;
        s.totalKills += game.infected;
        s.enfKills += game.enfDowned;
        if (game.enfDowned >= 5) s.ach.add('city_fight5');
        if (s.enfKills >= 50) s.ach.add('city_fight50');
        App.persist();
      }
    }
    _frame.value++;
    _counter++;
    if (_counter % 3 == 0 || game.phase != _lastPhase) _hud.value++;
    _lastPhase = game.phase;
  }

  // ───────────────────────── multiplayer ─────────────────────────
  bool get _isGuest => widget.net?.isGuest ?? false;

  void _netInit() {
    final n = widget.net;
    if (n == null) return;
    n.onLobby = null;
    n.onClosed = (why) {
      if (mounted && !_leaving) setState(() => _netClosed = why);
    };
    if (n.isHost) {
      game.hostName = n.myName;
      for (final lp in n.players) {
        if (lp.pid != 0) game.addPeer(lp.pid, lp.name, lp.pick);
      }
      n.onGuestLeft = (pid) => game.removePeer(pid);
    } else {
      n.onSnap = (m) {
        game.netApplySnapshot(m, n.myPid);
        for (final e in n.newEvents(m)) {
          game.sfx.add(CSfx(e[1] as String, (e[2] as num).toDouble(),
              (e[3] as num).toDouble(), (e[4] as num).toDouble() / 100));
        }
      };
      n.onStart = _netRestart;
    }
  }

  void _netTick(double dt) {
    final n = widget.net;
    if (n == null || n.closed) return;
    if (n.isHost) {
      for (final e in game.sfx) {
        n.pushEvent(e.name, e.x, e.y, e.vol);
      }
      for (final lp in n.players) {
        if (lp.pid == 0) continue;
        final gi = n.inputs[lp.pid];
        if (gi != null) game.netFeed(lp.pid, gi.data);
      }
      if (n.due(dt)) n.sendSnapshot(game.netSnapshot(n.eventsForSnapshot()));
    } else if (n.due(dt)) {
      n.sendInput(game.netGuestInput());
    }
  }

  void _netRestart(Map<String, dynamic> m) {
    final n = widget.net;
    if (n == null || _leaving || !mounted) return;
    _leaving = true;
    final cfg = Map<String, dynamic>.from((m['cfg'] as Map?) ?? const {});
    Navigator.of(context).pushReplacement(shojiRoute(buildNetScreen(n, cfg)));
  }

  CZ? _zOf(NetSession n, int pid) {
    if (pid == n.myPid) return game.player;
    if (n.isHost) {
      for (final p in game.peers) {
        if (p.pid == pid) return p.z;
      }
      return null;
    }
    return game.mirrorState?.peers[pid];
  }

  String _mmss(double t) {
    final s = t.ceil().clamp(0, 99999).toInt();
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  Widget _netOverlay() {
    final n = widget.net;
    if (n == null) return const SizedBox.shrink();
    final board = game.pvpBoard();
    final entries = <RosterEntry>[];
    for (final p in n.players) {
      final z = _zOf(n, p.pid);
      var frags = 0;
      for (final r in board) {
        if (r.pid == p.pid) frags = r.frags;
      }
      entries.add(RosterEntry(p.name,
          z == null || z.maxHp <= 0 ? -1 : z.hp / z.maxHp, z?.downed ?? false,
          extra: '$frags'));
    }
    String? title, body;
    var showBoard = false;
    final actions = <Widget>[];
    Widget leave() => SamuraiButton(
        label: 'Leave game',
        kanji: '退',
        width: 210,
        height: 46,
        fontSize: 16,
        onTap: _quit);
    if (_netClosed != null) {
      title = 'Connection ended';
      body = _netClosed;
      actions.add(leave());
    } else if (n.isGuest && _guestMenu) {
      title = 'Menu';
      body = 'The match keeps running for the others.';
      actions.add(SamuraiButton(
          label: 'Resume',
          kanji: '続',
          width: 180,
          height: 46,
          fontSize: 16,
          onTap: () => setState(() => _guestMenu = false)));
      actions.add(leave());
    } else if (game.phase == CityPhase.gameOver &&
        (n.isGuest || game.peers.isNotEmpty)) {
      title = 'Match over';
      body = board.isEmpty
          ? 'The city is quiet again.'
          : '${board.first.name} leads the city!';
      showBoard = true;
      if (n.isHost) {
        actions.add(SamuraiButton(
            label: 'Play again',
            kanji: '再',
            primary: true,
            width: 210,
            height: 46,
            fontSize: 16,
            onTap: _retry));
      } else {
        actions.add(Text('Waiting for the host…',
            style: jp(13, color: Pal.goldDim, weight: FontWeight.w500)));
      }
      actions.add(leave());
    } else if (n.isGuest && game.phase == CityPhase.levelUp) {
      title = 'Level up';
      body = 'The host is choosing an upgrade.';
      actions.add(leave());
    } else if (n.isGuest && game.phase == CityPhase.paused) {
      title = 'Paused';
      body = 'The host paused the game.';
      actions.add(leave());
    }
    final timer = (n.isHost ? game.peers.isNotEmpty : game.matchT > 0)
        ? _mmss(game.matchT)
        : null;
    return Positioned.fill(
      child: Stack(children: [
        NetRoster(entries: entries, timer: timer),
        if (title != null)
          NetModal(
              title: title,
              body: body ?? '',
              board: showBoard ? board : null,
              actions: actions),
      ]),
    );
  }

  void _refresh() => _hud.value++;

  void _quit() {
    _leaving = true;
    widget.net?.leave();
    App.persist();
    App.audio.playMusic(0);
    Navigator.of(context)
        .pushAndRemoveUntil(shojiRoute(const TitleScreen()), (r) => false);
  }

  void _retry() {
    if (_leaving) return;
    _leaving = true;
    App.persist();
    final n = widget.net;
    if (n != null && n.isHost) n.hostStart(netCfgOfCity(widget.cfg));
    Navigator.of(context)
        .pushReplacement(shojiRoute(CityScreen(widget.cfg, net: n)));
  }

  static const _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3
  ];

  bool _isBound(LogicalKeyboardKey k) {
    if (k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.arrowRight) return true;
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.tab)
      return true;
    for (final a in Keys.actions) {
      if (k == App.key(a)) return true;
    }
    return false;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    final k = e.logicalKey;
    if (e is! KeyDownEvent)
      return _isBound(k) ? KeyEventResult.handled : KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.tab) return KeyEventResult.handled;
    if (_netClosed != null) {
      if (k == LogicalKeyboardKey.enter ||
          k == LogicalKeyboardKey.escape ||
          k == LogicalKeyboardKey.backspace) _quit();
      return KeyEventResult.handled;
    }
    if (_isGuest) {
      final pk = k == App.key('pause');
      if (_guestMenu) {
        if (pk || k == LogicalKeyboardKey.enter) {
          setState(() => _guestMenu = false);
        } else if (k == LogicalKeyboardKey.keyT ||
            k == LogicalKeyboardKey.backspace) {
          _quit();
        }
        return KeyEventResult.handled;
      }
      if (game.phase != CityPhase.playing) {
        if (pk ||
            k == LogicalKeyboardKey.keyT ||
            k == LogicalKeyboardKey.backspace) _quit();
        return KeyEventResult.handled;
      }
      if (pk) {
        setState(() => _guestMenu = true);
        _firing = false;
        return KeyEventResult.handled;
      }
    } else if (widget.net != null &&
        game.phase == CityPhase.gameOver &&
        game.peers.isNotEmpty) {
      // multiplayer results: R plays again, T / Esc leaves (handled below by the normal game-over keys)
    }
    final phase = game.phase;
    final enter =
        k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter;
    if (phase == CityPhase.gameOver) {
      if (enter || k == LogicalKeyboardKey.keyR) {
        _retry();
      } else if (k == LogicalKeyboardKey.keyT ||
          k == App.key('pause') ||
          k == LogicalKeyboardKey.backspace) {
        _quit();
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }
    if (phase == CityPhase.paused) {
      if (enter || k == App.key('pause')) {
        game.togglePause();
      } else if (k == LogicalKeyboardKey.keyX) {
        game.abandon();
      } else if (k == LogicalKeyboardKey.keyT) {
        _quit();
      } else {
        return KeyEventResult.ignored;
      }
      _refresh();
      return KeyEventResult.handled;
    }
    if (phase == CityPhase.levelUp) {
      for (var i = 0; i < 3; i++) {
        if (k == _digits[i]) {
          game.chooseUpgrade(i);
          _refresh();
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    }
    if (k == App.key('pause')) {
      game.togglePause();
      _firing = false;
      _refresh();
      return KeyEventResult.handled;
    }
    if (k == App.key('melee') || k == App.key('dash')) {
      game.input.burst = true;
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(builder: (context, c) {
        _size = Size(c.maxWidth, c.maxHeight);
        return Focus(
          focusNode: _focus,
          autofocus: !Platform.isAndroid,
          canRequestFocus: !Platform.isAndroid,
          onKeyEvent: Platform.isAndroid ? null : _onKey,
          child: Stack(fit: StackFit.expand, children: [
            if (Platform.isAndroid)
              RepaintBoundary(
                child: CustomPaint(
                    painter: CityPainter(game, _frame, _mouse),
                    size: Size.infinite),
              )
            else
              MouseRegion(
                cursor: SystemMouseCursors.none,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerHover: (e) => _mouse.value = e.localPosition,
                  onPointerMove: (e) => _mouse.value = e.localPosition,
                  onPointerDown: (e) {
                    _focus.requestFocus();
                    _mouse.value = e.localPosition;
                    if (game.phase != CityPhase.playing) return;
                    if ((e.buttons & kPrimaryMouseButton) != 0) _firing = true;
                    if ((e.buttons & kSecondaryMouseButton) != 0)
                      game.input.burst = true;
                  },
                  onPointerUp: (e) => _firing = false,
                  onPointerCancel: (e) => _firing = false,
                  child: RepaintBoundary(
                    child: CustomPaint(
                        painter: CityPainter(game, _frame, _mouse),
                        size: Size.infinite),
                  ),
                ),
              ),
            // own layer: the HUD is no longer re-recorded every time the city scene repaints
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _hud,
                builder: (_, __) => _CityHud(
                    g: game, refresh: _refresh, quit: _quit, retry: _retry),
              ),
            ),
            if (widget.net != null)
              AnimatedBuilder(
                  animation: _hud, builder: (_, __) => _netOverlay()),
            if (Platform.isAndroid)
              Positioned.fill(
                // follows the HUD notifier, so phase changes (shop, level-up,
                // pause) add and remove the controls without a full rebuild
                child: AnimatedBuilder(
                  animation: _hud,
                  builder: (_, __) => _touchShown
                      ? AndroidTouchControls(
                      onMove: (direction) => _touchMove = direction,
                      onAim: (direction) {
                        final reach = _size.shortestSide * 0.48;
                        _mouse.value = Offset(
                            _size.width / 2 + direction.dx * reach,
                            _size.height / 2 + direction.dy * reach);
                        _firing = direction.distance > 0.12;
                      },
                      onFireChanged: (active) => _firing = active,
                      actions: [
                        TouchAction(
                            label: 'Burst',
                            icon: Icons.bolt,
                            onTap: () => game.input.burst = true),
                        TouchAction(
                            label: 'Revive',
                            icon: Icons.healing,
                            onHoldChanged: (held) => _interacting = held),
                        TouchAction(
                          label: 'Pause',
                          icon: Icons.pause,
                          onTap: () {
                            _firing = false;
                            if (_isGuest) {
                              setState(() => _guestMenu = true);
                              return;
                            }
                            game.togglePause();
                            _refresh();
                          },
                        ),
                      ],
                    )
                      : const SizedBox.shrink(),
                ),
              ),
          ]),
        );
      }),
    );
  }
}

// ───────────────────────── HUD ─────────────────────────
class _CityHud extends StatelessWidget {
  final CityGame g;
  final VoidCallback refresh, quit, retry;
  const _CityHud(
      {required this.g,
      required this.refresh,
      required this.quit,
      required this.retry});

  String _time(double t) {
    final m = (t ~/ 60).toString().padLeft(2, '0'),
        s = (t.floor() % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = g.player;
    final wl = g.wantedLevel;
    return Stack(children: [
      // health, burst, xp
      Positioned(
        left: 14,
        top: 12,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: const Color(0xAA0A0610),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Pal.goldDim)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(g.zdef.kanji, style: jp(22, color: Pal.sakura)),
              const SizedBox(width: 8),
              SBar(
                  frac: p.hp / p.maxHp,
                  color: p.hp / p.maxHp > 0.35 ? Pal.jade : Pal.crimsonBright,
                  width: 220,
                  height: 16,
                  label: Text('${p.hp.round()} / ${p.maxHp.round()}',
                      style: jp(10, color: Colors.white))),
            ]),
            const SizedBox(height: 6),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('爆', style: jp(18, color: const Color(0xFF9AE04A))),
              const SizedBox(width: 8),
              SBar(
                  frac: g.burstFrac,
                  color:
                      g.burstFrac >= 1 ? const Color(0xFF9AE04A) : Pal.goldDim,
                  width: 220,
                  height: 12,
                  label: Text(
                      g.burstFrac >= 1
                          ? (Platform.isAndroid
                              ? 'BURST READY'
                              : 'BURST READY  (Right-click / ${keyHint(App.key('melee'))})')
                          : 'Burst',
                      style: jp(9, color: Colors.white))),
            ]),
            const SizedBox(height: 6),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Lv ${g.level}', style: jp(15, color: Pal.gold)),
              const SizedBox(width: 8),
              SBar(
                  frac: g.xp / g.xpNeed,
                  color: Pal.sakura,
                  width: 190,
                  height: 9),
            ]),
          ]),
        ),
      ),
      // wanted level: sakura blossoms, one kanji each
      Positioned(
        top: 10,
        left: 0,
        right: 0,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: const Color(0xAA0A0610),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: wl > 0 ? Pal.crimsonBright : Pal.goldDim,
                    width: 1.6)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < 7; i++)
                  _Sakura(index: i, active: i < wl, clock: g.clock),
              ]),
              Text(wl == 0 ? 'No one is looking' : kWantedNames[wl - 1],
                  style: jp(11,
                      color: wl == 0 ? Pal.sakuraPale : Pal.crimsonBright,
                      weight: FontWeight.w600)),
            ]),
          ),
        ),
      ),
      // stats
      Positioned(
        right: 14,
        top: 12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              color: const Color(0xAA0A0610),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Pal.goldDim)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('感染 ${g.infected}',
                style: jp(16, color: const Color(0xFF9AE04A))),
            const SizedBox(width: 14),
            Text('従者 ${g.convertCount}/${g.convertCap}',
                style: jp(14, color: Pal.sakura, weight: FontWeight.w600)),
            const SizedBox(width: 14),
            Text(_time(g.time), style: jp(16, color: Pal.paper)),
          ]),
        ),
      ),
      // allies
      Positioned(
        left: 14,
        bottom: 14,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final a in g.allies.where((a) => !a.isConvert))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(a.def >= 0 ? kCityZombies[a.def].kanji : '',
                    style: jp(16, color: Pal.sakura)),
                const SizedBox(width: 6),
                SBar(
                    frac: a.hp / a.maxHp,
                    color: a.downed ? Pal.crimsonBright : Pal.jade,
                    width: 110,
                    height: 9),
                if (a.downed)
                  Text(
                      Platform.isAndroid
                          ? '  DOWN — hold Revive'
                          : '  DOWN — hold ${keyHint(App.key('interact'))} to revive',
                      style: jp(11,
                          color: Pal.crimsonBright, weight: FontWeight.w600)),
              ]),
            ),
        ]),
      ),
      Positioned(
        bottom: 12,
        right: 14,
        child: Platform.isAndroid
            ? const SizedBox.shrink()
            : Text(
                'Left-click: bad breath   ·   Right-click / ${keyHint(App.key('melee'))}: burst   ·   Esc: pause',
                style: jp(12, color: Pal.sakuraPale, weight: FontWeight.w500)),
      ),
      if (p.downed)
        Positioned(
          top: 120,
          left: 0,
          right: 0,
          child: Center(
            child: Text(
                g.allies.any((a) => !a.downed && !a.isConvert)
                    ? 'You are down — an ally is coming to revive you…'
                    : 'You are down.',
                style: jp(20, color: Pal.crimsonBright)),
          ),
        ),
      if (g.phase == CityPhase.levelUp) _levelUp(),
      if (g.phase == CityPhase.paused) _paused(),
      if (g.phase == CityPhase.gameOver) _gameOver(),
    ]);
  }

  Widget _scrim(Widget child) => Positioned.fill(
      child: Container(
          color: const Color(0xCC000000), child: Center(child: child)));

  Widget _levelUp() {
    return _scrim(Column(mainAxisSize: MainAxisSize.min, children: [
      Text('LEVEL ${g.level}', style: jp(36, color: Pal.gold, spacing: 4)),
      Text(
          Platform.isAndroid
              ? 'Tap an upgrade to choose'
              : 'Choose an upgrade  (press 1 / 2 / 3)',
          style: jp(16, color: Pal.sakuraPale, weight: FontWeight.w500)),
      const SizedBox(height: 18),
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < g.choices.length; i++)
          GestureDetector(
            onTap: () {
              App.audio.sfx('click');
              g.chooseUpgrade(i);
              refresh();
            },
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                width: 230,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Pal.inkLight, Pal.ink],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Pal.gold, width: 2),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${i + 1}', style: jp(16, color: Pal.goldDim)),
                  Text(g.choices[i].kanji, style: jp(54, color: Pal.sakura)),
                  Text(g.choices[i].name,
                      style: jp(17, color: Pal.paper),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  Text(g.choices[i].desc,
                      style: jp(13,
                          color: Pal.sakuraPale, weight: FontWeight.w500),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  Text(
                      'Level ${g.u(g.choices[i].id)} → ${g.u(g.choices[i].id) + 1} / ${g.choices[i].max}',
                      style: jp(12, color: Pal.gold, weight: FontWeight.w500)),
                ]),
              ),
            ),
          ),
      ]),
    ]));
  }

  Widget _paused() {
    return _scrim(Column(mainAxisSize: MainAxisSize.min, children: [
      Text('休  Paused', style: jp(40, color: Pal.gold)),
      const SizedBox(height: 20),
      SamuraiButton(
          label: 'Resume',
          kanji: '続',
          primary: true,
          hint: 'Enter',
          width: 340,
          onTap: () {
            g.togglePause();
            refresh();
          }),
      const SizedBox(height: 12),
      SamuraiButton(
          label: 'End run (claim honor)',
          kanji: '終',
          hint: 'X',
          width: 340,
          onTap: () {
            g.abandon();
            refresh();
          }),
      const SizedBox(height: 12),
      SamuraiButton(
          label: 'Quit to title',
          kanji: '退',
          hint: 'T',
          width: 340,
          onTap: quit),
    ]));
  }

  Widget _gameOver() {
    return _scrim(Container(
      width: 560,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: const Color(0xEE120A10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Pal.crimsonBright, width: 2.5)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(g.quitHonor ? '終  Run ended' : '屍  The outbreak is over',
            style: jp(34, color: Pal.crimsonBright)),
        const SizedBox(height: 14),
        Wrap(
            spacing: 26,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              Text('Infected  ${g.infected}',
                  style: jp(18, color: const Color(0xFF9AE04A))),
              Text('Followers made  ${g.converted}',
                  style: jp(18, color: Pal.sakura)),
              Text(
                  'Survived  ${(g.time ~/ 60).toString().padLeft(2, '0')}:${(g.time.floor() % 60).toString().padLeft(2, '0')}',
                  style: jp(18, color: Pal.paper)),
              Text(
                  'Top wanted  ${g.maxWanted == 0 ? '-' : kWantedKanji[g.maxWanted - 1]}',
                  style: jp(18, color: Pal.gold)),
              Text('Level  ${g.level}', style: jp(18, color: Pal.gold)),
            ]),
        const SizedBox(height: 14),
        Text('+${g.honor} honor', style: jp(30, color: Pal.gold)),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SamuraiButton(
              label: 'Again',
              kanji: '再',
              primary: true,
              hint: 'R',
              width: 220,
              onTap: retry),
          const SizedBox(width: 14),
          SamuraiButton(
              label: 'Title', kanji: '戻', hint: 'T', width: 220, onTap: quit),
        ]),
      ]),
    ));
  }
}

/// One wanted level: a sakura blossom holding a single kanji.
class _Sakura extends StatelessWidget {
  final int index;
  final bool active;
  final double clock;
  const _Sakura(
      {required this.index, required this.active, required this.clock});
  @override
  Widget build(BuildContext context) {
    final pulse = active ? 1 + 0.08 * math.sin(clock * 6 + index) : 1.0;
    return SizedBox(
      width: 46,
      height: 46,
      child: Stack(alignment: Alignment.center, children: [
        Transform.scale(
            scale: pulse,
            child: CustomPaint(
                size: const Size(46, 46),
                painter: _SakuraPainter(active, clock + index))),
        Text(kWantedKanji[index],
            style: jp(17,
                color:
                    active ? const Color(0xFF7A1030) : const Color(0xFF6A6068),
                shadows: const [])),
      ]),
    );
  }
}

class _SakuraPainter extends CustomPainter {
  final bool active;
  final double t;
  _SakuraPainter(this.active, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    if (active) {
      glow(canvas, c.dx, c.dy, 22, 0xFFFF7AA8, alpha: 0.7);
      drawBlossom(canvas, c.dx, c.dy, 21, 0xFFFFB7C5, rot: t * 0.3);
    } else {
      drawBlossom(canvas, c.dx, c.dy, 19, 0xFF3A3038, rot: 0.2);
    }
  }

  @override
  bool shouldRepaint(covariant _SakuraPainter old) =>
      old.active != active || old.t != t;
}
