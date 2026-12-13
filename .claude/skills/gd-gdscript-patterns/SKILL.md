---
name: gd-gdscript-patterns
description: "Everyday GDScript 4.7 patterns under strict typing - typed code and warnings, typed collections, signals and await, lambdas, match, exports, class_name and inner classes, super(), @abstract, variadics, idioms and pitfalls. Use when writing or reviewing GDScript in CowHorror."
---

# GDScript patterns (Godot 4.7, strict typing)

Project rule: `untyped_declaration` is an **Error** (Project Settings > Debug > GDScript), so every var, parameter and return needs a type. Style: tabs in real files (examples here use 4 spaces for readability), `snake_case` files/functions/variables, `PascalCase` classes, `UPPER_CASE` constants and enum members, signals in past tense (`door_opened`), private members `_prefixed`. Related skills: gd-gdscript-advanced, gd-scene-organization, gd-event-bus, gd-resource-pattern, gd-state-machine.

## 1. Static typing
```gdscript
var health: int = 100
var speed := 4.5                       # inferred float; fine when the right side is obviously typed
const MAX_STAMINA: float = 100.0

func take_damage(amount: int, source: Node3D = null) -> void:
    health = maxi(health - amount, 0)

var enemies: Array[Monster] = []
var codes: Dictionary[StringName, int] = {}       # typed dictionaries: 4.4+
for enemy: Monster in enemies:                     # typed loop variable
    enemy.on_stunned(5.0)
```
- `:=` infers from the right-hand side; it errors when the type is `Variant` (e.g. `var x := dict["k"]`, `var n := get_node("X")`). Write the type explicitly there.
- `@onready var _mesh: MeshInstance3D = $Mesh` or `%Mesh` for scene-unique names (set "Access as Unique Name" in the editor); both are `null` before `_ready()`.
- Cast: `var player := body as Player` returns `null` on mismatch; check `body is Player` first when the null would hide a bug. `get_node_or_null()` for optional nodes.
- Typed arrays do not convert from untyped ones: `var typed: Array[int] = []; typed.assign(untyped_array)`. `filter()`/`map()` return untyped `Array`, so use `assign` or a loop.
- Useful warnings to raise when cleaning up: `UNSAFE_METHOD_ACCESS`, `UNSAFE_PROPERTY_ACCESS`, `UNSAFE_CALL_ARGUMENT`, `UNSAFE_CAST`, `RETURN_VALUE_DISCARDED`, `SHADOWED_VARIABLE`. Suppress one line with `@warning_ignore("unsafe_method_access")`, never globally.
- **4.7 change:** an override of a method with a typed return type inherits that return type, so it must contain an explicit `return` (e.g. `return null`) or it fails to compile.
```gdscript
class Base:
    func get_target() -> Node3D: return null
class Child extends Base:
    func get_target():               # return type inherited from Base
        return null                  # required in 4.7
```
- 4.7: setting an element of a packed array (`packed[0] = x`) no longer calls the whole-property setter; if a script relied on that setter running, assign the whole array.

## 2. Signals
```gdscript
signal door_opened(by: Node3D)                       # typed parameters
signal state_changed(old_state: StringName, new_state: StringName)

func _ready() -> void:
    _area.body_entered.connect(_on_body_entered)
    _timer.timeout.connect(queue_free, CONNECT_ONE_SHOT)

door_opened.emit(self)
```
- Connect once; connecting the same Callable twice errors. Guard with `if not sig.is_connected(cb)` when a node can re-enter the tree.
- `Callable.bind(x)` adds trailing arguments (`btn.pressed.connect(_on_slot.bind(i))`); arguments from the signal come first.
- `CONNECT_DEFERRED` runs the callback at idle time (useful when a signal fires inside physics callbacks and you change collision state or free nodes).
- Name-based signals (`connect("signal_name", ...)`) lose type checking; prefer the `Signal` object.
- In multiplayer, a signal is local only. Cross-peer events are `@rpc` calls (see gd-multiplayer-basics) that emit the signal on the receiving side.

## 3. await and coroutines
```gdscript
func open_with_delay() -> void:
    _anim.play(&"open")
    await _anim.animation_finished
    if not is_instance_valid(_target):            # anything else may be freed while waiting
        return
    _target.notify_open()

var result: int = await ask_player()               # awaiting a coroutine returns its value
await get_tree().create_timer(0.5).timeout       # one-shot delay; by default it keeps running while the tree is paused (process_always = true)
```
- A function that contains `await` is a coroutine; callers that do not `await` it get a started-but-unfinished call (and no return value).
- A freed object's coroutine just never resumes, so no check of `self` is needed after the await, but other objects and `@onready` references may be gone.
- Awaiting a signal that is never emitted leaks the coroutine silently. For waits that can fail, race with a timer or track state in a variable.
- `await` on a non-signal, non-coroutine value continues immediately.
- Prefer `Tween`/`AnimationPlayer` over timer chains for animation; avoid `await` inside `_process`.

## 4. Lambdas
```gdscript
var alive := monsters.filter(func(m: Monster) -> bool: return m.health > 0)
players.sort_custom(func(a: Player, b: Player) -> bool: return a.score > b.score)
btn.pressed.connect(func() -> void: _on_slot_pressed(i))   # i is captured by VALUE
```
- Locals are captured by value; assigning to a captured local inside the lambda does not change the outer variable. Use a member variable, array or dictionary for shared state.
- A lambda connected to a signal keeps its captured objects alive and keeps firing until the **source** is freed; if the lambda uses `self` and `self` is freed first, calls error ("previously freed"). For long-lived signals use named methods (auto-disconnected when the target node dies) or disconnect in `_exit_tree`.
- Lambdas cannot be disconnected by creating an identical new lambda; keep the `Callable` in a variable.
- Keep them to one or two lines; anything bigger deserves a method.

