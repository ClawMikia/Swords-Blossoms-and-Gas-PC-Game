import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'net_config.dart';

typedef Msg = Map<String, dynamic>;

/// A transport between one host and several guests. Messages are small JSON maps with a type under key `t`.
/// The host and the guests use different halves of the same class.
abstract class NetLink {
  // host side
  void Function(String peer, Msg m)? onPeerMsg;
  void Function(String peer)? onPeerGone;
  // guest side
  void Function(Msg m)? onHostMsg;
  // both
  void Function(String why)? onClosed;

  /// How often the host sends world snapshots / a guest sends its input (seconds).
  double get snapInterval;
  double get inputInterval;

  /// Starts hosting. [beacon] describes the room (shown to people who look for games). Returns the text guests need
  /// to join (LAN: the host address, Online: the room code).
  Future<String> host(Msg beacon);

  /// Guest: connects to [target] (LAN: "ip" or "ip:port", Online: the room code).
  Future<void> join(String target);

  void updateBeacon(Msg beacon);
  void sendPeer(String peer, Msg m);
  void broadcast(Msg m);
  void sendHost(Msg m);
  void dropPeer(String peer);
  Future<void> close();
}

final math.Random _rnd = math.Random.secure();

// ───────────────────────────────────────── LAN ─────────────────────────────────────────

class LanHost {
  final String address;
  final int port;
  final Msg info;
  DateTime seen;
  LanHost(this.address, this.port, this.info) : seen = DateTime.now();
}

class LanLink extends NetLink {
  ServerSocket? _server;
  RawDatagramSocket? _udp;
  Timer? _beaconTimer;
  Msg _beacon = {};
  final Map<String, Socket> _peers = {};
  Socket? _sock;
  bool _closed = false;

  @override
  double get snapInterval => 1 / 20;
  @override
  double get inputInterval => 1 / 30;

  static Future<List<String>> localAddresses() async {
    final out = <String>[];
    try {
      for (final ni in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
        for (final a in ni.addresses) {
          if (!a.isLoopback) out.add(a.address);
        }
      }
    } catch (_) {}
    return out;
  }

  @override
  Future<String> host(Msg beacon) async {
    _beacon = beacon;
    final s = await ServerSocket.bind(InternetAddress.anyIPv4, kLanTcpPort, shared: true);
    _server = s;
    s.listen((sock) {
      final id = '${sock.remoteAddress.address}:${sock.remotePort}';
      try {
        sock.setOption(SocketOption.tcpNoDelay, true);
      } catch (_) {}
      _peers[id] = sock;
      _readLines(sock, (m) => onPeerMsg?.call(id, m), () {
        if (_peers.remove(id) != null) onPeerGone?.call(id);
      });
    }, onError: (_) {});
    try {
      final u = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      u.broadcastEnabled = true;
      _udp = u;
      _beaconTimer = Timer.periodic(const Duration(milliseconds: 1000), (_) => _sendBeacon());
      _sendBeacon();
    } catch (_) {
      // discovery is optional: guests can still type the address
    }
    final ips = await localAddresses();
    return ips.isEmpty ? 'this device' : ips.first;
  }

  void _sendBeacon() {
    final u = _udp;
    if (u == null || _closed) return;
    try {
      final data = utf8.encode(jsonEncode({..._beacon, 'port': kLanTcpPort, 'v': kNetVersion, 'game': 'sbg'}));
      u.send(data, InternetAddress('255.255.255.255'), kLanDiscoveryPort);
    } catch (_) {}
  }

  @override
  void updateBeacon(Msg beacon) => _beacon = beacon;

