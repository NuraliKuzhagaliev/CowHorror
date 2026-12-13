# CHAPTERS_SPEC — contract for building chapters 1-5 as playable graybox levels

Status: 2026-12-13. Goal: the whole story playable start to finish (menu -> ch1 -> ... -> ch5 -> ending A/B/C -> menu)
on raw graybox maps (CSG-style boxes, no art), by 1-4 players, with every puzzle, scripted event, checkpoint and
monster rule of `GDD.md` sections 8, 9, 11, 13, 14 and `SCRIPT.md`. **No 3D art, no tests with real people.**
Story text/lines come from `SCRIPT.md`; numbers from `GDD.md`. If a doc is silent, decide, and write the decision in
your chapter file under "Decisions".

## 1. What exists (read these first)

| Need | Where |
|---|---|
| Chapter table, endings rule | `game/flow/chapters.gd` (do not edit) |
| Run state, evidence, flags, chapter change, ending | `game/flow/chapter_director.gd` (`ChapterDirector.current`) |
| Items at chapter start (pistol + flares) | `game/flow/start_kit.gd` (`StartKit.place(level, at, chapter)`) |
| A finished graybox level to copy the style of | `levels/barn_east/barn_east.gd` (boxes, doors, nav bake, cows, puzzles) |
| Monsters | `game/monsters/zorka.gd`, `farmer.gd`, `monster_director.gd`, `herd_cow.gd`, `chase_rubber.gd` |
| Puzzles | `game/puzzles/` (`CodeLock`, `ItemSocket`, `HoldLever`, `Generator`, `SeedService`, `HintDirector`) |
| Interaction, doors, hiding | `game/interaction/` (`Interactable`, `Door`, `HideSpot`, `Climbable`, `BoostSpot`) |
| Vehicles | `game/vehicles/vehicle.gd` (`Vehicle.create(Kind.BIKE\|CAR)`) |
| Notes and notebook | `game/notebook/` (`NoteSheet`, `Notebook.current`) |
| Checkpoints | `game/checkpoints/checkpoint.gd` (an Area3D with `checkpoint_id`, `level_index`) |
| Farm coordinates (ch4 + ch5) | `levels/farm/farm_layout.gd` (constants; **do not move anything**) |

## 2. Level contract (every chapter level obeys it)

1. The level root is a `Node3D` script built in code like `barn_east.gd` (graybox: boxes + `PsxMaterial`-friendly
   `StandardMaterial3D` colours). Root property `var spawn_point: Vector3` = where player 0 stands; the others stand
   1 m to the right (Main does that). Y of the spawn is ~0.5 over the floor.
2. Everything that changes in play is in the group `stateful` with `get_state()` / `set_state(state)` (see `Door`,
   `ItemSocket`) so checkpoints and reload work. Items/nodes are created **deterministically on every peer in
   `_ready()`** (same names, same order); only the host decides outcomes (`multiplayer.is_server()`).
3. Chapter start: call `StartKit.place(self, spawn_point + Vector3(2, 0, 0), <chapter id>)` in `_ready()`.
   The objective and the title card are set by `ChapterDirector.on_level_ready` (Main calls it); you only update the
   objective later with `Notebook.current.set_objective(key)` (host).
4. Finish: call `ChapterDirector.current.complete_chapter()` (host; guard `if ChapterDirector.current != null`).
   Chapter 4 completes into 5 inside the same level (no load); chapter 5 completes by `finish_game()`.
5. Evidence: `ItemData.evidence_id` is already set on the seven evidence items; picking one up counts it. Place the
   item, nothing else needed. Story facts: `ChapterDirector.current.set_flag(&"name", value)`.
6. Checkpoints: `Checkpoint` Area3D nodes, ids exactly `cp<chapter>_<n>` as in GDD 13.4 (`cp3_1`, `cp4_2`, ...).
   Each chapter's start is checkpoint `cp<chapter>_0`, reached automatically by a trigger at the spawn point.
   `level_index` = the chapter's index in `Main.LEVELS` (`Chapters.level_index(chapter)`).
7. Monsters: only through the existing `Zorka` / `Farmer` scripts and `MonsterDirector` (host). Scripted sequences
   (ch2 hide event, ch3 bike chase, ch5 hold-out/chase) are exempt from the Director's peak rule but still obey
   "one hunter at a time" and the telegraph rules (GDD 9.1).
8. Solo works the same as co-op: every co-op-extra puzzle has a solo path (GDD 11). Player-count numbers come from
   `DifficultyTable` and GDD 14; use `Net.registry.entries.size()` for the team size (1 when offline).
9. Nothing may make the chapter impossible: key items cannot be lost; an item that ends up unreachable returns to its
   spawn after 30 s; dying with a key item drops it where you stood.
10. No hard-coded text: every string is a translation key; **EN + RU** in your own CSV only (section 4).

## 3. Working rules for builders

- Work **only in your own copy of the project** (the path is in your brief), never in `D:\CowHorror`. Godot console:
  `D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`. Tests:
  `--headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gselect=<name> -gexit`. After adding any
  `class_name` or file run `--headless --path . --import` once.
