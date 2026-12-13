---
name: gd-gdscript-advanced
description: "Advanced GDScript 4.7 for shipping code - hot-path performance idioms, await/coroutine traps, safe dynamic calls and RPC allowlists, Callable and signal lifetime, static vars, shared-resource and packed-array gotchas, and profiling. Use after the basics (gd-gdscript-patterns) when optimising or debugging subtle script behaviour."
---

# Advanced GDScript (Godot 4.7)

Assumes gd-gdscript-patterns. Related: gd-physics-system, gd-ai-navigation, gd-event-bus, gd-resource-pattern.

## 1. Hot-path performance
Measure first (Debugger > Profiler, Monitors, or `Time.get_ticks_usec()` around a block). GDScript is interpreted; the cost is mostly per-call and per-allocation.
- Cache lookups: `@onready` for nodes, never `$Path/To/Node` or `get_node()` inside `_process`. Cache `get_tree().get_nodes_in_group()` results and refresh on `child_entered_tree`/signals instead of calling it every frame.
- Skip work when idle: `set_process(false)` / `set_physics_process(false)` for objects far away or asleep (monsters outside the player zone, doors that are not moving), re-enable on events. `process_mode = Node.PROCESS_MODE_DISABLED` for whole subtrees of inactive levels.
- Distance checks: `a.distance_squared_to(b) < r * r`, no `sqrt`. Compare with `is_equal_approx` / `is_zero_approx` for floats.
- Avoid per-frame allocations: reuse arrays (`clear()`), reuse `PhysicsRayQueryParameters3D` objects, avoid string formatting and `print` in `_process`.
- Packed arrays (`PackedVector3Array`, `PackedFloat32Array`, ...) for big buffers; `resize()` once, then index. They are value-like: `var b := a` copies lazily; modifying through a function parameter does not change the caller's array in GDScript (pass the object holding it, or return it).
- Vectors: `Vector3i` / `Vector2i` for grid cells and as `Dictionary` keys (exact, hashable). Convert to float at the boundary.
- Typed code is faster: typed locals/arrays let the VM use optimised opcodes; this is another reason the project makes untyped declarations an error.
- Many identical updates (30 herd cows, 100 lamps): one manager node with one `_physics_process` looping a typed array beats 100 scripts each with its own `_process`.
- `call_deferred()` / `Callable.call_deferred()` run at end of frame; `set_deferred("monitoring", false)` is the safe way to change collision state inside physics callbacks.
- Strings: `StringName` (`&"jump"`) for repeated keys; build text with `"%s" % x` or `PackedStringArray.join`, not `+=` in loops.
- Threads: `WorkerThreadPool.add_task(callable)` / `add_group_task` for CPU-heavy pure computation (no scene-tree access from threads; hand results back with `call_deferred`).

## 2. await and coroutine traps
1. **`await` inside `_ready`** makes `_ready` return at the first await; the parent's `_ready` proceeds and the node's `ready` signal fires before your setup is done. Finish everything others read before the first `await`, or expose an `initialized` flag + signal (check the flag before awaiting the signal).
2. **Signal that never fires** suspends the coroutine forever (no error). Check preconditions before awaiting; race against a timer by funnelling both into one signal you own. There is no built-in `Signal.any()`.
```gdscript
signal _wait_done(ok: bool)

func wait_for_open(door: Door, timeout_sec: float) -> bool:
    var on_open := func() -> void: _wait_done.emit(true)
    var on_timeout := func() -> void: _wait_done.emit(false)
    door.opened.connect(on_open, CONNECT_ONE_SHOT)
    get_tree().create_timer(timeout_sec).timeout.connect(on_timeout, CONNECT_ONE_SHOT)
    var ok: bool = await _wait_done
    if is_instance_valid(door) and door.opened.is_connected(on_open):
        door.opened.disconnect(on_open)
    return ok
```
(The lambdas emit a signal because captured locals are copies; one wait per node at a time, and a late timer from an earlier wait can still emit, so gate with a counter if overlap is possible.)
3. **Freed objects**: if the node running the coroutine is freed, the coroutine is dropped silently (cleanup after the await never runs). If something it references is freed, using it after resume errors with "previously freed instance". Re-check with `is_instance_valid()` after every await.
- `MISSING_AWAIT` warning flags a coroutine called without `await`; keep it enabled.
- Multiplayer: never `await` in an RPC receiver and then touch state that may have changed (level switched, player left); re-validate peers/nodes after the await.

