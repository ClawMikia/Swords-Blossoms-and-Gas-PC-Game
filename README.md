# S.A.O (鞘 · 桜 · 汚) — Swords, Blossoms, and Gas

A top-down **survival / horde-action game** about the last samurai holding back an undead outbreak carried on
**bad breath and bad odor**. Fight through endless waves, escort allies across huge battlefields, spread the
infection as a zombie, or call in air strikes — alone, with CPU allies, or with up to three friends online / on LAN.

Built with **Flutter + Dart**. All in-game art is drawn procedurally on a `Canvas` (only the app icon and platform
launcher icons are images), most audio is synthesised in code, and a recording pack (included under
`assets/sounds/`) supplies weapon sounds. The game runs on **Windows, Android, Linux and macOS**.

---

## Contents

- [At a glance](#at-a-glance)
- [Game modes](#game-modes)
- [Content and progression](#content-and-progression)
- [Controls](#controls)
- [Getting started](#getting-started)
- [Building](#building)
- [Audio and assets](#audio-and-assets)
- [Multiplayer](#multiplayer)
- [Save data](#save-data)
- [Project layout](#project-layout)
- [Architecture](#architecture)
- [Testing](#testing)
- [Troubleshooting](#troubleshooting)
- [Credits and inspiration](#credits-and-inspiration)

---

## At a glance

| | |
|---|---|
| Title | **S.A.O (鞘 · 桜 · 汚)** — *Swords, Blossoms, and Gas* |
| Genre | Top-down survivor, horde shooter, action roguelite |
| Engine | Flutter (Dart), custom `Canvas` renderer and simulation |
| Platforms | Windows, Android (landscape), Linux, macOS |
| Players | 1–4 (online / LAN co-op and PvP; solo modes are solo-only) |
| Art | Procedural Canvas art; PNG app icon and platform launcher icons |
| Audio | Synthesised music/SFX + optional `assets/sounds/` recordings |
| Save format | JSON under the per-user application data directory |
| Version | 1.0.0+1 (`pubspec.yaml`) |

The tone is deliberately stylised: cherry blossoms, torii gates, paper lanterns and ink-brush UI sit next to
machine guns, flamethrowers, tanks and mechs. The zombie apocalypse is caused by **gas** — clouds of foul breath
that poison and slow anyone who stands in them.

---

## Game modes

### Campaign (戦役)

Seven campaigns, **35 stages** in total, each on a **9,000 × 6,000** battlefield.

- Fight from the start room along a serpentine route to the **safe room**; a compass arrow and the minimap point the way.
- Sleeping packs, guardians and a **horde every 5–7 minutes** stand between you and the exit.
- Gear, level, coins and allies **carry over** between stages; a supply cache is offered between stages.
- The last stage of every campaign is a **Final Stand**: survive three waves to complete the campaign.
- Later campaigns: *The Blossom Road*, *Moonshadow Bamboo*, *Snow Lantern Pilgrimage*, *Crimson Castle*,
  *Tide-Song Harbor*, *Torii of Yomi* and *Heaven's Cherry Finale*.
- Starting a later stage grants catch-up gear so you are not stranded with the default pistol.

### Survival Waves (出陣)

Endless waves on any unlocked map, with a **level-up choice** and a **shop** between waves.

- 25 maps with different ground, lighting, walls, obstacles and layouts (open field, courtyard gates, crossroads,
  corner bastions, pillar grid, switchback lanes, four chambers, scattered ramparts).
- New maps unlock progressively: reach the required wave (5–8) on the previous map.
- A boss arrives every 5 waves, and two bosses at every 10th wave.
- Four random CPU allies fight with you, carry their own arsenals, revive you and can be revived.
- Difficulty scales enemy HP, damage, count and speed, and also rewards (coins/honor).

### Zombie City (屍街)

You are the zombie.

- Ten playable zombie types, each with its own health, speed, breath damage/range, burst radius, burst cooldown,
  regeneration and stealth.
- Ten city districts, from *Shibuya Scramble* to *Harajuku Alleys*, with procedural blocks, parks, plazas,
  civilians, traffic props and enforcers.
- **Infect** civilians to build a following, raise **wanted levels** (Disturbance → Annihilation Order), and fight
  police, military, samurai, ninja and martial artists. Enforcers cannot be killed permanently; downing them scores.
- A six-minute match with a frag scoreboard. In multiplayer this becomes **PvP**: rival human zombies share the city,
  breath and burst also hurt them, and a downed zombie respawns after four seconds.
- Ten zombie classes, twenty civilian types and eighteen enforcer types.

### Lone Wolf (独狼)

Ten **solo-only** sub-modes, each with its own dedicated map, rules and ranking (S/A/B/C):

| # | Mode | Goal |
|---|------|------|
| 1 | Last Stand | Survive 12 waves with no allies; bosses on 5 and 10. |
| 2 | Hold the Dojo | Defend two gates and the dojo banner for 10 waves; press **B** to build barricades. |
| 3 | Race to the Torii | Run a pilgrim road; each checkpoint torii adds time. Reach the great torii. |
| 4 | Flag Raid | Carry three flags home one at a time and hold them against thieves. |
| 5 | Gas Lockdown | Survive while a toxic ring shrinks in three steps. |
| 6 | Dawn Watch | Keep your lantern burning; collect oil flasks until sunrise. |
| 7 | Scroll Hunt | Recover six sacred scrolls before time runs out. |
| 8 | Oni Duel | Three one-on-one rounds against giant bosses and retainers. |
| 9 | Shadow Infiltration | Sneak past sleeping zombies; blades are quiet, gunfire is not. |
| 10 | Kill Rush | Defeat 140 zombies; every 10-combo adds three seconds. |

### Blossom Trials / Special Ops (特殊作戦)

Eight mission types, each with **four maps** (32 maps total). Playable solo with CPU allies or in multiplayer:

| Mode | Description |
|------|-------------|
| **Panel Siege** | Activate 6–10 control panels; each triggers a louder alarm and a bigger horde. Reach extraction. |
| **Turret Zone** | Hold a central zone with six unique machine-gun turrets that overheat and must cool down. Endless waves. |
| **Air Support** | Call five strike types (Hellfire Missile, Gunship Strafe, Carpet Bombing, Napalm, Daisy Cutter), flown by you or a CPU pilot. Danger-close friendly fire. |
| **Riot Wall** | No weapons, only a riot shield. Block and bounce back breath waves on the way to the far destination. |
| **Road Rage Escape** | Defend a looping vehicle from raiders on motorcycles, cars, sedans, trucks, tricycles and chopper bikes. |
| **Mech Rampage** | Pilot an armoured suit with one never-empty weapon (gatling, M60, homing missiles, rockets, napalm, toxic breath). Endless waves. |
| **Tank Escort** | Command a tank with cannon and machine guns; reach the destination. Bosses block the road. |
| **Iron Escort** | On foot, guard a huge self-driving tank that stops if you leave it behind. |

### Multiplayer (協)

- **Up to four players**, host-authoritative.
- **LAN**: games are discovered automatically via UDP, or join by address. TCP `47124`, discovery `47123`.
- **Online**: Firebase Realtime Database over REST, joined with a five-letter room code. Configuration is in
  [`lib/net/net_config.dart`](lib/net/net_config.dart); see [README_MULTIPLAYER.md](README_MULTIPLAYER.md).
- **Co-op**: Campaign, Survival Waves and all eight Blossom Trials.
- **PvP**: Zombie City.
- Guests send input; the host simulates and broadcasts snapshots. Level-up, shop and stage transitions belong to
  the host; guests see a "host is choosing" panel. Guests have unlimited ammo with their hero's start weapons and
  weapon crates.
- **Lone Wolf has no multiplayer** and is intentionally absent from the lobby.

---

## Content and progression

| Content | Count |
|---|---|
| Playable samurai | 14 (3 free, the rest unlocked with Honor) |
| Weapons | 37 (guns, melee, flamethrowers, launchers, limited-ammo tools, special-ops weapons) |
| Zombie types | 28 (16 regular, 4 bosses, campaign Plague Bell, 7 Road Rage raiders) |
| Level-up blessings | 21 (damage, rate, HP, speed, reload, pierce, crit, regen, magnet, coins, allies, armour, plus mode-specific ones) |
| Shop items | 8 |
| Permanent Dojo upgrades | 108 (8 core + 100 extra across 25 families) |
| Achievements | 125 |
| Quests | 660 (20 daily, 40 weekly, 100 monthly, 500 yearly) |
| Difficulty tiers | 3 — **Shu** (守, beginner), **Ha** (破, intermediate), **Ri** (離, expert) |
| Survival maps | 25 |
| Campaign stages | 35 across 7 campaigns |
| Blossom Trials maps | 32 (8 modes × 4) |
| Zombie City districts | 10 |
| Lone Wolf maps | 10 |
| Obstacle / wall designs | 40 / 20 |

### Weapons

- **Guns**: Hanabi Pistol, Tachi-Ju Rifle, Yumi Bow-Rifle, Kasumi Scatter, Raijin SMG, Ozutsu Cannon, Kaminari Rail,
  Dokuen Sprayer, plus the Hibana Pump Gun, Arare Auto Shotgun and Tessen Double Barrel.
- **Melee**: Sakura-Giri Katana, Nagi-Hana Naginata, Oni Kanabo, Kunai Flurry, Aiki-Jō Staff, Iai-Giri Iaido Blade,
  Ninja-to Shadow Blade, Aiki Bokken, Riot Shield.
- **Flamethrowers**: Hi-no-Ryu, Kagutsuchi Napalm.
- **Explosives**: Hanabi-Dama Grenades, Oh-Zutsu Grenade Launcher, Rai-Geki Rocket Launcher, Hana-Bachi Rocket Pods.
- **Heavy / limited**: Arashi Machine Gun (M60), Raiu Gatling (minigun), Tsubame Seeker, Hotaru Seeker Rocket,
  Tsubame-Gumo Triple Seeker, Hotaru-Gumo Triple Rocket, Jirai Land Mines, Senko-Dama Flashbangs.
- **Special-ops**: Doku-Iki Toxic Breath, Gouka Napalm Wave, Tank Main Cannon.

Nine weapon slots. When you are full, a crate or shop purchase opens a **swap window**: choose the weapon to replace
or leave the crate on the ground.

### Permanent progression

- **Honor** is earned at the end of every run and spent in the **Dojo** on permanent training.
- **Quests** reset daily/weekly/monthly/yearly and award Honor; progress is added when a run ends.
- **Achievements** cover kills, bosses, waves, melee, fire, revives, coins, campaign stages, Lone Wolf modes,
  Zombie City enforcers and more.
- Avatar unlocks, map unlocks, campaign unlocks and stage unlocks are stored in the save file.

---

## Controls

### Desktop

| Action | Default |
|---|---|
| Move | **W A S D** (arrow keys also work) |
| Aim | Mouse |
| Fire | Left mouse button |
| Guard / block | Right mouse button (with Aiki Bokken / Riot Shield) |
| Rally allies to a point | Right-click the world (or click the minimap) |
| Dash (brief invulnerability) | **Space** |
| Quick melee strike | **V** |
| Reload | **R** |
| Revive a fallen ally / interact | Hold **E** |
| Previous / next weapon | **Q / F**, mouse wheel |
| Select weapon directly | **1–9** |
| Big map | **M** (click to rally, wheel to zoom) |
| Raise barricade (Lone Wolf: Hold the Dojo) | **B** |
| Call air strike (Air Support) | **G** |
| Next strike type / CPU doctrine | **H / J** |
| Pause | **Esc** |
| Fullscreen (Windows) | **F11** |

All keyboard actions are rebindable in **Settings**. The mouse wheel switches weapons; the right mouse button pings
allies unless a guard-capable melee weapon is equipped.

### Android

- Left virtual stick moves; right virtual stick aims and fires.
- Action buttons: Dash, Strike, Reload, Revive/Interact, Map, Pause, and in Air Support Call / Next strike / Doctrine.
- Tap the map to rally allies.
- The game is landscape-only and uses immersive sticky mode.

### Menu hotkeys (title screen)

`1` Campaign · `2` Survival · `3` Zombie City · `4` Lone Wolf · `P` Blossom Trials · `M` Multiplayer · `5` Dojo ·
`Q` Quests · `H` How to Play · `I` About · `6` Achievements · `7` Settings · `8` Fullscreen · `9` Leave.

---

## Getting started

### Prerequisites

- **Flutter SDK** with Dart `>=3.3.0 <4.0.0` (see `pubspec.yaml`).
- For Windows builds: Visual Studio with the "Desktop development with C++" workload.
- For Linux: GTK development headers and GStreamer (audioplayers):
  `sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev`.
- For Android: Android SDK / Android Studio, a device or emulator.

### Run

```bash
flutter pub get
flutter run -d windows      # or: -d linux / -d macos / -d <android-device-id>
```

The `android/` and `windows/` native runners are included in the repository. Linux and macOS runners are not;
generate them once if you need them:

```bash
flutter create --platforms=linux,macos .
flutter pub get
```

### Windows MSVC `STL1010` fix

With a very new Visual Studio / MSVC, `audioplayers_windows` can fail to compile:

```
error STL1010 ... include <coroutine> instead of <experimental/coroutine>
```

The vendored `third_party/audioplayers_windows` is already patched to compile as **C++17**. If you regenerate the
Windows runner and the error returns, run once:

```bat
tools\fix_windows_build.bat
flutter run -d windows
```

It changes `cxx_std_20` to `cxx_std_17` in `windows/CMakeLists.txt` and clears `build/windows`.

---

## Building

### Android

Debug / profile:

```bash
flutter build apk --debug
flutter build apk --profile
```

Release:

```bash
flutter build apk --release
flutter build appbundle --release   # Play Store
```

Release signing is configured through `android/key.properties`, which is **gitignored**. Create it locally:

```properties
storePassword=...
keyPassword=...
keyAlias=...
storeFile=C:/path/to/upload-keystore.jks
```

`android/app/build.gradle.kts` validates these before a release build. Debug builds do not need signing.

### Windows

```bash
flutter build windows --release
```

The executable is written to `build\windows\x64\runner\Release\`. The app icon used by the `.exe`, title bar and
taskbar is `windows/runner/resources/app_icon.ico` (generated from `assets/app_icon.png`).

### Linux / macOS

```bash
flutter build linux --release
flutter build macos --release
```

---

## Audio and assets

- `assets/app_icon.png` — application / title-screen icon.
- `assets/sounds/` — recorded weapon sounds used when present:
  `pistol_1..3`, `shotgun_1..2`, `shotgun_new_1..3`, `machine_gun_1..4`, `melee_1..4`, `flamethrower_1..2`,
  `explosion_1,3,4,5`, `m60.mp3`, `minigun.wav`.
- Weapon sounds map to these recordings in [`lib/audio/audio_service.dart`](lib/audio/audio_service.dart); missing
  mappings fall back to the synthesised version.
- Everything else — music, UI clicks, zombies, pickups, sirens, ambience — is generated by
  [`lib/core/synth.dart`](lib/core/synth.dart) at runtime and written to a temporary folder.
- The minigun recording loops while the trigger is held and stops shortly after the last shot.

---

## Multiplayer

### LAN

1. Put all players on the same Wi-Fi / network.
2. Host a game from **Multiplayer**; the lobby shows the host's local IP addresses.
3. Guests either pick the discovered game or type the host address.
4. Allow TCP `47124` and UDP `47123` through the firewall when prompted.

### Online (Firebase Realtime Database)

1. Create a Firebase project and a Realtime Database.
2. Put its URL in [`lib/net/net_config.dart`](lib/net/net_config.dart):

   ```dart
   const String kFirebaseDbUrl = 'https://your-project-default-rtdb.firebaseio.com';
   ```

3. Add a database rule such as:

   ```json
   { "rules": { "sbg_rooms": { "$room": { ".read": true, ".write": true } } } }
   ```

   For a stricter setup, enable **Authentication → Sign-in method → Anonymous**, put the Web API key in
   `kFirebaseApiKey`, and use `"auth != null"` instead of `true`.
4. Host a game, then share the five-letter room code.

Online play is disabled until `kFirebaseDbUrl` is filled in. See
[README_MULTIPLAYER.md](README_MULTIPLAYER.md) for the full notes and known limits.

### Networking design

- The host runs the authoritative simulation; guests send input at ~30 Hz on LAN (~8 Hz online) and receive
  snapshots at ~20 Hz on LAN (about 5 Hz online), with local prediction for their own movement and interpolation
  for remote entities.
- Rooms are capped at four humans.
- Lone Wolf is deliberately excluded from `NetMode` and cannot be started from the lobby.

---

## Save data

Progress is stored as JSON in the per-user application data directory:

| OS | Path |
|---|---|
| Windows | `%APPDATA%\SwordsBlossomsGas\save.json` |
| Linux | `~/.local/share/SwordsBlossomsGas/save.json` (or `$XDG_DATA_HOME`) |
| macOS | `~/Library/Application Support/SwordsBlossomsGas/save.json` |

The save contains Honor, unlocks, best waves, campaign progress, Dojo levels, achievements, quests, settings,
volume levels and key bindings. It is written on run end and when settings change.

---

## Project layout

```
swords_blossoms_gas/
├─ android/                 Android runner, Gradle scripts, signing config
├─ assets/
│  ├─ app_icon.png
│  └─ sounds/               optional recorded weapon SFX
├─ lib/
│  ├─ main.dart             entry point, window / immersive setup
│  ├─ app.dart              global save + audio singletons, rebindable keys
│  ├─ core/                 pure Dart simulation (no Flutter imports)
│  │  ├─ data.dart          avatars, zombies, weapons, maps, shop, achievements
│  │  ├─ campaign.dart      7 campaigns / 35 stages
│  │  ├─ world.dart         map generation, collision, navigation
│  │  ├─ entities.dart      player, ally, zombie, bullet, pickup types
│  │  ├─ game.dart          main game loop, waves, AI, combat, shop, quests
│  │  ├─ wolf.dart          Lone Wolf rules
│  │  ├─ special.dart       Panel Siege / Turret Zone / Air Support
│  │  ├─ special2.dart      Riot Wall / Road Rage / Mech / Tank / Iron Escort
│  │  ├─ city_game.dart     Zombie City simulation
│  │  ├─ net_game.dart      host/guest mirror and snapshots
│  │  ├─ synth.dart         procedural music and SFX
│  │  └─ save.dart          JSON save model
│  ├─ render/               Canvas painters (world, sprites, minimap, crosshair, city)
│  ├─ ui/                   design kit, backdrop, touch controls, responsive viewport
│  ├─ screens/              title, setup, campaign, city, wolf, special, multiplayer,
│  │                        game, HUD, quests, achievements, dojo, settings, info
│  ├─ net/                  LAN + Firebase transport, sessions, lobby
│  ├─ audio/                audio service (recordings + synthesis)
│  └─ platform/             Windows display / fullscreen / cursor clipping
├─ test/
│  ├─ core_test.dart        headless simulation and content tests
│  └─ widget_test.dart      default Flutter template stub
├─ third_party/
│  └─ audioplayers_windows/ patched C++17 build of audioplayers_windows 4.4.1
├─ tools/
│  ├─ fix_windows_build.bat
│  └─ fix_windows_build.ps1
├─ windows/                 Windows runner (CMake, icon, manifest)
├─ pubspec.yaml
├─ analysis_options.yaml
├─ README.md
└─ README_MULTIPLAYER.md
```

---

## Architecture

- **Pure-Dart core**: everything under `lib/core/` imports no Flutter, so the simulation can run headless and be
  unit-tested. Rendering is a separate `CustomPainter` layer.
- **Deterministic worlds**: map generation is seeded (`MapDef.seed`), so a map looks the same for every player and
  every run on that map. Gameplay uses a seeded RNG.
- **Simulation**: a variable-dt loop clamped to 50 ms, with a spatial hash grid for zombies, a coarse navigation
  grid with BFS flow fields for pathing, and pooled particles/audio channels.
- **Rendering**: layered Canvas painting — ground, decals, obstacles, pickups, entities, bullets, particles,
  lighting/night tint, petals and weather. The camera follows the player and clamps to the map.
- **Audio**: `AudioService` synthesises all sounds once into temp WAV files, keeps a pool of players, throttles
  simultaneous playback, and supports one sustained loop (minigun) plus music cross-fades.
- **Networking**: `NetLink` defines the transport; `LanLink` uses TCP + UDP discovery, `FirebaseLink` uses the
  Realtime Database REST API. `NetSession` handles lobby, heartbeat, start/restart and snapshots.

---

## Testing

```bash
flutter analyze
flutter test test/core_test.dart
```

`test/core_test.dart` covers map generation and reachability, a headless bot surviving waves, synthesised WAV
validity, save round-tripping, every weapon firing, campaign stage solvability, the Final Stand, Lone Wolf modes,
the Plague Bell and mines/flashbangs.

Notes:

- `test/widget_test.dart` is the unmodified `flutter create` counter template and is not a game test.
- Some content-count assertions in `core_test.dart` predate later content additions (the game now has more weapons,
  zombies and avatars than the original test expectations). Update those expectations when extending content.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `STL1010` / `<experimental/coroutine>` on Windows | Run `tools\fix_windows_build.bat`, then rebuild. |
| No sound on Linux | Install the GStreamer development packages listed above. |
| Online multiplayer says it needs configuration | Fill `kFirebaseDbUrl` in `lib/net/net_config.dart`. |
| LAN game not discovered | Allow TCP `47124` and UDP `47123`; confirm both machines are on the same subnet. |
| Release build fails on Android | Create `android/key.properties` with the four signing values, or build debug. |
| Window is too small / UI cramped | Use 1280×720 or larger; the Windows display settings also offer preset resolutions. |

---

## Credits and inspiration

- **Creator**: anonymous for now (see *About the Game* in the title screen).
- **Inspired by**: *Left 4 Dead*, *Left 4 Dead 2*, *Back 4 Blood*, *Call of Duty Zombies*, *Call of Duty: Modern
  Warfare 2 (2009)*, *Call of Duty: Advanced Warfare*, *Call of Duty: Mobile*, *The Walking Dead* games, the
  Spec Ops modes from some *Call of Duty* games, *Grand Theft Auto*, and *Resident Evil 5*.
- **Built with**: [Flutter](https://flutter.dev), [audioplayers](https://pub.dev/packages/audioplayers),
  [window_manager](https://pub.dev/packages/window_manager).
- The vendored `audioplayers_windows` keeps its upstream BSD-3 licence in
  [`third_party/audioplayers_windows/LICENSE`](third_party/audioplayers_windows/LICENSE); the only change is the
  C++ standard in `windows/CMakeLists.txt`.

No license file is distributed with the game itself; all rights remain with the creator unless stated otherwise.