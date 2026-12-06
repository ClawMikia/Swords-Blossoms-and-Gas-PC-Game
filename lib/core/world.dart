import 'dart:math' as math;
import 'dart:typed_data';

import 'castle_data.dart';
import 'data.dart';
import 'math.dart';

class Body {
  double x, y, r;
  double vx = 0, vy = 0;
  Body(this.x, this.y, this.r);
}

class WallSeg {
  final double x, y, w, h;
  const WallSeg(this.x, this.y, this.w, this.h);
}

class Obst {
  final double x, y, r;
  final int def;
  double hp;
  bool dead = false;
  Obst(this.x, this.y, this.r, this.def, this.hp);
  ObstacleDef get d => kObstacles[def];
}

/// Static map: border + layout walls, scattered obstacles, spatial index, collision and navigation.
class World {
  static const double cell = 128;
  static const double wt = 36; // wall thickness

  final MapDef map;
  final double w, h;
  final List<WallSeg> walls = [];
  final List<Obst> obstacles = [];
  late int cols, rows;
  late List<List<int>> wallCells, obCells;
  late Nav navPlayer, navPing;
  late List<bool> _reach; // cells reachable from the spawn point

  // campaign extras
  double spawnX = 0, spawnY = 0;
  bool hasCastle = false; // Castle Defense: a solid castle block stands at the map center
  double castleHw = 0, castleHh = 0;
  bool hasSafeRoom = false, hasStartRoom = false;
  double safeX0 = 0, safeY0 = 0, safeX1 = 0, safeY1 = 0, safeDoorY = 0;
  double startX0 = 0, startY0 = 0, startX1 = 0, startY1 = 0;
  final List<List<double>> _reserved = []; // x0,y0,x1,y1 rectangles kept free of obstacles
  bool get isCampaign => map.layout == 8 || map.layout == 9;
  bool get isWolf => map.layout >= 20 && map.layout < 40;
  bool get isSpecial => map.layout >= 40;

  // Special Ops extras: central roam zone + flank turret mounts (Turret Zone), reused spots = panel candidates / goal = final point
  bool hasZone = false;
  double zoneX0 = 0, zoneY0 = 0, zoneX1 = 0, zoneY1 = 0;
  final List<(double, double, int)> turretSpots = []; // x, y, side (-1 west, +1 east)
  final List<(double, double, double, double)> buildings = []; // decorative big blocks (x, y, w, h)
  bool inZone(double x, double y) => hasZone && x > zoneX0 && x < zoneX1 && y > zoneY0 && y < zoneY1;

  // Road Rage: closed loop road (clockwise polyline) that the vehicle follows
  final List<(double, double)> loop = [];
  final List<double> loopCum = [];
  double loopLen = 0;

  void _setLoop(List<(double, double)> pts) {
    loop
      ..clear()
      ..addAll(pts);
    loopCum.clear();
    var c = 0.0;
    for (var i = 0; i < pts.length; i++) {
      loopCum.add(c);
      final a = pts[i], b = pts[(i + 1) % pts.length];
      c += distD(a.$1, a.$2, b.$1, b.$2);
    }
    loopLen = c;
  }

  /// Position and heading at [d] pixels along the loop (wraps around forever).
  (double, double, double) loopAt(double d) {
    if (loop.isEmpty) return (spawnX, spawnY, 0);
    var m = d % loopLen;
    if (m < 0) m += loopLen;
    var i = loop.length - 1;
    for (var k = 0; k < loop.length; k++) {
      final end = k + 1 < loop.length ? loopCum[k + 1] : loopLen;
      if (m < end) {
        i = k;
        break;
      }
    }
    final a = loop[i], b = loop[(i + 1) % loop.length];
    final segEnd = i + 1 < loop.length ? loopCum[i + 1] : loopLen;
    final segLen = segEnd - loopCum[i];
    final t = segLen > 0 ? (m - loopCum[i]) / segLen : 0.0;
    return (a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t, math.atan2(b.$2 - a.$2, b.$1 - a.$1));
  }

  // Lone Wolf extras: territory compound, gates, flag homes / scroll spots / checkpoints, planted-flag slots, exit torii
  bool hasTerritory = false, hasGoal = false;
  double terrX0 = 0, terrY0 = 0, terrX1 = 0, terrY1 = 0, goalX = 0, goalY = 0, bannerX = 0, bannerY = 0;
  final List<(double, double)> gates = [];
  final List<(double, double)> spots = [];
  final List<(double, double)> slots = [];
  bool inTerritory(double x, double y) => hasTerritory && x > terrX0 && x < terrX1 && y > terrY0 && y < terrY1;
  double get safeCx => (safeX0 + safeX1) / 2;
  double get safeCy => (safeY0 + safeY1) / 2;
  bool inSafeRoom(double x, double y) => hasSafeRoom && x > safeX0 && x < safeX1 && y > safeY0 && y < safeY1;

  double get cx => w / 2;
  double get cy => h / 2;

  World(this.map)
      : w = map.width,
        h = map.height {
    _build();
  }

  // ───────────── build ─────────────
  void _build() {
    final campaign = map.layout == 8 || map.layout == 9;
    final tries = campaign ? 14 : 1;
    for (var attempt = 0; attempt < tries; attempt++) {
      walls.clear();
      obstacles.clear();
      _reserved.clear();
      hasSafeRoom = false;
      hasStartRoom = false;
      hasTerritory = false;
      hasGoal = false;
      hasZone = false;
      turretSpots.clear();
      buildings.clear();
      loop.clear();
      loopCum.clear();
      loopLen = 0;
      gates.clear();
      spots.clear();
      slots.clear();
      final rng = math.Random(map.seed + attempt * 7919);
      walls.addAll([
        WallSeg(0, 0, w, wt),
        WallSeg(0, h - wt, w, wt),
        WallSeg(0, wt, wt, h - 2 * wt),
        WallSeg(w - wt, wt, wt, h - 2 * wt),
      ]);
      spawnX = cx;
      spawnY = cy;
      if (map.layout == 8) {
        _campaignRoute(rng, attempt >= 12);
      } else if (map.layout == 9) {
        _finalStand(rng);
      } else if (map.layout >= 40) {
        _specialLayout(rng, map.layout - 40);
      } else if (map.layout >= 20) {
        _wolfLayout(rng, map.layout - 20);
      } else {
        _layout(rng);
      }
      _scatter(rng);
      _index();
      navPlayer = Nav(this);
      navPlayer.build(spawnX, spawnY, force: true);
      _reach = List<bool>.generate(navPlayer.dist.length, (i) => navPlayer.dist[i] >= 0);
      if (map.layout != 8 || reachableFromCenter(safeX0 - 120, safeDoorY)) break;
    }
    navPing = Nav(this);
  }

  void _reserve(double x0, double y0, double x1, double y1) => _reserved.add([x0, y0, x1, y1]);

  void _roomBox(double x0, double y0, double x1, double y1, {double? westGapY, double? eastGapY, double gap = 260}) {
    _hWall(x0, x1, y0, [], 0);
    _hWall(x0, x1, y1, [], 0);
    _vWall(x0, y0, y1, westGapY == null ? [] : [westGapY], gap / 2);
    _vWall(x1, y0, y1, eastGapY == null ? [] : [eastGapY], gap / 2);
  }