  /// Listens for hosts on the local network. Cancel the returned subscription when done.
  static Future<StreamSubscription<LanHost>?> discover(void Function(LanHost h) onHost) async {
    try {
      final u = await RawDatagramSocket.bind(InternetAddress.anyIPv4, kLanDiscoveryPort, reuseAddress: true);
      final ctrl = StreamController<LanHost>();
      final sub = u.listen((ev) {
        if (ev != RawSocketEvent.read) return;
        final d = u.receive();
        if (d == null) return;
        try {
          final m = jsonDecode(utf8.decode(d.data)) as Map<String, dynamic>;
          if (m['game'] != 'sbg') return;
          ctrl.add(LanHost(d.address.address, (m['port'] as num?)?.toInt() ?? kLanTcpPort, m));
        } catch (_) {}
      });
      final out = ctrl.stream.listen(onHost);
      out.onDone(() => sub.cancel());
      // closing the returned subscription also closes the UDP socket
      return _ClosingSub(out, () {
        sub.cancel();
        u.close();
        ctrl.close();
      });
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> join(String target) async {
    var host = target.trim();
    var port = kLanTcpPort;
    final i = host.lastIndexOf(':');
    if (i > 0) {
      port = int.tryParse(host.substring(i + 1)) ?? kLanTcpPort;
      host = host.substring(0, i);
    }
    final s = await Socket.connect(host, port, timeout: const Duration(seconds: 6));
    try {
      s.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}
    _sock = s;
    _readLines(s, (m) => onHostMsg?.call(m), () {
      if (!_closed) onClosed?.call('The host closed the connection.');
    });
  }

  void _readLines(Socket s, void Function(Msg) onMsg, void Function() onDone) {
    var done = false;
    void finish() {
      if (done) return;
      done = true;
      onDone();
    }

    utf8.decoder.bind(s).transform(const LineSplitter()).listen((line) {
      if (line.isEmpty) return;
      try {
        final m = jsonDecode(line);
        if (m is Map<String, dynamic>) onMsg(m);
      } catch (_) {}
    }, onDone: finish, onError: (_) => finish(), cancelOnError: true);
  }

  void _write(Socket s, Msg m) {
    try {
      s.write('${jsonEncode(m)}\n');
    } catch (_) {}
  }

  @override
  void sendPeer(String peer, Msg m) {
    final s = _peers[peer];
    if (s != null) _write(s, m);
  }

  @override
  void broadcast(Msg m) {
    final line = '${jsonEncode(m)}\n';
    for (final s in _peers.values) {
      try {
        s.write(line);
      } catch (_) {}
    }
  }

  @override
  void sendHost(Msg m) {
    final s = _sock;
    if (s != null) _write(s, m);
  }

  @override
  void dropPeer(String peer) {
    final s = _peers.remove(peer);
    try {
      s?.destroy();
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _beaconTimer?.cancel();
    try {
      _udp?.close();
    } catch (_) {}
    for (final s in _peers.values) {
      try {
        s.destroy();
      } catch (_) {}
    }
    _peers.clear();
    try {
      await _server?.close();
    } catch (_) {}
    try {
      _sock?.destroy();
    } catch (_) {}
  }
}

class _ClosingSub implements StreamSubscription<LanHost> {
  final StreamSubscription<LanHost> _inner;
  final void Function() _onClose;
  _ClosingSub(this._inner, this._onClose);
  @override
  Future<void> cancel() {
    _onClose();
    return _inner.cancel();
  }

  @override
  void onData(void Function(LanHost data)? handleData) => _inner.onData(handleData);
  @override
  void onError(Function? handleError) => _inner.onError(handleError);
  @override
  void onDone(void Function()? handleDone) => _inner.onDone(handleDone);
  @override
  void pause([Future<void>? resumeSignal]) => _inner.pause(resumeSignal);
  @override
  void resume() => _inner.resume();
  @override
  bool get isPaused => _inner.isPaused;
  @override
  Future<E> asFuture<E>([E? futureValue]) => _inner.asFuture<E>(futureValue);
}

// ───────────────────────────────── Online (Firebase RTDB over REST) ─────────────────────────────────

/// Small local copy of a database node kept up to date from server-sent events.
class _Tree {
  dynamic root;

  /// Applies a `put` / `patch` event. Returns true when anything changed.
  void apply(String path, dynamic data, {required bool merge}) {
    if (path == '/' || path.isEmpty) {
      if (merge && data is Map) {
        root = root is Map ? Map<String, dynamic>.from(root as Map) : <String, dynamic>{};
        data.forEach((k, v) {
          if (v == null) {
            (root as Map).remove(k);
          } else {
            (root as Map)[k] = v;
          }
        });
      } else {
        root = data;
      }
      return;
    }
    final segs = path.split('/').where((s) => s.isNotEmpty).toList();
    if (root is! Map) root = <String, dynamic>{};
    var node = root as Map;
    for (var i = 0; i < segs.length - 1; i++) {
      final next = node[segs[i]];
      if (next is Map) {
        node = next;
      } else {
        final m = <String, dynamic>{};
        node[segs[i]] = m;
        node = m;
      }
    }
    final last = segs.last;
    if (merge && data is Map) {
      final cur = node[last];
      final m = cur is Map ? cur : <String, dynamic>{};
      data.forEach((k, v) {
        if (v == null) {
          m.remove(k);
        } else {
          m[k] = v;
        }
      });
      node[last] = m;
    } else if (data == null) {
      node.remove(last);
    } else {
      node[last] = data;
    }
  }
}

class FirebaseLink extends NetLink {
  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8)
    ..idleTimeout = const Duration(seconds: 30);
  final String _uid = List.generate(10, (_) => 'abcdefghijkmnpqrstuvwxyz23456789'[_rnd.nextInt(32)]).join();
  String? _token;
  String _room = '';
  bool _isHost = false, _closed = false;
  int _sq = 0;
  Timer? _authTimer;
  final _Tree _tree = _Tree();
  final Map<String, int> _lastSq = {};
  final Map<String, Msg> _pending = {};
  final Set<String> _busy = {};
  final Map<String, int> _peerLast = {}; // host: "uid/type" -> last sequence seen

  String get uid => _uid;

  @override
  double get snapInterval => 0.22;
  @override
  double get inputInterval => 0.12;

  String get _base {
    var b = kFirebaseDbUrl.trim();
    while (b.endsWith('/')) {
      b = b.substring(0, b.length - 1);
    }
    return b;
  }

  Uri _url(String path) {
    final q = _token == null ? '' : '?auth=$_token';
    return Uri.parse('$_base/$kFirebaseRoot/$path.json$q');
  }

  Future<dynamic> _rest(String method, String path, {Object? body}) async {
    const t = Duration(seconds: 8);
    final req = await _http.openUrl(method, _url(path)).timeout(t);
    if (body != null) {
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(body));
    }
    final res = await req.close().timeout(t);
    final txt = await res.transform(utf8.decoder).join();
    if (res.statusCode >= 300) throw HttpException('HTTP ${res.statusCode} $txt');
    return txt.isEmpty ? null : jsonDecode(txt);
  }

  Future<void> _signIn() async {
    if (kFirebaseApiKey.isEmpty) return;
    final req = await _http
        .postUrl(Uri.parse('https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$kFirebaseApiKey'))
        .timeout(const Duration(seconds: 8));
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode({'returnSecureToken': true}));
    final res = await req.close().timeout(const Duration(seconds: 8));
    final txt = await res.transform(utf8.decoder).join();
    if (res.statusCode >= 300) throw HttpException('Sign-in failed (${res.statusCode}). Enable Anonymous sign-in in Firebase Authentication.');
    _token = (jsonDecode(txt) as Map)['idToken'] as String?;
    _authTimer ??= Timer.periodic(const Duration(minutes: 40), (_) async {
      try {
        await _signIn();
      } catch (_) {}
    });
  }

