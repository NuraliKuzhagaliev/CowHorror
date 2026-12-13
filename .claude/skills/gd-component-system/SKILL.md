---
name: gd-component-system
description: "Composition with small node components in Godot 4.7 3D - design rules, typed wiring (exports, groups, interface-by-duck-typing), an Interactable and NoiseEmitter example, host-authoritative multiplayer components, and anti-patterns. Use when adding reusable behaviour (interaction, noise, health, hiding, stateful save data) to entities."
---

# Component system (Godot 4.7, 3D, host-authoritative)

Related skills: gd-scene-organization, gd-event-bus, gd-resource-pattern, gd-state-machine, gd-physics-system, gd-multiplayer-basics.

## 1. When components, when inheritance
- Component = a small child node (`Node`, `Node3D` or `Area3D`) with one job that works on any host entity: `Interactable`, `NoiseEmitter`, `Stateful` (save hooks), `HealthComponent`, `Footsteps`, `Flickering`.
- Inheritance only for "same layout, different data" (Farmer extends Zorka; Door variants). Do not build deep chains for behaviours that cross entities (a locker, a bed and a hay pile are all `HideSpot`s, not subclasses of one another).
- Components are scenes or scripts with `class_name`, configured through `@export`, with signals out and a small method API in.

## 2. Rules
1. One responsibility; if the name needs "And", split it.
2. A component does not reach into siblings by path. It gets references through `@export` (typed), from its owner's setup call, or ignores the host and emits signals.
3. Signals out, calls in: `interacted`, `noise_emitted`, `died` leave; `interact(who)`, `set_enabled()` come in. See gd-scene-organization.
4. Configuration in `@export`/Resources (`@export var data: InteractData`), never magic numbers.
5. Runtime state lives in the component, definitions live in Resources (never mutate shared resources).
6. Components that only matter on the authority peer check `is_multiplayer_authority()` (host decides) and ignore events elsewhere; cosmetic reactions (sound, light flicker) run on every peer.
7. Each component can be tested alone in a tiny scene (GUT test instantiates it with a stub host).

## 3. Wiring options
```gdscript
# 1) typed export: best for a node elsewhere in the same scene
@export var health: HealthComponent

# 2) @onready for always-present direct children, unique names for nesting
@onready var _noise: NoiseEmitter = %NoiseEmitter

# 3) lookup for optional components on arbitrary hosts
static func find_in(host: Node) -> Interactable:
    for child in host.get_children():
        if child is Interactable:
            return child
    return null
```
- Scenes built by script do not get editor-assigned exports; assign them after instancing (`hurtbox.health = health`) before `add_child`, or in the owner's `_ready`.
- Duck typing is common in GDScript: `if collider.has_method(&"on_stunned"): collider.on_stunned(5.0)` (the pattern used by the flare pistol hitscan). Fine for a few well-known hooks; document them in one place and prefer a typed component lookup when the API grows. Hook names are strings, so a rename silently breaks callers: cover them with tests.
- `HitBox/HurtBox`-style Area3D pairs are rarely needed in a game without melee; the monsters kill by distance + line-of-sight checks on the host.

## 4. Example: Interactable (host decides)
```gdscript
class_name Interactable extends Node3D

enum Mode { TAP, HOLD, COOP_HOLD }

signal interacted(by_peer: int)          # emitted on the host after validation
signal hold_progress_changed(ratio: float)

@export var mode: Mode = Mode.TAP
@export var hold_time: float = 0.0
@export var max_range: float = 2.5
@export var prompt_key: StringName = &"PROMPT_USE"      # localisation key
@export var enabled: bool = true

# Called by the player's Interactor on the owning peer; forwards a request to the host.
func request_interact() -> void:
    _request.rpc_id(1)                    # peer 1 is the host

@rpc("any_peer", "call_local", "reliable")
func _request() -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not enabled or not _is_valid_actor(sender):
        return
    interacted.emit(sender)

func _is_valid_actor(peer_id: int) -> bool:
    var body := Net.get_player_body(peer_id)          # project registry; returns Node3D or null
    return body != null and body.global_position.distance_to(global_position) <= max_range + 0.5
```
Notes: the server re-validates **range, state and ownership** because any peer can call any `any_peer` RPC. The class name and registry call are illustrative; use the project's own `Interactable`/`Net` rather than inventing a second system.

## 5. Example: NoiseEmitter
A reusable bridge from anything that makes sound to the monsters' hearing (host only):
```gdscript
class_name NoiseEmitter extends Node3D

signal emitted(radius: float)

@export var kind: StringName = &"item"
@export var default_radius: float = 8.0

func emit_noise(radius: float = -1.0, at: Vector3 = Vector3.INF) -> void:
    var r := default_radius if radius < 0.0 else radius
    var pos := global_position if at == Vector3.INF else at
    emitted.emit(r)
    if multiplayer.is_server():
        NoiseSystem.report(pos, r, kind)             # project service; monsters subscribe to it
```
Gameplay sources (doors, items, footsteps, generators) call `emit_noise`; the monsters never poll them.

## 6. Stateful component (saves)
Anything that changes during play joins the `stateful` group and implements `get_state() -> Dictionary` (plain JSON-safe values: numbers, strings, bools, arrays, dictionaries) and `set_state(state: Dictionary) -> void` that tolerates missing/wrong keys. A tiny `Stateful` component can forward these to its host's exported properties so most entities need no custom save code. Never store node references or resources in the dictionary.

## 7. Anti-patterns
| Anti-pattern | Fix |
|---|---|
| Component calls `get_parent().get_node("Other")` | Typed export or signal |
| One mega component (`EnemyBrain`) | Split by responsibility (senses, targeting, movement) |
| Component owns global state | Autoload/service or the host's data |
| Server-only logic runs on clients | Guard with `is_multiplayer_authority()` / `multiplayer.is_server()` |
| Trusting RPC arguments | Re-validate on the host |
| Per-frame `get_children()` lookups | Cache the reference in `_ready` |

## 8. Checklist
- [ ] One job, `class_name`, `@export` configuration
- [ ] No sibling path access; signals out, methods in
- [ ] Host authority and range/state validation in RPC entry points
- [ ] Runtime state not stored in shared resources
- [ ] Testable in isolation