  /// Five long east-west lanes joined by gaps at alternating ends form one huge serpentine route
  /// from the start room (north-west) to the safe room (south-east), ~33,000 px of walking.
  void _campaignRoute(math.Random rng, bool openFallback) {
    const lanes = 5;
    final laneH = (h - 2 * wt) / lanes;
    double laneTop(int k) => wt + laneH * k;
    // start room (west end of lane 1) — the survivors spawn here
    spawnX = 560;
    spawnY = laneTop(0) + laneH * 0.5;
    startX0 = 200;
    startX1 = 1000;
    startY0 = spawnY - 330;
    startY1 = spawnY + 330;
    hasStartRoom = true;
    _roomBox(startX0, startY0, startX1, startY1, eastGapY: spawnY, gap: 280);
    _reserve(startX0 - 60, startY0 - 60, startX1 + 260, startY1 + 60);
    // safe room (east end of lane 5) — the goal
    final roomCy = laneTop(4) + laneH * 0.5;
    safeDoorY = roomCy + (rng.nextDouble() - 0.5) * 240;
    const sx0 = 8000.0, sx1 = 8800.0;
    final sy0 = roomCy - 330, sy1 = roomCy + 330;
    safeDoorY = safeDoorY.clamp(sy0 + 150, sy1 - 150).toDouble();
    _roomBox(sx0, sy0, sx1, sy1, westGapY: safeDoorY, gap: 300);
    safeX0 = sx0 + wt / 2;
    safeX1 = sx1 - wt / 2;
    safeY0 = sy0 + wt / 2;
    safeY1 = sy1 - wt / 2;
    hasSafeRoom = true;
    _reserve(sx0 - 320, sy0 - 60, sx1 + 60, sy1 + 60);
    for (final o in [
      [safeX0 + 70, safeY0 + 70, 0],
      [safeX0 + 70, safeY1 - 70, 1],
      [safeX1 - 70, safeY0 + 70, 2],
      [safeX1 - 70, safeY1 - 70, 3],
    ]) {
      obstacles.add(Obst(o[0].toDouble(), o[1].toDouble(), kObstacles[o[2].toInt()].r, o[2].toInt(), 0));
    }
    // long dividers with a gap at alternating ends
    for (var k = 1; k < lanes; k++) {
      final y = laneTop(k);
      final gapX = k.isOdd ? 8350.0 : 650.0;
      _hWall(wt, w - wt, y, [gapX], 230);
      _reserve(gapX - 340, y - 140, gapX + 340, y + 140);
    }
    // three districts per lane
    for (var k = 0; k < lanes; k++) {
      final yTop = laneTop(k) + 90, yBot = laneTop(k + 1) - 90;
      final kinds = [0, 1, 2, 3, 4, 5, 6]..shuffle(rng);
      for (var i = 0; i < 3; i++) {
        final x0 = 1150 + i * 2250.0, x1 = x0 + 2150;
        if (openFallback) {
          _pillars(x0, x1, yTop, yBot, rng);
        } else {
          _district(kinds[i], x0, x1, yTop, yBot, rng);
        }
      }
    }
  }

  void _pillars(double x0, double x1, double yTop, double yBot, math.Random rng) {
    for (var gx = x0 + 60; gx < x1 - 40; gx += 220) {
      for (var gy = yTop + 40; gy < yBot - 20; gy += 220) {
        _place(gx + (rng.nextDouble() - .5) * 50, gy + (rng.nextDouble() - .5) * 50, map.objs[rng.nextInt(6)]);
      }
    }
  }

  void _district(int kind, double x0, double x1, double yTop, double yBot, math.Random rng) {
    switch (kind) {
      case 0: // open yard with scattered ruins
      case 6: // barricades (denser, shorter)
        final n = kind == 0 ? 7 : 12;
        final placed = <WallSeg>[];
        var tries = 0;
        while (placed.length < n && tries++ < 300) {
          final len = kind == 0 ? 140 + rng.nextDouble() * 200 : 90 + rng.nextDouble() * 110;
          final horiz = rng.nextBool();
          final bw = horiz ? len : wt, bh = horiz ? wt : len;
          if (bh > yBot - yTop - 200) continue;
          final px = x0 + rng.nextDouble() * (x1 - x0 - bw), py = yTop + 100 + rng.nextDouble() * (yBot - yTop - bh - 200);
          var ok = true;
          for (final o in placed) {
            if (px < o.x + o.w + 110 && px + bw > o.x - 110 && py < o.y + o.h + 110 && py + bh > o.y - 110) ok = false;
          }
          if (ok) placed.add(WallSeg(px, py, bw, bh));
        }
        walls.addAll(placed);
        break;
      case 1: // east-west sub-lanes with doors
        for (var k = 1; k <= 2; k++) {
          final y = yTop + (yBot - yTop) * k / 3;
          final gaps = <double>[x0 + 200 + rng.nextDouble() * (x1 - x0 - 400), x0 + 200 + rng.nextDouble() * (x1 - x0 - 400)];
          _hWall(x0, x1, y, gaps, 130);
        }
        break;
      case 2: // two offset gate walls (S-bend choke points)
        final mid = (x0 + x1) / 2;
        _vWall(mid - 300, yTop, yBot, [yTop + (yBot - yTop) * (0.2 + rng.nextDouble() * 0.2)], 140);
        _vWall(mid + 300, yTop, yBot, [yTop + (yBot - yTop) * (0.6 + rng.nextDouble() * 0.2)], 140);
        break;
      case 3: // walled compound with west and east gates
        final ccy = (yTop + yBot) / 2;
        final bx0 = (x0 + x1) / 2 - 330, bx1 = (x0 + x1) / 2 + 330;
        _roomBox(bx0, ccy - 230, bx1, ccy + 230, westGapY: ccy, eastGapY: ccy, gap: 220);
        break;
      case 4: // pillar field
        _pillars(x0, x1, yTop, yBot, rng);
        break;
      default: // chambers
        final xa = x0 + (x1 - x0) / 3, xb = x0 + (x1 - x0) * 2 / 3;
        _vWall(xa, yTop, yBot, [yTop + (yBot - yTop) * 0.3, yTop + (yBot - yTop) * 0.75], 120);
        _vWall(xb, yTop, yBot, [yTop + (yBot - yTop) * 0.5, yTop + (yBot - yTop) * 0.85], 120);
    }
  }

  /// Final stage: a fortified compound in the middle of a huge field; waves converge from every side.
  void _finalStand(math.Random rng) {
    spawnX = cx;
    spawnY = cy;
    const rw = 1500.0, rh = 1000.0;
    final x0 = cx - rw / 2, y0 = cy - rh / 2;
    _hWall(x0, x0 + rw, y0, [cx - 380, cx + 380], 130);
    _hWall(x0, x0 + rw, y0 + rh, [cx - 380, cx + 380], 130);
    _vWall(x0, y0, y0 + rh, [cy], 130);
    _vWall(x0 + rw, y0, y0 + rh, [cy], 130);
    _reserve(x0 - 100, y0 - 100, x0 + rw + 100, y0 + rh + 100);
    // outer wall blocks to break up the field
    final placed = <WallSeg>[];
    var tries = 0;
    while (placed.length < 26 && tries++ < 600) {
      final horiz = rng.nextBool();
      final len = 140 + rng.nextDouble() * 260;
      final bw = horiz ? len : wt, bh = horiz ? wt : len;
      final px = 200 + rng.nextDouble() * (w - 400 - bw), py = 200 + rng.nextDouble() * (h - 400 - bh);
      if (distD(px + bw / 2, py + bh / 2, cx, cy) < 1250) continue;
      var ok = true;
      for (final o in placed) {
        if (px < o.x + o.w + 160 && px + bw > o.x - 160 && py < o.y + o.h + 160 && py + bh > o.y - 160) ok = false;
      }
      if (ok) placed.add(WallSeg(px, py, bw, bh));
    }
    walls.addAll(placed);
  }

