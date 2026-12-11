# CowHorror (working title)

A co-op (1–4 players) first-person horror game for Steam, in a PS1 style.

Design and plans live in [`docs/`](docs/). Start with [`docs/PROJECT_CONTEXT.md`](docs/PROJECT_CONTEXT.md).

## Requirements

- **Windows 10/11** (the only target platform).
- **Godot 4.7.2 stable, Standard build** (not .NET): https://godotengine.org/download/archive/
- **Git for Windows** with **Git LFS** (images, models, sounds and fonts are stored with LFS).

## Run it

1. Clone: `git clone https://github.com/NuraliKuzhagaliev/CowHorror.git` (the repo is private), then run `git lfs pull` inside the folder.
2. Open Godot 4.7.2 → **Import** → choose `project.godot` in this folder → **Import & Edit**.
3. Press **F5** to run. (For now it opens the sandbox test room: WASD walk, Shift sprint, Space jump, Ctrl/C crouch, E use or climb, F flashlight, Esc frees the mouse and shows the Host / Join menu (development only). F3 shows FPS, frame time and ping (development builds).)

## Tests

GUT (Godot Unit Testing) runs the tests in `res://tests`. To run them:
- **In the editor:** open the **GUT** panel at the bottom → **Run All**.
- **From the command line** (Godot console executable). On a fresh clone, open the project in the editor once first (or run the exe with `--headless --path . --import`):

  `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`

## Environment variables

None. Steam settings (the app ID) arrive in Stage 3 and contain no secrets.

## Folders

| Folder | Contents |
|---|---|
| `docs/` | Plans, research, license proofs. Godot ignores it (`.gdignore`). |
| `assets/` | Game-ready models, textures, audio, fonts, shaders; `third_party/` keeps each pack's license. |
| `autoload/`, `core/` | Global singletons and shared helpers. |
| `game/` | Gameplay code: player, monsters, items, puzzles, noise, voice, checkpoints. |
| `levels/`, `ui/` | Level scenes and menus/HUD. |
| `localization/` | `strings.csv` (English and Russian). |
| `tests/`, `tools/` | GUT tests and editor helper scripts. |
| `art_source/`, `audio_source/`, `builds/` | Local only: not in Git, ignored by Godot. |

## Architecture in 10 lines

1. One fixed `Main` scene; levels are swapped inside it by a `LevelSpawner`, never with `change_scene_to_file`.
2. The **host** (peer 1) owns the world: monsters, doors, items, puzzles, checkpoints.
3. Each player's PC owns only its own player body; the host validates every request.
4. Solo is the host alone (`OfflineMultiplayerPeer`): the same code path as co-op.
5. Transports: ENet (direct IP, for development) and Steam lobbies (GodotSteam `SteamMultiplayerPeer`).
6. Autoloads: `Events`, `Settings`, `SteamService`, `Net`, `Game`, `SaveService`, `AudioService`.
7. Monsters hear through a host-only `NoiseSystem` (footsteps, throws, loud voice chat).
8. A Director paces the two monsters: one hunter at a time, with rests after peaks.
9. Checkpoints save the state of every `stateful` node to JSON on the host.
10. The 3D world renders into a low-res `SubViewport` (640×360) with a PS1 shader; the UI stays sharp.

Details: [`docs/TECH_ARCHITECTURE.md`](docs/TECH_ARCHITECTURE.md).

## Code rules

Typed GDScript only: an untyped declaration is a compile error (Project Settings → Debug → GDScript). Gameplay code reads **input actions** (`move_forward`, `interact`…), never raw keys. Commits follow Conventional Commits, with one branch per stage.

## Licenses

Every third-party asset has a row in [`docs/RISKS_BUDGET.md`](docs/RISKS_BUDGET.md) §4 before it enters the project.
