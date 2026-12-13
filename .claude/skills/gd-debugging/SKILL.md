---
name: gd-debugging
description: "Debugging workflow for a Godot 4.7 GDScript co-op game - reproduce/isolate method, logging with peer ids, debugger and remote inspector, headless CLI checks, multi-instance multiplayer debugging, catalog of common error messages and fixes. Use when something misbehaves, errors appear, or two peers disagree."
---

# Debugging (Godot 4.7, GDScript, co-op)

## 1. Method (do not skip ahead to a fix)

1. **Reproduce** reliably: exact steps, solo or N players, host or client, debug or release export, level. Intermittent bug: log around the suspect until it fires, record the seed (`SeedService`) and frame (`Engine.get_process_frames()`).
2. **Isolate**: smallest scene/test that shows it. Disable systems one at a time (`set_process(false)`, `process_mode = Node.PROCESS_MODE_DISABLED`), or bisect commits with `git bisect`.
3. **Hypothesis** stated explicitly ("X causes Y because Z"), with a prediction that would prove it wrong.
4. **Trace** to confirm or refute: prints, breakpoints, remote inspector.
5. **Fix the cause**, smallest change; not the symptom.
6. **Verify** with the original reproduction and the full test suite.
7. **Regression test** (GUT) that fails without the fix. Two failed fixes of the same bug in a row: stop, rewrite the hypothesis, look at what you assumed but never checked.

## 2. Logging

```gdscript
print("[%s] hp=%d" % [name, health])               # general
print_rich("[color=yellow]warn[/color] ", value)    # BBCode in the Output panel
push_warning("bus '%s' missing, using Master" % bus)  # recoverable; yellow, with stack trace in debugger
push_error("save path empty")                       # programmer error; red, does NOT stop execution
printerr("...")                                      # stderr, useful in CI logs
print_debug("x = ", x)                               # print() plus file:line when a debugger is attached
```

- `print` / `print_debug` are not stripped from release exports; guard noisy logs with `OS.is_debug_build()` or a `DebugLog.verbose` flag.
- **In multiplayer always prefix the peer**: `"[%d %s] ..." % [multiplayer.get_unique_id(), "server" if multiplayer.is_server() else "client"]`. Two Output streams are unreadable otherwise. Log both the sender (`multiplayer.get_remote_sender_id()` inside an RPC) and the receiver.
- `assert(cond, "message")` is stripped in release builds; use it for programmer invariants, not for validating network or file input (use `if` + `push_warning` + return).
- `breakpoint` statement pauses the debugger and is stored in the script. Editor gutter breakpoints: F9 toggles; F10 step over, F11 step into. Locals/Members/Globals are inspectable while paused; stack frames are clickable.
- `print_tree_pretty()` (on any node) prints the live tree; `get_tree().root.print_tree_pretty()` for everything. `Node.print_orphan_nodes()` / the `OBJECT_ORPHAN_NODE_COUNT` monitor find leaked nodes (debug builds).
- Timing: `Time.get_ticks_msec()` timestamps in logs show ordering between RPCs and animations.

## 3. Editor debugger and runtime tools

- **Scene tree > Remote** while the game runs: live nodes and editable properties. Check `owner`, `process_mode`, `multiplayer_authority` (`get_multiplayer_authority()` in a watch print), `visible`, `physics_interpolation_mode`.
- **Debug menu** (editor): Visible Collision Shapes, Visible Paths, Visible Navigation (navmesh polygons), Visible Avoidance, Synchronize Scene Changes, Keep Debug Server Open, **Customize Run Instances** (run N copies, each with its own command-line arguments after `--`; read in code with `OS.get_cmdline_user_args()`, e.g. `--host` / `--join 127.0.0.1`).
- Debugger tabs: Stack Trace, Errors, Profiler, Visual Profiler, Monitors, Video RAM, Misc, and network-related tabs when multiplayer is used. In 3D the editor viewport menu has Debug Draw modes (Overdraw, Wireframe, Unshaded, Lighting, Shadow Atlas) for rendering bugs.
- Command line (Godot console exe) for headless checks, no editor click needed:

```
godot --headless --path <project> --quit                      # load project, print parse/load errors, exit
godot --headless --path <project> --check-only -s res://path/file.gd   # parse one script (needs --script)
godot --path <project> --debug-collisions --debug-navigation  # draw shapes and navmesh in a run
godot --path <project> --verbose --log-file out.log           # verbose stdout to a file
godot --headless --path <project> -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit   # GUT run
```

Unknown arguments are silently ignored: a typo in a flag produces no warning. Read the log file; the Output panel truncates.

- Script errors that appear only on one peer: run two instances with **Customize Run Instances** and watch both Debugger sessions (the debugger lets you switch session).

## 4. Debugging multiplayer