  /// True when (x,y) lies in an area connected to the map centre (no sealed pockets).
  bool reachableFromCenter(double x, double y) {
    final c = (y / Nav.cs).floor().clamp(0, navPlayer.rows - 1) * navPlayer.cols + (x / Nav.cs).floor().clamp(0, navPlayer.cols - 1);
    return _reach[c];
  }

  void _hWall(double x0, double x1, double y, List<double> gaps, double half) {
    gaps.sort();
    var cur = x0;
    for (final g in gaps) {
      final a = g - half;
      if (a > cur) walls.add(WallSeg(cur, y - wt / 2, a - cur, wt));
      cur = math.max(cur, g + half);
    }
    if (x1 > cur) walls.add(WallSeg(cur, y - wt / 2, x1 - cur, wt));
  }

  void _vWall(double x, double y0, double y1, List<double> gaps, double half) {
    gaps.sort();
    var cur = y0;
    for (final g in gaps) {
      final a = g - half;
      if (a > cur) walls.add(WallSeg(x - wt / 2, cur, wt, a - cur));
      cur = math.max(cur, g + half);
    }
    if (y1 > cur) walls.add(WallSeg(x - wt / 2, cur, wt, y1 - cur));
  }

  void _layout(math.Random rng) {
    final kind = map.layout;
    switch (kind) {
      case 1: // courtyard with four gates
        const rw = 780.0, rh = 580.0, g = 180.0;
        final x0 = cx - rw / 2, y0 = cy - rh / 2;
        _hWall(x0, x0 + rw, y0, [cx], g / 2);
        _hWall(x0, x0 + rw, y0 + rh, [cx], g / 2);
        _vWall(x0, y0, y0 + rh, [cy], g / 2);
        _vWall(x0 + rw, y0, y0 + rh, [cy], g / 2);
        break;
      case 2: // cross arms leaving a central plaza
        walls.add(WallSeg(70, cy - wt / 2, cx - 70 - 280, wt));
        walls.add(WallSeg(cx + 280, cy - wt / 2, w - 70 - (cx + 280), wt));
        walls.add(WallSeg(cx - wt / 2, 70, wt, cy - 70 - 280));
        walls.add(WallSeg(cx - wt / 2, cy + 280, wt, h - 70 - (cy + 280)));
        break;
      case 3: // four L-shaped bastions
        for (final sx in [-1.0, 1.0]) {
          for (final sy in [-1.0, 1.0]) {
            final px = cx + sx * 400, py = cy + sy * 300;
            walls.add(WallSeg(math.min(px, px - sx * 280), py - wt / 2, 280, wt));
            walls.add(WallSeg(px - wt / 2, math.min(py, py - sy * 220), wt, 220));
          }
        }
        break;
      case 5: // lanes: every wall has gaps at both ends plus a middle door
        for (var k = 1; k <= 5; k++) {
          final y = h * k / 6;
          if ((y - cy).abs() < 220) continue;
          _hWall(wt, w - wt, y, [wt + 150, w - wt - 150, w * (k.isEven ? 0.38 : 0.62)], k.isEven ? 140 : 150);
        }
        break;
      case 6: // four rooms with doors
        _vWall(cx, wt, h - wt, [cy, h * 0.2, h * 0.8], 110);
        _hWall(wt, w - wt, cy, [cx, w * 0.2, w * 0.8], 110);
        break;
      case 0:
      case 7: // scattered wall blocks
        final n = kind == 7 ? 12 : 5;
        var tries = 0;
        final placed = <WallSeg>[];
        while (placed.length < n && tries++ < 400) {
          final bw = 100 + rng.nextDouble() * 160;
          final horiz = rng.nextBool();
          final ww = horiz ? bw : wt, hh = horiz ? wt : bw;
          final px = 160 + rng.nextDouble() * (w - 320 - ww), py = 160 + rng.nextDouble() * (h - 320 - hh);
          if (distD(px + ww / 2, py + hh / 2, cx, cy) < 340) continue;
          var ok = true;
          for (final o in placed) {
            if (px < o.x + o.w + 120 && px + ww > o.x - 120 && py < o.y + o.h + 120 && py + hh > o.y - 120) ok = false;
          }
          if (!ok) continue;
          placed.add(WallSeg(px, py, ww, hh));
        }
        walls.addAll(placed);
        break;
      default:
        break; // 4: pillars, handled by scatter
    }
  }

  // ───────────── Lone Wolf layouts ─────────────
  bool _reservedHit(double x0, double y0, double x1, double y1) {
    for (final z in _reserved) {
      if (x0 < z[2] && x1 > z[0] && y0 < z[3] && y1 > z[1]) return true;
    }
    return false;
  }

  void _scatterWalls(math.Random rng, int n, {double minLen = 100, double maxLen = 260, double keepClear = 340}) {
    var tries = 0;
    final placed = <WallSeg>[];
    while (placed.length < n && tries++ < 600) {
      final bw = minLen + rng.nextDouble() * (maxLen - minLen);
      final horiz = rng.nextBool();
      final ww = horiz ? bw : wt, hh = horiz ? wt : bw;
      final px = 160 + rng.nextDouble() * (w - 320 - ww), py = 160 + rng.nextDouble() * (h - 320 - hh);
      if (distD(px + ww / 2, py + hh / 2, spawnX, spawnY) < keepClear) continue;
      if (_reservedHit(px - 40, py - 40, px + ww + 40, py + hh + 40)) continue;
      var ok = true;
      for (final o in placed) {
        if (px < o.x + o.w + 120 && px + ww > o.x - 120 && py < o.y + o.h + 120 && py + hh > o.y - 120) ok = false;
      }
      if (ok) placed.add(WallSeg(px, py, ww, hh));
    }
    walls.addAll(placed);
  }

  void _reserveAround(double x, double y, double r) => _reserve(x - r, y - r, x + r, y + r);

