---
name: gd-testing
description: "Writing and running GUT 9 tests in Godot 4.7 GDScript - what to test in a co-op horror game, structure, doubles and fakes, signals, async waits, CLI runs. Use when adding tests, fixing flaky tests or running the suite headlessly."
---

# Testing with GUT 9 (Godot 4.7, GDScript only)

The project uses GUT 9.x in `addons/gut`, tests in `tests/` named `test_*.gd`, `extends GutTest`. No gdUnit4, no C#.

## 1. What to test

Worth a test: pure logic and data rules; state machines (monster states, hide/escape, doom rule); save/load round trips and validation (wrong types, NaN, missing keys, version migration); network-independent rules that the host decides (who may open a door, item pickup limits, difficulty tables, target scoring); noise/hearing maths; seeds (same seed = same codes); navigation (a path exists / does not exist through a given doorway); input action map contents.

Not worth it: engine behaviour (`add_child` works), pixel output, tuning numbers that change weekly, pure getters. Test visuals and feel by running the game (screenshots, playtest), not by unit tests.

Design for tests: keep rules in `RefCounted` / `Resource` classes or static functions with no scene dependencies; keep scene scripts thin; pass dependencies in (see gd-dependency-injection) so a test can use a fake; for host/client logic expose the decision as a plain function (`can_open(player, door) -> bool`) and test it without any RPC.

## 2. Test file shape

```gdscript
extends GutTest

var _inv: Inventory

func before_each() -> void:
	_inv = autofree(Inventory.new())          # RefCounted/Object: freed after the test

func test_add_item_fills_first_free_slot() -> void:
	var ok: bool = _inv.add(&"flashlight")
	assert_true(ok)
	assert_eq(_inv.slot(0), &"flashlight")

func test_add_item_fails_when_full() -> void:
	for i: int in 4:
		_inv.add(&"bottle")
	assert_false(_inv.add(&"key"), "fifth item must be refused")
```

- Lifecycle: `before_all`, `before_each`, test, `after_each`, `after_all`.
- Nodes: `var n: Node3D = add_child_autofree(Node3D.new())` adds to the tree and frees after the test. Non-nodes: `autofree(obj)`. `autoqfree` queues the free. Never call `free()` / `queue_free()` yourself in a test.
- Instantiate scenes with `add_child_autofree(preload("res://...").instantiate())`; then `await wait_process_frames(1)` if `_ready` logic uses deferred calls.
- **Unique sibling names**: two nodes with the same name under one parent can crash a test run (renaming/path clashes). Give test nodes distinct names.
- Typed project: warnings like untyped declarations are errors in this project, tests included. Annotate every test helper. For parameterised tests write `func test_x(params: Array = use_parameters([[1, 2], [3, 4]])) -> void:`; if the analyzer rejects it, add `@warning_ignore("untyped_declaration")`.
- Name tests after behaviour: `test_hidden_player_is_not_seen`, not `test_1`.
- One behaviour per test; use `assert_*` messages for non-obvious checks.
- Seed randomness: `seed(12345)` at the top of tests that use `randf()`, or inject a `RandomNumberGenerator` with `seed` set.

## 3. Assertions (GUT 9)

`assert_eq`, `assert_ne`, `assert_true`, `assert_false`, `assert_null`, `assert_not_null`, `assert_gt`, `assert_lt`, `assert_gte`, `assert_lte`, `assert_between(got, low, high)`, `assert_almost_eq(got, expected, error_interval)` (floats and vectors), `assert_has`, `assert_does_not_have`, `assert_string_contains`, `assert_string_starts_with`, `assert_is(obj, Class)`, `assert_typeof(obj, TYPE_X)`, `assert_freed(obj, title)`, `assert_property(obj, "name", default, new_value)`.

Use `assert_almost_eq` for any float/Vector3 result. `pending("reason")` marks an unfinished test; `pass_test("...")` / `fail_test("...")` for manual outcomes.

## 4. Signals, async, physics

```gdscript
func test_door_emits_opened() -> void:
	var door: Door = add_child_autofree(preload("res://game/world/door.tscn").instantiate())
	watch_signals(door)                       # BEFORE the action
	door.request_open()
	assert_signal_emitted(door, "opened")
	assert_signal_emitted_with_parameters(door, "opened", [true])
	assert_eq(get_signal_emit_count(door, "opened"), 1)
	assert_signal_not_emitted(door, "locked_message")
```

