class_name SiphonPoint
extends RepairPoint
## The filler of a dead car you can siphon (docs/story/NEW_MECHANICS.md M13.5): hold E for 10 s with a hose and an
## empty canister in the slots. The empty one is used up and a 6 L canister appears beside the car. Once only.

signal siphoned(player: Player)

const HOLD_SECONDS: float = 10.0
const SLURP_EVERY: float = 2.0
const SLURP_RADIUS: float = 6.0
const CANISTER_DATA: ItemData = preload("res://game/items/data/canister.tres")
const HOSE: ItemData = preload("res://game/items/data/hose.tres")
const EMPTY_CAN: ItemData = preload("res://game/items/data/canister_empty.tres")
const SPAWN_NAME: String = "SiphonedCanister"

var is_dry: bool = false
var _spawn_at: Vector3 = Vector3.ZERO


## A siphon point at `at` (the filler of the dead car); the 6 L canister appears at `canister_at` (same space).
static func build(parent: Node, node_name: String, at: Vector3, canister_at: Vector3) -> SiphonPoint:
	var point: SiphonPoint = SiphonPoint.new()
	point.name = node_name
	point.position = at
	point._spawn_at = canister_at
	parent.add_child(point)
	return point


func _ready() -> void:
	prompt_key = "FUEL_PROMPT_SIPHON"
	seconds = HOLD_SECONDS
	noise_radius = SLURP_RADIUS
	noise_every = SLURP_EVERY
	needs_in_slots = HOSE
	needs_message = "FUEL_MSG_NEED_HOSE"
	may_start = _may_start
	completed.connect(_on_done)
	super()
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_dry)
	Graybox.visual(self, Vector3(0.12, 0.12, 0.12), Vector3.ZERO, Color(0.25, 0.25, 0.28))


## Host: whoever comes into the running game.
func _send_dry(peer_id: int) -> void:
	if not multiplayer.is_server() or not is_dry:
		return
	_apply_dry.rpc_id(peer_id, true)
	var can: WorldItem = get_parent().get_node_or_null(SPAWN_NAME) as WorldItem
	if can != null:
		_apply_spawn.rpc_id(peer_id, _spawn_at)
		# Made only now on their side, so it has missed its own telling.
		can.call_deferred(&"_send_state", peer_id)


func _may_start(player: Player) -> bool:
	if is_dry:
		player.show_message("FUEL_MSG_DRY")
		return false
	if _find_empty(player) == null:
		player.show_message("FUEL_MSG_NEED_EMPTY")
		return false
	return true


## An empty container the player carries: the light empty canister, or a drained one in the hands.
func _find_empty(player: Player) -> WorldItem:
	var light: WorldItem = player.inventory.find_item(EMPTY_CAN)
	if light != null:
		return light
	var held: WorldItem = player.inventory.held_item()
	if held != null and FuelCan.is_can(held) and FuelCan.litres_of(held) <= 0.0:
		return held
	return null


func _on_done(player: Player) -> void:
	if not multiplayer.is_server() or is_dry:
		return
	var empty: WorldItem = _find_empty(player)
	if empty == null:
		return
	empty._apply_consumed.rpc()
	_apply_dry.rpc(true)
	_apply_spawn.rpc(_spawn_at)
	siphoned.emit(player)


@rpc("authority", "call_local", "reliable")
func _apply_dry(value: bool) -> void:
	is_dry = value


@rpc("authority", "call_local", "reliable")
func _apply_spawn(at: Vector3) -> void:
	var parent: Node = get_parent()
	if parent.get_node_or_null(SPAWN_NAME) != null:
		return
	var can: WorldItem = Graybox.item(parent, SPAWN_NAME, CANISTER_DATA, at)
	FuelCan.attach(can, FuelCan.SIPHONED_LITRES)


func get_state() -> Dictionary:
	return {"dry": is_dry}


func set_state(state: Dictionary) -> void:
	if multiplayer.is_server() and str(state.get("dry", false)) == "true":
		_apply_dry.rpc(true)
