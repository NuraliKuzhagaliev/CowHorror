---
name: gd-state-machine
description: "State machines in GDScript for Godot 4.7 - choosing enum+match versus node-based states, a compact monster AI and player-movement example with enter/exit hooks, timers, transition guards, host-authoritative state replication, debugging and unit tests. Use when building or refactoring monster AI, player movement states, puzzle or door logic."
---

# State machines (Godot 4.7, GDScript)

Project example: `Zorka` (cow) uses states PATROL, ALERT, INVESTIGATE, CHASE, WINDUP, CHARGE, RECOVER, SEARCH, CHECK_SPOT, STUNNED, FLEE; `Farmer extends Zorka` with a lunge. The host runs the brain; clients get the pose/state and only animate and play sound. Related skills: gd-ai-navigation, gd-player-controller, gd-animation-system, gd-multiplayer-basics, gd-resource-pattern.

## 1. Choosing
| Approach | Use when |
|---|---|
| **Enum + `match`/dispatch** | up to ~10 states, shared per-frame data, transitions are mostly "if condition then state". Monsters, doors, puzzles. Easiest to test and to replicate (one int). |
| **Node-based** (one node per state) | each state has a lot of private code/timers/animations, or several people edit states; player movement (walk, run, crouch, hide, ladder, vehicle seat, spectator) |
| **Hierarchical / parallel** | two independent concerns (movement vs flashlight vs hands) or sub-states (OnFoot -> Walk/Run/Crouch). Prefer several small machines over one machine with multiplied states |
| Behaviour tree addon | only if monster logic becomes a priority-ordered decision list that enums can no longer express; the project does not need one |
Name the rejected alternative and why when proposing a design.

## 2. Enum machine with enter/exit and timers (monsters)
```gdscript
class_name MonsterBrain extends CharacterBody3D

enum State { PATROL, ALERT, INVESTIGATE, CHASE, WINDUP, CHARGE, RECOVER, SEARCH, STUNNED }

signal state_changed(old_state: State, new_state: State)

var state: State = State.PATROL
var state_time: float = 0.0                        # seconds in the current state

func _physics_process(delta: float) -> void:
    if not multiplayer.is_server():
        return                                     # clients only interpolate/animate
    state_time += delta
    match state:
        State.PATROL: _tick_patrol(delta)
        State.ALERT: _tick_alert(delta)
        State.CHASE: _tick_chase(delta)
        State.WINDUP: _tick_windup(delta)
        State.CHARGE: _tick_charge(delta)
        _: _tick_other(delta)

func set_state(next: State) -> void:               # the only place that changes state
    if next == state:
        return
    var old := state
    _exit(old)
    state = next
    state_time = 0.0
    _enter(next)
    state_changed.emit(old, next)

func _enter(s: State) -> void:
    match s:
        State.WINDUP: _anim.play(&"windup")
        State.STUNNED: velocity = Vector3.ZERO
        _: pass

func _exit(s: State) -> void:
    match s:
        State.CHARGE: _nav_agent.max_speed = _chase_speed
        _: pass

func _tick_windup(_delta: float) -> void:
    if state_time >= WINDUP_TIME:
        set_state(State.CHARGE)
```
Rules:
- All transitions go through one `set_state()`; no scattered `state = X`. Enter/exit logic lives there. Re-entering the same state is a no-op (or an explicit restart).
- Timers = `state_time` accumulated in the tick, not `await get_tree().create_timer()` (an await survives a state change and acts on the wrong state). Use `await` in states only if you re-check `state` after it.
- A global interrupt (stun from a flare, being shot, doom) is a function `interrupt(State.STUNNED)` that is allowed from any state; give each state `can_be_interrupted`. Priorities: STUNNED/FLEE > CHASE > INVESTIGATE > PATROL.
- Keep decisions (what do I want?) separate from actuation (move, animate): the tick sets a goal, one movement function moves the body.
- Cooldowns and "immune for 30 s after flare" are plain timestamp variables (`Time.get_ticks_msec()` or an accumulated clock), not states.
- Sensors (hearing/sight) only feed data into the machine (`last_heard_position`, `sight_meter`) and ask for transitions via `set_state`; they do not set state themselves.
- Dispatch table alternative to `match` when states are many: `var _ticks: Dictionary[State, Callable]`.