## 5. match
```gdscript
match state:
    State.IDLE, State.WALK:
        _move()
    State.CHASE:
        _chase()
    _:
        push_warning("Unhandled state %s" % state)

match command:                                # array / dictionary / binding patterns
    ["say", var text]: _say(text)
    {"type": "damage", "amount": var amt}: take_damage(amt)
```
Always include `_:`. No fall-through. For states, use enums (gd-state-machine).

## 6. Exports and annotations
```gdscript
@export var speed: float = 4.0
@export_range(0.0, 10.0, 0.1, "or_greater") var lean_angle: float = 3.0
@export_enum("Wood", "Concrete", "Metal") var surface: int = 0
@export_flags_3d_physics var hit_mask: int
@export_file("*.ogg") var sound_path: String
@export_node_path("Node3D") var target_path: NodePath
@export var item: ItemData                    # typed Resource
@export var pickups: Array[ItemData] = []
@export_group("Stealth")
@export var hearing_radius: float = 12.0
@export_subgroup("Debug")
```
Others: `@export_multiline`, `@export_color_no_alpha`, `@export_dir`, `@export_category`, `@export_storage` (saved but hidden), `@export_custom`, `@export_tool_button` (editor button, `@tool` scripts, 4.4+). `@tool`, `@icon("res://x.svg")`, `@static_unload`. Exports are initialised **before** `_ready()`, set by the scene file; never read them in `_init()`.
Use `@export var x: Node3D` (4.x supports Node-typed exports) instead of NodePaths where the node is in the same scene.

## 7. class_name, inner classes, enums, statics
```gdscript
class_name HitResult extends RefCounted       # global type, no preload needed

enum Surface { WOOD, CONCRETE, HAY }          # Surface.WOOD; also used as a type: var s: Surface
const NAMES: Dictionary[Surface, String] = {Surface.WOOD: "wood"}

static var _instances: int = 0                # static member variables exist
static func make(dmg: int) -> HitResult: return HitResult.new()
```
- `class_name` must be globally unique. Use it for data classes, components and anything referenced as a type; skip it for one-off scene scripts. Autoloads must not share their name with a `class_name`.
- Inner `class Foo:` for small helpers private to one script; their `new()` needs `_init` parameters spelled out.
- `preload("res://x.tscn")` resolves at parse time (typed const: `const ZORKA_SCENE: PackedScene = preload(...)`); `load()` at runtime. Use `ResourceLoader.load_threaded_request` for big scenes.

## 8. super()
Overriding a virtual of **your own** base class (or an addon's) does not run the parent's version; call `super()` (in `_ready`, `_process`, `_physics_process`, `_enter_tree`, `_exit_tree`, `_unhandled_input`...). For engine base classes it is not needed. Typical bug: a child's `_ready()` that omits `super()` and so never joins the `stateful` group or connects signals set up by the parent. `super.method(args)` calls a named parent method from an override.

## 9. @abstract (4.5+) and variadics (4.5+)
```gdscript
@abstract class_name Monster extends CharacterBody3D
@abstract func choose_target() -> Node3D            # no body; subclasses must implement it
func tick() -> void: var t := choose_target()      # shared logic

func log_all(prefix: String, ...parts: Array) -> void:   # variadic must be last; plain Array
    print(prefix, " ".join(parts.map(str)))
```
A class with an `@abstract` method must itself be `@abstract`. Instantiation of an abstract class is rejected at parse time; a dynamic `load().new()` is not caught, so do not rely on it as a guard.

## 10. Idioms
- Ternary: `var dir := -1 if left else 1`. Formatting: `"%s: %d" % [name, n]`, `"{a}".format({"a": 1})`.
- Dictionary: `d.get("k", default)`, `d.has("k")`, `d.merge(other, true)`; arrays: `a.has(x)`, `a.find(x)`, `a.pick_random()`, `a.slice(i, j)`, `a.map(f)`, `a.any(f)`, `a.all(f)`.
- Validity: use `is_instance_valid(obj)` for any object that may have been freed (a plain `if obj != null` is not enough once it is freed).
- Properties with setters:
```gdscript
var health: int = 100:
    set(value):
        health = clampi(value, 0, max_health)
        health_changed.emit(health)
```
Setters do not run in `_init` for default values; run on assignment afterwards.
- `StringName` literals `&"name"` for action names, animation names, group names, shader parameters (faster comparison than `String`).
- Group calls: `get_tree().call_group(&"doors", &"close")`; `get_tree().get_nodes_in_group(&"stateful")`.
- Use `assert(cond, "msg")` for developer invariants (stripped from release builds), `push_error`/`push_warning` for runtime problems. Do not `print` on hot paths.
- Randomness: `randf()`, `randi_range()`, `RandomNumberGenerator` with an explicit `seed` for anything that must be reproducible across peers (the project's `SeedService` exists for this).
- Delta-time maths: use `lerp(a, b, 1.0 - exp(-k * delta))` (frame-rate independent smoothing) instead of `lerp(a, b, 0.1)`.

## 11. Pitfalls
| Symptom | Cause / fix |
|---|---|
| `Cannot infer the type` | Right side is `Variant`; add an explicit type |
| `@onready` var is null | Accessed in `_init`/declarations/before `_ready` |
| Parent init missing in child | Forgot `super()` |
| Typed array assignment error | Source is untyped `Array` or another element type; use `assign()` |
| Lambda errors "freed instance" | Captured self freed; use named method or disconnect |
| Same-named sibling nodes crash tests | Two nodes with the same name under one parent; give every child a unique name when building scenes by script |
| Override without return fails in 4.7 | Add explicit `return` |
| `match` silently does nothing | No `_:` branch |
