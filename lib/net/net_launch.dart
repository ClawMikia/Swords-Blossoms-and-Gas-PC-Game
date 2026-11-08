import 'package:flutter/widgets.dart';

import '../core/city_game.dart';
import '../core/game.dart';
import '../screens/city_screen.dart';
import '../screens/game_screen.dart';
import 'net_link.dart';
import 'net_session.dart';

int _i(dynamic v, [int d = 0]) => v is num ? v.toInt() : d;

/// Settings map (sent to every guest) of a Campaign / Survival game. Lone Wolf (cfg.wolf >= 0) has no multiplayer.
Msg netCfgOfGame(GameConfig c, {int? stage}) {
  assert(c.wolf < 0, 'Lone Wolf is solo only');
  return {
    'mode': c.special >= 0 ? NetMode.panel + c.special : (c.campaign >= 0 ? NetMode.campaign : NetMode.survival),
    'smap': c.smap,
    'acpu': c.airCpu ? 1 : 0,
    'ld': c.loadout,
    'gn': c.gun,
    'diff': c.diff,
    'map': c.map,
    'camp': c.campaign,
    'stage': stage ?? c.stage,
  };
}

Msg netCfgOfCity(CityConfig c) => {'mode': NetMode.city, 'diff': c.diff, 'city': c.city, 'allies': c.allies};

/// The screen a player (host or guest) opens for a start message. Each player uses their own character pick.
Widget buildNetScreen(NetSession s, Map<String, dynamic> cfg) {
  final mode = _i(cfg['mode']);
  final diff = _i(cfg['diff']);
  if (mode == NetMode.city) {
    return CityScreen(CityConfig(s.myPick, _i(cfg['allies'], 2), _i(cfg['city']), diff), net: s);
  }
  if (mode >= NetMode.panel) {
    return GameScreen(GameConfig(diff, s.myPick, 0, special: mode - NetMode.panel, smap: _i(cfg['smap']), loadout: _i(cfg['ld']), gun: _i(cfg['gn']), airCpu: _i(cfg['acpu']) == 1), net: s);
  }
  final camp = mode == NetMode.campaign ? _i(cfg['camp']) : -1;
  return GameScreen(GameConfig(diff, s.myPick, _i(cfg['map']), campaign: camp, stage: _i(cfg['stage'])), net: s);
}
