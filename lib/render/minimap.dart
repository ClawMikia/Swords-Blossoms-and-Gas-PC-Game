import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../core/campaign.dart';
import '../core/data.dart';
import '../core/entities.dart';
import '../core/gfx.dart';
import '../core/game.dart';
import '../core/special2_data.dart';
import '../core/math.dart';
import '../core/wolf_data.dart';
import '../core/world.dart';
import 'render_scale.dart';
import 'sprites.dart';

/// World ↔ minimap coordinate conversion. At zoom 1 the whole map is shown; zoomed in it follows the player.
class MiniGeom {
  final double scale, cx, cy, w, h;
  MiniGeom(Size size, World world, double zoom, double fx, double fy)
      : scale = math.min(size.width / world.w, size.height / world.h) * zoom,
        cx = zoom <= 1.001 ? world.w / 2 : fx,
        cy = zoom <= 1.001 ? world.h / 2 : fy,
        w = size.width,
        h = size.height;

  Offset toMini(double x, double y) => Offset((x - cx) * scale + w / 2, (y - cy) * scale + h / 2);
  Offset toWorld(Offset p) => Offset((p.dx - w / 2) / scale + cx, (p.dy - h / 2) / scale + cy);
}

void _drawStatic(Canvas canvas, World world, MiniGeom geo, {bool lite = false}) {
  final m = world.map;
  final tl = geo.toMini(0, 0), br = geo.toMini(world.w, world.h);
  canvas.drawRect(Rect.fromPoints(tl, br), fillP(mixColor(m.colA, 0xFF000000, 0.15)));
  final wd = kWalls[m.wallStyle];
  for (final s in world.walls) {
    final a = geo.toMini(s.x, s.y);
    canvas.drawRect(Rect.fromLTWH(a.dx, a.dy, math.max(1.2, s.w * geo.scale), math.max(1.2, s.h * geo.scale)), fillP(wd.c1));
  }
  if (world.hasSafeRoom) {
    final a = geo.toMini(world.safeX0, world.safeY0), b = geo.toMini(world.safeX1, world.safeY1);
    canvas.drawRect(Rect.fromPoints(a, b), fillP(0x889CFFB0));
    canvas.drawRect(Rect.fromPoints(a, b), strokeP(0xFF9CFFB0, 1.4));
  }
  if (world.hasStartRoom) {
    final a = geo.toMini(world.startX0, world.startY0), b = geo.toMini(world.startX1, world.startY1);
    canvas.drawRect(Rect.fromPoints(a, b), fillP(0x55FFE3EA));
  }
  for (final o in world.obstacles) {
    if (o.dead) continue;
    final p = geo.toMini(o.x, o.y);
    canvas.drawCircle(p, math.max(1.1, o.r * geo.scale), fillP(o.d.explosive ? o.d.c3 : withAlpha(o.d.c1, lite ? 0.8 : 0.9)));
  }
}

/// Lone Wolf markers: territory, gate and banner, flags, scrolls, checkpoints, exit torii and the gas ring.
void _drawWolfMarks(Canvas canvas, Game g, MiniGeom geo) {
  final w = g.world, st = g.wolf;
  if (st == null) return;
  if (w.hasTerritory) {
    final a = geo.toMini(w.terrX0, w.terrY0), b = geo.toMini(w.terrX1, w.terrY1);
    canvas.drawRect(Rect.fromPoints(a, b), fillP(0x33FFE08A));
    canvas.drawRect(Rect.fromPoints(a, b), strokeP(0xFFFFE08A, 1.4));
  }
  for (final pr in st.props) {
    final p = geo.toMini(pr.x, pr.y);
    final col = pr.alive ? (pr.kind == 1 ? 0xFFFF5A5A : 0xFFFFE08A) : 0xFF666666;
    canvas.drawRect(Rect.fromCenter(center: p, width: pr.kind == 1 ? 7 : 5, height: pr.kind == 1 ? 7 : 5), fillP(col));
  }
  if (w.hasGoal) {
    final p = geo.toMini(w.goalX, w.goalY);
    canvas.drawCircle(p, 7, fillP(0x99FF3A2A));
    canvas.drawCircle(p, 9, strokeP(0xFFFF6A4A, 1.6));
  }
  for (var i = 0; i < st.checkpoints.length; i++) {
    final p = geo.toMini(w.spots[i].$1, w.spots[i].$2);
    canvas.drawCircle(p, 4, fillP(st.checkpoints[i] ? 0x66888888 : 0xFFFFE08A));
  }
  for (final s in st.scrolls) {
    if (s.taken) continue;
    final p = geo.toMini(s.x, s.y);
    canvas.drawRect(Rect.fromCenter(center: p, width: 6, height: 6), fillP(0xFFFFE08A));
    canvas.drawRect(Rect.fromCenter(center: p, width: 9, height: 9), strokeP(0xFFFFFFFF, 1));
  }
  for (final f in st.flags) {
    final p = geo.toMini(f.x, f.y);
    final col = f.state == 2 ? 0xFF9CFFB0 : (f.state == 1 ? 0xFFFFFFFF : 0xFFFF5A5A);
    canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy - 7)
          ..lineTo(p.dx + 7, p.dy - 3.5)
          ..lineTo(p.dx, p.dy)
          ..close(),
        fillP(col));
    canvas.drawLine(Offset(p.dx, p.dy - 7), Offset(p.dx, p.dy + 4), strokeP(col, 1.4));
  }
  if (st.def.kind == WolfKind.gas) {
    canvas.drawCircle(geo.toMini(w.cx, w.cy), st.ringR * geo.scale, strokeP(0xFF8AE04A, 2));
  }
}

