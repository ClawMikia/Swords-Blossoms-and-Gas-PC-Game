import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../core/campaign.dart';
import '../core/data.dart';
import '../core/game.dart';
import '../render/minimap.dart';
import '../ui/backdrop.dart';
import '../ui/kit.dart';
import 'game_screen.dart';
import 'setup_screen.dart';

/// Campaign mode: 7 campaigns of 4-6 huge stages each. Reach the safe room; the last stage is a 3-wave final stand.
class CampaignScreen extends StatefulWidget {
  const CampaignScreen({super.key});
  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

class _CampaignScreenState extends State<CampaignScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  int camp = 0, stage = 0, diff = 0, avatar = 0;

  @override
  void initState() {
    super.initState();
    final s = App.save;
    diff = s.lastDiff.clamp(0, 2);
    avatar = s.avatars.contains(s.lastAvatar) ? s.lastAvatar : 0;
    // open on the first campaign that is not finished yet
    camp = 0;
    for (var i = 0; i < kCampaigns.length; i++) {
      if (s.campaignUnlocked(i) && !s.campaignDone(i)) {
        camp = i;
        break;
      }
      if (s.campaignUnlocked(i)) camp = i;
    }
    stage = s.campCleared[camp].clamp(0, kCampaigns[camp].stageCount - 1);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Pal.crimson, content: Text(msg, style: jp(15)), duration: const Duration(seconds: 2)));
  }

  /// Keyboard: Q/E cycle through your unlocked samurai.
  void _stepAvatar(int d) {
    final owned = [for (var i = 0; i < kAvatars.length; i++) if (App.save.avatars.contains(i)) i];
    if (owned.isEmpty) return;
    final at = owned.indexOf(avatar);
    setState(() => avatar = owned[((at < 0 ? 0 : at) + d + owned.length) % owned.length]);
  }

  void _selectCampaign(int i) {
    final s = App.save;
    if (!s.campaignUnlocked(i)) {
      App.audio.sfx('hurt', vol: 0.5);
      _snack('Complete "${kCampaigns[i - 1].name}" to unlock this campaign.');
      return;
    }
    App.audio.sfx('click');
    setState(() {
      camp = i;
      stage = s.campCleared[i].clamp(0, kCampaigns[i].stageCount - 1);
    });
  }

  void _selectStage(int i) {
    if (!App.save.stageUnlocked(camp, i)) {
      App.audio.sfx('hurt', vol: 0.5);
      _snack('Clear the previous stage first.');
      return;
    }
    App.audio.sfx('click');
    setState(() => stage = i);
  }

  void _begin() {
    final s = App.save;
    s.lastDiff = diff;
    s.lastAvatar = avatar;
    App.persist();
    App.audio.stopMusic();
    Navigator.of(context).pushReplacement(shojiRoute(GameScreen(GameConfig(diff, avatar, 0, campaign: camp, stage: stage))));
  }

  Widget _campaignList() {
    final s = App.save;
    return Column(children: [
      for (var i = 0; i < kCampaigns.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Appear(
            delayMs: 60 * i,
            from: const Offset(-0.1, 0),
            child: _CampaignTile(index: i, selected: camp == i, unlocked: s.campaignUnlocked(i), cleared: s.campCleared[i], onTap: () => _selectCampaign(i)),
          ),
        ),
    ]);
  }

  Widget _stageGrid() {
    final cd = kCampaigns[camp];
    final s = App.save;
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (var i = 0; i < cd.stageCount; i++)
        _StageTile(
          campaign: camp,
          index: i,
          selected: stage == i,
          unlocked: s.stageUnlocked(camp, i),
          cleared: i < s.campCleared[camp],
          onTap: () => _selectStage(i),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final cd = kCampaigns[camp];
    final sd = cd.stages[stage];
    final fin = isFinalStage(camp, stage);
    final world = stageWorld(camp, stage);
    final g = globalStageIndex(camp, stage);
    return KeyNav(
      keys: {
        LogicalKeyboardKey.arrowUp: () => _selectCampaign((camp - 1 + kCampaigns.length) % kCampaigns.length),
        LogicalKeyboardKey.arrowDown: () => _selectCampaign((camp + 1) % kCampaigns.length),
        LogicalKeyboardKey.arrowLeft: () => _selectStage((stage - 1 + cd.stageCount) % cd.stageCount),
        LogicalKeyboardKey.arrowRight: () => _selectStage((stage + 1) % cd.stageCount),
        LogicalKeyboardKey.digit1: () => setState(() => diff = 0),
        LogicalKeyboardKey.digit2: () => setState(() => diff = 1),
        LogicalKeyboardKey.digit3: () => setState(() => diff = 2),
        LogicalKeyboardKey.keyQ: () => _stepAvatar(-1),
        LogicalKeyboardKey.keyE: () => _stepAvatar(1),
      },
      child: Scaffold(
      body: MenuBackdrop(
        dim: true,
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
              child: Row(children: [
                SamuraiButton(label: 'Back', kanji: '戻', width: 170, height: 44, fontSize: 17, hotkey: LogicalKeyboardKey.escape, onTap: () => Navigator.of(context).pop()),
                const SizedBox(width: 18),
                Text('戦役  Campaign', style: jp(28, color: Pal.sakura, spacing: 2)),
                const Spacer(),
                Text('Honor ${App.save.honor}', style: jp(18, color: Pal.gold)),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                final left = SizedBox(width: 330, child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: _campaignList()));
                final right = SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${cd.kanji}  ${cd.name}', style: jp(30, color: Pal.sakura)),
                    Text(cd.sub, style: jp(15, color: Pal.sakuraPale, weight: FontWeight.w500)),
                    const SizedBox(height: 12),
                    const SectionTitle('段', 'Stages'),
                    const SizedBox(height: 8),
                    _stageGrid(),
                    const SizedBox(height: 14),
                    SamuraiPanel(
                      padding: const EdgeInsets.all(12),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(
                          width: 300,
                          height: 200,
                          child: ClipRRect(borderRadius: BorderRadius.circular(4), child: CustomPaint(painter: MapPreviewPainter(world))),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${sd.kanji}  ${sd.name}', style: jp(22, color: Pal.sakura)),
                            const SizedBox(height: 4),
                            Text(sd.sub, style: jp(14, color: Pal.paper, weight: FontWeight.w500)),
                            const SizedBox(height: 8),
                            Text(
                              fin
                                  ? 'Objective: survive 3 waves of the dead on a fortified hill. Victory ends the campaign.'
                                  : 'Objective: lead your allies across a ${world.w.toInt()} × ${world.h.toInt()} battlefield to the safe room. A horde strikes every 5–7 minutes.',
                              style: jp(13, color: Pal.jade, weight: FontWeight.w500),
                            ),
                            const SizedBox(height: 6),
                            Text('Stage ${g + 1} of ${totalStages()} overall${world.map.night > 0.3 ? '  ·  night stage' : ''}', style: jp(12, color: Pal.goldDim, weight: FontWeight.w600)),
                            if (stage > 0 && App.save.campCleared[camp] >= stage) Text('Starting here grants catch-up gear.', style: jp(12, color: Pal.gold, weight: FontWeight.w500)),
                          ]),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    const SectionTitle('難', 'Difficulty'),
                    const SizedBox(height: 8),
                    Row(children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(child: Padding(padding: EdgeInsets.only(right: i < 2 ? 10 : 0), child: DiffCard(index: i, selected: diff == i, onTap: () => setState(() => diff = i)))),
                    ]),
                    const SizedBox(height: 14),
                    const SectionTitle('侍', 'Your Samurai'),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 262,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: kAvatars.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => AvatarCard(
                          index: i,
                          anim: _anim,
                          selected: avatar == i,
                          unlocked: App.save.avatars.contains(i),
                          onTap: () {
                            if (App.save.avatars.contains(i)) {
                              App.audio.sfx('click');
                              setState(() => avatar = i);
                            } else {
                              _snack('Unlock ${kAvatars[i].name} from the Survival setup screen with honor.');
                            }
                          },
                        ),
                      ),
                    ),
                  ]),
                );
                if (c.maxWidth >= 1000) return Row(children: [left, Expanded(child: right)]);
                return SingleChildScrollView(child: Column(children: [SizedBox(height: 300, child: left), right]));
              }),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: const BoxDecoration(color: Color(0xCC120A10), border: Border(top: BorderSide(color: Pal.gold, width: 2))),
              child: Row(children: [
                Expanded(child: Text('${cd.kanji} ${cd.name}  ›  ${sd.kanji} ${sd.name}   ·   ${kDiffs[diff].kanji} ${kDiffs[diff].name}   ·   ${kAvatars[avatar].kanji} ${kAvatars[avatar].name}', style: jp(16, color: Pal.sakuraPale, weight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                SamuraiButton(label: fin ? 'Begin Final Stand' : 'Begin Stage', kanji: '開始', primary: true, width: 360, height: 54, fontSize: 21, hotkey: LogicalKeyboardKey.enter, onTap: App.save.stageUnlocked(camp, stage) ? _begin : null),
              ]),
            ),
          ]),
        ),
      ),
    ));
  }
}

