class_name ItemSocket
extends StaticBody3D
## A place that takes items: a fuse box, a spot for a ladder. E with the right item in the
## pockets or hands puts one in. The host counts; every peer learns the count, and whatever
## depends on it (power, a ramp) follows the count, so a reload just sets it again.

signal placed_changed(count: int)

@export var accepts: ItemData
@export var needed: int = 1
## Translation keys: what E says, and what a player is told with nothing to put in.
@export var prompt_key: String = "PROMPT_PLACE"
@export var missing_key: String = "MSG_NOTHING_TO_PLACE"

var placed: int = 0

var _interactable: Interactable


func _ready() -> void:
	add_to_group(&"stateful")
	_interactable = get_node_or_null(^"Interactable") as Interactable
	if _interactable == null:
		_interactable = Interactable.new()
		_interactable.name = "Interactable"
		add_child(_interactable)
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_update_prompt()


func is_complete() -> bool:
	return placed >= needed


func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server() or is_complete():
		return
	var item: WorldItem = player.inventory.find_item(accepts)
	if item == null:
		player.show_message(missing_key)
		return
	item._apply_consumed.rpc()
	_apply_placed.rpc(placed + 1)


@rpc("authority", "call_local", "reliable")
func _apply_placed(count: int) -> void:
	placed = clampi(count, 0, needed)
	_update_prompt()
	placed_changed.emit(placed)


func get_state() -> Dictionary:
	return {"placed": placed}


func set_state(state: Dictionary) -> void:
	var count: Variant = state.get("placed", 0)
	_apply_placed.rpc(int(count) if count is float or count is int else 0)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and placed > 0:
		_apply_placed.rpc_id(peer_id, placed)


func _update_prompt() -> void:
	_interactable.prompt_key = "" if is_complete() else prompt_key