class MiniMapPainter extends CustomPainter {
  final Game g;
  final double zoom;
  final Size viewWorld;
  MiniMapPainter(this.g, this.zoom, this.viewWorld, Listenable repaint) : super(repaint: repaint);

  // One cached picture per minimap size (the small HUD map and the big map are different sizes).
  static final Map<int, PictureSlot> _slots = {};

  @override
  void paint(Canvas canvas, Size size) {
    final geo = MiniGeom(size, g.world, zoom, g.player.x, g.player.y);
    canvas.drawRect(Offset.zero & size, fillP(0xFF0E0A12));
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (zoom <= 1.001) {
      // whole-map view: walls, rooms and obstacles only change when an obstacle is destroyed
      var alive = 0;
      for (final o in g.world.obstacles) {
        if (!o.dead) alive++;
      }
      final slot = _slots.putIfAbsent(size.width.round(), () => PictureSlot());
      slot.draw(canvas, (g.world, size.width, size.height, alive), (c) => _drawStatic(c, g.world, geo));
    } else {
      _drawStatic(canvas, g.world, geo);
    }
    for (final c in g.clouds) {
      canvas.drawCircle(geo.toMini(c.x, c.y), math.max(2, c.r * geo.scale), fillP(0x558AD94A));
    }
    for (final k in g.pickups) {
      canvas.drawCircle(geo.toMini(k.x, k.y), 1.8, fillP(k.kind == 0 ? 0xFFFFD35A : 0xFFFFC2D1));
    }
    for (final f in g.fires) {
      canvas.drawCircle(geo.toMini(f.x, f.y), math.max(2, f.r * geo.scale), fillP(0x88FF7A2A));
    }
    // campaign: the dark hides every enemy from the map
    for (final z in (g.isCampaign || g.wolf?.def.kind == WolfKind.dawn) ? const <Zombie>[] : g.zombies) {
      if (!z.awake && !z.d.boss && geo.scale < 0.05) continue; // sleepers only show when zoomed in
      final p = geo.toMini(z.x, z.y);
      canvas.drawCircle(p, z.d.boss ? 5 : 2.2, fillP(z.awake ? (z.d.boss ? 0xFFFF4A4A : 0xFFD8483A) : 0x66B08A8A));
      if (z.d.boss) canvas.drawCircle(p, 8, strokeP(0xAAFF4A4A, 1.4));
    }
    if (g.isWolf) _drawWolfMarks(canvas, g, geo);
    if (g.isSpecial) _drawSpecialMarks(canvas, g, geo);
    for (final a in g.allies) {
      final p = geo.toMini(a.x, a.y);
      canvas.drawCircle(p, 3.2, fillP(a.downed ? 0xFF8A8A94 : 0xFF6AC8FF));
      if (a.downed) canvas.drawCircle(p, 6, strokeP(0xFF9CFFB0, 1.2));
    }
    // camera frustum
    final v1 = geo.toMini(g.camX - viewWorld.width / 2, g.camY - viewWorld.height / 2);
    final v2 = geo.toMini(g.camX + viewWorld.width / 2, g.camY + viewWorld.height / 2);
    canvas.drawRect(Rect.fromPoints(v1, v2), strokeP(0x88FFFFFF, 1));
    // player arrow
    final pp = geo.toMini(g.player.x, g.player.y);
    canvas.save();
    canvas.translate(pp.dx, pp.dy);
    canvas.rotate(g.player.face);
    canvas.drawPath(
        Path()
          ..moveTo(7, 0)
          ..lineTo(-4, -4.5)
          ..lineTo(-2, 0)
          ..lineTo(-4, 4.5)
          ..close(),
        fillP(0xFFFFFFFF));
    canvas.restore();
    if (g.pingT > 0) {
      final pp2 = geo.toMini(g.pingX, g.pingY);
      final pulse = (g.clock * 1.6) % 1;
      canvas.drawCircle(pp2, 4 + pulse * 12, strokeP(withAlpha(0xFFFFE08A, 1 - pulse), 2));
      drawBlossom(canvas, pp2.dx, pp2.dy, 5, 0xFFFFC2D1, rot: g.clock * 2);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MiniMapPainter old) => true;
}

/// Static preview of a map for the selection screens.
class MapPreviewPainter extends CustomPainter {
  final World world;
  MapPreviewPainter(this.world);

