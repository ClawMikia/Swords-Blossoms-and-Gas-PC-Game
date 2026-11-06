import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/backdrop.dart';
import '../ui/kit.dart';

class _InfoShell extends StatelessWidget {
  final String kanji, title;
  final List<Widget> children;
  const _InfoShell({required this.kanji, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MenuBackdrop(
        dim: true,
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
              child: Row(children: [
                SamuraiButton(label: 'Back', kanji: '戻', width: 170, height: 44, fontSize: 17, hotkey: LogicalKeyboardKey.escape, onTap: () => Navigator.of(context).pop()),
                const SizedBox(width: 18),
                Flexible(child: Text('$kanji  $title', style: jp(28, color: Pal.sakura, spacing: 2), overflow: TextOverflow.ellipsis)),
              ]),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: ListView(padding: const EdgeInsets.all(18), children: children),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

Widget _section(String head, List<String> lines, {String kanji = '・'}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SamuraiPanel(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$kanji  $head', style: jp(20, color: Pal.gold)),
        const SizedBox(height: 8),
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(l, style: jp(14.5, color: Pal.paper, weight: FontWeight.w500, height: 1.35)),
          ),
      ]),
    ),
  );
}

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _InfoShell(kanji: '手引', title: 'How to Play', children: [
      _section('The goal', [
        'Zombies with terrible bad breath and bad odor are overrunning the land. Survive, fight together with your allies, collect loot and level up.',
        'Every run earns Honor. Spend it in the Dojo on permanent upgrades, and claim extra Honor from Quests.',
      ], kanji: '目'),
      _section('Controls (desktop)', [
        'Move: W A S D (or arrow keys).   Aim: mouse.   Fire: left mouse button.   Block / guard: right mouse button (melee blades).',
        'Reload: R.   Dash: Space.   Melee strike: F.   Switch weapon: mouse wheel, Q / E or the number keys.',
        'Hold the Interact key (E) next to a downed ally to revive them, or next to a control panel to switch it on.',
        'Right click ping / map click: tell your allies where to go.   M: full map.   Esc: pause.',
        'Air Support: G calls the selected strike, H cycles the strike type, J cycles the CPU pilot doctrine.',
        'All keys can be changed in Settings.',
      ], kanji: '操'),
      _section('Controls (Android)', [
        'Left stick moves, right stick aims and fires. The buttons above the right stick are Dash, Strike, Reload, Revive / Interact, Map, Pause and, in Air Support, Call, Next strike and Doctrine.',
        'Tap the map to rally your allies.',
      ], kanji: '携'),
      _section('Weapons and crates', [
        'You carry a limited arsenal. When you pick up a new weapon with a full inventory, a swap window opens: choose which weapon to replace, or leave the crate where it is. A crate you leave stays on the ground and will not follow you.',
        'Some weapons use a magazine and need reloading, others never run dry. Heavy weapons can be loud and slow.',
      ], kanji: '武'),
      _section('Classic modes', [
        'Survival: endless waves with a shop and level-ups between them.   Campaign: fight through stages, reach the safe room, survive hordes and final stands.',
        'Zombie City: a large city map with its own objectives.   Lone Wolf: solo mini-modes (dojo defence, flags, scrolls, gas ring, ...).',
        'Online / LAN: co-op for Survival, Campaign and the three Special Ops modes; Zombie City is a PvP race between rival zombies. Lone Wolf is solo only.',
      ], kanji: '戦'),
      _section('Special Ops: Panel Siege', [
        'Fight through a city, a mall, an arena or the coliseum. 6 to 10 control panels are hidden around the map (see the minimap).',
        'Stand next to a panel and hold Interact to switch it on. Every panel sets off a loud alarm and a horde comes for you. The more panels you switch on, the bigger the crowd gets.',
        'When all panels are on, the final point opens. Every survivor (you, your human friends and your allies) must get there to finish the mission. Keep moving and keep your team together.',
      ], kanji: '制'),
      _section('Special Ops: Turret Zone', [
        'One fortified zone lies in the centre of the map. Machine gun turrets are mounted on its west and east sides and shoot zombies automatically. Every turret type is different: damage, rate, range and heat.',
        'Turrets overheat. When the heat bar is full a turret goes silent until it has cooled down, so do not rely on a single turret. Endless waves with a shop between them.',
      ], kanji: '塔'),
      _section('Special Ops: Air Support', [
        'Call in air strikes with massive explosions that cover a large area. Every strike type has its own cooldown: Hellfire Missile, Gunship Strafe, Carpet Bombing, Napalm and the huge Daisy Cutter.',
        'Player-flown: pick a strike (H), aim and press G. CPU-flown: you only choose the strike and the doctrine (J), the CPU pilot picks the target, either on its own (Free hunt) or when you call.',
        'DANGER CLOSE: the red inner ring is lethal for survivors, the outer ring still hurts. Do not call strikes on your own position. Endless waves.',
      ], kanji: '空'),
      _section('Tips', [
        'Zombie bad breath clouds slow you down and poison you. Keep moving and use dash to escape.',
        'Revive downed allies quickly: they are worth a lot. Spend coins in the shop between waves, and train in the Dojo after every run.',
      ], kanji: '秘'),
    ]);
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _InfoShell(kanji: '概要', title: 'About the Game', children: [
      _section('The story', [
        'This game is about the story of fighting zombies with bad breath and bad odor. Whole cities, malls and arenas are filled with them, and a handful of survivors, with a little help from the air, are all that stands in the way.',
      ], kanji: '話'),
      _section('The creator', [
        'The sole creator is anonymous for now. All players will see him soon in the future.',
      ], kanji: '作'),
      _section('Inspired by', [
        'Left 4 Dead',
        'Left 4 Dead 2',
        'Back 4 Blood',
        'Call of Duty Zombies games',
        'The Walking Dead games',
        'Spec Ops game modes from some Call of Duty games',
        'Grand Theft Auto games',
      ], kanji: '源'),
    ]);
  }
}
