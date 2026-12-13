---
name: gd-dependency-injection
description: "Wiring dependencies between Godot 4.7 GDScript systems - when to use autoloads, @export references, setup() injection and a small service locator, with test-friendly fakes. Use when a node reaches into globals, a system is hard to test, or autoload order causes bugs."
---

# Dependency injection (Godot 4.7, GDScript)

Goal: a node states what it needs, gets it from outside, and can be tested with a fake. Do not add machinery the project does not need: three or four autoloads and `@export` references cover almost everything.

## 1. Decision guide

| Situation | Use |
|---|---|
| Truly global, one instance, needed everywhere (settings, audio bus helper, network `Net`, translation) | Autoload |
| Node needs 1-3 collaborators that exist in the same scene | `@export var x: Type` wired in the editor |
| Parent creates a child at runtime (spawned monster, pooled effect, item) | `setup(deps)` called by the parent **before** `add_child` |
| Optional or replaceable service looked up at runtime (rarely) | Tiny service locator; avoid unless you need runtime swap |
| Two siblings need the same thing | Parent holds it and injects downward, or they talk via signals |
| Many listeners for rare global events | Signals on the owner or a small event bus autoload, not direct references |

Rule of thumb: dependencies go **down** the tree by reference, events go **up** by signal.

## 2. Autoloads (keep few and small)

- Register in Project Settings > Globals > Autoload. The autoload name is a global variable (`Net`, `Settings`, `SeedService`).
- If the script has a `class_name`, it must **differ** from the autoload name, or Godot reports that the class "hides an autoload singleton". Use `class_name NetService` for autoload `Net`, and type injected references as `NetService`.
- Autoloads initialise in list order, before any scene. They must not depend on scene nodes or on autoloads below them in `_ready`. Order the list deliberately; document it.
- An autoload holds services and state that outlive levels. Domain systems (monster director, hint director, level spawner) live in the level or `Main` scene, not as autoloads.
- Calling `Net.is_host()` all over gameplay code is acceptable for a true singleton, but code that decides things (rules) should receive what it needs as parameters, so it is testable: `func can_open(player_id: int, is_host: bool, door: DoorData) -> bool`.

## 3. `@export` injection

```gdscript
class_name HealthComponent
extends Node

@export var audio: AudioPlayer3D           # typed node reference, set in the Inspector
@export var data: HealthData               # a Resource with tunables

func _ready() -> void:
	assert(data != null, "%s: HealthData not assigned" % get_path())

func take_damage(amount: int) -> void:
	if audio != null:
		audio.play()
```

- Exported node references are assigned before `_ready()` runs. Typed exports (`@export var x: Foo`) give Inspector pickers and parse-time checks.
- Validate required dependencies once in `_ready` with `assert` (stripped in release) or `push_error` + early return; optional ones are null-checked at use. A missing export otherwise appears later as "Invalid call. Nonexistent function in base 'Nil'".
- A NodePath that crosses scenes breaks when scenes move. Export a node reference within one scene; between scenes use injection (section 4) or signals.
- Resources (`.tres` data) are the best "dependency" for configuration: one shared definition (item data, monster tuning, difficulty table), swapped in tests with an inline `Resource` instance.

## 4. Injection by the parent: `setup()`

```gdscript
# monster.gd
class_name Monster
extends CharacterBody3D

var _noise: NoiseSystem
var _targets: TargetSelector

func setup(noise: NoiseSystem, targets: TargetSelector) -> void:   # call before add_child
	_noise = noise
	_targets = targets

func _ready() -> void:
	_noise.noise_made.connect(_on_noise)

# level.gd
func spawn_cow(at: Vector3) -> void:
	var cow: Monster = COW_SCENE.instantiate()
	cow.setup(_noise_system, _target_selector)
	cow.position = at
	add_child(cow)
```

- Calling `setup` before `add_child` guarantees dependencies exist in the child's `_ready`.
- Children's `_ready` runs before the parent's `_ready`; a parent that injects in its own `_ready` is too late for the children's `_ready`. Use `setup` before adding, or have the child defer its use of dependencies.
- For nodes spawned by a `MultiplayerSpawner`, give the spawn function (`spawn_function`) the setup responsibility so every peer injects identically.
- Keep injected types narrow: pass the object or a small `RefCounted` interface, not the whole game manager.

## 5. Service locator (use sparingly)

A locator is a global in disguise; it hides dependencies and makes order bugs possible. Acceptable only for optional services that tests or modes swap (e.g. a different voice backend: Steam voice vs fallback).

```gdscript
class_name Services
extends RefCounted

static var _items: Dictionary[StringName, Object] = {}

static func provide(key: StringName, service: Object) -> void:
	_items[key] = service

static func get_service(key: StringName) -> Object:
	return _items.get(key)

static func clear() -> void:        # call in tests' after_each
	_items.clear()
```

Register at startup, remove in `_exit_tree`, type-check the result at the call site (`var v := Services.get_service(&"voice") as VoiceBackend`), and never register short-lived nodes. (Typed static `Dictionary[K, V]` requires Godot 4.4+.)

## 6. Testing with injected fakes

```gdscript
class FakeNoise:
	extends RefCounted
	signal noise_made(pos: Vector3, radius: float)

func test_monster_investigates_noise() -> void:
	var noise: FakeNoise = FakeNoise.new()
	var m: Monster = autofree(Monster.new())
	m.setup(noise, TargetSelector.new())
	add_child_autofree(m)
	noise.noise_made.emit(Vector3(5, 0, 0), 10.0)
	assert_eq(m.state, Monster.State.INVESTIGATE)
```

- Duck typing: a fake needs the same signals/methods, not the same base class, but `setup(noise: NoiseSystem)` with a static type rejects a fake of another class. Either type the parameter as a shared base class / `Object`, or give the real class an inheritable base (`class_name NoiseSource`) that both extend.
- Autoloads in tests: do not replace them; keep them stateless-by-reset (`before_each` resets) or design the logic to take values as parameters (section 2).
- With `@export` dependencies, set the property on a test instance before `add_child`.

## 7. Anti-patterns

| Anti-pattern | Why bad | Instead |
|---|---|---|
| Everything is an autoload | Every test needs the whole game; order bugs | Scene-owned systems, injection |
| `get_node("/root/Main/Level/Hud/...")` | Breaks on any rename | Export or inject; signals up |
| `get_parent().get_parent()` chains | Hidden tight coupling | Parent injects or child emits a signal |
| Circular references between systems | Neither can initialise first | One side emits a signal; the other connects |
| Locator holds everything | A second untyped scene tree | Register only stable services |
| Dependency used before injection | Null access in `_ready` | `setup()` before `add_child`, or assert |
| Passing the whole `Game` object | Wide, untestable dependency | Pass the few things needed |

## Checklist

- [ ] Autoloads limited to genuinely global services; autoload names differ from `class_name`s; order documented.
- [ ] Required dependencies asserted once; optional ones null-checked.
- [ ] Runtime-spawned nodes get dependencies through `setup()` before `add_child`.
- [ ] Rule logic is expressible as functions of explicit inputs (testable without the scene).
- [ ] Fakes exist for noise, network, time and randomness, used in GUT tests.