## 3. Node-based machine (player movement)
```gdscript
class_name PlayerState extends Node

var player: Player                                 # set by the machine
var machine: PlayerStateMachine

func enter(_prev: StringName) -> void: pass
func exit(_next: StringName) -> void: pass
func handle_input(_event: InputEvent) -> StringName: return &""     # return next state name or &""
func physics_update(_delta: float) -> StringName: return &""
```
```gdscript
class_name PlayerStateMachine extends Node

@export var initial_state: PlayerState
var current: PlayerState
var _states: Dictionary[StringName, PlayerState] = {}

func _ready() -> void:
    for child in get_children():
        if child is PlayerState:
            _states[StringName(child.name.to_lower())] = child
            child.player = owner as Player
            child.machine = self
    current = initial_state
    current.enter(&"")

func _physics_process(delta: float) -> void:
    _go(current.physics_update(delta))

func _unhandled_input(event: InputEvent) -> void:
    _go(current.handle_input(event))

func _go(next: StringName) -> void:
    if next == &"" or not _states.has(next) or _states[next] == current:
        return
    var prev_name := StringName(current.name.to_lower())
    current.exit(next)
    current = _states[next]
    current.enter(prev_name)
```
- Only the **local owner** runs input states; remote copies get animation state from replicated values (a small enum/int plus speed) rather than running the machine.
- Hiding, vehicle seats, spectator, dead and cutscene are "control states" that swap who drives the body; make them states of the player controller instead of flags scattered over `_physics_process`.
- States should not poke into each other; shared data lives on the player or a shared `PlayerContext` (RefCounted).

## 4. Hierarchy / parallel in practice
- Parallel: `movement` machine (Walk/Run/Crouch/Hide/Vehicle) and `hands` machine (Empty/Holding/Throwing/Aiming flare gun) run side by side; hands may read movement state but never write it.
- Hierarchical: a parent state owns a child machine (`OnFoot` with Walk/Run/Crouch) and handles what is common (stamina, footsteps) once; the child handles the specifics. Do this with a nested `PlayerStateMachine` node under the parent state, which forwards `physics_update` only while the parent is active.

## 5. Multiplayer
- Authority runs the machine. Replicate the **state as an int/enum** (and a few parameters such as target position) via `MultiplayerSynchronizer` or an unreliable pose RPC every few ticks; clients derive animation and audio from the replicated state change. Do not replicate timers.
- Late joiners: make sure the current state is part of the spawn/sync payload, or the first frame shows a wrong animation.
- State changes that must not be missed (CHARGE start, kill) can additionally go through a reliable RPC for effects; simulation-affecting transitions stay on the host.
- Solo = the host alone, same code path; avoid code that assumes at least one client.

## 6. Debug and test
- Debug label: in debug builds show `State.keys()[state]` and `state_time` above the monster (a `Label3D` with `billboard = BaseMaterial3D.BILLBOARD_ENABLED`, `no_depth_test`). Log transitions with the reason: `print("%s -> %s (%s)" % [...])` behind a debug flag.
- Unit tests (GUT): drive the machine with a stub: set sensor values, call `_physics_process(0.1)` N times, assert `state`. Test the hard transitions: interruption during WINDUP, flare stun then immunity window, target lost -> SEARCH -> PATROL, hidden player is not caught, doom behaviour.
- Test that every state has an exit (no dead-end except an explicit terminal state) and that no state can transition into itself endlessly in one tick.

## 7. Pitfalls
| Pitfall | Fix |
|---|---|
| Transition loops inside one tick (A -> B -> A) | Allow at most one transition per tick; set a minimum time in state |
| `await` timers continuing after a state change | Use `state_time`, or re-check state after awaits |
| State set directly in many places | Single `set_state()` |
| Clients running the brain | Early return unless `multiplayer.is_server()` |
| States storing references to freed targets | Validate with `is_instance_valid` at the start of each tick |
| Animation driven both by state and by code elsewhere | One owner of the AnimationTree transitions (see gd-animation-system) |
