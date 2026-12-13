import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app.dart';

const String remoteGame = 'Swords-Blossoms-and-Gas-PC-Game';

class RemoteBridge {
  static const int port = 47800;
  static String _token = '';
  static String _ips = '';
  static File get _file => File('${Directory.systemTemp.path}/remote_$remoteGame.session');

  static void _newToken() {
    _token = '${Random.secure().nextInt(900000) + 100000}';
    try {
      _file.writeAsStringSync(_token);
    } catch (e) {
      debugPrint('Session not saved: $e');
    }
    _publish();
  }

  static void _publish() {
    if (_ips.isNotEmpty) qr.value = 'sao|$_ips|$port|$_token|$remoteGame';
  }
  static final ValueNotifier<String> screen = ValueNotifier('');
  static final GlobalKey boundary = GlobalKey();
  static bool overlay = false;
  static bool _capturing = false;
  static DateTime? _sent;
  static String _mode = '';
  static final ValueNotifier<String> qr = ValueNotifier('');
  static final ValueNotifier<bool> linked = ValueNotifier(false);
  static Socket? _client;
  static Offset _move = Offset.zero, _aim = Offset.zero;
  static bool _fire = false, _block = false;
  static int _pointer = 9000;
  static NavigatorState? _nav;

  static bool get playing =>
      (screen.value == 'GameScreen' || screen.value == 'CityScreen') && !overlay;

  static Future<void> start() async {
    Timer.periodic(const Duration(milliseconds: 150), (_) => _scan());
    Timer.periodic(const Duration(milliseconds: 90), (_) => _mirror());
    try {
      _token = _file.existsSync() ? _file.readAsStringSync().trim() : '';
    } catch (e) {
      debugPrint('Session not restored: $e');
    }
    if (_token.isEmpty) _newToken();
    try {
      final server = await ServerSocket.bind(InternetAddress.anyIPv4, port);
      server.listen(_accept);
      final nets = await NetworkInterface.list(type: InternetAddressType.IPv4);
      _ips = [for (final n in nets) for (final a in n.addresses) a.address].join(',');
      _publish();
    } catch (e) {
      debugPrint('Remote unavailable: $e');
    }
  }

  static void _accept(Socket s) {
    var ok = false;
    s.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      if (!ok) {
        if (line != 'AUTH $_token') {
          s.write('DENIED\n');
          s.close();
          return;
        }
        ok = true;
        _client?.destroy();
        _client = s;
        linked.value = true;
        _sent = null;
        _mode = playing ? 'game' : 'menu';
        s.write('SCREEN $_mode\n');
      } else if (s == _client) {
        _handle(line.split(' '));
      }
    }, onDone: () => _drop(s), onError: (_) => _drop(s));
  }

  static void _drop(Socket s) {
    if (s != _client) return;
    _client = null;
    linked.value = false;
    _release();
    if (playing) _key(App.key('pause'));
  }

  static void _release() {
    _move = Offset.zero;
    _aim = Offset.zero;
    _fire = false;
    _block = false;
  }

  static void _handle(List<String> p) {
    double n(int i) => i < p.length ? double.tryParse(p[i]) ?? 0 : 0;
    switch (p[0]) {
      case 'S':
        _move = Offset(n(1), n(2));
      case 'A':
        _aim = Offset(n(1), n(2));
      case 'F':
        _fire = n(1) == 1;
      case 'G':
        _block = n(1) == 1;
      case 'P':
        _touch(p.length > 1 ? p[1] : '', n(2), n(3));
      case 'X':
        _newToken();
        _client?.destroy();
      case 'N':
        _sent = null;
      case 'B':
        _nav?.maybePop();
      case 'K':
        if (p.length < 2) return;
        final fixed = <String, LogicalKeyboardKey>{
          'enter': LogicalKeyboardKey.enter,
          '1': LogicalKeyboardKey.digit1,
          '2': LogicalKeyboardKey.digit2,
          '3': LogicalKeyboardKey.digit3,
          'r': LogicalKeyboardKey.keyR,
          't': LogicalKeyboardKey.keyT,
          'x': LogicalKeyboardKey.keyX,
        };
        _key(fixed[p[1]] ?? App.key(p[1]));
    }
  }

  static Offset _last = Offset.zero;

  static void _touch(String kind, double x, double y) {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final size = view.physicalSize / view.devicePixelRatio;
    final at = Offset(x * size.width, y * size.height);
    final binding = GestureBinding.instance;
    if (kind == 'd') {
      binding.handlePointerEvent(PointerDownEvent(pointer: ++_pointer, position: at));
    } else if (kind == 'm') {
      binding.handlePointerEvent(PointerMoveEvent(pointer: _pointer, position: at, delta: at - _last));
    } else {
      binding.handlePointerEvent(PointerUpEvent(pointer: _pointer, position: at));
    }
    _last = at;
  }

  /// Sends a live picture of the current menu; waits for the phone to confirm each one.
  static Future<void> _mirror() async {
    final socket = _client;
    if (socket == null || playing || _capturing) return;
    final sent = _sent;
    if (sent != null && DateTime.now().difference(sent).inMilliseconds < 2000) return;
    final box = boundary.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary || box.size.isEmpty) return;
    _capturing = true;
    try {
      final image = await box.toImage(pixelRatio: 960 / box.size.width);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data != null && socket == _client) {
        _sent = DateTime.now();
        socket.write('FRAME ${base64Encode(data.buffer.asUint8List())}\n');
      }
    } catch (e) {
      debugPrint('Mirror skipped: $e');
    } finally {
      _capturing = false;
    }
  }

  static void _key(LogicalKeyboardKey k) {
    final physical = PhysicalKeyboardKey(k.keyId);
    for (final KeyEvent e in [
      KeyDownEvent(physicalKey: physical, logicalKey: k, timeStamp: Duration.zero),
      KeyUpEvent(physicalKey: physical, logicalKey: k, timeStamp: Duration.zero),
    ]) {
      HardwareKeyboard.instance.handleKeyEvent(e);
      // ignore: deprecated_member_use
      ServicesBinding.instance.keyEventManager.keyMessageHandler?.call(KeyMessage([e], null));
    }
  }

  static void _scan() {
    var found = '';
    void visit(Element el) {
      final name = el.widget.runtimeType.toString();
      if (name.endsWith('Screen')) found = name;
      if (el is StatefulElement && el.state is NavigatorState) _nav = el.state as NavigatorState;
      el.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    if (found != screen.value) {
      overlay = false;
      screen.value = found;
    }
    final mode = playing ? 'game' : 'menu';
    if (mode != _mode) {
      _mode = mode;
      _release();
      _client?.write('SCREEN $mode\n');
    }
  }

  /// Called by the game loops right after they read the local controls.
  static void drive(dynamic input, ValueNotifier<Offset> mouse, Size size) {
    if (_client == null) return;
    if (_move.dy < -0.3) input.up = true;
    if (_move.dy > 0.3) input.down = true;
    if (_move.dx < -0.3) input.left = true;
    if (_move.dx > 0.3) input.right = true;
    if (_fire) input.fire = true;
    try {
      if (_block) input.block = true;
    } on NoSuchMethodError {
      _block = false;
    }
    if (_aim.distance > 0) {
      final reach = size.shortestSide * 0.48;
      mouse.value = Offset(size.width / 2 + _aim.dx * reach, size.height / 2 + _aim.dy * reach);
    }
  }
}