class _CampaignTile extends StatefulWidget {
  final int index, cleared;
  final bool selected, unlocked;
  final VoidCallback onTap;
  const _CampaignTile({required this.index, required this.selected, required this.unlocked, required this.cleared, required this.onTap});
  @override
  State<_CampaignTile> createState() => _CampaignTileState();
}

class _CampaignTileState extends State<_CampaignTile> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final cd = kCampaigns[widget.index];
    final sel = widget.selected;
    final done = widget.cleared >= cd.stageCount;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        App.audio.sfx('hover', vol: 0.4);
        setState(() => hover = true);
      },
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          transform: Matrix4.translationValues(sel || hover ? 8 : 0, 0, 0),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Color.lerp(Pal.inkLight, Color(cd.accent), sel ? 0.35 : 0.1)!, Pal.ink]),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? Pal.sakura : Pal.goldDim, width: sel ? 3 : 1.5),
            boxShadow: [BoxShadow(color: sel ? Pal.sakura.withValues(alpha: 0.45) : const Color(0x55000000), blurRadius: sel ? 16 : 5)],
          ),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: widget.unlocked ? Pal.crimson : const Color(0xFF2A2428), borderRadius: BorderRadius.circular(6), border: Border.all(color: Pal.gold, width: 1.6)),
              child: widget.unlocked ? Text('${widget.index + 1}', style: jp(24, color: Pal.paper)) : const Icon(Icons.lock, color: Pal.gold, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${cd.kanji}', style: jp(17, color: widget.unlocked ? Pal.sakura : const Color(0xFF8A7A80))),
                Text(cd.name, style: jp(13, color: widget.unlocked ? Pal.paper : const Color(0xFF8A7A80), weight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                SBar(frac: widget.cleared / cd.stageCount, color: done ? Pal.jade : Pal.gold, width: 200, height: 6),
              ]),
            ),
            if (done) const Icon(Icons.check_circle, color: Pal.jade, size: 20),
          ]),
        ),
      ),
    );
  }
}

