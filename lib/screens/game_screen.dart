import '../remote/remote_bridge.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/entities.dart';
import '../net/net_launch.dart';
import '../net/net_session.dart';
import 'net_overlay.dart';
import '../core/campaign.dart';
import '../core/game.dart';
import '../core/math.dart';
import '../core/gfx.dart';
import '../core/round9_data.dart';
import '../core/particles.dart';
import '../render/game_painter.dart';
import '../ui/kit.dart';
import '../ui/touch_controls.dart';
import 'campaign_screen.dart';
import 'hud.dart';
import 'title_screen.dart';

class GameScreen extends StatefulWidget {
  final GameConfig cfg;
  final CarryState? carry; // campaign: gear carried from the previous stage
  final NetSession? net; // multiplayer session (Campaign / Survival only, never Lone Wolf)
  const GameScreen(this.cfg, {this.carry, this.net, super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final Game game = Game(
    widget.cfg,
    App.save,
    carry: widget.carry,
    particleCap: Platform.isAndroid ? 900 : ParticleSystem.defaultCap,
    mirror: widget.net?.isGuest ?? false,
  );
  late final Ticker _ticker;
  final FramePacer _pacer = FramePacer(); // graphics preset frame cap
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final ValueNotifier<int> _hud = ValueNotifier(0);
  final ValueNotifier<Offset> _mouse = ValueNotifier(Offset.zero);
  final FocusNode _focus = FocusNode();
  late final PetalField _petals;

  Duration _last = Duration.zero;
  Size _size = const Size(1280, 720);
  bool _firing = false, _mapOpen = false, _blockHeld = false;
  bool _interacting = false;
  Offset _touchMove = Offset.zero;
  int _counter = 0, _lastMusic = -1;
  bool _leaving = false;
  Phase _lastPhase = Phase.playing;
  bool _guestMenu = false;
  String? _netClosed;

  @override
  void initState() {
    super.initState();
    _petals = PetalField(Platform.isAndroid ? 70 : 150, math.Random());
    for (final p in _petals.petals) {
      p.color = mixColor(p.color, game.world.map.petal, 0.55);
    }
    _mouse.value = Offset(_size.width / 2 + 80, _size.height / 2);
    _ticker = createTicker(_tick)..start();
    App.audio.playMusic(game.isWolf ? 4 : (game.isCampaign ? 1 : 2));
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

  double get _zoom => GamePainter.zoomFor(_size, game.world.w, game.world.h);

  /// Android sticks and buttons show only while the run is live and nothing covers it.
  bool get _touchShown =>
      game.phase == Phase.playing && !_mapOpen &&
      !_guestMenu &&
      _netClosed == null &&
      !game.swapOpen;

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
    i.fire = _firing && !_mapOpen && game.phase == Phase.playing;
    i.block = _blockHeld && !_mapOpen && game.phase == Phase.playing;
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
    RemoteBridge.overlay = game.phase != Phase.playing || game.swapOpen || _guestMenu;
    final m = _mouse.value;
    game.aimX = game.camX + (m.dx - _size.width / 2) / z;
    game.aimY = game.camY + (m.dy - _size.height / 2) / z;

    game.update(dt);
    _netTick(dt);
    _petals.update(dt, wind: 0.03 + 0.02 * math.sin(game.clock * 0.3));

    // audio events
    final p = game.player;
    for (final e in game.sfx) {
      final d = distD(e.x, e.y, p.x, p.y);
      final att = (1 - d / 1300).clamp(0.12, 1.0).toDouble();
      App.audio.sfx(e.name, vol: e.vol * att);
    }
    game.sfx.clear();
    if (game.phase != Phase.gameOver && game.phase != Phase.victory) {
      // survival always plays the horde music; campaign keeps the calm track until a boss / horde / final stand
      final want = game.isSpecial
          ? 5 + game.cfg.special
          : game.isWolf
          ? 4
          : ((!game.isCampaign ||
                  game.bossWave ||
                  game.hordeActive ||
                  game.finalStand)
              ? 2
              : 1);
      if (want != _lastMusic) {
        _lastMusic = want;
        App.audio.playMusic(want);
      }
    }
    if (game.nextStageRequested && !_leaving) {
      game.nextStageRequested = false;
      _nextStage();
      return;
    }
    if (game.needsSave) {
      game.needsSave = false;
      App.persist();
    }
    if ((game.phase == Phase.gameOver || game.phase == Phase.victory) &&
        _lastPhase != game.phase) {
      App.audio.stopMusic();
      _firing = false;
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
      for (final lp in n.players) {
        if (lp.pid != 0) game.addRemotePlayer(lp.pid, lp.name, lp.pick);
      }
      n.onGuestLeft = (pid) => game.netRemovePeer(pid);
    } else {
      n.onSnap = (m) {
        game.netApplySnapshot(m, n.myPid);
        for (final e in n.newEvents(m)) {
          game.sfx.add(SfxEvent(e[1] as String, (e[2] as num).toDouble(), (e[3] as num).toDouble(), (e[4] as num).toDouble() / 100));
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

  Fighter? _fighterOf(NetSession n, int pid) {
    if (pid == n.myPid) return game.player;
    if (n.isHost) {
      for (final a in game.allies) {
        if (a.pid == pid) return a;
      }
      return null;
    }
    return game.mirrorState?.peerAllies[pid];
  }

  Widget _netOverlay() {
    final n = widget.net;
    if (n == null) return const SizedBox.shrink();
    final entries = <RosterEntry>[];
    for (final p in n.players) {
      final f = _fighterOf(n, p.pid);
      entries.add(RosterEntry(p.name, f == null || f.maxHp <= 0 ? -1 : f.hp / f.maxHp, f?.downed ?? false));
    }
    String? title, body;
    final actions = <Widget>[];
    Widget leave() => SamuraiButton(label: 'Leave game', kanji: '退', width: 210, height: 46, fontSize: 16, onTap: _quit);
    if (_netClosed != null) {
      title = 'Connection ended';
      body = _netClosed;
      actions.add(leave());
    } else if (n.isGuest) {
      if (_guestMenu) {
        title = 'Menu';
        body = 'The game keeps running for the others.';
        actions.add(SamuraiButton(label: 'Resume', kanji: '続', width: 180, height: 46, fontSize: 16, onTap: () => setState(() => _guestMenu = false)));
        actions.add(leave());
      } else {
        switch (game.phase) {
          case Phase.paused:
            title = 'Paused';
            body = 'The host paused the game.';
            break;
          case Phase.levelUp:
            title = 'Level up';
            body = 'The host is choosing an upgrade.';
            break;
          case Phase.shop:
            title = 'Shop';
            body = 'The host is shopping for the team.';
            break;
          case Phase.stageClear:
            title = 'Stage cleared!';
            body = 'Waiting for the host to continue.';
            break;
          case Phase.gameOver:
            title = 'Defeated';
            body = 'Wave ${game.wave}  ·  ${game.kills} kills  ·  score ${game.score}\nThe host can start a new run.';
            break;
          case Phase.victory:
            title = 'Victory!';
            body = '${game.kills} kills  ·  score ${game.score}\nWaiting for the host.';
            break;
          case Phase.playing:
            break;
        }
        if (title != null) actions.add(leave());
      }
    }
    return Positioned.fill(
      child: Stack(children: [
        NetRoster(entries: entries),
        if (title != null) NetModal(title: title, body: body ?? '', actions: actions),
      ]),
    );
  }

  void _refresh() => _hud.value++;

  void _toggleMap() {
    setState(() => _mapOpen = !_mapOpen);
    _firing = false;
    _refresh();
  }

  void _quit() {
    _leaving = true;
    widget.net?.leave();
    App.persist();
    App.audio.playMusic(0);
    Navigator.of(context)
        .pushAndRemoveUntil(shojiRoute(const TitleScreen()), (r) => false);
  }

  void _retry() {
    App.persist();
    _leaving = true;
    final n = widget.net;
    if (n != null && n.isHost) n.hostStart(netCfgOfGame(widget.cfg));
    Navigator.of(context).pushReplacement(
        shojiRoute(GameScreen(widget.cfg, carry: widget.carry, net: n)));
  }

  void _toCampaign() {
    if (widget.net != null) {
      _quit();
      return;
    }
    if (game.isWolf || game.isSpecial) {
      _retry();
      return;
    }
    App.persist();
    _leaving = true;
    App.audio.playMusic(0);
    Navigator.of(context).pushAndRemoveUntil(
        shojiRoute(const CampaignScreen()), (r) => r.isFirst);
  }

  void _nextStage() {
    final c = widget.cfg.campaign, s = widget.cfg.stage;
    if (c < 0 || s + 1 >= kCampaigns[c].stageCount) return;
    _leaving = true;
    final carry = game.exportCarry();
    App.persist();
    final n = widget.net;
    if (n != null && n.isHost) n.hostStart(netCfgOfGame(widget.cfg, stage: s + 1));
    Navigator.of(context).pushReplacement(shojiRoute(GameScreen(
        GameConfig(widget.cfg.diff, widget.cfg.avatar, 0,
            campaign: c, stage: s + 1),
        carry: carry,
        net: n)));
  }

  static const _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  /// Keys the game uses; they are always swallowed so Flutter's focus traversal never reacts to them.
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
      if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.backspace) _quit();
      return KeyEventResult.handled;
    }
    if (_isGuest) {
      final pk = k == App.key('pause');
      if (_guestMenu) {
        if (pk || k == LogicalKeyboardKey.enter) {
          setState(() => _guestMenu = false);
        } else if (k == LogicalKeyboardKey.keyT || k == LogicalKeyboardKey.backspace) {
          _quit();
        }
        return KeyEventResult.handled;
      }
      if (game.phase != Phase.playing) {
        if (pk || k == LogicalKeyboardKey.keyT || k == LogicalKeyboardKey.backspace) _quit();
        return KeyEventResult.handled;
      }
      if (pk) {
        if (_mapOpen) {
          _toggleMap();
        } else {
          setState(() => _guestMenu = true);
          _firing = false;
        }
        return KeyEventResult.handled;
      }
    }
    if (game.swapOpen) {
      for (var i = 0;
          i < _digits.length && i < game.player.weapons.length;
          i++) {
        if (k == _digits[i]) {
          game.resolveSwap(i);
          setState(() {});
          return KeyEventResult.handled;
        }
      }
      if (k == LogicalKeyboardKey.keyX ||
          k == LogicalKeyboardKey.escape ||
          k == LogicalKeyboardKey.backspace ||
          k == LogicalKeyboardKey.enter) {
        game.resolveSwap(-1);
        setState(() {});
      }
      return KeyEventResult.handled;
    }
    final phase = game.phase;
    final enter =
        k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter;
    // end screens: keyboard shortcuts for every button
    if (phase == Phase.gameOver) {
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
    if (phase == Phase.victory) {
      if (enter) {
        _toCampaign();
      } else if (k == LogicalKeyboardKey.keyR && (game.isWolf || game.isSpecial)) {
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
    if (phase == Phase.paused) {
      if (enter) {
        game.togglePause();
        _refresh();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.keyX) {
        game.abandon();
        _refresh();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.keyT) {
        _quit();
        return KeyEventResult.handled;
      }
    }
    if (k == App.key('pause')) {
      if (_mapOpen) {
        _toggleMap();
      } else if (phase == Phase.playing || phase == Phase.paused) {
        game.togglePause();
        _firing = false;
        _refresh();
      }
      return KeyEventResult.handled;
    }
    if (phase == Phase.levelUp) {
      for (var i = 0; i < 3; i++) {
        if (k == _digits[i]) {
          game.chooseUpgrade(i);
          _refresh();
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    }
    if (phase == Phase.stageClear) {
      if (k == LogicalKeyboardKey.enter ||
          k == LogicalKeyboardKey.numpadEnter) {
        game.openStageShop();
        _refresh();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.keyN) {
        game.requestNextStage();
        _refresh();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (phase == Phase.shop) {
      if (enter) {
        game.nextWave();
        _refresh();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.arrowDown ||
          k == LogicalKeyboardKey.arrowUp) {
        game.shopMove(k == LogicalKeyboardKey.arrowDown ? 1 : -1);
        _refresh();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.keyB) {
        game.shopActivate();
        _refresh();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight) {
        game.supplyMove(k == LogicalKeyboardKey.arrowRight ? 1 : -1);
        _refresh();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.keyV) {
        game.supplyActivate();
        _refresh();
        return KeyEventResult.handled;
      }
      for (var i = 0; i < game.shopItems.length && i < _digits.length; i++) {
        if (k == _digits[i]) {
          game.shopBuyItem(i);
          _refresh();
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    }
    if (phase != Phase.playing) return KeyEventResult.ignored;
    if (game.sentryEnabled && game.sentryMode) {
      // sentry mode: 1-5 pick a slot, Enter places at the aim point, F repairs the selected sentry
      for (var i = 0; i < kSentrySlots && i < _digits.length; i++) {
        if (k == _digits[i]) {
          game.sentrySelect(i);
          _refresh();
          return KeyEventResult.handled;
        }
      }
      if (enter) {
        game.sentryPlace();
        _refresh();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.keyF) {
        game.sentryRepair(game.sentrySel);
        _refresh();
        return KeyEventResult.handled;
      }
    }
    if (k == App.key('map')) {
      _toggleMap();
      return KeyEventResult.handled;
    }
    if (k == App.key('reload')) {
      game.input.reloadPressed = true;
      return KeyEventResult.handled;
    }
    if (k == App.key('melee')) {
      game.input.bashPressed = true;
      return KeyEventResult.handled;
    }
    if (k == App.key('dash')) {
      game.input.dashPressed = true;
      return KeyEventResult.handled;
    }
    if (k == App.key('build')) {
      if (game.sentryEnabled) {
        game.sentryToggleMode(); // Survival: B opens / closes sentry placement
        _refresh();
      } else {
        game.input.buildPressed = true;
      }
      return KeyEventResult.handled;
    }
    if (k == App.key('support')) {
      game.input.supportPressed = true;
      return KeyEventResult.handled;
    }
    if (k == App.key('supportNext')) {
      game.input.supportNext = true;
      return KeyEventResult.handled;
    }
    if (k == App.key('supportDoc')) {
      game.input.supportDoc = true;
      return KeyEventResult.handled;
    }
    if (k == App.key('prevWeapon')) {
      game.cycleWeapon(-1);
      return KeyEventResult.handled;
    }
    if (k == App.key('nextWeapon')) {
      game.cycleWeapon(1);
      return KeyEventResult.handled;
    }
    for (var i = 0; i < _digits.length; i++) {
      if (k == _digits[i]) {
        game.selectWeapon(i);
        return KeyEventResult.handled;
      }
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
                    painter: GamePainter(game, _frame, _mouse),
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
                    if (game.phase != Phase.playing) return;
                    if ((e.buttons & kPrimaryMouseButton) != 0) {
                      if (game.sentryEnabled && game.sentryMode) {
                        final z = _zoom;
                        game.aimX = game.camX + (e.localPosition.dx - _size.width / 2) / z;
                        game.aimY = game.camY + (e.localPosition.dy - _size.height / 2) / z;
                        game.sentryPlace();
                        _refresh();
                      } else {
                        _firing = true;
                      }
                    }
                    _blockHeld = (e.buttons & kSecondaryMouseButton) != 0;
                    if ((e.buttons & kSecondaryMouseButton) != 0 &&
                        game.player.weapon.special != 3 &&
                        !game.isWolf &&
                        !_isGuest) {
                      final z = _zoom;
                      game.setPing(
                          game.camX +
                              (e.localPosition.dx - _size.width / 2) / z,
                          game.camY +
                              (e.localPosition.dy - _size.height / 2) / z);
                    }
                  },
                  onPointerUp: (e) {
                    _firing = (e.buttons & kPrimaryMouseButton) != 0 && _firing;
                    _blockHeld = (e.buttons & kSecondaryMouseButton) != 0;
                  },
                  onPointerCancel: (e) {
                    _firing = false;
                    _blockHeld = false;
                  },
                  onPointerSignal: (s) {
                    if (s is PointerScrollEvent &&
                        game.phase == Phase.playing) {
                      game.cycleWeapon(s.scrollDelta.dy > 0 ? 1 : -1);
                    }
                  },
                  child: RepaintBoundary(
                    child: CustomPaint(
                        painter: GamePainter(game, _frame, _mouse),
                        size: Size.infinite),
                  ),
                ),
              ),
            if (_petals.petals.isNotEmpty)
              IgnorePointer(
                  child: RepaintBoundary(
                      child: CustomPaint(
                          painter: PetalOverlayPainter(_petals, _frame, alpha: 0.9),
                          size: Size.infinite))),
            // own layer: the HUD is no longer re-recorded every time the game scene repaints
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _hud,
                builder: (_, __) => GameHud(
                  g: game,
                  frame: _frame,
                  screen: _size,
                  zoom: _zoom,
                  mapOpen: _mapOpen,
                  toggleMap: _toggleMap,
                  refresh: _refresh,
                  quit: _quit,
                  retry: _retry,
                  toCampaign: _toCampaign,
                ),
              ),
            ),
            if (widget.net != null)
              AnimatedBuilder(animation: _hud, builder: (_, __) => _netOverlay()),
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
                        // keep the last aim on release, for Call and sentry Place
                        if (direction.distance > 0.12) {
                          _mouse.value = Offset(
                              _size.width / 2 + direction.dx * reach,
                              _size.height / 2 + direction.dy * reach);
                        }
                        _firing = direction.distance > 0.12;
                      },
                      onFireChanged: (active) => _firing = active,
                      actions: [
                        TouchAction(
                            label: 'Dash',
                            icon: Icons.flash_on,
                            onTap: () => game.input.dashPressed = true),
                        TouchAction(
                            label: 'Strike',
                            icon: Icons.gps_fixed,
                            onTap: () => game.input.bashPressed = true),
                        TouchAction(
                            label: 'Reload',
                            icon: Icons.refresh,
                            onTap: () => game.input.reloadPressed = true),
                        TouchAction(
                            label: game.isSpecial && game.cfg.special == 0
                                ? 'Use'
                                : 'Revive',
                            icon: Icons.healing,
                            onHoldChanged: (held) => _interacting = held),
                        if (game.isWolf)
                          TouchAction(
                              label: 'Build',
                              icon: Icons.security,
                              onTap: () => game.input.buildPressed = true),
                        if (game.player.weapon.special == 3 ||
                          (game.isSpecial && game.cfg.special == 3))
                          TouchAction(
                              label: 'Shield',
                              icon: Icons.shield,
                              onTap: () => setState(() => _blockHeld = !_blockHeld)),
                        if (game.isSpecial && game.cfg.special == 2) ...[
                          TouchAction(
                              label: 'Call',
                              icon: Icons.flight,
                              onTap: () => game.input.supportPressed = true),
                          TouchAction(
                              label: 'Air type',
                              icon: Icons.swap_horiz,
                              onTap: () => game.input.supportNext = true),
                          if (game.cfg.airCpu)
                            TouchAction(
                                label: 'Doctrine',
                                icon: Icons.tune,
                                onTap: () => game.input.supportDoc = true),
                        ],
                        if (game.sentryEnabled)
                          TouchAction(
                              label: 'Sentry',
                              icon: Icons.add_location_alt,
                              onTap: () {
                                game.sentryToggleMode();
                                _refresh();
                              }),
                        TouchAction(
                            label: _mapOpen ? 'Close map' : 'Map',
                            icon: Icons.map,
                            onTap: _toggleMap),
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
