class_name VehicleStorage
extends Node
## The trunk of a car (docs/story/NEW_MECHANICS.md M10): up to six items, heavy ones too. A child of the `Vehicle`
## (`vehicle.storage`). E at the rear with an item in the hands stores it, empty-handed takes the last one out.
## A stored item is dormant (shut away, invisible, out of reach) on every peer; the host decides.

signal changed

const CAPACITY: int = 6
const TAKE_OUT_DISTANCE: float = 0.9

## Node paths (absolute, inside the level) of the items stored, in order.
var stored: Array[String] = []


func is_full() -> bool:
	return stored.size() >= CAPACITY


func is_empty() -> bool:
	return stored.is_empty()


## Host only: a player uses the trunk. Stores what he holds, or takes the last item out. Returns a message key
## ("" when it worked).
func use(player: Player, at: Vector3) -> String:
	if not multiplayer.is_server() or player.is_dead:
		return ""
	var held: WorldItem = player.inventory.held_item()
	if held != null:
		if is_full():
			return "VEH_MSG_TRUNK_FULL"
		if held.helper_id != 0:
			return "VEH_MSG_TRUNK_SHARED"
		var next: Array[String] = stored.duplicate()
		next.append(String(held.get_path()))
		_apply_stored.rpc(next)
		return ""
	if stored.is_empty():
		return "VEH_MSG_TRUNK_EMPTY"
	var last: String = stored[stored.size() - 1]
	var next_out: Array[String] = stored.duplicate()
	next_out.remove_at(next_out.size() - 1)
	_apply_stored.rpc(next_out)
	var item: WorldItem = get_node_or_null(last) as WorldItem
	if item != null:
		item.release(at, Vector3.ZERO)
	return ""


## `any_peer`: the driver's peer may hold this node's authority, the host's call is told apart by its sender.
@rpc("any_peer", "call_local", "reliable")
func _apply_stored(next: Array[String]) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 0 and sender != 1:
		return
	for path: String in next:
		if not stored.has(path):
			_shut(path, true)
	for path: String in stored:
		if not next.has(path):
			_shut(path, false)
	stored = next
	changed.emit()


func send_state(peer_id: int) -> void:
	_apply_stored.rpc_id(peer_id, stored)


func _shut(path: String, on: bool) -> void:
	var item: WorldItem = get_node_or_null(path) as WorldItem
	if item != null:
		item.set_dormant(on)


func get_state() -> Dictionary:
	return {"stored": stored.duplicate()}


## Host only (a checkpoint reload). Only paths that are still items count; the list is capped.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var next: Array[String] = []
	var saved: Variant = state.get("stored", [])
	if saved is Array:
		for path: Variant in saved as Array:
			if path is String and next.size() < CAPACITY and get_node_or_null(path as String) is WorldItem:
				next.append(path as String)
	_apply_stored.rpc(next)
