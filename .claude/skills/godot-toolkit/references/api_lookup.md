# API Lookup

Read this reference before calling an engine method you have not just read.
`scripts/docs/api_lookup.py` answers "does `CharacterBody3D.move_and_slide`
exist, what does it take, what does it return, and which class declares
`position`?" from the installed engine (`godot --doctool`), not from memory.
A signature that came out of it is the signature 4.7 has; a signature from
memory is a guess that costs a failed run to disprove. (The upstream skill also
had a `run_gdscript` op that runs arbitrary code in the project; it was removed
here because it is not confined to the project.)

## api_lookup.py

### Where the data comes from

`godot --headless --doctool <dir>` makes the engine dump its own class reference
as XML — 1076 classes in about half a second, including the Variant types
(`String`, `Array`, `Vector2`, `Callable`, the packed arrays), `@GlobalScope`
(every global function, `KEY_*`, `MOUSE_BUTTON_*`, `TYPE_*`), `@GDScript`
(`preload`, `assert`, `range`, the annotations), and every `theme_item`.

The dump carries **full signatures and no prose**: parameter names, types and
defaults, return types, qualifiers, property defaults, enum values. It is an
existence-and-shape check, not the manual.

### Invocation

```bash
python3 /absolute/path/to/godot/scripts/docs/api_lookup.py CharacterBody2D.move_and_slide
```

The first call builds the cache (~0.6 s); every call after that is ~0.08 s.

### Queries

Positional arguments; as many as you like in one call.

```bash
# a class card: chain, own members, one line per ancestor
python3 /absolute/path/to/godot/scripts/docs/api_lookup.py Timer
```

```
Timer < Node < Object
properties (7)
  autostart: bool = false
  ignore_time_scale: bool = false
  one_shot: bool = false
  paused: bool
  process_callback: Timer.TimerProcessCallback = 1 (TIMER_PROCESS_IDLE)
  time_left: float
  wait_time: float = 1.0
methods (3)
  is_stopped() -> bool [const]
  start(time_sec: float = -1) -> void
  stop() -> void
signals (1)
  timeout()
enums (1)
  TimerProcessCallback: TIMER_PROCESS_PHYSICS = 0, TIMER_PROCESS_IDLE = 1
inherited (add --inherited to expand, or look one member up directly):
  Node                   14 properties, 106 methods, 11 signals, 7 enums, 49 constants api_lookup.py Node
  Object                 62 methods, 2 signals, 1 enum, 3 constants     api_lookup.py Object
```

`Class.member` resolves **through the inheritance chain** and says who declares it:

```bash
python3 /absolute/path/to/godot/scripts/docs/api_lookup.py CharacterBody2D.position
```

```
Node2D.position  (property)
  position: Vector2 = Vector2(0, 0)
  inherited: CharacterBody2D < PhysicsBody2D < CollisionObject2D < Node2D
  setter set_position / getter get_position
```

A signal also prints the two lines you are about to write:

```bash
python3 /absolute/path/to/godot/scripts/docs/api_lookup.py Area2D.body_entered
```

```
Area2D.body_entered  (signal)
  body_entered(body: Node2D)
  connect: node.body_entered.connect(_on_body_entered)
  handler: func _on_body_entered(body: Node2D) -> void:
```

Other query shapes, all of which work:

| Query | Resolves to |
| --- | --- |
| `String.begins_with`, `Array.map`, `Vector2.slide` | Variant-type members |
| `lerp`, `preload`, `is_instance_valid` | `@GlobalScope` / `@GDScript` functions |
| `KEY_SPACE`, `MOUSE_BUTTON_LEFT`, `TYPE_VECTOR2` | `@GlobalScope` constants, with their enum |
| `Control.SIZE_EXPAND_FILL` | the constant plus every other value of `SizeFlags` |
| `Control.SizeFlags` | the whole enum, in full |
| `Node2D.move_local_x()` | trailing `()` is stripped |
| `Button --kind theme_items` | just the theme items |

`--kind` takes a comma-separated list of `methods`, `properties` (alias
`members`), `signals`, `constants`, `enums`, `theme_items`, `operators`,
`constructors`, `annotations`. `--inherited` expands every ancestor inline
instead of summarising it.

### Search

```bash
python3 /absolute/path/to/godot/scripts/docs/api_lookup.py --search move_and --limit 6
```

```
4 matches for 'move_and':
  methods      CharacterBody2D.move_and_slide() -> bool
  methods      CharacterBody3D.move_and_slide() -> bool
  methods      PhysicsBody2D.move_and_collide(motion: Vector2, test_only: bool = false, safe_margin: float = 0.08, recovery_as_collision: bool = false) -> KinematicCollision2D
  methods      PhysicsBody3D.move_and_collide(motion: Vector3, test_only: bool = false, safe_margin: float = 0.001, recovery_as_collision: bool = false, max_collisions: int = 1) -> KinematicCollision3D
```

