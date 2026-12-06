import 'data.dart';
import 'round9_data.dart';
import 'world.dart';

class Fighter extends Body {
  double hp, maxHp;
  double face = 0, hitFlash = 0, fireCd = 0, walkT = 0;
  double poisonT = 0, poisonDps = 0, swingT = 0, swingDir = 1, bashCd = 0;
  bool downed = false;
  Fighter(double x, double y, double r, this.hp)
      : maxHp = hp,
        super(x, y, r);
}

class Player extends Fighter {
  final int avatar;
  final List<int> weapons = [];
  int cur = 0; // index into weapons
  final Map<int, int> mag = {};
  double reloadT = 0;
  double dashT = 0, dashCd = 0, dashDx = 1, dashDy = 0;
  double dmgMul = 1, rateMul = 1, speedMul = 1, reloadMul = 1, critChance = 0.05;
  double regen = 0, magnet = 130, coinMul = 1, allyMul = 1, armor = 0, xpMul = 1;
  int pierceBonus = 0, charms = 0;
  double rageT = 0, hasteT = 0, shieldT = 0, iframes = 0;
  double reviveHold = 0, spin = 0; // spin: minigun spin-up 0..1
  // new blades: iaido charge (seconds held), bokken guard, ninjato light feet
  double iaiCharge = 0, iaiCd = 0, iaiFlash = 0;
  bool blocking = false;
  Player(double x, double y, this.avatar, double hp) : super(x, y, 14, hp);

  AvatarDef get def => kAvatars[avatar];
  int get weaponId => weapons[cur];
  WeaponDef get weapon => kWeapons[weapons[cur]];
}

/// Latest commands of a human guest controlling an [Ally] over the network (host side).
class RemoteIn {
  double x = 0, y = 0, aimX = 0, aimY = 0, age = 0;
  bool fire = false, interact = false, bash = false, hasPos = false, reload = false;
  int cur = 0, lastBash = 0, lastReload = 0, lastCur = -1;
  bool sCall = false, sNext = false, sDoc = false; // Air Support commands
  int lastSCall = 0, lastSNext = 0, lastSDoc = 0;
}

class Ally extends Fighter {
  int pid = -1; // >= 0: a human player (co-op multiplayer)
  String name = '';
  RemoteIn? rin; // non-null while a guest is driving this ally
  double rageT = 0, hasteT = 0, shieldT = 0; // power-ups picked up by human players
  final Map<int, int> mag = {}; // human players have real magazines and must reload
  double reloadT = 0;
  final int avatar;
  final List<int> weapons; // arsenal: allies pick up weapon crates and switch between them
  int cur = 0;
  final double slot; // preferred angle around the player
  double reviveProg = 0;
  double retarget = 0;
  double strafeDir = 1, strafeT = 0;
  double switchCd = 1.5; // time until the next weapon-switch decision
  double reviverT = 0; // > 0 while another ally is working on reviving this one
  Ally? reviveTarget; // downed fellow this ally is currently running to revive
  Zombie? target;
  Pickup? crate; // weapon crate this ally is heading for
  Ally(double x, double y, this.avatar, int weapon, this.slot, double hp)
      : weapons = [weapon],
        super(x, y, 14, hp);

  int get weapon => weapons[cur];
  AvatarDef get def => kAvatars[avatar];
}

/// Round 9, Survival only: a turret the player places. It is a Fighter so zombies can target and bite it;
/// `downed` means destroyed.
class Sentry extends Fighter {
  final int type; // index in kSentryDefs
  int slot; // index into the five chosen sentry types (-1 for a copy mirrored on a guest)
  double flash = 0, retarget = 0, scan = 0;
  Zombie? target;
  Sentry(double x, double y, this.type, this.slot, double hp) : super(x, y, 20, hp);
  SentryDef get def => kSentryDefs[type];
}

