class_name Ch4KeyLock
extends StaticBody3D
## A lock beside a door that a key opens: E with the key in the pockets unlocks the door for good.
## The key stays with its owner. Without a key set it is a bolt: anybody can slide it.

signal opened_changed(is_open: bool)

@export var door: Door
@export var key: ItemData
@export var prompt_key: String = "C4_PROMPT_UNLOCK"

var is_open: bool = false

var _interactable: Interactable


func _ready() -> void:
	add_to_group(&"stateful")
	_interactable = get_node(^"Interactable") as Interactable
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_update_prompt()


func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server() or is_open:
		return
	if key != null and player.inventory.find_item(key) == null:
		player.show_message("MSG_LOCKED")
		return
	_apply_open.rpc(true)


@rpc("authority", "call_local", "reliable")
func _apply_open(open: bool) -> void:
	is_open = open
	if door != null:
		door.is_locked = not open
	_update_prompt()
	opened_changed.emit(open)


func get_state() -> Dictionary:
	return {"open": is_open}


func set_state(state: Dictionary) -> void:
	_apply_open.rpc(str(state.get("open", false)) == "true")


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and is_open:
		_apply_open.rpc_id(peer_id, true)


func _update_prompt() -> void:
	_interactable.prompt_key = "" if is_open else prompt_key
