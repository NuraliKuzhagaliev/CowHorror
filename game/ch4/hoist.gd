class_name Hoist
extends StaticBody3D
## P12, the cold-room hoist (docs/chapters/ch4_mechanics.md section 2.6). Holding E on the lever for 8 s
## lowers Bekov's body; that is loud while the lever is held. Without power the lever is dead.
## When the body is down, the car keys and the badge (E7) can be taken.

signal lowered

const HOLD_SECONDS: float = 8.0
const NOISE_RADIUS: float = 22.0
const NOISE_EVERY: float = 2.0
const LOWER_SECONDS: float = 3.0

## What lowers: the body, between these heights (local to the cellar node).
@export var body: Node3D
@export var high_y: float = 0.0
@export var low_y: float = 0.0
@export var car_keys: WorldItem
@export var badge: WorldItem

var is_powered: bool = false
var is_done: bool = false

var _interactable: Interactable
var _clock: float = 0.0
var _tween: Tween


func _ready() -> void:
	add_to_group(&"stateful")
	_interactable = get_node(^"Interactable") as Interactable
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_update()


func _physics_process(delta: float) -> void:
	if is_done or not is_powered or not multiplayer.is_server() or _interactable.progress <= 0.0:
		_clock = 0.0
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = NOISE_EVERY
		NoiseSystem.report(global_position, NOISE_RADIUS, NoiseSystem.Kind.ENGINE)


func set_powered(on: bool) -> void:
	is_powered = on
	_update()


func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server() or is_done:
		return
	if not is_powered:
		player.show_message("C4_MSG_NO_POWER")
		return
	_apply_lowered.rpc(true, true)
	var below: Vector3 = body.global_position + Vector3(0.0, 0.0, 0.8)
	car_keys.release(below + Vector3(0.2, 0.0, 0.0), Vector3.ZERO)
	badge.release(below - Vector3(0.2, 0.0, 0.0), Vector3.ZERO)


@rpc("authority", "call_local", "reliable")
func _apply_lowered(done: bool, animate: bool) -> void:
	is_done = done
	_update()
	if _tween != null:
		_tween.kill()
	var target: float = low_y if done else high_y
	if animate and done:
		_tween = create_tween()
		_tween.tween_property(body, "position:y", target, LOWER_SECONDS)
		_tween.tween_callback(lowered.emit)
	else:
		body.position.y = target
		if done:
			lowered.emit()


func get_state() -> Dictionary:
	return {"done": is_done}


func set_state(state: Dictionary) -> void:
	_apply_lowered.rpc(str(state.get("done", false)) == "true", false)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and is_done:
		_apply_lowered.rpc_id(peer_id, true, false)


## A dead lever is a tap that only says so; a live one is held.
func _update() -> void:
	if is_done:
		_interactable.prompt_key = ""
	elif is_powered:
		_interactable.kind = Interactable.Kind.HOLD
		_interactable.hold_seconds = HOLD_SECONDS
		_interactable.prompt_key = "C4_PROMPT_HOIST"
	else:
		_interactable.kind = Interactable.Kind.TAP
		_interactable.prompt_key = "C4_PROMPT_HOIST_DEAD"
