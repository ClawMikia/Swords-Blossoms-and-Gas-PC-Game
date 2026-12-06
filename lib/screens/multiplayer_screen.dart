import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../core/campaign.dart';
import '../core/castle_data.dart';
import '../core/city_data.dart';
import '../core/data.dart';
import '../core/special_data.dart';
import '../core/special2_data.dart';
import '../net/net_config.dart';
import '../net/net_launch.dart';
import '../net/net_link.dart';
import '../net/net_session.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';

/// Online + LAN multiplayer lobby for Campaign, Survival Waves and Zombie City. Lone Wolf is intentionally absent.
class MultiplayerScreen extends StatefulWidget {
  const MultiplayerScreen({super.key});
  @override
  State<MultiplayerScreen> createState() => _MultiplayerScreenState();
}

class _MultiplayerScreenState extends State<MultiplayerScreen> {
  int mode = NetMode.survival;
  bool online = false;
  final TextEditingController nameC = TextEditingController(text: NetSession.lastName);
  final TextEditingController addrC = TextEditingController();
  int avatarPick = 0, zombiePick = 0;
  // host settings
  int diff = 0, map = 0, camp = 0, stage = 0, city = 0, allies = 2, smap = 0, ld = 0, gn = 0;
  bool airCpu = false;
  NetSession? s;
  bool busy = false;
  String? err;
  final Map<String, LanHost> found = {};
  StreamSubscription<LanHost>? disc;
  Timer? purge;
  List<String> myIps = [];

  @override
  void initState() {
    super.initState();
    final sv = App.save;
    diff = sv.lastDiff.clamp(0, kDiffs.length - 1).toInt();
    avatarPick = sv.avatars.contains(sv.lastAvatar) ? sv.lastAvatar : (sv.avatars.isEmpty ? 0 : sv.avatars.first);
    map = sv.mapUnlocked(sv.lastMap) ? sv.lastMap : 0;
    LanLink.localAddresses().then((v) {
      if (mounted) setState(() => myIps = v);
    });
    _startDiscovery();
  }

  @override
  void dispose() {
    disc?.cancel();
    purge?.cancel();
    nameC.dispose();
    addrC.dispose();
    final cur = s;
    if (cur != null && !cur.started) cur.leave();
    super.dispose();
  }

  Future<void> _startDiscovery() async {
    await disc?.cancel();
    disc = null;
    purge?.cancel();
    found.clear();
    if (online || s != null) return;
    disc = await LanLink.discover((h) {
      if (!mounted) return;
      final open = h.info['open'] == true;
      setState(() {
        if (open) {
          found['${h.address}:${h.port}'] = h;
        } else {
          found.remove('${h.address}:${h.port}');
        }
      });
    });
    purge = Timer.periodic(const Duration(seconds: 2), (_) {
      final now = DateTime.now();
      final before = found.length;
      found.removeWhere((_, h) => now.difference(h.seen).inSeconds > 5);
      if (found.length != before && mounted) setState(() {});
    });
  }

  int get pick => mode == NetMode.city ? zombiePick : avatarPick;

  List<int> get _avatars => [for (var i = 0; i < kAvatars.length; i++) if (App.save.avatars.contains(i)) i];

  int _step(int cur, int len, int d, [bool Function(int)? ok]) {
    var v = cur;
    for (var i = 0; i < len; i++) {
      v = (v + d + len) % len;
      if (ok == null || ok(v)) return v;
    }
    return cur;
  }

  Map<String, dynamic> _setup() => {'mode': mode, 'diff': diff, 'map': map, 'camp': camp, 'stage': stage, 'city': city, 'allies': allies, 'smap': smap, 'acpu': airCpu ? 1 : 0, 'ld': ld, 'gn': gn};

  void _pushSetup() => s?.updateSetup(_setup());

  String _safeName() {
    final n = nameC.text.trim();
    final out = n.isEmpty ? 'Samurai' : (n.length > 14 ? n.substring(0, 14) : n);
    NetSession.lastName = out;
    return out;
  }

