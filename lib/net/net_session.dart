import 'dart:async';

import 'net_config.dart';
import 'net_link.dart';

/// Multiplayer modes. Lone Wolf is deliberately NOT here: it stays a solo-only experience.
class NetMode {
  static const int campaign = 0, survival = 1, city = 2, panel = 3, turret = 4, air = 5, riot = 6, road = 7, mech = 8, tank = 9, escort = 10, mecha = 11, castle = 12;
  static const List<String> names = ['Campaign', 'Survival Waves', 'Zombie City', 'Panel Siege', 'Turret Zone', 'Air Support', 'Riot Wall', 'Road Rage Escape', 'Mech Rampage', 'Tank Escort', 'Iron Escort', 'Mecha Onslaught', 'Castle Defense'];
  static const List<String> kanji = ['戦役', '出陣', '屍街', '制御盤', '銃塔地帯', '航空支援', '盾壁', '走行防衛', '機甲', '戦車', '護送', '巨神', '城'];
  static const List<String> rules = [
    'Co-op: fight the campaign together',
    'Co-op: survive the waves together',
    'PvP: rival zombies compete in one city',
    'Co-op: switch on every control panel, then reach the final point',
    'Co-op: hold the central zone with the overheating turrets',
    'Co-op: call air strikes together (watch the danger close)',
    'Co-op: shields only, march to the far point',
    'Co-op: defend the running vehicle until time is up',
    'Co-op: combat suits against endless waves',
    'Co-op: escort your tanks to the final point',
    'Co-op: guard one huge tank on foot until it reaches the destination',
    'Co-op: survive the giant mecha\'s breath onslaught',
    'Co-op: defend a great castle with towers, walls and a supply cache',
  ];
  static bool isCoop(int m) => m != city;
}

class LobbyPlayer {
  final int pid; // 0 = host
  final String peer; // transport id ('' for the host itself)
  String name;
  int pick; // avatar (campaign / survival) or zombie type (city)
  int lastSeenMs;
  LobbyPlayer(this.pid, this.peer, this.name, this.pick) : lastSeenMs = DateTime.now().millisecondsSinceEpoch;
}

/// Latest input received from one guest (host side).
class GuestInput {
  Msg data = {};
  int bash = 0, burst = 0; // one-shot counters, compared with the last value the host consumed
  int lastBash = 0, lastBurst = 0;
}

class NetSession {
  final NetLink link;
  final bool isHost;
  final bool online;
  final int mode;
  String code = '';
  int myPid = 0;
  String myName;
  int myPick;
  Msg setup = {}; // host-chosen game settings, sent to every guest
  final List<LobbyPlayer> players = [];
  final Map<int, GuestInput> inputs = {};
  bool started = false, closed = false;

  // callbacks (set by the lobby, then by the game screen)
  void Function()? onLobby;
  void Function(Msg start)? onStart;
  void Function(Msg snap)? onSnap;
  void Function(String why)? onClosed;

  Timer? _timer;
  double _acc = 0;
  int _lastHostMsgMs = DateTime.now().millisecondsSinceEpoch;
  int _evSeq = 0;
  final List<List<dynamic>> _ev = [];
  int _lastEv = 0;
  int _startCount = 0;
  int handledK = 0;
  String? rejectReason;

  static String lastName = 'Samurai${DateTime.now().millisecond % 100}';

  NetSession._(this.link, this.isHost, this.online, this.mode, this.myName, this.myPick);

  bool get isGuest => !isHost;
  int get humanCount => players.length;

  // ───────────────────────── creating / joining ─────────────────────────

  static Future<NetSession> host({required bool online, required int mode, required String name, required int pick, required Msg setup}) async {
    if (mode < 0 || mode > NetMode.castle) throw ArgumentError('Lone Wolf has no multiplayer');
    final link = online ? FirebaseLink() as NetLink : LanLink();
    final s = NetSession._(link, true, online, mode, name, pick);
    s.setup = setup;
    s.players.add(LobbyPlayer(0, '', name, pick));
    link.onPeerMsg = s._hostMsg;
    link.onPeerGone = s._peerGone;
    s.code = await link.host(s._beacon());
    s._startTimer();
    return s;
  }

  static Future<NetSession> join({required bool online, required String target, required String name, required int pick}) async {
    final link = online ? FirebaseLink() as NetLink : LanLink();
    final s = NetSession._(link, false, online, -1, name, pick);
    link.onHostMsg = s._guestMsg;
    link.onClosed = (why) => s._shutdown(why);
    await link.join(target);
    s.code = target;
    link.sendHost({'t': 'hello', 'name': name, 'pick': pick, 'v': kNetVersion});
    s._startTimer();
    return s;
  }

