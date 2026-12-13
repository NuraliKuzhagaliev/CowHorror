---
name: gd-event-bus
description: "Global signal bus (Events autoload) in Godot 4.7 - what belongs on it and what does not, typed signals, connect/disconnect rules, host vs local events in co-op, anti-patterns, and GUT tests for emission and reaction. Use when adding or changing cross-system events."
---

# Event bus (Godot 4.7)

Project: autoload `Events` carries a small set of global signals (`settings_changed`, `objective_changed`, `checkpoint_reached`, `player_died`, `doom_started`...). It is deliberately **not** for everything. Related skills: gd-scene-organization, gd-component-system, gd-multiplayer-basics, gd-gdscript-patterns, gd-hud-system.

## 1. When the bus, when a direct signal
| Situation | Use |
|---|---|
| Child tells its owner something happened | Signal on the child, parent connects |
| Parent controls child | Method call / typed export |
| Siblings in one scene | Parent wires them or an `@export` reference |
| HUD/audio/save/director reacting to gameplay events from unrelated nodes | **Bus** |
| Per-frame data (positions, stamina) | Direct reference or polling, never the bus |
| Anything that must reach other players | RPC (see section 4), not the bus |
Rule: if you would need `get_node("../../Far/Away")` or a hard-coded path, the bus (or a group) is the better fit. If both nodes live in one scene, do not use the bus.

## 2. Define it (typed, documented)
```gdscript
# autoload/events.gd   (Project Settings > Globals > Autoload, name "Events")
extends Node

## Host-decided, emitted on every peer after the network sync.
signal checkpoint_reached(checkpoint_id: StringName)
signal objective_changed(text_key: StringName)
signal player_died(peer_id: int)
signal doom_started(seconds: float)

## Local-only (this peer's UI / audio).
signal settings_changed
signal subtitle_requested(speaker: StringName, text_key: StringName, seconds: float)
```
- Type every parameter. For richer payloads pass a small `RefCounted`/`Resource` data class (not a raw `Dictionary`).
- Name signals in the past tense (`door_opened`) or as "state changed"; request-style signals (`subtitle_requested`) are fine for one-way messages to a single handler such as the HUD.
- Keep the file short. When it passes ~25 signals, split by domain into a few buses (`Events`, `UiEvents`) or move events back to the owning system.

## 3. Connect and emit
```gdscript
func _ready() -> void:
    Events.checkpoint_reached.connect(_on_checkpoint_reached)
    Events.settings_changed.connect(_apply_settings)
    _apply_settings()                      # also apply the current state once

func _exit_tree() -> void:
    if Events.checkpoint_reached.is_connected(_on_checkpoint_reached):
        Events.checkpoint_reached.disconnect(_on_checkpoint_reached)

Events.player_died.emit(peer_id)
```
- Connections to a method of a node are removed automatically when that node is freed. Lambdas and Callables not bound to an object are not: use methods, or keep the Callable and disconnect in `_exit_tree`.
- Nodes that leave and re-enter the tree (pooled, moved) must connect in `_enter_tree` and disconnect in `_exit_tree`, or guard with `is_connected`.
- Late subscribers miss past events. Signals carry no state; for "what is the current objective" the subscriber must read it from the owning service when it connects (as in `_apply_settings()` above).
- Order of handlers is connection order and should never matter; if it does, call the dependent code from one coordinator instead.
- Use `CONNECT_DEFERRED` when a handler frees nodes or changes physics state while the emitting code is still running.
- Emitting a signal with no listeners is cheap; a handler that does heavy work on a frequent event is not.

## 4. Co-op: the bus is local
A signal on an autoload exists independently in every process; it never crosses the network. Pattern for host-decided events:
```gdscript
# host only
func _doom_check() -> void:
    if _should_doom():
        _announce_doom.rpc(6.0)

@rpc("authority", "call_local", "reliable")
func _announce_doom(seconds: float) -> void:
    Events.doom_started.emit(seconds)      # runs on host AND clients (call_local)
```
- The authority RPC syncs, then each peer emits its own local signal; UI/audio code subscribes only to the bus and works the same in solo (offline peer = host).
- Never let a client emit a gameplay-decisive bus event itself; clients send requests (`rpc_id(1, ...)`), the host validates and announces.
- Do not send bus signals' payload nodes across peers; send ids.

## 5. Anti-patterns
| Anti-pattern | Why / fix |
|---|---|
| Everything on the bus | Hidden control flow, hard to debug. Keep parent-child and in-scene links direct |
| Handler re-emits the signal it received | Infinite loop; use a guard or a different event |
| Chains of events whose handlers emit more events | Untraceable; use one coordinator function with an explicit sequence |
| Bus used as a data store | It has no state; put state in a service/node and signal changes |
| Untyped or `Variant` payloads / `Dictionary` payloads | Typed signal parameters or a data class |
| Signal names or handlers connected by string (`connect("x", ...)`) | Use `Events.x.connect(callable)` for type and rename safety |
| Gameplay logic in the autoload | The bus only declares signals |
| Emitting in `_process` | Emit on change only |
| Forgetting to disconnect lambdas | Memory leaks and calls on freed nodes |

## 6. Debugging
- Quick trace in debug builds: connect a logger once, e.g. in a dev-only node loop over `Events.get_signal_list()` and connect `print`; use `Callable.bind(signal_name)` to include the name.
- Remote debugger > Monitors/Profiler show per-frame call counts; a signal showing up thousands of times per second is a design smell.
- `Object.get_signal_connection_list("signal_name")` lists connections at runtime.

## 7. Testing with GUT 9
The autoload exists in GUT runs (it is a real singleton), so test against it, and clean up connections created in tests.
```gdscript
extends GutTest

func test_checkpoint_event_is_emitted() -> void:
    watch_signals(Events)
    var cp := autofree(Checkpoint.new())            # your producer
    add_child_autofree(cp)
    cp.activate(&"cp_1")
    assert_signal_emitted_with_parameters(Events, "checkpoint_reached", [&"cp_1"])

func test_hud_reacts_to_objective() -> void:
    var hud := add_child_autofree(preload("res://ui/hud/hud.tscn").instantiate())
    Events.objective_changed.emit(&"OBJ_FIND_FUSES")
    await wait_frames(1)
    assert_eq(hud.get_objective_key(), &"OBJ_FIND_FUSES")
```
Useful GUT calls: `watch_signals`, `assert_signal_emitted`, `assert_signal_not_emitted`, `assert_signal_emit_count`, `assert_signal_emitted_with_parameters`, `await wait_for_signal(sig, max_wait)`, `await wait_seconds(t)`, `await wait_frames(n)`, `autofree`, `add_child_autofree`, `double()` / `stub()` for test doubles.
Run headless: `Godot_..._console.exe --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit` (check the project's own README for the exact command).

## 8. Checklist
- [ ] Signal is typed and documented; host-vs-local clear from the name/comment
- [ ] Subscribers connect in `_ready`/`_enter_tree`, disconnect when they can outlive the bus user
- [ ] Network-relevant events travel by RPC from the host, then emit locally
- [ ] No per-frame events, no state on the bus, no re-emit loops
- [ ] A GUT test covers emission and the key reactions
