---
name: godot-toolkit
description: "Use to verify or inspect a Godot 4.7 project from the command line: engine API lookup, GDScript and scene lint, headless run with log parsing, scene tree and spatial inspection, GUT runs, safe file moves."
---

# godot-toolkit

Trimmed copy of haxqer/godot-skill (MIT, see LICENSE) for a first-person 3D GDScript project on Godot 4.7
(CowHorror). Removed from the upstream skill: pixel-art, audio synthesis, 2D tile/sprite ops, export, scaffolding,
templates, Godot 3 migration doc, and `run_gdscript` (it ran arbitrary code outside the project). The scripts make no
network calls and download nothing. They write only to the project paths you pass, to paths named in a scenario
(screenshots, reports), and to the system temp dir (API cache, move backups).

## Setup (Windows)

- `SK` = the folder containing this SKILL.md. `PROJECT` = project dir, e.g. `D:/CowHorror`.
- Use the console exe, not the GUI exe, or stdout is not captured. Git Bash:
  `export GODOT_BIN='D:/godot/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe'`
  PowerShell: `$env:GODOT_BIN = 'D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'`
- All Python tools read `GODOT_BIN` (or `--godot-bin`). Run them as `python -I -X utf8 SCRIPT ...` (`-X utf8` avoids
  cp1252 print errors on Windows). `python3` is not the interpreter here.
- Dispatcher form (Git Bash; the JSON needs single quotes, in PowerShell use a here-string or a file):
  `"$GODOT_BIN" --headless --path PROJECT --script SK/scripts/core/dispatcher.gd OP '{"key":"value"}'`
  Paths are project-relative or `res://`. Unknown or misplaced keys are rejected and nothing is written.
  `OP=help` with `'{}'` lists operations; `'{"op":"inspect_scene"}'` prints one op's parameters and an example.
- Any headless run touches `PROJECT/.godot/` (import cache). On a fresh clone run `--headless --path PROJECT --import` first,
  and again after adding a script with `class_name`.
- Tools that run the project (validate, run_project, smoke, scenarios) execute its autoloads and scene `_init()`.

## Route by task

| Task | Command (after `python -I -X utf8`) | Pass condition |
| --- | --- | --- |
| Exact engine signature before typing an API | `SK/scripts/docs/api_lookup.py CharacterBody3D.move_and_slide Camera3D.fov` (`--search TEXT`, `--project PROJECT ClassName`) | exit 0; exit 1 lists nearest real names |
| Lint scripts, scenes, shaders (no Godot needed) | `SK/scripts/debug/lint_project.py PROJECT --pretty` (`--only input_action,res_path,node_ref,signal_target,group_ref`, `--path SUBDIR`) | `ok: true`, `counts.errors == 0` |
| Everything loads, scenes instantiate, shaders compile, lint merged | `SK/scripts/debug/validate_project.py PROJECT --pretty` (`--no-instantiate`, `--warnings-as-errors`) | `ok: true`, no error diagnostics |
| Run the game headless, get errors as JSON | `SK/scripts/debug/run_project.py PROJECT [res://levels/x.tscn] --quit-after 120 --timeout 60 --pretty` (`--no-headless` for real rendering, `--log-file F`) | `ok: true`, `counts.errors == 0` |
| Boot every scene, fuzz InputMap actions | `SK/scripts/debug/smoke_scenes.py PROJECT --seconds 2 --jobs 4 --fuzz --pretty` (`--scenes res://a.tscn ...`, `--log-dir D`) | exit 0, every scene `ok` |
| Structure any Godot log | `SK/scripts/debug/godot_log_parser.py LOGFILE --pretty` (or `-` for stdin) | read `diagnostics[]` |
| GUT suite | `SK/scripts/test/run_tests.py PROJECT --framework gut --tests-dir tests --pretty` (`--dry-run` first) | `ok: true`, `test_script_count > 0` |
| Scene / node tree, stored properties, connections | `"$GODOT_BIN" --headless --path PROJECT --script SK/scripts/core/dispatcher.gd inspect_scene '{"scene_path":"levels/x.tscn"}'` | nesting and paths match intent |
| Project settings, InputMap, autoloads, global classes | dispatcher `inspect_project '{}'`; a resource: `inspect_resource '{"resource_path":"x.tres"}'` | read-back matches |
| Engine-level node warnings, dead collision masks | dispatcher `check_project '{}'` (or via validate_project) | `config_warning_count == 0` |
| Runtime tree dump, camera/light/in-frustum/embedded-in-floor | `SK/scripts/debug/run_scenario.py PROJECT scenario.json --pretty` with `dump_tree` / `spatial_report` steps | `ok: true`, `findings=0` |
| Screenshot of a scene as numbers (blank? size? colours) | scenario `screenshot` step with `expect`, or dispatcher `inspect_image '{"image_path":"a.png"}'` | `expect` gates pass |
| Edit scenes/resources/settings through the engine | dispatcher `scene_batch`, `configure_node`, `attach_script`, `connect_signal`, `resource_batch`, `project_batch` (see `help`) | `inspect_scene` read-back, then lint |
| Move or rename files | `SK/scripts/project/move_resource.py PROJECT SRC DST --dry-run`, then again without it | `verify.new_missing == []`, then lint |
| Import state of assets, import options | `SK/scripts/import/import_project.py PROJECT --pretty` (`--audit-only`); dispatcher `set_import_options` | `audit.counts` has no `missing`/`invalid` |
| Engine version, templates, host tools | `SK/scripts/debug/probe_environment.py PROJECT --pretty` | `ok: true` |