  /// kind: 0 stand, 1 dojo, 2 torii, 3 flags, 4 gas, 5 dawn, 6 scroll, 7 duel, 8 shadow, 9 rush
  void _wolfLayout(math.Random rng, int kind) {
    switch (kind) {
      case 1: // walled dojo with a west and an east gate
        const rw = 1160.0, rh = 820.0;
        final x0 = cx - rw / 2, y0 = cy - rh / 2, x1 = x0 + rw, y1 = y0 + rh;
        _hWall(x0, x1, y0, [], 0);
        _hWall(x0, x1, y1, [], 0);
        _vWall(x0, y0, y1, [cy], 115);
        _vWall(x1, y0, y1, [cy], 115);
        hasTerritory = true;
        terrX0 = x0 + wt / 2;
        terrX1 = x1 - wt / 2;
        terrY0 = y0 + wt / 2;
        terrY1 = y1 - wt / 2;
        gates.addAll([(x0, cy), (x1, cy)]);
        bannerX = cx;
        bannerY = cy - 170;
        _reserve(x0 - 120, y0 - 120, x1 + 120, y1 + 120);
        spawnX = cx;
        spawnY = cy + 70;
        _scatterWalls(rng, 6);
        break;
      case 2: // long zig-zag pilgrim road
        spawnX = 300;
        spawnY = cy;
        goalX = w - 330;
        goalY = cy;
        hasGoal = true;
        _reserveAround(spawnX, spawnY, 260);
        _reserveAround(goalX, goalY, 300);
        for (var i = 0; i < 8; i++) {
          final x = 950 + i * 720.0;
          final gy = i.isEven ? cy - 360 : cy + 360;
          _vWall(x, wt, h - wt, [gy], 200);
          _reserve(x - 260, gy - 260, x + 260, gy + 260);
        }
        for (final cxp in [2700.0, 4140.0, 5580.0]) {
          spots.add((cxp, cy));
          _reserveAround(cxp, cy, 150);
        }
        break;
      case 3: // flag fields with a three-sided home compound open to the east
        spawnX = 640;
        spawnY = cy;
        const x0 = 240.0, x1 = 920.0;
        final y0 = cy - 340, y1 = cy + 340;
        _hWall(x0, x1, y0, [], 0);
        _hWall(x0, x1, y1, [], 0);
        _vWall(x0, y0, y1, [], 0);
        hasTerritory = true;
        terrX0 = x0 + wt / 2;
        terrX1 = x1;
        terrY0 = y0 + wt / 2;
        terrY1 = y1 - wt / 2;
        for (final dy in [-190.0, 0.0, 190.0]) {
          slots.add((x0 + 210, cy + dy));
        }
        _reserve(x0 - 100, y0 - 100, x1 + 160, y1 + 100);
        for (final f in [(1950.0, 640.0), (2600.0, h - 660.0), (3400.0, cy)]) {
          spots.add(f);
          _reserveAround(f.$1, f.$2, 170);
        }
        _scatterWalls(rng, 8);
        break;
      case 6: // ruined library: six scroll spots
        for (final f in [(0.18, 0.2), (0.5, 0.12), (0.82, 0.22), (0.2, 0.8), (0.52, 0.88), (0.84, 0.78)]) {
          spots.add((w * f.$1, h * f.$2));
          _reserveAround(w * f.$1, h * f.$2, 140);
        }
        _scatterWalls(rng, 11);
        break;
      case 7: // arena with four low covers and a ring of pillars
        walls.addAll([
          WallSeg(cx - 130, cy - 440 - wt / 2, 260, wt),
          WallSeg(cx - 130, cy + 440 - wt / 2, 260, wt),
          WallSeg(cx - 440 - wt / 2, cy - 130, wt, 260),
          WallSeg(cx + 440 - wt / 2, cy - 130, wt, 260),
        ]);
        for (var i = 0; i < 8; i++) {
          final a = i * kTau / 8 + kTau / 16;
          _place(cx + math.cos(a) * 700, cy + math.sin(a) * 700, map.objs[i % 6]);
        }
        break;
      case 8: // shadow keep: three dividers, side rooms, exit torii in the east
        spawnX = 320;
        spawnY = cy;
        goalX = w - 340;
        goalY = cy;
        hasGoal = true;
        _reserveAround(spawnX, spawnY, 260);
        _reserveAround(goalX, goalY, 320);
        _vWall(1200, wt, h - wt, [650, 1950], 150);
        _vWall(2500, wt, h - wt, [1300, 2300], 150);
        _vWall(3800, wt, h - wt, [800, 1750], 150);
        _hWall(1200, 2500, 1400, [1850], 140);
        _hWall(2500, 3800, 1000, [3150], 140);
        _hWall(2500, 3800, 1950, [2900], 140);
        _hWall(wt, 1200, 1100, [600], 150);
        _scatterWalls(rng, 6, keepClear: 420);
        break;
      case 9: // plaza
        _scatterWalls(rng, 7, maxLen: 190);
        break;
      default: // 0 stand, 4 gas, 5 dawn: scattered cover
        _scatterWalls(rng, kind == 0 ? 11 : (kind == 4 ? 9 : 8));
        break;
    }
  }

  // ───────────── Special Ops layouts (code = mode * 4 + variant) ─────────────
  void _block(double x, double y, double bw, double bh) {
    walls.add(WallSeg(x, y, bw, bh));
    buildings.add((x, y, bw, bh));
  }

  void _ring(double x0, double y0, double x1, double y1, {List<double> n = const [], List<double> s = const [], List<double> west = const [], List<double> east = const [], double half = 170}) {
    _hWall(x0, x1, y0, [...n], half);
    _hWall(x0, x1, y1, [...s], half);
    _vWall(x0, y0, y1, [...west], half);
    _vWall(x1, y0, y1, [...east], half);
  }

  void _panelSpot(double x, double y) {
    spots.add((x, y));
    _reserveAround(x, y, 120);
  }

  void _specialLayout(math.Random rng, int code) {
    if (code >= 60) {
      _castleLayout(rng, code - 60);
      return;
    }
    if (code >= 43 && code <= 45) {
      _mechaSmallLayout(rng, code - 43);
      return;
    }
    final mode = code ~/ 4, v = code % 4;
    if (mode == 0) {
      _siegeLayout(rng, v);
    } else if (mode == 1) {
      _turretLayout(rng, v);
    } else if (mode == 2) {
      _airLayout(rng, v);
    } else if (mode == 3) {
      _longLayout(rng, v, false);
    } else if (mode == 4) {
      _roadLayout(rng, v);
    } else if (mode == 5) {
      _airLayout(rng, v); // open arena for the mech suits (same shapes, different look)
      spawnX = cx;
      spawnY = cy;
    } else if (code >= 36) {
      // Mecha Onslaught maps 5..9: 36 = Volcanic Forge, 37..42 = the six large arenas
      if (code == 36) {
        _forgeLayout(rng);
      } else {
        _mechaBigLayout(rng, code - 36);
      }
    } else {
      _longLayout(rng, v, true);
    }
  }

  /// Castle Defense: one big castle block at the exact center, the survivors start south of it, open ground all around.
  void _castleLayout(math.Random rng, int v) {
    final cd = kCastles[v.clamp(0, kCastles.length - 1).toInt()];
    hasCastle = true;
    castleHw = cd.hw;
    castleHh = cd.hh;
    walls.add(WallSeg(cx - cd.hw, cy - cd.hh, cd.hw * 2, cd.hh * 2));
    spawnX = cx;
    spawnY = cy + cd.hh + 330;
    goalX = cx;
    goalY = cy;
    hasGoal = false;
    _reserve(cx - cd.hw - 260, cy - cd.hh - 260, cx + cd.hw + 260, cy + cd.hh + 260);
    _reserveAround(spawnX, spawnY, 300);
    // a ring of boulders and low walls far from the castle gives cover without closing the approaches
    final n = 7 + (v % 5);
    _scatterWalls(rng, n, minLen: 120, maxLen: 300, keepClear: 420);
  }