  Msg _beacon() => {
        'name': myName,
        'mode': mode,
        'n': players.length,
        'max': kMaxPlayers,
        'open': !started,
        'online': online,
      };

  // ───────────────────────── host side ─────────────────────────

  void _hostMsg(String peer, Msg m) {
    final t = m['t'];
    if (t == 'hello') {
      if ((m['v'] as num?)?.toInt() != kNetVersion) {
        link.sendPeer(peer, {'t': 'reject', 'why': 'Different game version.'});
        return;
      }
      final known = players.where((p) => p.peer == peer);
      if (known.isNotEmpty) {
        known.first.lastSeenMs = DateTime.now().millisecondsSinceEpoch;
        link.sendPeer(peer, {'t': 'welcome', 'pid': known.first.pid, 'mode': mode});
        return;
      }
      if (started) {
        link.sendPeer(peer, {'t': 'reject', 'why': 'The game has already started.'});
        return;
      }
      if (players.length >= kMaxPlayers) {
        link.sendPeer(peer, {'t': 'reject', 'why': 'The room is full.'});
        return;
      }
      var pid = 1;
      while (players.any((p) => p.pid == pid)) {
        pid++;
      }
      final name = ((m['name'] as String?) ?? 'Guest').trim();
      final p = LobbyPlayer(pid, peer, name.isEmpty ? 'Guest$pid' : (name.length > 14 ? name.substring(0, 14) : name), (m['pick'] as num?)?.toInt() ?? 0);
      players.add(p);
      link.sendPeer(peer, {'t': 'welcome', 'pid': pid, 'mode': mode});
      _broadcastLobby();
      link.updateBeacon(_beacon());
      onLobby?.call();
      return;
    }
    LobbyPlayer? from;
    for (final p in players) {
      if (p.peer == peer) from = p;
    }
    if (from == null) return;
    from.lastSeenMs = DateTime.now().millisecondsSinceEpoch;
    if (t == 'input') {
      final gi = inputs.putIfAbsent(from.pid, () => GuestInput());
      gi.data = m;
      gi.bash = (m['b'] as num?)?.toInt() ?? gi.bash;
      gi.burst = (m['bu'] as num?)?.toInt() ?? gi.burst;
    } else if (t == 'pick') {
      from.pick = (m['pick'] as num?)?.toInt() ?? from.pick;
      _broadcastLobby();
      onLobby?.call();
    } else if (t == 'bye') {
      _removePlayer(from);
    }
  }

  void _peerGone(String peer) {
    for (final p in players.toList()) {
      if (p.peer == peer) _removePlayer(p);
    }
  }

  /// Called when a guest leaves or times out; the game screen listens through [onGuestLeft].
  void Function(int pid)? onGuestLeft;

  void _removePlayer(LobbyPlayer p) {
    if (p.pid == 0) return;
    players.remove(p);
    inputs.remove(p.pid);
    link.dropPeer(p.peer);
    if (!started) {
      _broadcastLobby();
      link.updateBeacon(_beacon());
    }
    onGuestLeft?.call(p.pid);
    onLobby?.call();
  }

  void _broadcastLobby() {
    link.broadcast({
      't': 'lobby',
      'mode': mode,
      'setup': setup,
      'players': [
        for (final p in players) {'pid': p.pid, 'name': p.name, 'pick': p.pick}
      ],
    });
  }

  /// Host changed the game settings in the lobby.
  void updateSetup(Msg s) {
    setup = s;
    _broadcastLobby();
  }

  void setMyPick(int pick) {
    myPick = pick;
    if (isHost) {
      players.first.pick = pick;
      _broadcastLobby();
    } else {
      link.sendHost({'t': 'pick', 'pick': pick});
    }
  }

  /// Host: starts (or restarts / advances) the game with the given settings. [cfg] is a plain map the guests turn into
  /// their own game configuration.
  void hostStart(Msg cfg) {
    started = true;
    _startCount++;
    link.updateBeacon(_beacon());
    link.broadcast({
      't': 'start',
      'cfg': cfg,
      'k': _startCount,
      'players': [
        for (final p in players) {'pid': p.pid, 'name': p.name, 'pick': p.pick}
      ],
    });
  }

  // ───────────────────────── guest side ─────────────────────────

  Msg? lastStart;

