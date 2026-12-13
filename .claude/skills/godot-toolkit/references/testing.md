# Unit Testing Godot Game Logic

Godot has no built-in project test runner. CowHorror uses GUT (`addons/gut`, version 9.7.1 in the
project's plugin.cfg) with suites in `res://tests`. This skill adds a wrapper, `scripts/test/run_tests.py`, that
detects the framework, refuses an empty suite, and returns JSON plus an exit code.

## Run the GUT suite

Direct (the command in CowHorror's README; `-gexit` quits when done):

```bash
"$GODOT_BIN" --headless --path /d/CowHorror -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Narrow it with options defined in `addons/gut/cli/gut_cli.gd`:

- `-gselect=test_stamina` runs scripts whose filename contains the text.
- `-gunit_test_name=sprint` runs only tests whose name contains the text.
- `-gtest=res://tests/test_stamina.gd` runs the listed script paths.
- `-glog=1` lowers verbosity (0-3), `-ginclude_subdirs` recurses, `-gjunit_xml_file=PATH` writes JUnit XML.

Through the wrapper (auto-detects GUT from `addons/gut/gut_cmdln.gd`, passes `-gdir`, `-ginclude_subdirs`, `-gexit`):

```bash
python -I scripts/test/run_tests.py /d/CowHorror --framework gut --tests-dir tests --pretty
python -I scripts/test/run_tests.py /d/CowHorror --dry-run --pretty    # shows detection and the exact command, runs nothing
```

- Result JSON: `ok`, `status`, `returncode`, `test_script_count`, `command`, `output_tail`.
- GUT exit code 0 is a pass, anything else a failure. A suite directory with no test scripts is an error unless
  `--allow-empty`, because runners exit 0 when they collect nothing.
- `--timeout SECONDS` (default 600) bounds the whole run; `--junit-xml ABS_PATH` is forwarded to GUT.
- GdUnit4 is detected too (`addons/gdUnit4/bin/GdUnitCmdTool.gd`); CowHorror does not use it.

## Rules that matter

1. A fresh clone needs one import pass before the first headless run: `"$GODOT_BIN" --headless --path PROJECT --import`.
   Run it again after adding any script with `class_name`, or other scripts fail with `Identifier "Foo" not declared`
   (the global class cache is `.godot/global_script_class_cache.cfg`).
2. Read `output_tail` even when `ok` is true. How GUT 9.7.1 reports a test script that fails to parse: untested here.
3. Write the failing test first, make it pass, then run the whole suite. Test behaviour through public methods and
   signals, not private fields.
4. For behaviour that needs a camera, light or real input events, use a scenario (`run_scenario.py`,
   `references/automation_api.md`) instead of a unit test.

## Bundled fallback framework (`mini`)

`run_tests.py` also contains a zero-install runner (`scripts/test/mini_test_runner.gd`, base class
`templates/tests/test_case.gd`, example `templates/tests/test_example.gd`) for projects with no test addon.
Do not use it in CowHorror: `--init-mini` would copy `test_case.gd` and `test_example.gd` into `res://tests`.
Detection order is GUT, then GdUnit4, then mini (a script extending `res://tests/test_case.gd`), else "none".
Its `--select`, `--test-timeout`, `--strict` and `--log-file` flags apply to mini only. The base class provides
`assert_eq`, `watch_signals`, `add_scene`, `wait_physics_frames` and `press_action`; see its header for the rest.