  /// Mecha Onslaught small survivor arenas (k 0 crab pit, 1 spider hall, 2 mine pit): the middle stays open for the boss.
  void _mechaSmallLayout(math.Random rng, int k) {
    spawnX = 320;
    spawnY = h / 2;
    goalX = w - 340;
    goalY = h / 2;
    hasGoal = false;
    _reserveAround(spawnX, spawnY, 280);
    _reserveAround(cx, cy, 460);
    switch (k) {
      case 0: // harbor pit: cargo containers along the edges
        for (var i = 0; i < 4; i++) {
          final x = 700 + i * (w - 1400) / 3;
          walls.add(WallSeg(x, 190, 220, 110));
          walls.add(WallSeg(x + 110, h - 300, 220, 110));
        }
        break;
      case 1: // web hall: eight stone pillars in a ring
        for (var i = 0; i < 8; i++) {
          final a = i * kTau / 8;
          final px = cx + math.cos(a) * (w * 0.36), py = cy + math.sin(a) * (h * 0.36);
          walls.add(WallSeg(px - 65, py - 65, 130, 130));
        }
        break;
      default: // mine pit: rock falls in the corners and two beams
        walls.add(WallSeg(560, 420, 260, 200));
        walls.add(WallSeg(w - 820, 420, 260, 200));
        walls.add(WallSeg(560, h - 620, 260, 200));
        walls.add(WallSeg(w - 820, h - 620, 260, 200));
        walls.add(WallSeg(cx - 40, 300, 80, 260));
        walls.add(WallSeg(cx - 40, h - 560, 80, 260));
        break;
    }
    _scatterWalls(rng, 3, minLen: 100, maxLen: 200, keepClear: 420);
  }

  /// Volcanic Forge (Mecha Onslaught): slag blocks hang from the walls and anvil pillars stand in the lane; a clear route always stays open.
  void _forgeLayout(math.Random rng) {
    spawnX = 320;
    spawnY = h / 2;
    goalX = w - 340;
    goalY = h / 2;
    hasGoal = true;
    _reserveAround(spawnX, spawnY, 300);
    _reserveAround(goalX, goalY, 340);
    var x = 1000.0;
    var top = true;
    while (x < w - 1300) {
      final len = 300 + rng.nextDouble() * 300;
      final th = h * 0.18 + rng.nextDouble() * h * 0.14;
      _block(x, top ? wt : h - wt - th, len, th);
      walls.add(WallSeg(x + len * 0.5 + 380, h / 2 - 70 + (rng.nextDouble() - 0.5) * h * 0.34, 140, 140));
      top = !top;
      x += len + 700 + rng.nextDouble() * 400;
    }
  }

  /// Mecha Onslaught large arenas (k 1 frozen citadel, 2 spore cathedral, 3 storm plateau, 4 abyssal throne, 5 orbital dockyard, 6 maneki shrine): the middle stays open for the colossal boss.
  void _mechaBigLayout(math.Random rng, int k) {
    spawnX = 320;
    spawnY = h / 2;
    goalX = w - 340;
    goalY = h / 2;
    hasGoal = true;
    _reserveAround(spawnX, spawnY, 300);
    _reserveAround(goalX, goalY, 340);
    _reserveAround(cx, cy, 900);
    var x = 900.0;
    var top = true;
    while (x < w - 1200) {
      final len = 260 + rng.nextDouble() * 360;
      if ((x + len / 2 - cx).abs() < 1100) {
        x += 600;
        continue;
      }
      final th = h * 0.14 + rng.nextDouble() * h * 0.12;
      switch (k) {
        case 1: // ice walls hanging from both edges
          _block(x, wt, len, th * 0.9);
          _block(x + len * 0.4, h - wt - th * 0.9, len, th * 0.9);
          break;
        case 2: // hanging blocks plus tall pillars
          _block(x, top ? wt : h - wt - th, len * 0.7, th);
          walls.add(WallSeg(x + len * 0.4, h / 2 - 90 + (rng.nextDouble() - 0.5) * h * 0.4, 180, 180));
          break;
        case 3: // scattered rock pillars
          for (var i = 0; i < 3; i++) {
            walls.add(WallSeg(x + rng.nextDouble() * len, wt + 200 + rng.nextDouble() * (h - 2 * wt - 520), 150 + rng.nextDouble() * 80, 150 + rng.nextDouble() * 80));
          }
          break;
        case 5: // dockyard: cargo containers and gantry blocks
          _block(x, top ? wt : h - wt - th * 0.8, len * 0.8, th * 0.8);
          walls.add(WallSeg(x + len * 0.3, h / 2 - 60 + (rng.nextDouble() - 0.5) * h * 0.3, 220, 110));
          break;
        case 6: // shrine courtyard: stone lantern pillars in pairs
          walls.add(WallSeg(x, h * 0.34, 110, 110));
          walls.add(WallSeg(x, h * 0.66 - 110, 110, 110));
          walls.add(WallSeg(x + len * 0.6, wt + 120 + rng.nextDouble() * (h - 2 * wt - 360), 130, 130));
          break;
        default: // broken throne columns
          walls.add(WallSeg(x, h * 0.28, 120, 260));
          walls.add(WallSeg(x + len * 0.5, h * 0.72 - 260, 120, 260));
          break;
      }
      top = !top;
      x += len + 650 + rng.nextDouble() * 450;
    }
  }

  /// Long west-to-east road (Riot Wall and Tank Escort): obstacles hang from the top / bottom edge so a lane always stays open.
  void _longLayout(math.Random rng, int v, bool tank) {
    spawnX = 320;
    spawnY = h / 2;
    goalX = w - 340;
    goalY = h / 2;
    hasGoal = true;
    _reserveAround(spawnX, spawnY, 300);
    _reserveAround(goalX, goalY, 340);
    final minH = h * 0.2, maxH = h * (tank ? 0.36 : 0.4);
    var x = 1100.0;
    var top = true;
    while (x < w - 1400) {
      final len = 380 + rng.nextDouble() * 420;
      final th = minH + rng.nextDouble() * (maxH - minH);
      switch (v) {
        case 0: // highway wrecks
          _block(x, top ? wt : h - wt - th, len, th);
          break;
        case 1: // shop fronts on both sides
          _block(x, wt, len, th * 0.8);
          _block(x, h - wt - th * 0.8, len, th * 0.8);
          break;
        case 2: // metro: thin teeth plus pillars in the lane
          _block(x, top ? wt : h - wt - th * 0.7, len * 0.6, th * 0.7);
          walls.add(WallSeg(x + len * 0.5, h / 2 - 60 + (rng.nextDouble() - .5) * h * 0.3, 120, 120));
          break;
        default: // border: sandbag lines
          walls.add(WallSeg(x, wt + 120 + rng.nextDouble() * (h - 2 * wt - 380), len * 0.9, 44));
          if (rng.nextBool()) _block(x + len, top ? wt : h - wt - th * 0.5, len * 0.4, th * 0.5);
          break;
      }
      top = !top;
      x += len + 520 + rng.nextDouble() * 520;
    }
  }

  /// Road Rage: a ring road around a solid island. The vehicle follows [loop] forever.
  void _roadLayout(math.Random rng, int v) {
    final rw = const [760.0, 900.0, 640.0, 760.0][v];
    final l = wt + rw / 2, r = w - wt - rw / 2, t = wt + rw / 2, b = h - wt - rw / 2;
    final cr = math.min(rw * 0.9, 620.0);
    _setLoop([(l + cr, t), (r - cr, t), (r, t + cr), (r, b - cr), (r - cr, b), (l + cr, b), (l, b - cr), (l, t + cr)]);
    spawnX = loop[0].$1;
    spawnY = loop[0].$2;
    _block(wt + rw, wt + rw, w - 2 * (wt + rw), h - 2 * (wt + rw)); // the island
    _reserve(wt, wt, w - wt, wt + rw);
    _reserve(wt, h - wt - rw, w - wt, h - wt);
    _reserve(wt, wt, wt + rw, h - wt);
    _reserve(w - wt - rw, wt, w - wt, h - wt);
  }