  void _guestMsg(Msg m) {
    _lastHostMsgMs = DateTime.now().millisecondsSinceEpoch;
    switch (m['t']) {
      case 'welcome':
        myPid = (m['pid'] as num?)?.toInt() ?? 0;
        break;
      case 'reject':
        rejectReason = (m['why'] as String?) ?? 'Rejected by the host.';
        _shutdown(rejectReason!);
        break;
      case 'lobby':
        final list = (m['players'] as List?) ?? const [];
        players
          ..clear()
          ..addAll([
            for (final e in list)
              LobbyPlayer(((e as Map)['pid'] as num).toInt(), '', (e['name'] as String?) ?? '?', ((e['pick'] as num?) ?? 0).toInt())
          ]);
        setup = Map<String, dynamic>.from((m['setup'] as Map?) ?? const {});
        onLobby?.call();
        break;
      case 'start':
        final startK = (m['k'] as num?)?.toInt() ?? 0;
        if (startK <= handledK) break;
        handledK = startK;
        lastStart = m;
        final list = (m['players'] as List?) ?? const [];
        players
          ..clear()
          ..addAll([
            for (final e in list)
              LobbyPlayer(((e as Map)['pid'] as num).toInt(), '', (e['name'] as String?) ?? '?', ((e['pick'] as num?) ?? 0).toInt())
          ]);
        started = true;
        onStart?.call(m);
        break;
      case 'snap':
        onSnap?.call(m);
        break;
      case 'end':
        _shutdown((m['why'] as String?) ?? 'The host ended the game.');
        break;
    }
  }

  // ───────────────────────── pacing / events ─────────────────────────

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _housekeeping());
  }

  int _beat = 0;
  void _housekeeping() {
    if (closed) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _beat++;
    if (isHost) {
      for (final p in players.toList()) {
        if (p.pid != 0 && now - p.lastSeenMs > 12000) _removePlayer(p);
      }
      // heartbeat so guests (and the online room) know the host is alive while sitting in the lobby
      if (!started && _beat % 2 == 0) _broadcastLobby();
    } else {
      if (!started && _beat % 2 == 0) link.sendHost({'t': 'input', 'hb': 1});
      if (now - _lastHostMsgMs > (started ? 12000 : 25000)) _shutdown('Lost connection to the host.');
    }
  }

  /// True when it is time to send another snapshot (host) / input packet (guest).
  bool due(double dt) {
    _acc += dt;
    final iv = isHost ? link.snapInterval : link.inputInterval;
    if (_acc >= iv) {
      _acc = 0;
      return true;
    }
    return false;
  }

  void sendSnapshot(Msg snap) {
    if (closed) return;
    link.broadcast({'t': 'snap', ...snap});
  }

  void sendInput(Msg input) {
    if (closed) return;
    link.sendHost({'t': 'input', ...input});
  }

  /// Host: remember a sound event so every guest hears it too.
  void pushEvent(String name, double x, double y, double vol) {
    _ev.add([++_evSeq, name, x.round(), y.round(), (vol * 100).round()]);
    if (_ev.length > 40) _ev.removeAt(0);
  }

  List<List<dynamic>> eventsForSnapshot() => List<List<dynamic>>.from(_ev.length > 24 ? _ev.sublist(_ev.length - 24) : _ev);

  /// Guest: sound events of a snapshot that were not played yet.
  List<List<dynamic>> newEvents(Msg snap) {
    final out = <List<dynamic>>[];
    final list = (snap['ev'] as List?) ?? const [];
    for (final e in list) {
      if (e is! List || e.length < 5) continue;
      final seq = (e[0] as num).toInt();
      if (seq > _lastEv) {
        out.add(e);
      }
    }
    for (final e in out) {
      final seq = (e[0] as num).toInt();
      if (seq > _lastEv) _lastEv = seq;
    }
    return out;
  }

  void _shutdown(String why) {
    if (closed) return;
    closed = true;
    _timer?.cancel();
    onClosed?.call(why);
    link.close();
  }

  /// Leaves the room (guest) or closes it (host).
  Future<void> leave() async {
    if (closed) return;
    closed = true;
    _timer?.cancel();
    if (!isHost) {
      try {
        link.sendHost({'t': 'bye'});
        await Future<void>.delayed(const Duration(milliseconds: 150));
      } catch (_) {}
    } else {
      try {
        link.broadcast({'t': 'end', 'why': 'The host left the game.'});
        await Future<void>.delayed(const Duration(milliseconds: 250));
      } catch (_) {}
    }
    await link.close();
  }
}