class Zombie extends Body {
  final int id;
  final int def;
  double hp, maxHp, speed, dmg;
  double atkCd = 0, abCd = 2, face = 0, hitFlash = 0, walkT = 0, swing = 0;
  double spawnT = 0.7;
  double chargeTele = 0, chargeT = 0, chargeDx = 0, chargeDy = 0;
  double losT = 0;
  bool hasLos = false;
  double breathT = 0, ringCd = 6, slowT = 0;
  double detourT = 0, detourDir = 1, stuckT = 0, lastX = 0, lastY = 0;
  double kbx = 0, kby = 0, burnT = 0, burnDps = 0, burnTick = 0, idleT = 0, idleAng = 0;
  bool dead = false, awake = true, horde = true, active = true;
  double scale = 1; // visual/body size multiplier (campaign horde zombies are massive)
  double senseT = 0, huntT = 0; // campaign sight: how long ago a survivor was seen
  bool sees = false;
  bool massive = false;
  double stunT = 0; // bokken hits and flashbangs freeze a zombie briefly
  double blindT = 0, fuse = 0, bellCd = 0, windT = 0, markUntil = 0; // flashbang blindness; Plague Bell fuse, summon cooldown, breath wind-up; marked-horde expiry
  int markGroup = 0; // > 0: this horde chases only the survivors marked in that group
  bool bellSpent = false;
  int wolfRole = 0; // Lone Wolf: 0 hunts the player, 1 raids the banner/gates/flags
  int lastSrc = 0; // 0 gun, 1 melee, 2 burn, 3 explosion
  Zombie(this.id, this.def, double x, double y, this.hp, this.speed, this.dmg, double r)
      : maxHp = hp,
        super(x, y, r) {
    lastX = x;
    lastY = y;
  }
  ZombieDef get d => kZombies[def];
}

/// style: 0 glowing round, 1 arrow, 2 pellet, 3 gas puff, 4 cannon shell, 5 rail beam, 9 hostile spit
class Bullet {
  double x, y, vx, vy, dmg, life, size;
  double px, py;
  int pierce, style, color;
  double blast;
  bool hostile, crit, fromPlayer;
  final List<int> hit = [];
  // lob: arcs over obstacles and explodes where it lands; fuse: seconds to wait after landing; burn: ignites zombies it hits
  bool lob = false, landed = false;
  double fuse = 0, maxLife = 0, burn = 0, accel = 0, maxSpeed = 0;
  int weaponId = -1;
  double homing = 0; // turn rate (rad/s) toward the locked zombie
  Zombie? lock;
  // seek: flying mech missiles. They always re-lock the nearest zombie and fly over obstacles, so they never miss.
  bool seek = false;
  Bullet(this.x, this.y, this.vx, this.vy, this.dmg, this.life, this.pierce, this.blast, this.hostile, this.style,
      this.color, this.size, this.crit, this.fromPlayer)
      : px = x,
        py = y,
        maxLife = life;
}

class Mine {
  double x, y, armT = 1.0;
  double ttl = 600;
  Mine(this.x, this.y);
  bool get armed => armT <= 0;
}

class FireZone {
  double x, y, r, ttl;
  final double maxTtl, dps;
  FireZone(this.x, this.y, this.r, this.ttl, this.dps) : maxTtl = ttl;
}

// kind: 0 coin, 1 health, 2 rage, 3 haste, 4 shield, 5 bomb, 6 weapon crate
class Pickup {
  final int kind;
  double x, y, ttl, bob;
  int value;
  double vx = 0, vy = 0;
  bool leave = false; // the player declined this weapon crate (inventory full); ignored until they walk away
  Pickup(this.kind, this.x, this.y, this.value, this.ttl, this.bob);
}

class GasCloud {
  double x, y, r, ttl;
  final double maxTtl, dps;
  GasCloud(this.x, this.y, this.r, this.ttl, this.dps) : maxTtl = ttl;
}

class FloatText {
  double x, y, life, size;
  final double maxLife;
  final String text;
  final int color;
  FloatText(this.x, this.y, this.text, this.color, this.size, this.life) : maxLife = life;
}

class Toast {
  final String title, sub, kanji;
  double life;
  final double maxLife;
  Toast(this.title, this.sub, this.kanji, this.life) : maxLife = life;
}

class SfxEvent {
  final String name;
  final double x, y, vol;
  SfxEvent(this.name, this.x, this.y, this.vol);
}

class InputState {
  bool up = false, down = false, left = false, right = false, fire = false, interact = false;
  bool reloadPressed = false, dashPressed = false, bashPressed = false;
  bool block = false, buildPressed = false;
  bool supportPressed = false, supportNext = false, supportDoc = false; // Air Support: call / next strike / CPU doctrine
}