## 3. Dynamic calls and security
`call`, `callv`, `set`, `get`, `has_method`, `call_deferred("name")` and `Callable(obj, "name")` are powerful and dangerous with untrusted names.
- Data from save files, network, mods or the console must never choose the method/property name directly (`obj.call("free")` deletes the object). Use an allowlist or a dictionary of known Callables:
```gdscript
const COMMANDS: Dictionary[StringName, Callable] = {}   # fill in _ready: &"kill": _cmd_kill, ...
func run_command(cmd: StringName, args: Array) -> void:
    if COMMANDS.has(cmd):
        COMMANDS[cmd].callv(args)
```
- In Godot multiplayer only methods annotated `@rpc` can be invoked remotely, but the *arguments* are fully attacker-controlled: validate `get_remote_sender_id()`, ranges, NodePaths and enum values in every receiver (host-authoritative game: clients only send requests, the host validates). Do not pass `Object`s: use IDs/paths.
- Debug-only commands (`kill`, `doom`) must be guarded with `OS.is_debug_build()` so a release build cannot execute them even if someone sends the RPC.

## 4. Signals vs Callables
- Signals: one-to-many, decoupled events (`died`, `interacted`); connections are cleaned when either end is freed (for method callables). Callables: strategy injection, predicates, sort functions, `tween_method`.
- A lambda that does not use `self` belongs to the script, not the node, so freeing the node does not disconnect it. Keep `Callable`s in variables and disconnect in `_exit_tree`, or use methods.
- Emitting a signal with no connections is cheap; connecting in `_process` every frame is a leak.
- `Signal.connect()` returns an `Error`; connecting the same callable twice returns `ERR_INVALID_PARAMETER` and logs.

## 5. State and lifetime gotchas
- **Static vars** live as long as the script stays loaded, not per scene: reloading a scene or the level does not reset `static var`s. Reset them explicitly in a `reset()` called from your level loader, or use an autoload/node. Test runs (GUT) share them across tests too: reset in `before_each`.
- **Shared Resources**: an `@export var data: ItemData` pointing at one `.tres` is shared by every user in the whole game. Mutating it mutates all (and persists in the editor). Make runtime state live in a separate object, or call `data.duplicate()` (add `true` for subresources: `duplicate(true)`). Never write runtime state into a loaded `.tres`; resources loaded from disk are cached.
- **`@onready` ordering**: set after `_init`, before `_ready`; children's `_ready` runs before the parent's.
- **Packed array property setters (4.7)**: `obj.packed_prop[i] = x` no longer calls the setter. Modify a copy and reassign the whole array (`var p := points; p[0] = v; points = p`). The `CONFUSABLE_TEMPORARY_MODIFICATION` warning flags writes to temporaries.
- **Captured variables**: lambdas capture locals by value (`CONFUSABLE_CAPTURE_REASSIGNMENT` warns when reassigning); share state through a member, `Array` or `Dictionary`.
- **Setter + `_init`**: initial values assigned in declarations do not call property setters.
- **Autoload order** is project-settings order; an autoload may use earlier ones in `_ready`, not later ones.
- **`class_name` + autoload**: the autoload name and global class name must differ.
- **`queue_free` is deferred** (end of frame): the node is still in the tree and in groups until then; call `remove_from_group` or set a `_dead` flag when a monster must stop being targeted immediately. `free()` is immediate and dangerous inside signal callbacks.
- Reload: `get_tree().reload_current_scene()`; for the project's `LevelSpawner` use its own swap.

## 6. @tool (editor scripts)
Rarely needed here (levels are built by script at runtime). If used: `@tool` scripts run in the editor too, so guard gameplay with `Engine.is_editor_hint()`; setters of exports run before the node is in the tree (`is_inside_tree()` guard before `get_tree()`); do not `queue_free` or save scene resources from `_ready` in the editor; `@export_tool_button("Bake") var bake := _bake` adds an editor button (4.4+). Headless runs (`--headless -s script.gd`) do not render.

## 7. Profiling checklist
| Symptom | Likely cause | Fix |
|---|---|---|
| `get_node` in the profile | `$Path` in `_process` | `@onready` |
| Many `emit` calls | Per-frame signals for position/state | Poll, or throttle to 10 Hz, or emit on change only |
| Time in `move_and_slide` | Many bodies updating | Disable far ones, replace with cheap Area/ray checks |
| Allocation spikes | Temporary arrays, strings, queries in loops | Reuse buffers; pool objects |
| Frame stutter on spawn | Loading `load()` on demand | `preload` or `ResourceLoader.load_threaded_request` early (see gd-scene-organization) |
| Physics tick > 16 ms | Too many raycasts per tick | Stagger AI senses across frames (each monster senses every N ticks) |
