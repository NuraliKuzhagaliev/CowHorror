---
name: gd-code-review
description: "Review checklist for GDScript in a Godot 4.7 first-person co-op horror project - typing, lifecycle, signals, physics interpolation, RPC trust and authority, saves, performance, leaks. Use when reviewing a diff, a stage, or a script before merge."
---

# Code review (GDScript, Godot 4.7, host-authoritative co-op)

Review the diff, not the whole repo. For each finding give file:line, what breaks (concretely), and a fix. Rank: **Blocker** (crash, desync, exploit, data loss), **Should fix**, **Nit**. Run the code and the tests before claiming a finding; "looks wrong" without a reproduction or a clear reading of the engine contract is a question, not a finding. A finding needs evidence; absence of findings in a section is a valid result.

## 1. Correctness and typing

- Every variable, parameter, return and `@export` typed (project warning "untyped declaration" is an Error). `:=` only when the right side is a typed expression; Variant-returning calls (`get_node`, dictionary access, `call`) need an explicit type and often a cast: `var n: Door = get_node("Door") as Door`.
- `@onready` nodes exist in `_ready`; no `get_node` chains (`get_parent().get_parent()`); prefer `%UniqueName` or exported node references; no paths into other scenes' internals.
- Signals declared before variables; names in past tense (`door_opened`); typed parameters; connect once (`_ready`), disconnect or auto-free with the node; no per-frame connect.
- After every `await`: the node or its target may have been freed or the scene changed. `is_instance_valid()` / `is_inside_tree()` before use. A coroutine resumed on a freed instance raises an error; do must-run work before `queue_free()`.
- `queue_free()` not `free()` for nodes in the tree. No `await` inside `_process`/`_physics_process` bodies (re-entrancy).
- Integer division (`5 / 2 == 2`) in GDScript with ints; float equality with `==`; `randi() % 0`; `Array.pick_random()` on an empty array; dictionary `d["k"]` on a missing key (error) vs `d.get("k", default)`.
- `match` without a default branch for enums that may grow. Magic numbers belong in named constants or `Resource` data.
- Duplicate node names under one parent (auto-renamed, breaks paths and RPCs; crashes tests).
- Autoload order and use: autoloads must not depend on scene nodes; no new autoload without a reason (global mutable state).

## 2. Networking (the highest-risk area)

- **Authority**: who owns each node? Player bodies: the owning peer (`set_multiplayer_authority(id)` in `_enter_tree`, before children `_ready`). Monsters, items, doors, puzzles: host. Input and movement code runs behind `is_multiplayer_authority()`; remote copies only interpolate.
- **Trust**: every `@rpc("any_peer")` function is an attack surface (a friend with a modified client, or just a bug). Check inside it: `multiplayer.get_remote_sender_id()` is the caller you expect (never trust an id passed as an argument); the sender is alive, in range (distance and line of sight for interactions), off cooldown; arguments are valid (indexes in range, finite floats, ids in an allow-list, strings capped); the action is legal in the current game state. Clients request, the host decides and then replicates.
- `@rpc` parameters: `"authority"` vs `"any_peer"`, `"call_local"` when the caller must run it too, `"reliable"` for events (door opened, item taken, death) and `"unreliable"`/`"unreliable_ordered"` for high-rate poses; a channel per kind if ordering matters. The same signature and annotation must exist on every peer's script at the same node path.
- Reliable RPC spam (per frame) floods the channel; unreliable for state that is overwritten next tick.
- Host-only logic guarded by `multiplayer.is_server()`; avoid logic that behaves differently when offline (solo = host alone with `OfflineMultiplayerPeer`, same code path).
- No `Object`/`Callable` arguments across the wire; object decoding must stay disabled.
- Peer ids are not stable across sessions: do not store them in saves; key by character.
- Join/leave: handle `peer_disconnected` (free that player's nodes, release held items, authority of items they owned, vehicle seats, hiding spots, doom recheck) and late/refused joins.
- Replication of derived state: if the host changes something on a node (door angle, item parent), clients must receive the change through spawner/synchronizer/RPC, not only host-side.
- A state variable that the host mutates and clients read must have a single writer.

## 3. Physics and the scene tree

- Movement and physics queries in `_physics_process`; camera-only effects in `_process`. Do not set the transform of an interpolated body outside the physics tick except on teleport, then call `reset_physics_interpolation()`.
- `CharacterBody3D`: `velocity` and `move_and_slide()`; no direct `global_position +=` for normal movement. Physics callbacks that change collision state use `set_deferred`. Moving bodies do not use `ConcavePolygonShape3D`.
- Collision layers/masks use named layers; no hard-coded bit numbers without comments or constants.
- Ray/shape queries use `PhysicsRayQueryParameters3D` with `exclude` for the caster; results checked for empty dictionary.
- Reparenting (picking up an item): `reparent(new_parent, true)` keeps the global transform; check authority and physics state (`freeze`) and interpolation after.

## 4. State, saves, data

- Everything that changes during play and must persist is in group `stateful` with `get_state()`/`set_state()`; `set_state` tolerates missing/wrong-typed keys. Loaded data is validated (types, ranges, finite, paths allow-listed). No `.tres`/`.res` loaded from `user://`. See gd-save-load.
- Tunable numbers in `Resource` data (`.tres` under `res://`), not literals scattered in scripts, unless truly local.
- No secrets, tokens or personal paths in the repo; no `steam_appid.txt` in release builds.

## 5. Performance and leaks

- No `get_node`, `get_nodes_in_group`, `load`, string formatting, new arrays/dicts in per-frame code; AI sight checks staggered; `set_process(false)` when idle.
- `Tween`s created with `create_tween()` on the owner node (dies with it); kill the previous tween before starting a conflicting one.
- Spawned effects are freed or pooled; timers are one-shot and owned by a node that outlives them (or `create_timer` with care); no growth in `OBJECT_NODE_COUNT` after level switches.
- Per-frame signals to many listeners; shader/material created per instance; many shadow-casting lights (see gd-optimization).

## 6. Input, UI, audio

- Input via actions (`Input.get_vector`, `event.is_action_pressed`), no raw keycodes; `_unhandled_input` for gameplay so UI can consume events first; mouse mode restored when menus open; gamepad parity.
- UI strings go through `tr()` / translation keys, not literals (EN + RU); subtitles and accessibility settings respected; focus/keyboard navigation in menus.
- Audio: buses via names, volumes via `linear_to_db`; 3D sounds use `AudioStreamPlayer3D`; `max_distance` and attenuation set; no sound spam without cooldown (noise events also feed monsters, so they are gameplay).

## 7. Style and maintainability

- Naming: `snake_case` functions/variables, `PascalCase` classes, `SCREAMING_SNAKE_CASE` constants, `_private` prefix, past-tense signals. Order: `class_name`, `extends`, doc comment, signals, enums, constants, `@export`, public vars, private vars, `@onready`, `_init`/`_ready`/`_process`, public methods, private methods.
- Small functions; early returns; one responsibility per script; composition (child components) over deep inheritance.
- Comments explain why, not what; no dead code, no stray `print`, no leftover `breakpoint`, no TODO in player-facing flows (list unavoidable stubs).
- Tests added or updated for logic changes (gd-testing); run the full suite.
- Formatter/linter if present (gdtoolkit `gdformat` / `gdlint`) passes; do not install tools without asking.

## 8. Output template

```
## Review: <area or diff>
Verified by: <tests run, game run, what was actually exercised>

### Blockers
- path/file.gd:LINE - what breaks, when - fix

### Should fix
- ...

### Nits
- ...

### Not checked
- <e.g. two-instance run, real Steam, controller>
```
