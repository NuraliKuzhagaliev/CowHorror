class_name SearchSpot
extends StaticBody3D
## A shelf, a drawer, a glovebox, a trunk: hold E to search it (docs/story/NEW_MECHANICS.md M7.1).
## The items it holds are ordinary `WorldItem`s of the level, built on every peer; until the spot is searched
## they are dormant (invisible and out of reach). The host measures the hold (Interactable), makes the noise
## and tells everybody; a spot with nothing in it says MSG_NOTHING_HERE. The state (`searched`) is saved.
##
## Usage: add the WorldItems to the same parent, give them to `items` by node name, add the spot:
##     var spot: SearchSpot = SearchSpot.new()
##     spot.items = [&"Battery0", &"Battery1"]   # may be empty: a spot that only says "nothing here"
##     level.add_child(spot)                      # then give it a CollisionShape3D (Graybox.add_parts)

## Somebody finished searching; `first` is true the first time. Host only.
signal searched_by(player: Player, first: bool)

const GROUP: StringName = &"search_spots"
## Rummaging is heard this far (metres).
const NOISE_RADIUS: float = 4.0

## Names of the WorldItems to reveal, looked up under `items_root` (the spot's parent when empty).
@export var items: Array[StringName] = []
@export var items_root: NodePath = ^""
@export var prompt_key: String = "PROMPT_SEARCH"
@export var seconds: float = 1.5
@export var noise_radius: float = NOISE_RADIUS

var searched: bool = false

var _interactable: Interactable


func _ready() -> void:
	add_to_group(&"stateful")
	add_to_group(GROUP)
	collision_layer = 1
	_interactable = Graybox.add_interactable(self, prompt_key)
	_interactable.kind = Interactable.Kind.HOLD
	_interactable.hold_seconds = seconds
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	# The level is still being built: the items it names exist by the end of the frame.
	_shut_items.call_deferred()


## A spot with a visible box of `size` at `at` (graybox), added to `parent`. `item_names` as in `items`.
static func build(parent: Node, node_name: String, size: Vector3, at: Vector3, colour: Color, item_names: Array[StringName] = []) -> SearchSpot:
	var spot: SearchSpot = SearchSpot.new()
	spot.name = node_name
	spot.position = at
	spot.items = item_names
	Graybox.add_parts(spot, size, colour)
	parent.add_child(spot)
	return spot


## The WorldItems this spot holds that exist now.
func held_items() -> Array[WorldItem]:
	var found: Array[WorldItem] = []
	var root: Node = get_node_or_null(items_root) if not items_root.is_empty() else get_parent()
	if root == null:
		return found
	for item_name: StringName in items:
		var item: WorldItem = root.get_node_or_null(NodePath(String(item_name))) as WorldItem
		if item != null:
			found.append(item)
		else:
			push_warning("SearchSpot %s: no item named %s" % [name, item_name])
	return found


func get_state() -> Dictionary:
	return {"searched": searched}


func set_state(state: Dictionary) -> void:
	if multiplayer.is_server():
		_apply_searched.rpc(str(state.get("searched", false)) == "true")


func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server():
		return
	var first: bool = not searched
	NoiseSystem.report(global_position, noise_radius, NoiseSystem.Kind.ITEM, player.get_multiplayer_authority())
	if first:
		_apply_searched.rpc(true)
	if items.is_empty() or not first:
		player.show_message("MSG_NOTHING_HERE")
	searched_by.emit(player, first)


func _shut_items() -> void:
	if not searched:
		for item: WorldItem in held_items():
			item.set_dormant(true)


@rpc("authority", "call_local", "reliable")
func _apply_searched(value: bool) -> void:
	searched = value
	for item: WorldItem in held_items():
		item.set_dormant(not value)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and searched:
		_apply_searched.rpc_id(peer_id, true)