class _StageTile extends StatefulWidget {
  final int campaign, index;
  final bool selected, unlocked, cleared;
  final VoidCallback onTap;
  const _StageTile({required this.campaign, required this.index, required this.selected, required this.unlocked, required this.cleared, required this.onTap});
  @override
  State<_StageTile> createState() => _StageTileState();
}

class _StageTileState extends State<_StageTile> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final sd = kCampaigns[widget.campaign].stages[widget.index];
    final fin = isFinalStage(widget.campaign, widget.index);
    final sel = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          transform: Matrix4.translationValues(0, sel || hover ? -4 : 0, 0),
          width: 150,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [fin ? const Color(0xFF4A1020) : Pal.inkLight, Pal.ink]),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? Pal.sakura : (fin ? Pal.crimsonBright : Pal.goldDim), width: sel ? 3 : 1.5),
            boxShadow: [BoxShadow(color: sel ? Pal.sakura.withValues(alpha: 0.45) : const Color(0x55000000), blurRadius: sel ? 16 : 5)],
          ),
          child: Column(children: [
            Row(children: [
              Text('${widget.index + 1}', style: jp(14, color: Pal.goldDim)),
              const Spacer(),
              if (!widget.unlocked) const Icon(Icons.lock, color: Pal.gold, size: 16),
              if (widget.cleared) const Icon(Icons.check_circle, color: Pal.jade, size: 16),
            ]),
            Text(sd.kanji, style: jp(sd.kanji.length > 3 ? 22 : 30, color: widget.unlocked ? Pal.sakura : const Color(0xFF6A5A60))),
            const SizedBox(height: 4),
            Text(sd.name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: jp(12, color: widget.unlocked ? Pal.paper : const Color(0xFF8A7A80), weight: FontWeight.w600)),
            if (fin) Text('FINAL STAND', style: jp(10, color: Pal.crimsonBright)),
          ]),
        ),
      ),
    );
  }
}