Waiting inside a test (the test function then `await`s; its return type stays `-> void`):

- `await wait_seconds(0.5)`, `await wait_physics_frames(n)`, `await wait_process_frames(n)`. `wait_frames` and `assert_call_count` are deprecated in the current GUT; use `wait_physics_frames` / `wait_process_frames` and `assert_called_count`.
- `await wait_for_signal(node.finished, 2.0)` waits for a signal with a timeout (then assert it did not time out: `assert_true(...)` on the state).
- `await wait_until(func() -> bool: return monster.state == Monster.State.CHASE, 3.0)`, `wait_while(...)` for conditions.
- Physics tests (character, vehicle, nav): bodies only move in physics ticks, so `await wait_physics_frames(...)`. A headless run has no rendering but physics and navigation still run.
- Navigation: map synchronisation needs a physics frame after baking before `NavigationServer3D.map_get_path()` is valid.
- Never use `OS.delay_msec` or real-time sleeps; use the wait helpers with explicit timeouts.

## 5. Doubles and fakes

GUT: `var d = double(Monster).new()` (all methods stubbed to return null), `partial_double(Class)` keeps real behaviour, `stub(d, "method").to_return(x)`, `assert_called(d, "method")`, `assert_called(d, "method", [args])`, `assert_not_called(d, "method")`, `assert_called_count(d, "method", n)`. Doubles are generated scripts and are untyped: with untyped-declaration set to Error you may need `@warning_ignore` on those lines.

Prefer a hand-written fake when the collaborator is small and typed:

```gdscript
class FakeNoiseSource:
	extends RefCounted
	var emitted: Array[Vector3] = []
	func emit(pos: Vector3, _radius: float) -> void:
		emitted.append(pos)
```

Fakes survive refactors better than stubs and keep static typing intact. For network code use `OfflineMultiplayerPeer` (the default offline peer: `multiplayer.is_server()` is true, unique id 1) so host-side logic runs in a test without sockets; never open a real ENet/Steam connection in unit tests. Multi-peer behaviour is verified by a manual two-instance run (see gd-debugging), recorded in the stage report.

## 6. Running

```
godot --headless --path <project> -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
godot --headless --path <project> -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_door.gd -gexit
godot --headless --path <project> -s addons/gut/gut_cmdln.gd -gselect=door -gunit_test_name=opens -gexit
```

- Use the Godot console executable on Windows so output reaches the terminal. `-gexit` is needed or the process stays open; exit code 0 = all passed, 1 = failures (pending tests do not affect it).
- Other flags: `-glog=0..3`, `-gprefix`, `-gsuffix`, `-gconfig=res://.gutconfig.json` (default), `-gjunit_xml_file=<file>`, `-gdisable_colors`, `-gexit_on_success`.
- Unknown flags are rejected; a typo in `-g...` exits before tests run.
- After a run: Output must show 0 errors and 0 warnings from the project's own code; a passing suite with script errors in the log is not a pass. Re-run the whole suite before commit, not only the new test.
- The same suite runs in the editor via the GUT panel (the plugin tab is named "Модули" / Plugins in Russian editor). Import the project once (`godot --headless --path <project> --import`) after adding new assets or classes, or `class_name` types will not resolve in a fresh CLI run.

## 7. Test hygiene

- No shared mutable state between tests: autoloads (`Net`, `Settings`, `SeedService`) keep state across tests in one run. Reset them in `before_each` / `after_each` or avoid touching them; tests that write `user://` files must use a temp path and delete it.
- A flaky test is a bug: find the missing wait or the shared state; do not add retries or long sleeps.
- When a bug is fixed, the regression test goes in the same commit; confirm it fails without the fix.
- Keep tests fast (whole suite in seconds); put slow scene or navmesh tests in their own files so they can be selected with `-gselect`.

## Checklist

- [ ] Test file `tests/test_*.gd`, `extends GutTest`, all functions typed.
- [ ] Nodes via `add_child_autofree`; objects via `autofree`; no manual frees.
- [ ] `watch_signals` before the action; floats with `assert_almost_eq`.
- [ ] Waits use `wait_physics_frames` / `wait_for_signal` with timeouts.
- [ ] Autoload state reset; temp files cleaned.
- [ ] Full suite green headless; no errors/warnings in the log.