Ranking is exact > whole word > prefix > substring, then shortest name.
`--limit` defaults to 25.

### Wrong names fail loudly

A name that does not exist is exit `1`, never an empty result. When the name is
a Godot 3 name, the 4.x replacement is the answer (the rename table is shared
with `scripts/debug/lint_project.py`):

<!-- replay: fails -->
```bash
python3 /absolute/path/to/godot/scripts/docs/api_lookup.py KinematicBody2D
```

```text
KinematicBody2D: no such class in Godot 4.7.stable.official.5b4e0cb0f.
  `KinematicBody2D` is a Godot 3 name. In Godot 4.x use `CharacterBody2D`.
  run: api_lookup.py CharacterBody2D
```

A misspelling gets the nearest real names (`CharcterBody2D` → `CharacterBody2D,
CharacterBody3D`), and an unknown member lists the nearest members **on that
class's chain** (`Vector2.lenght` → `length`). Queries that did resolve still
print on stdout; the failures go to stderr and set the exit code.

### Project classes

Given a script in the project that declares a `class_name`:

```bash
cat > /absolute/path/to/project/scripts/pickup.gd <<'GDSCRIPT'
class_name Pickup
extends Area2D

## A coin the player walks into.
@export var value: int = 10

signal collected(by: Node2D)


func collect(by: Node2D) -> void:
	collected.emit(by)
	queue_free()
GDSCRIPT
```

```bash
python3 /absolute/path/to/godot/scripts/docs/api_lookup.py --project /absolute/path/to/project Pickup Pickup.monitoring
```

```text
Pickup < Area2D < CollisionObject2D < Node2D < CanvasItem < Node < Object   [project class_name]
properties (1)
  value: int = 10
methods (1)
  collect(by: Node2D) -> void
signals (1)
  collected(by: Node2D)
inherited (add --inherited to expand, or look one member up directly):
  Area2D                 15 properties, 6 methods, 8 signals, 1 enum    api_lookup.py Area2D
  ...

Area2D.monitoring  (property)
  monitoring: bool = true
  inherited: Pickup < Area2D
  setter set_monitoring / getter is_monitoring
```

`--project` runs `--doctool … --gdscript-docs res://` over the project, so every
script that compiles joins the table with its exported properties, signals,
methods and `##` doc comments, and inherits the engine chain (so
`Pickup.monitoring` resolves to `Area2D.monitoring`). Project docs are
regenerated on every call — they change far more often than the engine does.

A script **without** `class_name` is indexed under its path and answers to
`res://scripts/player.gd`, `scripts/player.gd` or `player.gd`, with
`res://scripts/player.gd.jump` for one of its functions:

```
res://scripts/player.gd < CharacterBody2D < PhysicsBody2D < CollisionObject2D < Node2D < CanvasItem < Node < Object   [project script]
properties (5)
  move_speed: float = 120.0
  ...
```

`--project DIR --search .gd` lists every script the project has, one line each,
with the class each one extends.

If some scripts do not compile, the ones that do are still indexed and a note
naming the parse errors goes to stderr. A `class_name` that another script
refers to may need `godot --headless --path <project> --import` once before it
is visible (the global class cache is what makes `class_name` resolvable).

### Cache, engine selection, exit codes

- Cache: `$GODOT_SKILL_CACHE/api/<version>/` else `<system temp>/godot-skill-api-cache/api/<version>/`,
  holding `xml/` and `index.json`. `--cache-dir DIR` overrides the base.
- Keyed by the engine's own version string, so two installed Godot versions
  never share an answer. `--refresh` rebuilds.
- A read-only cache directory is read, not rebuilt; when a rebuild is needed and
  the directory cannot be written, it falls back to the system temp directory
  and says so on stderr.
- `--godot BIN` (else `$GODOT_BIN`, else `godot`). A binary you *named* that
  cannot be run is exit `2`. With no binary at all and a populated cache, the
  cached version answers with a note on stderr; with no binary and no cache it
  is exit `2` with the fix.
- Exit codes: `0` everything found, `1` something was not found, `2` usage error
  or the engine could not be run.
- `--json` prints one document `{ok, godot_version, counts, notes, results[]}`;
  `--pretty` indents it.

### Limits

- **No descriptions.** `--doctool` emits empty `<description>` elements. This
  tool answers "what is the exact signature", not "what does it do".
- **Version-specific by design.** Everything is the API of the binary on this
  machine. That is the point: it cannot tell you about a method 4.7 does not have.
- The cached XML is ~7 MB per engine version.