  @override
  void paint(Canvas canvas, Size size) {
    final geo = MiniGeom(size, world, 1, 0, 0);
    final m = world.map;
    canvas.drawRect(Offset.zero & size, fillP(mixColor(m.colA, 0xFF000000, 0.35)));
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _drawStatic(canvas, world, geo, lite: true);
    // theme accent blossoms in the corners
    drawBlossom(canvas, size.width - 10, 10, 7, m.petal);
    drawBlossom(canvas, 8, size.height - 8, 5, m.petal);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MapPreviewPainter old) => old.world != world;
}

final Map<int, World> _previewWorlds = {};

World previewWorld(int mapIndex) => _previewWorlds.putIfAbsent(mapIndex, () => World(kMaps[mapIndex]));

final Map<int, World> _wolfWorlds = {};

/// Cached world of a Lone Wolf map, used for previews on the Lone Wolf screen.
World wolfWorld(int mode) => _wolfWorlds.putIfAbsent(mode, () => World(kWolfMaps[mode]));

final Map<int, World> _stageWorlds = {};

/// Cached world of a campaign stage, used for previews on the campaign screen.
World stageWorld(int c, int s) => _stageWorlds.putIfAbsent(globalStageIndex(c, s), () => World(stageMap(c, s)));

/// Ornate interactive minimap: click = ping (allies regroup), mouse wheel = zoom.
class MiniMap extends StatefulWidget {
  final Game game;
  final Listenable repaint;
  final Size viewWorld;
  final double width, height;
  final VoidCallback? onExpand;
  const MiniMap({super.key, required this.game, required this.repaint, required this.viewWorld, this.width = 220, this.height = 170, this.onExpand});

  @override
  State<MiniMap> createState() => _MiniMapState();
}

/// Re-broadcasts the game's frame notifications only every Nth frame (Gfx.p.minimapEvery).
class _Throttle extends ChangeNotifier {
  final Listenable source;
  int _n = 0;
  _Throttle(this.source) {
    source.addListener(_tick);
  }

  void _tick() {
    if (++_n >= Gfx.p.minimapEvery) {
      _n = 0;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    source.removeListener(_tick);
    super.dispose();
  }
}

class _MiniMapState extends State<MiniMap> {
  double zoom = 1;
  late _Throttle _throttle = _Throttle(widget.repaint);

  @override
  void didUpdateWidget(covariant MiniMap old) {
    super.didUpdateWidget(old);
    if (!identical(old.repaint, widget.repaint)) {
      _throttle.dispose();
      _throttle = _Throttle(widget.repaint);
    }
  }

  @override
  void dispose() {
    _throttle.dispose();
    super.dispose();
  }

  MiniGeom _geo() => MiniGeom(Size(widget.width, widget.height), widget.game.world, zoom, widget.game.player.x, widget.game.player.y);

