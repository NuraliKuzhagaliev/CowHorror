class_name KeyLock
extends StaticBody3D
## A lock that a carried key opens: the duty desk, the storage padlock (P2, docs/GDD.md section 11).
## The key stays with its carrier (it is a ring). Wrong or no key: a message, nothing changes.
## Joins the hint ladder as a puzzle until it is open.

signal unlocked

@export var key_data: ItemData
@export var door: Door
@export var prompt_key: String = "C2_PROMPT_UNLOCK"
@export var missing_key: String = "C2_MSG_NEEDS_KEY"
@export var puzzle_id: StringName = &"c2_key"
@export var hint_keys: PackedStringArray = PackedStringArray()

var is_solved: bool = false

var _interactable: Interactable


func _ready() -> void:
	add_to_group(&"puzzles")
	add_to_group(&"stateful")
	_interactable = get_node(^"Interactable") as Interactable
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_update_prompt()


## Host: a player tries the lock.
func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server() or is_solved:
		return
	if player.inventory.find_item(key_data) == null:
		player.show_message(missing_key)
		return
	_apply_unlocked.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_unlocked() -> void:
	if is_solved:
		return
	is_solved = true
	if door != null:
		door.is_locked = false
	Sfx.play_at(self, "door_unlock", global_position, 0.0, 1.0, 20.0)
	_update_prompt()
	unlocked.emit()


@rpc("authority", "call_local", "reliable")
func _apply_locked() -> void:
	is_solved = false
	if door != null:
		door.is_locked = true
	_update_prompt()


func get_state() -> Dictionary:
	return {"open": is_solved}


func set_state(state: Dictionary) -> void:
	if str(state.get("open", false)) == "true":
		_apply_unlocked.rpc()
	else:
		_apply_locked.rpc()


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and is_solved:
		_apply_unlocked.rpc_id(peer_id)


func _update_prompt() -> void:
	if _interactable != null:
		_interactable.prompt_key = "" if is_solved else prompt_key
