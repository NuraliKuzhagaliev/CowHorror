class_name SparkPlugSource
extends StaticBody3D
## The tractor engine. Holding E for 6 s unscrews the spark plug, which is loud: a 10 m noise every 2 s
## for as long as somebody holds (docs/chapters/ch4_mechanics.md section 2.4).

signal plug_taken

const HOLD_SECONDS: float = 6.0
const NOISE_RADIUS: float = 10.0
const NOISE_EVERY: float = 2.0

@export var plug: WorldItem
## Where the plug appears when it comes loose.
@export var drop_offset: Vector3 = Vector3(0.0, 0.6, 1.4)

var taken: bool = false

var _interactable: Interactable
var _clock: float = 0.0


func _ready() -> void:
	add_to_group(&"stateful")
	_interactable = get_node(^"Interactable") as Interactable
	_interactable.kind = Interactable.Kind.HOLD
	_interactable.hold_seconds = HOLD_SECONDS
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_update_prompt()


func _physics_process(delta: float) -> void:
	if taken or not multiplayer.is_server() or _interactable.progress <= 0.0:
		_clock = 0.0
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = NOISE_EVERY
		NoiseSystem.report(global_position, NOISE_RADIUS, NoiseSystem.Kind.ENGINE)
		_apply_clank.rpc()


@rpc("authority", "call_local", "unreliable")
func _apply_clank() -> void:
	Sfx.play_at(self, "hit_metal", global_position, -2.0, 0.8, 25.0)


func _on_interacted(_player: Player) -> void:
	if not multiplayer.is_server() or taken:
		return
	_apply_taken.rpc(true)
	if plug != null:
		plug.release(global_position + drop_offset, Vector3.ZERO)


@rpc("authority", "call_local", "reliable")
func _apply_taken(value: bool) -> void:
	taken = value
	_update_prompt()
	if value:
		plug_taken.emit()


func get_state() -> Dictionary:
	return {"taken": taken}


func set_state(state: Dictionary) -> void:
	_apply_taken.rpc(str(state.get("taken", false)) == "true")


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and taken:
		_apply_taken.rpc_id(peer_id, true)


func _update_prompt() -> void:
	_interactable.prompt_key = "" if taken else "C4_PROMPT_PLUG_HOLD"
