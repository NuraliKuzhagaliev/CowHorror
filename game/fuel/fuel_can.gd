class_name FuelCan
extends Node
## The litres in one canister (docs/story/NEW_MECHANICS.md M13.4). A child named "FuelCan" of a `WorldItem`, made on
## every peer by the level with `FuelCan.attach` (like every other node of a level). Stateful: saved with the world.
## A can that was poured out stays the same item with 0 litres (the shared `WorldItem` cannot swap its data).

signal changed(litres: float)

const NODE_NAME: String = "FuelCan"
const CANISTER_LITRES: float = 10.0
const SMALL_CAN_LITRES: float = 0.55
const SIPHONED_LITRES: float = 6.0

var litres: float = 0.0


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)


## Host: whoever comes into the running game.
func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_litres.rpc_id(peer_id, litres)


## Puts a FuelCan with this many litres on `item` (a second call only sets the litres). Call it on every peer.
static func attach(item: WorldItem, amount: float) -> FuelCan:
	var existing: FuelCan = of(item)
	if existing != null:
		existing.litres = maxf(amount, 0.0)
		return existing
	var made: FuelCan = FuelCan.new()
	made.name = NODE_NAME
	made.litres = maxf(amount, 0.0)
	item.add_child(made)
	made.add_to_group(&"stateful")
	return made


static func of(item: Node) -> FuelCan:
	return item.get_node_or_null(NODE_NAME) as FuelCan if item != null else null


## Litres in an item (0 when it is no can).
static func litres_of(item: WorldItem) -> float:
	var can: FuelCan = of(item)
	return can.litres if can != null else 0.0


## An item that is a fuel container at all.
static func is_can(item: WorldItem) -> bool:
	return of(item) != null


## Host only: takes `amount` out (never more than there is). Returns what came out.
func draw(amount: float) -> float:
	var taken: float = clampf(amount, 0.0, litres)
	set_litres(litres - taken)
	return taken


## Host only: sets the litres and tells everybody.
func set_litres(value: float) -> void:
	var clean: float = maxf(value, 0.0) if is_finite(value) else litres
	if is_inside_tree() and multiplayer.is_server():
		_apply_litres.rpc(clean)
	else:
		litres = clean


@rpc("any_peer", "call_local", "reliable")
func _apply_litres(value: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if (sender == 0 or sender == 1) and is_finite(value):
		litres = maxf(value, 0.0)
		changed.emit(litres)


func get_state() -> Dictionary:
	return {"litres": litres}


func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("litres", litres)
	if saved is float or saved is int:
		set_litres(float(saved))