  void _siegeLayout(math.Random rng, int v) {
    switch (v) {
      case 0: // downtown: grid of city blocks and streets, a few plazas
        spawnX = 150;
        spawnY = h / 2;
        goalX = w - 170;
        goalY = h / 2;
        hasGoal = true;
        _reserveAround(spawnX, spawnY, 260);
        _reserveAround(goalX, goalY, 300);
        final omitted = <int>{3, 8, 13, 16};
        var idx = 0;
        for (var bx = 260.0; bx + 620 < w - 250; bx += 1000) {
          for (var by = 260.0; by + 520 < h - 250; by += 900) {
            idx++;
            if (omitted.contains(idx)) {
              _panelSpot(bx + 310, by + 260); // plaza instead of a building
              continue;
            }
            _block(bx, by, 620, 520);
          }
        }
        for (var ix = 1070.0; ix < w - 500; ix += 1000) {
          for (var iy = 970.0; iy < h - 500; iy += 900) {
            _panelSpot(ix, iy);
          }
        }
        break;
      case 1: // mall: big shell with four entrances, shop rows, central atrium kiosks
        spawnX = 520;
        spawnY = h / 2;
        goalX = w - 520;
        goalY = h / 2;
        hasGoal = true;
        _reserveAround(spawnX, spawnY, 240);
        _reserveAround(goalX, goalY, 300);
        _ring(300, 300, w - 300, h - 300, n: [w / 2, w * 0.25, w * 0.75], s: [w / 2, w * 0.3, w * 0.7], west: [h / 2], east: [h / 2], half: 190);
        for (var x = 420.0; x + 400 < w - 400; x += 540) {
          _block(x, 340, 400, 300);
          _block(x, h - 640, 400, 300);
        }
        _block(w / 2 - 260, h / 2 - 520, 520, 200); // atrium kiosks
        _block(w / 2 - 260, h / 2 + 320, 520, 200);
        _block(w * 0.28, h / 2 - 120, 240, 240);
        _block(w * 0.72 - 240, h / 2 - 120, 240, 240);
        for (final f in [(0.2, 0.34), (0.38, 0.34), (0.5, 0.3), (0.62, 0.34), (0.8, 0.34), (0.2, 0.66), (0.38, 0.66), (0.5, 0.7), (0.62, 0.66), (0.8, 0.66), (0.5, 0.5), (0.1, 0.5)]) {
          _panelSpot(w * f.$1, h * f.$2);
        }
        break;
      case 2: // arena: two staggered rings, centre floor
        spawnX = cx;
        spawnY = h - 880;
        goalX = cx;
        goalY = 300;
        hasGoal = true;
        _reserveAround(spawnX, spawnY, 240);
        _reserveAround(goalX, goalY, 300);
        _ring(520, 520, w - 520, h - 520, n: [cx - 500], s: [cx + 500], west: [cy + 420], east: [cy - 420], half: 200);
        _ring(1400, 1350, w - 1400, h - 1350, n: [cx + 300], s: [cx - 300], west: [cy - 260], east: [cy + 260], half: 170);
        for (final f in [(900.0, 900.0), (w - 900, 900.0), (900.0, h - 900), (w - 900, h - 900), (cx - 300, cy - 100), (cx + 300, cy - 100), (cx - 300, cy + 220), (cx + 300, cy + 220), (260.0, cy), (w - 260, cy), (cx - 700, 260.0), (cx + 700, h - 260)]) {
          _panelSpot(f.$1, f.$2);
        }
        break;
      default: // coliseum: three staggered rings and a central pit as the goal
        spawnX = cx;
        spawnY = h - 760;
        goalX = cx;
        goalY = cy;
        hasGoal = true;
        _reserveAround(spawnX, spawnY, 240);
        _reserveAround(goalX, goalY, 260);
        _ring(480, 480, w - 480, h - 480, n: [cx], s: [cx], west: [cy], east: [cy], half: 200);
        _ring(1020, 1000, w - 1020, h - 1000, n: [w * 0.32, w * 0.68], s: [w * 0.3, w * 0.7], west: [h * 0.36], east: [h * 0.64], half: 170);
        _ring(1560, 1500, w - 1560, h - 1500, n: [cx], s: [cx], west: [cy], east: [cy], half: 150);
        for (final f in [(760.0, 760.0), (w - 760, 760.0), (760.0, h - 760), (w - 760, h - 760), (cx, 760.0), (260.0, cy), (w - 260, cy), (1300.0, cy - 400), (w - 1300, cy + 400), (cx - 520, cy - 700), (cx + 520, cy + 700), (cx, h - 300)]) {
          _panelSpot(f.$1, f.$2);
        }
        break;
    }
  }

  void _turretLayout(math.Random rng, int v) {
    spawnX = cx;
    spawnY = cy;
    final zw = const [1700.0, 2200.0, 1800.0, 2400.0][v], zh = const [1200.0, 1300.0, 1300.0, 1000.0][v];
    zoneX0 = cx - zw / 2;
    zoneX1 = cx + zw / 2;
    zoneY0 = cy - zh / 2;
    zoneY1 = cy + zh / 2;
    hasZone = true;
    _ring(zoneX0, zoneY0, zoneX1, zoneY1, n: [cx - zw * 0.28, cx + zw * 0.28], s: [cx - zw * 0.28, cx + zw * 0.28], west: [cy - zh * 0.3, cy + zh * 0.3], east: [cy - zh * 0.3, cy + zh * 0.3], half: v == 3 ? 230 : 200);
    _reserve(zoneX0 - 60, zoneY0 - 60, zoneX1 + 60, zoneY1 + 60);
    // three turret mounts per flank, inside the walls
    for (final dy in [-zh * 0.3, 0.0, zh * 0.3]) {
      turretSpots.add((zoneX0 + 120, cy + dy, -1));
      turretSpots.add((zoneX1 - 120, cy + dy, 1));
    }
    // cover inside the zone
    if (v == 0 || v == 2) {
      for (final p in [(-0.2, -0.2), (0.2, -0.2), (-0.2, 0.2), (0.2, 0.2)]) {
        walls.add(WallSeg(cx + p.$1 * zw - 50, cy + p.$2 * zh - wt / 2, 100, wt));
      }
    }
    _scatterWalls(rng, 12, keepClear: 700, maxLen: 340);
  }