- Decide which side is wrong: what the **host** believes (authoritative state), what the **client** displays, and what was **sent**. Log all three for one event.
- Authority: `is_multiplayer_authority()` guards input and movement; remote copies must not run input code. A body that "only moves on the host" usually has authority set after `_ready` instead of in `_enter_tree`, or the `MultiplayerSynchronizer`'s `root_path` / property paths point at the wrong node.
- RPC problems: the node must exist at the **same path on both peers** when the RPC arrives (level still loading, node renamed, different spawn order) and the `@rpc` annotation (mode, sync, transfer mode, channel) and function signature must match on both sides. An RPC with `@rpc("authority")` called by a non-authority is rejected (an error is printed on the receiver). Reliable RPCs sent before the peer finished loading are the usual cause of "Node not found" spam on a joining player.
- Spawn/despawn: `MultiplayerSpawner` needs the scene registered in its spawn list and the spawn parent present on all peers; names must be unique per parent (two siblings with the same name make `add_child` rename one and break replicated paths, and in tests can crash the run).
- Desync hunting: log a hash of important state (positions rounded, door states, inventory contents) on host and client every N seconds and compare.
- Simulate bad networks locally (artificial latency/loss via a transport wrapper or an OS-level tool) before declaring a sync bug fixed; ENet on localhost hides ordering issues.
- Steam transport: check `Steam.isSteamRunning()`-style readiness and lobby state before blaming gameplay code; test direct IP/ENet to separate transport bugs from game bugs.

## 5. Common errors and causes

| Message / symptom | Likely cause | Fix |
|---|---|---|
| `Node not found: "X" (relative to "Y")` | Wrong path, renamed node, accessed before it exists, or RPC arrived before the node did | `@onready`, `get_node_or_null`, unique names `%Name`; for RPC wait for the level-ready handshake |
| `Invalid access to property or key 'x' on a base object of type 'Nil'` / `on a null instance` | Node freed, export unassigned, `get_node` returned null, value read after `await` | `is_instance_valid()` after every `await`; check exports in the Inspector |
| `Can't change this state while flushing queries` | Changing collision/physics state inside a physics callback (`body_entered`) | `set_deferred("disabled", true)` or `call_deferred` |
| `Invalid call. Nonexistent function 'f' in base 'T'` | Wrong type, script not attached, typo | Cast, `has_method()`, fix the typo; static typing catches this at parse time |
| `Signal 'x' is already connected` | Double `connect()` | `if not sig.is_connected(cb)`, or connect once in `_ready` |
| `Method expected N argument(s), but called with M` on emit | Handler signature differs from the signal | Match parameters |
| `Lambda capture at index 0 was freed` | Lambda captured a node that was freed first | Connect a method on a long-lived object instead; disconnect in `_exit_tree` |
| `Stack overflow` | Setter assigns itself; signal re-triggers its own emitter | Assign `_field`, not `field`, inside the setter; add a re-entrancy guard |
| `Out of bounds get index` | Index past `size()` | Check before access |
| `Object is locked and can't be freed` | `free()` on a node during its own signal | `queue_free()` |
| `Cannot call non-static function from static function` | Instance call inside `static func` | Pass data in |
| Untyped declaration error (project warning set to Error) | Missing `: Type` or `:=` on a Variant | Add type; Variant-returning calls need an explicit `: Type =` |
| Texture/mesh pops or streaks after teleport | Physics interpolation | Set transform, then `reset_physics_interpolation()` |
| Light or shader looks right in editor, wrong in game | SubViewport / global shader parameters / quality preset | Check Settings.apply path, run with low preset, compare |
| Works in editor, fails in export | File not exported (check export filter and `.import` remapping), `res://` read as plain files, `user://` path assumptions | Load via `load()` / `ResourceLoader`; add non-resource files to the export filter (`*.txt`, `*.json`); test an actual export early |
| Hitch on first use of an effect | Shader/pipeline compilation | See gd-optimization (warm-up) |

## 6. Process control and state checks

- Pause a bug mid-run: `get_tree().paused = true` or the debugger's Break; then inspect via Remote.
- Freeze AI for inspection: `process_mode = PROCESS_MODE_DISABLED` on the monster; draw its state with a `Label3D` visible in debug builds only.
- Visualise invisible logic: spheres/lines for hearing radius, sight cone, navmesh path (`ImmediateMesh` or small meshes toggled by an F3 overlay), noise events, hiding-spot volumes.
- Replay determinism: log the seed and inputs; fixed `randomize()` replaced by `seed(x)` in debug runs.

## Checklist

- [ ] Bug reproduced with steps, peer role, build type.
- [ ] Logs prefixed with peer id and role.
- [ ] Hypothesis written, then tested with a trace.
- [ ] Fix addresses the root cause; the original repro passes; GUT run is green; Output panel has 0 errors/warnings.
- [ ] Regression test added.