  Future<void> _host() async {
    if (online && !onlineConfigured) {
      setState(() => err = 'Online play needs a Firebase database URL. Open lib/net/net_config.dart (see README_MULTIPLAYER.md).');
      return;
    }
    setState(() {
      busy = true;
      err = null;
    });
    try {
      await disc?.cancel();
      disc = null;
      final sess = await NetSession.host(online: online, mode: mode, name: _safeName(), pick: pick, setup: _setup());
      _attach(sess);
      if (!mounted) {
        sess.leave();
        return;
      }
      setState(() {
        s = sess;
        busy = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = 'Could not host: ${_clean(e)}';
        });
        _startDiscovery();
      }
    }
  }

  Future<void> _join(String target) async {
    if (target.trim().isEmpty) {
      setState(() => err = online ? 'Type the room code.' : 'Pick a game or type the host address.');
      return;
    }
    if (online && !onlineConfigured) {
      setState(() => err = 'Online play needs a Firebase database URL. Open lib/net/net_config.dart (see README_MULTIPLAYER.md).');
      return;
    }
    setState(() {
      busy = true;
      err = null;
    });
    try {
      await disc?.cancel();
      disc = null;
      final sess = await NetSession.join(online: online, target: target.trim(), name: _safeName(), pick: pick);
      sess.myPick = pick;
      _attach(sess);
      if (!mounted) {
        sess.leave();
        return;
      }
      setState(() {
        s = sess;
        busy = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = 'Could not join: ${_clean(e)}';
        });
        _startDiscovery();
      }
    }
  }

  String _clean(Object e) => e.toString().replaceAll('Exception: ', '').replaceAll('Bad state: ', '');

  void _attach(NetSession sess) {
    sess.onLobby = () {
      if (mounted) {
        setState(() {
          if (sess.isGuest) mode = (sess.setup['mode'] as num?)?.toInt() ?? mode;
        });
      }
    };
    sess.onClosed = (why) {
      if (!mounted) return;
      setState(() {
        s = null;
        err = sess.rejectReason ?? why;
      });
      _startDiscovery();
    };
    sess.onStart = (m) {
      if (!mounted) return;
      final cfg = Map<String, dynamic>.from((m['cfg'] as Map?) ?? const {});
      Navigator.of(context).pushReplacement(shojiRoute(buildNetScreen(sess, cfg)));
    };
  }

  void _start() {
    final sess = s;
    if (sess == null || !sess.isHost) return;
    final cfg = <String, dynamic>{'mode': mode, 'diff': diff, 'map': map, 'camp': camp, 'stage': stage, 'city': city, 'allies': allies, 'smap': smap, 'acpu': airCpu ? 1 : 0, 'ld': ld, 'gn': gn};
    App.save.lastDiff = diff;
    if (mode != NetMode.city) {
      App.save.lastAvatar = avatarPick;
      if (mode == NetMode.survival) App.save.lastMap = map;
    }
    App.persist();
    sess.setMyPick(pick);
    sess.hostStart(cfg);
    Navigator.of(context).pushReplacement(shojiRoute(buildNetScreen(sess, cfg)));
  }

  Future<void> _leave() async {
    final cur = s;
    setState(() => s = null);
    await cur?.leave();
    _startDiscovery();
  }

  // ───────────────────────── widgets ─────────────────────────

  Widget _cycle(String label, String value, VoidCallback? prev, VoidCallback? next) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        SizedBox(width: 120, child: Text(label, style: jp(14, color: Pal.gold))),
        IconButton(onPressed: prev, icon: const Icon(Icons.chevron_left, color: Pal.sakura)),
        Expanded(child: Text(value, textAlign: TextAlign.center, style: jp(15, color: Pal.paper))),
        IconButton(onPressed: next, icon: const Icon(Icons.chevron_right, color: Pal.sakura)),
      ]),
    );
  }

  Widget _field(TextEditingController c, String label, {bool upper = false}) {
    return TextField(
      controller: c,
      textCapitalization: upper ? TextCapitalization.characters : TextCapitalization.none,
      style: jp(16, color: Pal.paper),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: jp(13, color: Pal.goldDim),
        filled: true,
        fillColor: Pal.ink,
        isDense: true,
        enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Pal.goldDim), borderRadius: BorderRadius.circular(6)),
        focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Pal.gold, width: 2), borderRadius: BorderRadius.circular(6)),
      ),
    );
  }

  String _pickName(int i) => mode == NetMode.city ? kCityZombies[i.clamp(0, kCityZombies.length - 1).toInt()].name : kAvatars[i.clamp(0, kAvatars.length - 1).toInt()].name;

  Widget _pickRow({required bool editable}) {
    return _cycle(mode == NetMode.city ? 'Your zombie' : 'Your hero', _pickName(pick), editable ? () => _changePick(-1) : null, editable ? () => _changePick(1) : null);
  }

  void _changePick(int d) {
    setState(() {
      if (mode == NetMode.city) {
        zombiePick = _step(zombiePick, kCityZombies.length, d);
      } else {
        final list = _avatars;
        if (list.isEmpty) return;
        final at = list.indexOf(avatarPick);
        avatarPick = list[((at < 0 ? 0 : at) + d + list.length) % list.length];
      }
    });
    s?.setMyPick(pick);
  }

  List<Widget> _hostSettings() {
    final sv = App.save;
    final w = <Widget>[
      _cycle('Difficulty', kDiffs[diff].name, () => setState(() {
            diff = _step(diff, kDiffs.length, -1);
            _pushSetup();
          }), () => setState(() {
            diff = _step(diff, kDiffs.length, 1);
            _pushSetup();
          })),
    ];
    if (mode == NetMode.survival) {
      w.add(_cycle('Map', kMaps[map].name, () => setState(() {
            map = _step(map, kMaps.length, -1, sv.mapUnlocked);
            _pushSetup();
          }), () => setState(() {
            map = _step(map, kMaps.length, 1, sv.mapUnlocked);
            _pushSetup();
          })));
    } else if (mode == NetMode.campaign) {
      w.add(_cycle('Campaign', kCampaigns[camp].name, () => setState(() {
            camp = _step(camp, kCampaigns.length, -1, sv.campaignUnlocked);
            stage = 0;
            _pushSetup();
          }), () => setState(() {
            camp = _step(camp, kCampaigns.length, 1, sv.campaignUnlocked);
            stage = 0;
            _pushSetup();
          })));
      final n = kCampaigns[camp].stageCount;
      w.add(_cycle('Stage', '${stage + 1} / $n  ${kCampaigns[camp].stages[stage].name}', () => setState(() {
            stage = _step(stage, n, -1, (i) => sv.stageUnlocked(camp, i));
            _pushSetup();
          }), () => setState(() {
            stage = _step(stage, n, 1, (i) => sv.stageUnlocked(camp, i));
            _pushSetup();
          })));
    } else if (mode >= NetMode.panel) {
      final sm = mode - NetMode.panel;
      w.add(_cycle('Map', sm == 9 ? '${kCastleTypeNames[castleTypeOfMap(smap)]}: ${specialMap(sm, smap).name}' : specialMap(sm, smap).name, () => setState(() {
            smap = (smap + kSpecialMaps[sm].length - 1) % kSpecialMaps[sm].length;
            _pushSetup();
          }), () => setState(() {
            smap = (smap + 1) % kSpecialMaps[sm].length;
            _pushSetup();
          })));
      if (mode >= NetMode.riot) {
        final n = loadoutCount(sm);
        // Mecha Onslaught: the small maps allow only the Survivor, the large maps only the mechs
        final opts = sm == 8 ? mechaLoadoutsFor(smap) : <int>[for (var k = 0; k < n; k++) k];
        final curLd = sm == 8 ? mechaLoadoutFor(smap, ld) : ld;
        int stepLd(int dir) {
          final at = opts.indexOf(curLd);
          return opts[((at < 0 ? 0 : at) + dir + opts.length) % opts.length];
        }

        w.add(_cycle(loadoutKindName(sm), loadoutName(sm, curLd), () => setState(() {
              ld = stepLd(-1);
              _pushSetup();
            }), () => setState(() {
              ld = stepLd(1);
              _pushSetup();
            })));
      }
      if (mode == NetMode.road) {
        w.add(_cycle('Gun', kWeapons[gn.clamp(0, kRiotWeapon - 1).toInt()].name, () => setState(() {
              gn = stepRoadGun(gn, -1);
              _pushSetup();
            }), () => setState(() {
              gn = stepRoadGun(gn, 1);
              _pushSetup();
            })));
      }
      if (mode == NetMode.air) {
        w.add(_cycle('Air pilot', airCpu ? 'CPU pilot (you pick options)' : 'Players call strikes', () => setState(() {
              airCpu = !airCpu;
              _pushSetup();
            }), () => setState(() {
              airCpu = !airCpu;
              _pushSetup();
            })));
      }
    } else {
      w.add(_cycle('District', kCities[city].name, () => setState(() {
            city = _step(city, kCities.length, -1);
            _pushSetup();
          }), () => setState(() {
            city = _step(city, kCities.length, 1);
            _pushSetup();
          })));
      w.add(_cycle('CPU zombies', '$allies', () => setState(() {
            allies = (allies + 4) % 5;
            _pushSetup();
          }), () => setState(() {
            allies = (allies + 1) % 5;
            _pushSetup();
          })));
    }
    return w;
  }

  String _setupText(Map<String, dynamic> st) {
    int i(String k) => (st[k] as num?)?.toInt() ?? 0;
    final d = kDiffs[i('diff').clamp(0, kDiffs.length - 1).toInt()].name;
    final m = i('mode');
    if (m >= NetMode.panel) return '${specialMap(m - NetMode.panel, i('smap')).name}  ·  $d${m == NetMode.air && i('acpu') == 1 ? '  ·  CPU pilot' : ''}${m >= NetMode.riot ? '  ·  ${loadoutName(m - NetMode.panel, i('ld'))}' : ''}${m == NetMode.road ? '  ·  ${kWeapons[i('gn').clamp(0, kRiotWeapon - 1).toInt()].name}' : ''}';
    if (m == NetMode.city) return '${kCities[i('city').clamp(0, kCities.length - 1).toInt()].name}  ·  $d';
    if (m == NetMode.campaign) {
      final c = i('camp').clamp(0, kCampaigns.length - 1).toInt();
      return '${kCampaigns[c].name}  ·  stage ${i('stage') + 1}  ·  $d';
    }
    return '${kMaps[i('map').clamp(0, kMaps.length - 1).toInt()].name}  ·  $d';
  }

  Widget _setupView() {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const SectionTitle('協', 'Multiplayer'),
      const SizedBox(height: 10),
      _field(nameC, 'Your name'),
      const SizedBox(height: 8),
      _cycle('Mode', NetMode.names[mode], () => setState(() {
            mode = (mode + NetMode.names.length - 1) % NetMode.names.length;
            ld = 0;
          }), () => setState(() {
            mode = (mode + 1) % NetMode.names.length;
            ld = 0;
          })),
      Text(NetMode.rules[mode], textAlign: TextAlign.center, style: jp(13, color: Pal.sakuraPale, weight: FontWeight.w500)),
      const SizedBox(height: 4),
      Text('Lone Wolf stays solo.', textAlign: TextAlign.center, style: jp(12, color: Pal.goldDim, weight: FontWeight.w500)),
      _pickRow(editable: true),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        ChoiceChip(
          label: Text('LAN', style: jp(14, color: online ? Pal.paper : Pal.ink)),
          selected: !online,
          selectedColor: Pal.gold,
          backgroundColor: Pal.inkLight,
          onSelected: (_) {
            setState(() => online = false);
            _startDiscovery();
          },
        ),
        const SizedBox(width: 10),
        ChoiceChip(
          label: Text('Online', style: jp(14, color: online ? Pal.ink : Pal.paper)),
          selected: online,
          selectedColor: Pal.gold,
          backgroundColor: Pal.inkLight,
          onSelected: (_) {
            setState(() => online = true);
            _startDiscovery();
          },
        ),
      ]),
      const SizedBox(height: 10),
      SamuraiButton(label: busy ? 'Please wait…' : 'Host a game', kanji: '主', primary: true, width: 320, height: 54, fontSize: 18, onTap: busy ? null : _host),
      const SizedBox(height: 14),
      Text(online ? 'Join with a room code' : 'Join a game', style: jp(15, color: Pal.gold)),
      const SizedBox(height: 6),
      if (!online) ...[
        if (found.isEmpty) Text('Looking for games on this network…', style: jp(13, color: Pal.goldDim, weight: FontWeight.w500)),
        for (final h in found.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: SamuraiButton(
              label: '${h.info['name'] ?? 'Host'}  ·  ${NetMode.names[((h.info['mode'] as num?)?.toInt() ?? 1).clamp(0, NetMode.names.length - 1).toInt()]}  ·  ${h.info['n'] ?? 1}/${h.info['max'] ?? kMaxPlayers}',
              width: 380,
              height: 44,
              fontSize: 14,
              onTap: busy ? null : () => _join('${h.address}:${h.port}'),
            ),
          ),
        const SizedBox(height: 6),
        _field(addrC, 'Or type the host address (e.g. 192.168.1.20)'),
      ] else
        _field(addrC, 'Room code', upper: true),
      const SizedBox(height: 8),
      SamuraiButton(label: 'Join', kanji: '参', width: 320, height: 48, fontSize: 17, onTap: busy ? null : () => _join(addrC.text)),
      if (err != null) ...[
        const SizedBox(height: 10),
        Text(err!, textAlign: TextAlign.center, style: jp(13, color: Pal.crimsonBright, weight: FontWeight.w500)),
      ],
      const SizedBox(height: 12),
      SamuraiButton(label: 'Back', kanji: '戻', width: 200, height: 44, fontSize: 16, onTap: () => Navigator.of(context).pop()),
    ]);
  }

  Widget _lobbyView(NetSession sess) {
    final where = sess.online ? 'Room code' : 'Host address';
    final host = sess.isHost;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SectionTitle('協', host ? 'Your room' : 'Joined room'),
      const SizedBox(height: 8),
      if (host) ...[
        Text(where, style: jp(13, color: Pal.goldDim)),
        SelectableText(sess.online ? sess.code : (myIps.isEmpty ? sess.code : myIps.join('   ')), style: jp(sess.online ? 40 : 22, color: Pal.gold, spacing: sess.online ? 8 : 1)),
        const SizedBox(height: 4),
      ],
      Text('${NetMode.names[mode]}  —  ${NetMode.rules[mode]}', textAlign: TextAlign.center, style: jp(13, color: Pal.sakuraPale, weight: FontWeight.w500)),
      const SizedBox(height: 10),
      for (final p in sess.players)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Icon(p.pid == 0 ? Icons.star : Icons.person, color: p.pid == 0 ? Pal.gold : Pal.sakura, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(p.name + (p.pid == sess.myPid ? '  (you)' : ''), style: jp(15, color: Pal.paper))),
            Text(_pickNameFor(p.pick), style: jp(13, color: Pal.goldDim, weight: FontWeight.w500)),
          ]),
        ),
      const SizedBox(height: 10),
      _pickRow(editable: true),
      if (host) ..._hostSettings() else Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(_setupText(sess.setup), textAlign: TextAlign.center, style: jp(14, color: Pal.paper, weight: FontWeight.w500))),
      const SizedBox(height: 10),
      if (host)
        SamuraiButton(label: sess.players.length < 2 ? 'Start (waiting for players…)' : 'Start game', kanji: '始', primary: true, width: 360, height: 54, fontSize: 18, onTap: _start)
      else
        Text('Waiting for the host to start…', style: jp(14, color: Pal.goldDim, weight: FontWeight.w500)),
      const SizedBox(height: 10),
      SamuraiButton(label: 'Leave room', kanji: '退', width: 240, height: 44, fontSize: 16, onTap: _leave),
      if (host) Text('You can start alone; up to $kMaxPlayers players can join.', style: jp(12, color: Pal.goldDim, weight: FontWeight.w500)),
    ]);
  }

  String _pickNameFor(int i) => mode == NetMode.city ? kCityZombies[i.clamp(0, kCityZombies.length - 1).toInt()].name : kAvatars[i.clamp(0, kAvatars.length - 1).toInt()].name;

  @override
  Widget build(BuildContext context) {
    final sess = s;
    return Scaffold(
      body: MenuBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SamuraiPanel(width: 560, padding: const EdgeInsets.all(20), child: sess == null ? _setupView() : _lobbyView(sess)),
            ),
          ),
        ),
      ),
    );
  }
}