  @override
  Widget build(BuildContext context) {
    final g = widget.game;
    return Container(
      width: widget.width + 12,
      height: widget.height + 12,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1016),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD4A94A), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 12)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: MouseRegion(
          cursor: SystemMouseCursors.precise,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              final w = _geo().toWorld(e.localPosition);
              g.setPing(w.dx, w.dy);
              App.audio.sfx('ping', vol: 0.6);
            },
            onPointerSignal: (s) {
              if (s is PointerScrollEvent) {
                setState(() => zoom = (zoom * (s.scrollDelta.dy < 0 ? 1.25 : 0.8)).clamp(1.0, 4.0).toDouble());
              }
            },
            child: Stack(children: [
              CustomPaint(size: Size(widget.width, widget.height), painter: MiniMapPainter(g, zoom, widget.viewWorld, _throttle)),
              Positioned(
                left: 4,
                top: 2,
                child: Text('${g.world.map.kanji}  ×${zoom.toStringAsFixed(1)}',
                    style: const TextStyle(color: Color(0xCCFFE3EA), fontSize: 10, fontWeight: FontWeight.w700, fontFamilyFallback: ['Yu Gothic', 'Meiryo', 'Noto Sans CJK JP'])),
              ),
              if (widget.onExpand != null)
                Positioned(
                  right: 2,
                  top: 2,
                  child: InkWell(
                    onTap: widget.onExpand,
                    child: const Padding(padding: EdgeInsets.all(2), child: Icon(Icons.open_in_full, size: 14, color: Color(0xFFFFE3EA))),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}


/// Special Ops markers: control panels, final point, roam zone and turrets, air strike impact areas.
void _drawSpecialMarks(Canvas canvas, Game g, MiniGeom geo) {
  final w = g.world, s = g.sp;
  if (s == null) return;
  if (w.hasZone) {
    final a = geo.toMini(w.zoneX0, w.zoneY0), b = geo.toMini(w.zoneX1, w.zoneY1);
    canvas.drawRect(Rect.fromPoints(a, b), fillP(0x226AC8FF));
    canvas.drawRect(Rect.fromPoints(a, b), strokeP(0xFF6AC8FF, 1.4));
  }
  if (s.kind == 9 && w.hasCastle) {
    final a = geo.toMini(w.cx - w.castleHw, w.cy - w.castleHh), b = geo.toMini(w.cx + w.castleHw, w.cy + w.castleHh);
    canvas.drawRect(Rect.fromPoints(a, b), fillP(0x44FFD35A));
    canvas.drawRect(Rect.fromPoints(a, b), strokeP(0xFFFFD35A, 1.6));
  }
  for (final t in s.turrets) {
    final p = geo.toMini(t.x, t.y);
    canvas.drawCircle(p, 3.2, fillP(t.over ? 0xFFFF3A2A : 0xFFFFE08A));
  }
  for (final pn in s.panels) {
    final p = geo.toMini(pn.x, pn.y);
    canvas.drawRect(Rect.fromCenter(center: p, width: 8, height: 8), fillP(pn.on ? 0xFF6FD08C : 0xFFFF5A5A));
    canvas.drawRect(Rect.fromCenter(center: p, width: 10, height: 10), strokeP(0xFFFFFFFF, 1));
  }
  if ((s.kind == 0 || s.kind == 3 || s.kind == 6 || s.kind == 7) && w.hasGoal) {
    final p = geo.toMini(w.goalX, w.goalY);
    canvas.drawCircle(p, 8, fillP(s.finalOpen ? 0x996FD08C : 0x55888888));
    canvas.drawCircle(p, 10, strokeP(s.finalOpen ? 0xFF9CFFB0 : 0xFF888888, 1.6));
  }
  if (s.kind == 4 && w.loop.isNotEmpty) {
    final vd = kVehicles[s.loadout.clamp(0, kVehicles.length - 1).toInt()];
    final finish = vd.speed * vd.time;
    if (finish - s.vDist < 4200) {
      final gp = w.loopAt(finish);
      final p = geo.toMini(gp.$1, gp.$2);
      canvas.drawCircle(p, 8, fillP(0x99FFFFFF));
      canvas.drawCircle(p, 10, strokeP(0xFF9CFFB0, 1.6));
    }
    final vp = geo.toMini(s.vX, s.vY);
    canvas.drawRect(Rect.fromCenter(center: vp, width: 7, height: 4), fillP(0xFFFFE08A));
  }
  for (final k in s.strikes) {
    final p = geo.toMini(k.x, k.y);
    canvas.drawCircle(p, math.max(4.0, k.def.radius * geo.scale), strokeP(0xFFFF4A4A, 1.4));
  }
}