  void _airLayout(math.Random rng, int v) {
    spawnX = cx;
    spawnY = cy;
    _reserveAround(cx, cy, 300);
    switch (v) {
      case 0: // boulevard: two building rows with cross streets
        for (var x = 360.0; x + 520 < w - 300; x += 760) {
          if ((x - cx).abs() < 600) continue;
          _block(x, 330, 520, 420);
          _block(x, h - 750, 520, 420);
        }
        _scatterWalls(rng, 10, keepClear: 500, maxLen: 260);
        break;
      case 1: // airfield: open desert with hangars
        _block(520, 520, 620, 360);
        _block(w - 1140, 520, 620, 360);
        _block(520, h - 880, 620, 360);
        _block(w - 1140, h - 880, 620, 360);
        _scatterWalls(rng, 8, keepClear: 600, maxLen: 220);
        break;
      case 2: // refinery: tanks (blocks) and pipe walls
        for (final p in [(0.18, 0.25), (0.82, 0.25), (0.18, 0.75), (0.82, 0.75), (0.5, 0.12), (0.5, 0.88)]) {
          _block(w * p.$1 - 190, h * p.$2 - 190, 380, 380);
        }
        _scatterWalls(rng, 12, keepClear: 520, maxLen: 300);
        break;
      default: // fort perimeter: a gated fort in the middle
        _ring(cx - 900, cy - 640, cx + 900, cy + 640, n: [cx], s: [cx], west: [cy], east: [cy], half: 200);
        _reserve(cx - 960, cy - 700, cx + 960, cy + 700);
        _scatterWalls(rng, 12, keepClear: 1100, maxLen: 280);
        break;
    }
  }

  /// Adds an obstacle while the game runs (barricades). Returns its index.
  int addObstacle(double x, double y, int def, {double? hp}) {
    final d = kObstacles[def];
    final o = Obst(x, y, d.r, def, hp ?? d.hp);
    obstacles.add(o);
    final i = obstacles.length - 1;
    final x0 = ((o.x - o.r) / cell).floor().clamp(0, cols - 1), x1 = ((o.x + o.r) / cell).floor().clamp(0, cols - 1);
    final y0 = ((o.y - o.r) / cell).floor().clamp(0, rows - 1), y1 = ((o.y + o.r) / cell).floor().clamp(0, rows - 1);
    for (var yy = y0; yy <= y1; yy++) {
      for (var xx = x0; xx <= x1; xx++) {
        obCells[yy * cols + xx].add(i);
      }
    }
    navPlayer.refreshAround(x, y, o.r + 60);
    navPing.refreshAround(x, y, o.r + 60);
    return i;
  }

  bool _circleRect(double x, double y, double r, WallSeg s) {
    final nx = clampD(x, s.x, s.x + s.w), ny = clampD(y, s.y, s.y + s.h);
    return dist2(x, y, nx, ny) < r * r;
  }

  bool _freeForObstacle(double x, double y, double r) {
    if (x < 70 + r || y < 70 + r || x > w - 70 - r || y > h - 70 - r) return false;
    if (distD(x, y, spawnX, spawnY) < 240) return false;
    for (final z in _reserved) {
      if (x > z[0] - r && x < z[2] + r && y > z[1] - r && y < z[3] + r) return false;
    }
    for (final s in walls) {
      if (_circleRect(x, y, r + 18, s)) return false;
    }
    for (final o in obstacles) {
      if (distD(x, y, o.x, o.y) < r + o.r + 22) return false;
    }
    return true;
  }

  void _place(double x, double y, int def) {
    final d = kObstacles[def];
    if (_freeForObstacle(x, y, d.r)) obstacles.add(Obst(x, y, d.r, def, d.hp));
  }

  void _scatter(math.Random rng) {
    final defs = map.objs; // 6 normal + 2 gas urn designs at the end
    if (map.layout == 4) {
      for (var gx = 200.0; gx < w - 150; gx += 280) {
        for (var gy = 200.0; gy < h - 150; gy += 280) {
          _place(gx + (rng.nextDouble() - .5) * 60, gy + (rng.nextDouble() - .5) * 60, defs[rng.nextInt(6)]);
        }
      }
    }
    final count = (w * h / (isCampaign ? 95000 : 110000)).round();
    var attempts = 0;
    var placed = 0;
    while (placed < count && attempts < count * 40) {
      attempts++;
      final x = 80 + rng.nextDouble() * (w - 160), y = 80 + rng.nextDouble() * (h - 160);
      final def = rng.nextDouble() < 0.16 ? defs[6 + rng.nextInt(2)] : defs[rng.nextInt(6)];
      final before = obstacles.length;
      _place(x, y, def);
      if (obstacles.length > before) placed++;
    }
  }

  void _index() {
    cols = (w / cell).ceil() + 1;
    rows = (h / cell).ceil() + 1;
    wallCells = List.generate(cols * rows, (_) => <int>[]);
    obCells = List.generate(cols * rows, (_) => <int>[]);
    for (var i = 0; i < walls.length; i++) {
      final s = walls[i];
      final x0 = (s.x / cell).floor().clamp(0, cols - 1), x1 = ((s.x + s.w) / cell).floor().clamp(0, cols - 1);
      final y0 = (s.y / cell).floor().clamp(0, rows - 1), y1 = ((s.y + s.h) / cell).floor().clamp(0, rows - 1);
      for (var yy = y0; yy <= y1; yy++) {
        for (var xx = x0; xx <= x1; xx++) {
          wallCells[yy * cols + xx].add(i);
        }
      }
    }
    for (var i = 0; i < obstacles.length; i++) {
      final o = obstacles[i];
      final x0 = ((o.x - o.r) / cell).floor().clamp(0, cols - 1), x1 = ((o.x + o.r) / cell).floor().clamp(0, cols - 1);
      final y0 = ((o.y - o.r) / cell).floor().clamp(0, rows - 1), y1 = ((o.y + o.r) / cell).floor().clamp(0, rows - 1);
      for (var yy = y0; yy <= y1; yy++) {
        for (var xx = x0; xx <= x1; xx++) {
          obCells[yy * cols + xx].add(i);
        }
      }
    }
  }

  // ───────────── collision ─────────────
  void resolveCircle(Body b) {
    final x0 = ((b.x - b.r) / cell).floor().clamp(0, cols - 1), x1 = ((b.x + b.r) / cell).floor().clamp(0, cols - 1);
    final y0 = ((b.y - b.r) / cell).floor().clamp(0, rows - 1), y1 = ((b.y + b.r) / cell).floor().clamp(0, rows - 1);
    for (var yy = y0; yy <= y1; yy++) {
      for (var xx = x0; xx <= x1; xx++) {
        final idx = yy * cols + xx;
        for (final wi in wallCells[idx]) {
          _pushRect(b, walls[wi]);
        }
        for (final oi in obCells[idx]) {
          final o = obstacles[oi];
          if (o.dead) continue;
          final dx = b.x - o.x, dy = b.y - o.y;
          final minD = b.r + o.r;
          final d2 = dx * dx + dy * dy;
          if (d2 >= minD * minD) continue;
          if (d2 < 1e-9) {
            b.x += minD;
            continue;
          }
          final d = math.sqrt(d2);
          final push = minD - d;
          b.x += dx / d * push;
          b.y += dy / d * push;
        }
      }
    }
    b.x = clampD(b.x, wt + b.r * 0.5, w - wt - b.r * 0.5);
    b.y = clampD(b.y, wt + b.r * 0.5, h - wt - b.r * 0.5);
  }

