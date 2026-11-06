# S.A.O (鞘 · 桜 · 汚)  ·  Swords, Blossoms, and Gas

Flutter **desktop** (Windows / Linux / macOS) endless-wave survivor. Samurai + sakura theme, 100% procedural art
(Canvas) and 100% synthesised audio (koto / shamisen / taiko) — no image or audio assets.

## Run
```
cd swords_blossoms_gas
flutter create --platforms=windows,linux,macos .     # generates the native runner folders (keeps lib/ and pubspec.yaml)
flutter pub get
flutter run -d windows        # or: -d linux / -d macos
```
Linux needs GStreamer for audioplayers:  `sudo apt install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev`.
Recommended window size: 1280×720 or larger.

## Controls (all rebindable in Settings)
| Action | Default |
|---|---|
| Move | W A S D (arrows also work) |
| Aim / fire | Mouse / left button |
| Rally allies to a spot | Right-click in the world, or click the minimap |
| Dash (brief invulnerability) | Space |
| Quick melee strike | V |
| Reload | R |
| Hold to revive a fallen ally | E |
| Weapon prev / next / direct | Q / F, mouse wheel, 1–9 |
| Big map | M (click anywhere on it to rally allies, wheel = zoom) |
| Pause | Esc |
| Level-up pick | 1 / 2 / 3 · Shop: Enter = next wave |

## Campaign mode (new)
Title screen → **Campaign**. 7 campaigns (4–6 stages each, 35 stages). Each stage is a 9,000 × 6,000 battlefield:
walk the serpentine route from the start room to the **safe room** with all your allies (compass arrow + minimap marker),
fighting sleeping packs, guardians and a **horde every 5–7 minutes**. Stages unlock in order; gear, level and coins carry
over, with a supply cache between stages. The last stage of every campaign is the **Final Stand**: survive 3 waves to win.

## New weapons
Melee (Sakura-Giri Katana, Nagi-Hana Naginata, Oni Kanabo, Kunai Flurry) · Flamethrowers (Hi-no-Ryu, Kagutsuchi Napalm — burning
and fire zones) · Hanabi-Dama Grenades · Oh-Zutsu Grenade Launcher · Rai-Geki Rocket Launcher · Hana-Bachi Rocket Pods.
Press **V** for a quick melee strike with any weapon. CPU allies now carry and use every weapon type (and bash adjacent zombies).

## Sounds
`assets/sounds/*.wav` (your uploaded pack) is used for pistol, shotgun, machine guns/SMG, melee, flamethrower and explosions.
Rifle/bow/rail reuse pistol/machine-gun files (pitch-shifted); cannon, launcher and rocket reuse the explosion files.
UI, zombies, pickups, sirens and music stay synthesised. (`machine_gun_3.wav` was peak-normalised; it was much quieter.)

## Windows icon
`windows/runner/resources/app_icon.ico` (multi-size, from app_icon.png) replaces the default Flutter icon for the .exe,
the title bar and the taskbar.

## Content
10 samurai avatars (3 free, rest unlocked with Honor) · 4 random CPU allies each run · 20 zombie forms (16 + 4 bosses) ·
40 obstacle designs · 20 wall designs · 25 maps (unlocked progressively: reach wave 5–8 on the previous map) ·
18 weapons · 12 level-up blessings · between-wave shop · Dojo permanent upgrades · 22 achievements ·
Shu (守) / Ha (破) / Ri (離) difficulties · boss every 5 waves (two at every 10th).

Save file: `%APPDATA%\SwordsBlossomsGas\save.json` (Windows), `~/.local/share/SwordsBlossomsGas/save.json` (Linux),
`~/Library/Application Support/SwordsBlossomsGas/save.json` (macOS).

## Layout
`lib/core` pure-Dart simulation (no Flutter imports — unit-testable): data tables, world/collision/nav, game loop, AI,
particles, save, audio synthesis. `lib/render` Canvas painters. `lib/ui`, `lib/screens` menus, HUD, overlays.
`test/core_test.dart` headless tests.

## Windows build error `STL1010` / `<experimental/coroutine>`

With a very new Visual Studio / MSVC, `flutter run -d windows` can fail while compiling `audioplayers_windows` 
(`error STL1010 ... include <coroutine> instead of <experimental/coroutine>`). The freshly generated Windows project builds plugins as C++20, 
but that plugin needs C++17. Run once after `flutter create --platforms=windows .`:

```
tools\fix_windows_build.bat
flutter run -d windows
```

It changes `cxx_std_20` to `cxx_std_17` in `windows/CMakeLists.txt` and clears `build/windows`.
