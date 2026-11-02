# Swords, Blossoms, and Gas – changes in this update

## 1. Weapon firing sounds
* `assets/sounds/m60.mp3`  → **Arashi Machine Gun** (the M60), one recording per shot.
* `assets/sounds/minigun.wav` → **Raiu Gatling** (the minigun). It plays as one looping burst while the trigger is held and stops right after the last shot.
* No other weapon uses these files. (`assets/sounds/` is already listed in pubspec.yaml.)

## 2. Crosshair
* About 40 % bigger, with a contrasting halo.
* Colours follow the map / level theme: bright maps (snow, sand, tatami, daylight streets) get a dark reticle, dark maps (night maps, all campaign stages, dark districts) get a bright one.

## 3. Multiplayer (Title screen → "Multiplayer")
* Modes: **Campaign** (co-op), **Survival Waves** (co-op), **Zombie City** (PvP). **Lone Wolf has no multiplayer** and cannot be reached from the lobby.
* Up to 4 players. Connection: **LAN** (games on the Wi-Fi are listed automatically, or type the host address) or **Online** (5-letter room code).
* Co-op: the host runs the simulation; guests are human-controlled allies (they move/aim/fire, get hunted, downed and revived like allies, pick up weapon crates and health). Level-up / shop / stage-clear screens belong to the host, guests see a "host is choosing" panel. Guests have unlimited ammo with their hero's start weapons plus crates.
* Zombie City PvP: rival human zombies share one city (civilians, enforcers, infection all still work). Breath and burst also hurt rival humans; a fallen zombie respawns after 4 s; 6-minute match; frag scoreboard at the end.

### Online setup (Firebase Realtime Database, REST – no extra Flutter packages)
1. Create a Firebase project → Build → Realtime Database → create database.
2. Put its URL in `lib/net/net_config.dart` (`kFirebaseDbUrl`).
3. Rules (open test rules, or require anonymous auth and also fill `kFirebaseApiKey`):
```
{ "rules": { "sbg_rooms": { "$room": { ".read": true, ".write": true } } } }
```
   With auth: enable Authentication → Sign-in method → Anonymous, paste the Web API key into `kFirebaseApiKey` and use `"auth != null"` instead of `true`.

### LAN notes
* Same Wi-Fi / network. TCP port 47124, UDP discovery 47123 (allow in the Windows firewall prompt).
* Android permissions (INTERNET etc.) were added to `android/app/src/main/AndroidManifest.xml`.

### Known limits
* Guests' shots, zombies and bullets are drawn from host snapshots (about 5/s online, 20/s LAN) with smoothing; own movement is predicted locally.
* Not compiled or run here: please run `flutter analyze` / a test session and send me any error you see.