  void _pushRect(Body b, WallSeg s) {
    final nx = clampD(b.x, s.x, s.x + s.w), ny = clampD(b.y, s.y, s.y + s.h);
    final dx = b.x - nx, dy = b.y - ny;
    final d2 = dx * dx + dy * dy;
    if (d2 >= b.r * b.r) return;
    if (d2 < 1e-9) {
      final l = b.x - s.x, r = s.x + s.w - b.x, t = b.y - s.y, bt = s.y + s.h - b.y;
      final m = math.min(math.min(l, r), math.min(t, bt));
      if (m == l) {
        b.x = s.x - b.r;
      } else if (m == r) {
        b.x = s.x + s.w + b.r;
      } else if (m == t) {
        b.y = s.y - b.r;
      } else {
        b.y = s.y + s.h + b.r;
      }
      return;
    }
    final d = math.sqrt(d2);
    final push = b.r - d;
    b.x += dx / d * push;
    b.y += dy / d * push;
  }

  /// -1 = free, -2 = wall, >= 0 = obstacle index.
  int hitStatic(double x, double y) {
    final cx0 = (x / cell).floor(), cy0 = (y / cell).floor();
    if (cx0 < 0 || cy0 < 0 || cx0 >= cols || cy0 >= rows) return -2;
    final idx = cy0 * cols + cx0;
    for (final wi in wallCells[idx]) {
      final s = walls[wi];
      if (x >= s.x && x <= s.x + s.w && y >= s.y && y <= s.y + s.h) return -2;
    }
    for (final oi in obCells[idx]) {
      final o = obstacles[oi];
      if (!o.dead && dist2(x, y, o.x, o.y) < o.r * o.r) return oi;
    }
    return -1;
  }

  bool circleBlocked(double x, double y, double r) {
    final x0 = ((x - r) / cell).floor().clamp(0, cols - 1), x1 = ((x + r) / cell).floor().clamp(0, cols - 1);
    final y0 = ((y - r) / cell).floor().clamp(0, rows - 1), y1 = ((y + r) / cell).floor().clamp(0, rows - 1);
    for (var yy = y0; yy <= y1; yy++) {
      for (var xx = x0; xx <= x1; xx++) {
        final idx = yy * cols + xx;
        for (final wi in wallCells[idx]) {
          if (_circleRect(x, y, r, walls[wi])) return true;
        }
        for (final oi in obCells[idx]) {
          final o = obstacles[oi];
          if (!o.dead && distD(x, y, o.x, o.y) < r + o.r) return true;
        }
      }
    }
    return false;
  }

  bool segmentBlocked(double x1, double y1, double x2, double y2) {
    final d = distD(x1, y1, x2, y2);
    final steps = (d / 14).ceil();
    for (var i = 1; i < steps; i++) {
      final t = i / steps;
      if (hitStatic(lerpD(x1, x2, t), lerpD(y1, y2, t)) != -1) return true;
    }
    return false;
  }

  /// Marks an obstacle destroyed and refreshes navigation grids.
  void destroyObstacle(int i) {
    final o = obstacles[i];
    o.dead = true;
    navPlayer.refreshAround(o.x, o.y, o.r + 60);
    navPing.refreshAround(o.x, o.y, o.r + 60);
  }

  /// Random walkable point, at least [minDist] from (px,py) when possible.
  (double, double) randomFreePoint(math.Random rng, {double px = 0, double py = 0, double minDist = 0, double maxDist = 1e9, double r = 20}) {
    for (var i = 0; i < 60; i++) {
      final x = wt + r + rng.nextDouble() * (w - 2 * wt - 2 * r), y = wt + r + rng.nextDouble() * (h - 2 * wt - 2 * r);
      final d = distD(x, y, px, py);
      if (d < minDist || d > maxDist) continue;
      if (!circleBlocked(x, y, r + 4) && reachableFromCenter(x, y)) return (x, y);
    }
    return (spawnX, spawnY);
  }
}

/// Coarse flow field (BFS distance grid) toward a target point.
class Nav {
  static const double cs = 64;
  final World world;
  late final int cols, rows;
  late List<bool> blocked;
  late Int32List dist;
  late Int32List queue;
  bool valid = false;
  int _lastCell = -1;

  Nav(this.world) {
    cols = (world.w / cs).ceil();
    rows = (world.h / cs).ceil();
    blocked = List<bool>.filled(cols * rows, false);
    dist = Int32List(cols * rows);
    queue = Int32List(cols * rows);
    computeBlocked();
  }

  void computeBlocked() {
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        blocked[y * cols + x] = world.circleBlocked(x * cs + cs / 2, y * cs + cs / 2, 24);
      }
    }
    _lastCell = -1;
  }

  /// Recomputes blocked cells in a small area (after an obstacle is destroyed).
  void refreshAround(double x, double y, double r) {
    final x0 = ((x - r) / cs).floor().clamp(0, cols - 1), x1 = ((x + r) / cs).floor().clamp(0, cols - 1);
    final y0 = ((y - r) / cs).floor().clamp(0, rows - 1), y1 = ((y + r) / cs).floor().clamp(0, rows - 1);
    for (var yy = y0; yy <= y1; yy++) {
      for (var xx = x0; xx <= x1; xx++) {
        blocked[yy * cols + xx] = world.circleBlocked(xx * cs + cs / 2, yy * cs + cs / 2, 24);
      }
    }
    _lastCell = -1;
  }

  /// Rebuilds the field if the target moved to a different cell (or [force]).
  void build(double tx, double ty, {bool force = false}) {
    final sx = (tx / cs).floor().clamp(0, cols - 1), sy = (ty / cs).floor().clamp(0, rows - 1);
    final start = sy * cols + sx;
    if (!force && valid && start == _lastCell) return;
    _lastCell = start;
    dist.fillRange(0, dist.length, -1);
    var head = 0, tail = 0;
    queue[tail++] = start;
    dist[start] = 0;
    while (head < tail) {
      final c = queue[head++];
      final cxx = c % cols, cyy = c ~/ cols;
      final d = dist[c];
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          if (dx == 0 && dy == 0) continue;
          final nx = cxx + dx, ny = cyy + dy;
          if (nx < 0 || ny < 0 || nx >= cols || ny >= rows) continue;
          final ni = ny * cols + nx;
          if (dist[ni] != -1 || blocked[ni]) continue;
          if (dx != 0 && dy != 0 && (blocked[cyy * cols + nx] || blocked[ny * cols + cxx])) continue;
          dist[ni] = d + 1;
          queue[tail++] = ni;
        }
      }
    }
    valid = true;
  }

  /// Angle to walk from (x,y) toward the target, or null if already there / unreachable.
  double? dirAt(double x, double y) {
    if (!valid) return null;
    final cxx = (x / cs).floor().clamp(0, cols - 1), cyy = (y / cs).floor().clamp(0, rows - 1);
    final c = cyy * cols + cxx;
    var best = -1;
    var bestD = dist[c] >= 0 ? dist[c] : 1 << 30;
    if (dist[c] == 0) return null;
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (dx == 0 && dy == 0) continue;
        final nx = cxx + dx, ny = cyy + dy;
        if (nx < 0 || ny < 0 || nx >= cols || ny >= rows) continue;
        final ni = ny * cols + nx;
        if (dist[ni] < 0 || dist[ni] >= bestD) continue;
        if (dx != 0 && dy != 0 && (blocked[cyy * cols + nx] || blocked[ny * cols + cxx])) continue;
        best = ni;
        bestD = dist[ni];
      }
    }
    if (best < 0) return null;
    final tx = (best % cols) * cs + cs / 2, ty = (best ~/ cols) * cs + cs / 2;
    return math.atan2(ty - y, tx - x);
  }
}
