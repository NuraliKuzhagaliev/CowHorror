extends StaticBody3D
## Test interactable for holding: a lever that toggles a lamp once held long enough.
## Set the Interactable to HOLD or COOP_HOLD in the scene.

@export var lamp: Light3D


func _ready() -> void:
	add_to_group(&"stateful")
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)


func _on_interacted(_player: Player) -> void:
	_apply_lamp.rpc(not lamp.visible)


func get_state() -> Dictionary:
	return {"lit": lamp.visible}


func set_state(state: Dictionary) -> void:
	_apply_lamp.rpc(str(state.get("lit", false)) == "true")


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_lamp.rpc_id(peer_id, lamp.visible)


@rpc("authority", "call_local", "reliable")
func _apply_lamp(is_lit: bool) -> void:
	lamp.visible = is_lit
