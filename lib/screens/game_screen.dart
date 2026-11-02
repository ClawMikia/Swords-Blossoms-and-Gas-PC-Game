import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/campaign.dart';
import '../core/game.dart';
import '../core/math.dart';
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
  const GameScreen(this.cfg, {this.carry, super.key});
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
  );
  late final Ticker _ticker;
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
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) dt = 1 / 60;
    if (dt > 0.05) dt = 0.05;
    game.viewW = _size.width / _zoom;
    game.viewH = _size.height / _zoom;
    _readKeys();
    final z = _zoom;
    final m = _mouse.value;
    game.aimX = game.camX + (m.dx - _size.width / 2) / z;
    game.aimY = game.camY + (m.dy - _size.height / 2) / z;

    game.update(dt);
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
      final want = game.isWolf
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

  void _refresh() => _hud.value++;

  void _toggleMap() {
    setState(() => _mapOpen = !_mapOpen);
    _firing = false;
    _refresh();
  }

  void _quit() {
    _leaving = true;
    App.persist();
    App.audio.playMusic(0);
    Navigator.of(context)
        .pushAndRemoveUntil(shojiRoute(const TitleScreen()), (r) => false);
  }

  void _retry() {
    App.persist();
    _leaving = true;
    Navigator.of(context).pushReplacement(
        shojiRoute(GameScreen(widget.cfg, carry: widget.carry)));
  }

  void _toCampaign() {
    if (game.isWolf) {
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
    Navigator.of(context).pushReplacement(shojiRoute(GameScreen(
        GameConfig(widget.cfg.diff, widget.cfg.avatar, 0,
            campaign: c, stage: s + 1),
        carry: carry)));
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
      } else if (k == LogicalKeyboardKey.keyR && game.isWolf) {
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
      game.input.buildPressed = true;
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
              CustomPaint(
                  painter: GamePainter(game, _frame, _mouse),
                  size: Size.infinite)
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
                    if ((e.buttons & kPrimaryMouseButton) != 0) _firing = true;
                    _blockHeld = (e.buttons & kSecondaryMouseButton) != 0;
                    if ((e.buttons & kSecondaryMouseButton) != 0 &&
                        game.player.weapon.special != 3 &&
                        !game.isWolf) {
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
                  child: CustomPaint(
                      painter: GamePainter(game, _frame, _mouse),
                      size: Size.infinite),
                ),
              ),
            IgnorePointer(
                child: CustomPaint(
                    painter: PetalOverlayPainter(_petals, _frame, alpha: 0.9),
                    size: Size.infinite)),
            AnimatedBuilder(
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
            if (Platform.isAndroid && game.phase == Phase.playing && !_mapOpen)
              Positioned.fill(
                child: AndroidTouchControls(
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
                        label: 'Revive',
                        icon: Icons.healing,
                        onHoldChanged: (held) => _interacting = held),
                    if (game.isWolf)
                      TouchAction(
                          label: 'Build',
                          icon: Icons.security,
                          onTap: () => game.input.buildPressed = true),
                    TouchAction(
                        label: _mapOpen ? 'Close map' : 'Map',
                        icon: Icons.map,
                        onTap: _toggleMap),
                    TouchAction(
                      label: 'Pause',
                      icon: Icons.pause,
                      onTap: () {
                        _firing = false;
                        game.togglePause();
                        _refresh();
                      },
                    ),
                  ],
                ),
              ),
          ]),
        );
      }),
    );
  }
}