  static String _newCode() {
    const abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(5, (_) => abc[_rnd.nextInt(abc.length)]).join();
  }

  @override
  Future<String> host(Msg beacon) async {
    if (!kFirebaseDbUrl.startsWith('http')) throw StateError('Online play is not configured (set kFirebaseDbUrl in lib/net/net_config.dart).');
    _isHost = true;
    await _signIn();
    var code = '';
    for (var i = 0; i < 6; i++) {
      final c = _newCode();
      final cur = await _rest('GET', '$c/meta');
      if (cur == null) {
        code = c;
        break;
      }
    }
    if (code.isEmpty) throw StateError('Could not reserve a room code, try again.');
    _room = code;
    await _rest('PUT', '$code/meta', body: {...beacon, 'v': kNetVersion, 'created': DateTime.now().millisecondsSinceEpoch});
    unawaited(_listen('$code/in', _hostEvent));
    return code;
  }

  @override
  void updateBeacon(Msg beacon) {
    if (_room.isEmpty || _closed) return;
    _rest('PUT', '$_room/meta', body: {...beacon, 'v': kNetVersion, 'created': DateTime.now().millisecondsSinceEpoch}).catchError((Object _) {});
  }

  @override
  Future<void> join(String target) async {
    if (!kFirebaseDbUrl.startsWith('http')) throw StateError('Online play is not configured (set kFirebaseDbUrl in lib/net/net_config.dart).');
    await _signIn();
    final code = target.trim().toUpperCase();
    final meta = await _rest('GET', '$code/meta');
    if (meta == null) throw StateError('No room with code $code.');
    _room = code;
    unawaited(_listen('$code/state', _guestEvent));
  }