Scenario skeleton (`spatial_report` with a 3D gate; `wait_seconds` rather than `wait_frames` for physics):

```json
{"scene_path": "res://levels/test_room.tscn", "viewport_size": {"width": 640, "height": 360}, "settle_frames": 4,
 "steps": [{"type": "dump_tree", "label": "tree"},
           {"type": "spatial_report", "expect_on_screen": ["Door"],
            "fail_on": ["no_camera_3d", "no_light_3d", "not_in_frustum", "behind_camera", "embedded_in_static"]}]}
```

Screenshot steps switch the run to a real window automatically. Video and frame-by-frame capture: the `gd-capture` skill.

## References (read only the one you need)

- `references/gdscript_conventions.md`: read before writing any `.gd`. Typed declarations; `:=` only where the right side has a
  concrete static type (`$Node`, `get_node()`, `instantiate()`, Dictionary/Array reads and `JSON.parse_string()` do not).
- `references/debugging.md`: message -> cause -> fix table and the run/diagnose/fix loop.
- `references/node_config.md`: why a body falls through the floor, particles never emit, a collision never fires.
- `references/tscn_format.md`: when a `.tscn`/`.tres` is written as text (a flat tree with every `parent="."` loads silently).
- `references/spatial_verification.md`, `references/testing.md`, `references/shaders.md`, `references/localization.md`,
  `references/api_lookup.md`, `references/authoring_recipes.md` (particles, environment, replication, import options).
- `references/automation_api.md`: full op, scenario-step and lint-category schemas. Large; grep it by heading. Its examples
  include 2D leftovers from upstream; the `/absolute/godot` placeholder is `SK`.

## Rules that matter

1. Look an engine name up with `api_lookup.py` before typing it; never from memory.
2. Lint before every commit, and after touching `.gd`, `.tscn`, `.tres`, `.gdshader` or `project.godot`.
3. Exit code 0 is not proof: read `diagnostics`. A scene with a missing resource, a bad `$Path`, an undefined input action
   or a shader that fails to compile still loads and runs; only lint/validate report them.
4. Verify with text read-backs (`inspect_scene`, `dump_tree`, `spatial_report`, `inspect_image`), then look at a rendered
   frame for visual work.
5. Run GUT headless before commit (`run_tests.py ... --framework gut`). Zero tests run is a failure, not a pass.
6. Do not `mv` or rename project files from the shell: `uid=` references keep loading while the stored path rots. Use `move_resource.py`.
7. Prefer engine-side edits (`scene_batch` etc.) to hand-written `.tscn`; after any hand edit run `inspect_scene` to confirm nesting.
8. Output files named in scenarios (`screenshot.path`, `ui_report.path`) are written exactly where you say: keep them in a
   scratch or `captures/` folder, never in tracked assets.

## Status of this copy

Verified by running on Godot 4.7.2 against a scratch project: `lint_project`, `validate_project`, `run_project`,
`smoke_scenes`, `run_scenario` (dump_tree, spatial_report), dispatcher `help` / `inspect_scene` / `scene_batch` /
`check_project`, `api_lookup`, `probe_environment`, `import_project --audit-only`, `move_resource --dry-run`,
`godot_log_parser` on stdin. `run_tests.py` verified with `--dry-run` against CowHorror only (GUT 9.7.1 detected, 36 test
scripts); a real GUT run through the wrapper is untested here. `set_import_options`, `inspect_resource`, `resource_batch`,
`project_batch`, `bake_*`, `build_animation*` and `build_replication_config` are untested after trimming.