- **Load the matching skills before coding** (project `.claude/CLAUDE.md`): `gd-gdscript-patterns`, `gd-state-machine`,
  `gd-ai-navigation`, `gd-multiplayer-basics`/`gd-multiplayer-sync`, `gd-testing`, `gd-capture`, `godot-toolkit`,
  `gd-code-review` as the work needs.
- **Design first.** Before the first line of code write `docs/chapters/chN_mechanics.md` (N = your chapter): the beat
  list with exact triggers and numbers, every puzzle as a state table (inputs, solo and co-op solution, wrong-input
  behaviour, randomisation from the seed), every scripted event (trigger, timeline in seconds, who is where, what the
  players can do, what happens if they do the wrong thing / die / disconnect / are solo), monster rules for the chapter,
  the resource budget (flares, batteries, firecrackers per GDD 10.1 for 1/2/3/4 players), the checkpoint list, a
  "what could break" list. Precision is the point: every number sourced from GDD/SCRIPT or marked as your decision.
- Typed GDScript only (untyped declaration = error); small functions; comments in English; no dead code.
- **Verify, do not assume.** Required: (a) unit tests for pure rules; (b) a **scripted playthrough test** in
  `tests/` that loads your level in a headless run, drives the real code paths (teleports the player next to things,
  calls `interact`-level methods the way the player's input does, advances time) and asserts the chapter completes,
  checkpoints are reached, puzzles reject wrong input, and a save/restore round trip keeps the progress;
  (c) screenshots of the graybox with `gd-capture` that you actually LOOK at (path in your report); (d) the full test
  suite still passes in your copy.
- Do **not** edit these shared files: anything in `core/`, `autoload/`, `game/flow/`, `game/checkpoints/`,
  `game/monsters/` (subclass or wrap instead), `localization/strings.csv`, `project.godot`. If you truly need a change
  there, put the exact change in your report under "Requested core changes" and work around it meanwhile.
  Adding **new files** anywhere is fine. Small additive edits to other existing files (e.g. a new optional export on
  `Door`) are allowed but must be listed in your report with file and reason.
- No commits, no pushes, no downloads, no 3D modelling (no Blender). Reuse the existing item/creature/vehicle models.
- Report (short, in Russian): files added/changed, tests (names + counts), screenshots, what is NOT done or NOT
  verified, requested core changes, open design questions.

## 4. Strings

Your CSV: `localization/ch<N>.csv` (header `keys,en,ru`; quote any text containing a comma). Key prefixes:
ch1 `C1_`, ch2 `C2_`, ch3 `C3_`, ch4 `C4_`, ch5 `C5_` (items/notes/objectives/barks/prompts). The existing prompt and
message keys (`PROMPT_*`, `MSG_*`, `ITEM_*`) are in `strings.csv`; **reuse, do not duplicate**; new item names go in your
CSV. A test must check that every key your code references exists in `strings.csv` or your CSV with non-empty en and
ru. Notes/documents: use `NoteSheet` + keys; text is yours to write from `SCRIPT.md` (shorten if needed).
Voice lines do not exist yet: lines are subtitles through `DialogueDirector` (see `game/dialogue/`).

## 5. Assignment

| Builder | Owns (exclusive) | Chapters |
|---|---|---|
| **A** | `levels/ch1_steppe/`, `levels/ch2_police/`, `game/ch1/`, `game/ch2/`, `localization/ch1.csv`, `ch2.csv`, `tests/test_ch1*.gd`, `test_ch2*.gd`, `docs/chapters/ch1_*`, `ch2_*` | 1 and 2 |
| **B** | `levels/ch3_hunt/`, `game/ch3/`, `localization/ch3.csv`, `tests/test_ch3*.gd`, `docs/chapters/ch3_*` | 3 |
| **C** | `levels/farm/` **except** `farm_escape*.gd`, `game/ch4/`, `localization/ch4.csv`, `tests/test_ch4*.gd`, `docs/chapters/ch4_*` | 4 (parts 4A-4D) and the farm level shell |
| **D** | `levels/farm/farm_escape*.gd`, `game/ch5/`, `localization/ch5.csv`, `tests/test_ch5*.gd`, `docs/chapters/ch5_*` | 5 (escape, car chase, bridge, endings 3 scenes) |

C builds `levels/farm/farm.gd` (the shell: ground, fence, `FarmLayout`-placed buildings, nav bake, monsters, and
**one hook**: when it has finished building, `farm.gd` loads
`res://levels/farm/farm_escape.gd` **only if `ResourceLoader.exists()` says it is there** and calls its
`static func attach(farm: Node3D) -> void`. The module D writes activates itself when
`ChapterDirector.current.chapter == 5` (listen to `chapter_changed`). Until D delivers, the farm runs chapter 4 only. Both read geometry from `FarmLayout`
only. The shared yard objects (police car, Kremen's truck, generator shed, machinery shed, gatehouse + gate) are
**built by C as plain shells at the FarmLayout positions**; D adds the chapter-5 behaviour on top of them by
node name (C names them exactly `PoliceCar`, `KremenTruck`, `GeneratorShed`, `MachineryShed`, `Gatehouse`, `Gate`).