  // ── server-sent events ──
  Future<void> _listen(String path, void Function(String event, dynamic json) onEvent) async {
    while (!_closed) {
      try {
        final req = await _http.getUrl(_url(path));
        req.headers.set('Accept', 'text/event-stream');
        final res = await req.close();
        if (res.statusCode != 200) {
          await res.drain<void>();
          throw HttpException('status ${res.statusCode}');
        }
        var event = '';
        final data = StringBuffer();
        await for (final line in res.transform(utf8.decoder).transform(const LineSplitter())) {
          if (_closed) break;
          if (line.startsWith('event:')) {
            event = line.substring(6).trim();
          } else if (line.startsWith('data:')) {
            data.write(line.substring(5).trim());
          } else if (line.isEmpty) {
            if (event.isNotEmpty) {
              dynamic js;
              final raw = data.toString();
              if (raw.isNotEmpty && raw != 'null') {
                try {
                  js = jsonDecode(raw);
                } catch (_) {}
              }
              if (event == 'cancel' || event == 'auth_revoked') break;
              onEvent(event, js);
            }
            event = '';
            data.clear();
          }
        }
      } catch (_) {}
      if (_closed) return;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  void _treeEvent(String event, dynamic js) {
    if (js is! Map) return;
    final path = (js['path'] as String?) ?? '/';
    if (event == 'put') {
      _tree.apply(path, js['data'], merge: false);
    } else if (event == 'patch') {
      _tree.apply(path, js['data'], merge: true);
    }
  }

  void _hostEvent(String event, dynamic js) {
    if (event != 'put' && event != 'patch') return;
    _treeEvent(event, js);
    final root = _tree.root;
    if (root is! Map) return;
    for (final pe in root.entries.toList()) {
      final peer = pe.key as String;
      final box = pe.value;
      if (box is! Map) continue;
      // hello first so the peer exists before its input is dispatched
      final order = <String>[if (box.containsKey('hello')) 'hello', ...box.keys.cast<String>().where((k) => k != 'hello')];
      for (final t in order) {
        final v = box[t];
        if (v is! Map) continue;
        final sq = (v['sq'] as num?)?.toInt() ?? 0;
        final key = '$peer/$t';
        if (sq <= (_peerLast[key] ?? 0)) continue;
        _peerLast[key] = sq;
        onPeerMsg?.call(peer, Map<String, dynamic>.from(v));
      }
    }
  }

  void _guestEvent(String event, dynamic js) {
    if (event != 'put' && event != 'patch') return;
    _treeEvent(event, js);
    final root = _tree.root;
    if (root is! Map) return;
    for (final e in root.entries.toList()) {
      final k = e.key as String;
      final v = e.value;
      if (v is! Map) continue;
      if (k.startsWith('p_') && k != 'p_$_uid') continue;
      final sq = (v['sq'] as num?)?.toInt() ?? 0;
      if (sq <= (_lastSq[k] ?? 0)) continue;
      _lastSq[k] = sq;
      onHostMsg?.call(Map<String, dynamic>.from(v));
    }
  }

  // ── writes (latest value per key wins, one request in flight per key) ──
  void _put(String path, Msg m) {
    if (_closed) return;
    _pending[path] = m;
    if (_busy.contains(path)) return;
    _busy.add(path);
    _flush(path);
  }

  Future<void> _flush(String path) async {
    try {
      while (!_closed) {
        final m = _pending.remove(path);
        if (m == null) break;
        try {
          await _rest('PUT', path, body: m);
        } catch (_) {}
      }
    } finally {
      _busy.remove(path);
    }
  }

  @override
  void broadcast(Msg m) {
    final t = m['t'] as String? ?? 'x';
    _put('$_room/state/$t', {...m, 'sq': ++_sq});
  }

  @override
  void sendPeer(String peer, Msg m) {
    _put('$_room/state/p_$peer', {...m, 'sq': ++_sq});
  }

  @override
  void sendHost(Msg m) {
    final t = m['t'] as String? ?? 'x';
    _put('$_room/in/$_uid/$t', {...m, 'sq': ++_sq});
  }

  @override
  void dropPeer(String peer) {
    _rest('DELETE', '$_room/in/$peer').catchError((Object _) {});
    _peerLast.removeWhere((k, _) => k.startsWith('$peer/'));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    final wasHost = _isHost, room = _room;
    // send the farewell before shutting the writers down
    try {
      if (room.isNotEmpty) {
        if (wasHost) {
          await _rest('PUT', '$room/state/end', body: {'t': 'end', 'why': 'The host left the game.', 'sq': ++_sq});
          await Future<void>.delayed(const Duration(milliseconds: 600));
          await _rest('DELETE', room);
        } else {
          await _rest('DELETE', '$room/in/$_uid');
        }
      }
    } catch (_) {}
    _closed = true;
    _authTimer?.cancel();
    _http.close(force: true);
  }
}