class RemoteHost extends StatefulWidget {
  const RemoteHost({super.key, required this.child});
  final Widget child;

  @override
  State<RemoteHost> createState() => _RemoteHostState();
}

class _RemoteHostState extends State<RemoteHost> {
  bool _open = false;
  bool _toast = false;
  Timer? _toastTimer;

  void _onLink() {
    _toastTimer?.cancel();
    setState(() {
      _open = false;
      _toast = RemoteBridge.linked.value;
    });
    _toastTimer = Timer(const Duration(seconds: 3), () => setState(() => _toast = false));
  }

  @override
  void initState() {
    super.initState();
    RemoteBridge.linked.addListener(_onLink);
  }

  @override
  void dispose() {
    RemoteBridge.linked.removeListener(_onLink);
    _toastTimer?.cancel();
    super.dispose();
  }

  static const TextStyle _ink =
      TextStyle(color: Colors.white, fontSize: 14, height: 1.5, decoration: TextDecoration.none);

  Widget _pill(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFF27BAE), Color(0xFF6E1C55)]),
          border: Border.all(color: const Color(0xFFF1EEFF), width: 1.5),
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [BoxShadow(color: Color(0x99FF5C9E), blurRadius: 16)],
        ),
        child: Text(label, style: _ink),
      );

  Widget _modal() {
    void close() => setState(() => _open = false);
    final card = Container(
      width: 360,
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF141038), Color(0xFF29418F), Color(0xFF8E2A6B)]),
        border: Border.all(color: const Color(0xFFD9D8F0), width: 2.5),
        borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(48),
            bottomRight: Radius.circular(48),
            topRight: Radius.circular(14),
            bottomLeft: Radius.circular(14)),
        boxShadow: const [BoxShadow(color: Color(0xAAFF5C9E), blurRadius: 40, spreadRadius: 2)],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('✿ 桜手裏剣 ✿', style: _ink.copyWith(fontSize: 26, fontWeight: FontWeight.bold)),
        Text('Gamepad pairing', style: _ink.copyWith(color: const Color(0xFFFFC4DD))),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFFF5C9E), width: 4),
            borderRadius: BorderRadius.circular(22),
          ),
          child: QrImageView(data: RemoteBridge.qr.value, size: 210),
        ),
        const SizedBox(height: 14),
        const Text('Same Wi-Fi · open S.A.O Remote\nChoose this game and scan', textAlign: TextAlign.center, style: _ink),
        const SizedBox(height: 14),
        GestureDetector(onTap: close, child: _pill('Close')),
      ]),
    );
    return GestureDetector(
      onTap: close,
      child: ColoredBox(
        color: const Color(0xCC060418),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.8, end: 1),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                builder: (_, value, child) => Transform.scale(scale: value, child: child),
                child: GestureDetector(onTap: () {}, child: card),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ListenableBuilder(
        listenable: Listenable.merge(
            [RemoteBridge.screen, RemoteBridge.qr, RemoteBridge.linked]),
        builder: (context, _) {
          final settings = RemoteBridge.screen.value == 'SettingsScreen' && !RemoteBridge.linked.value;
          return Stack(fit: StackFit.expand, children: [
            RepaintBoundary(key: RemoteBridge.boundary, child: widget.child),
            if (settings)
              Positioned(
                right: 16,
                bottom: 16,
                child: GestureDetector(
                  onTap: () => setState(() => _open = true),
                  child: _pill('✿ Pair Gamepad'),
                ),
              ),
            if (settings && _open && RemoteBridge.qr.value.isNotEmpty) Positioned.fill(child: _modal()),
            if (_toast) Positioned(top: 18, left: 0, right: 0, child: Center(child: _pill('✿ Session started · phone connected'))),
          ]);
        },
      ),
    );
  }
}
