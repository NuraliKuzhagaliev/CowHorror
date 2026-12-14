class_name VehItems
extends RefCounted
## Gives the items of this package their shared state node on every peer without the level having to remember it:
## a shotgun gets a `ShotgunState` (2 shells loaded), a canister a `FuelCan` (10 L / 0.55 L / 0 L by its data). It watches
## the tree (`node_added`, the same frame on every peer) and attaches deferred; an item the level already attached
## (`ShotgunState.place`, `FuelCan.attach`) is left alone. Installed by `ShotgunTool`, `Vehicle` and `RepairPoint`.
## This is also how the shotgun of `StartKit` (a plain `WorldItem`) becomes usable.

const DEFAULT_LITRES: Dictionary[String, float] = {
	"res://game/items/data/canister.tres": 10.0,
	"res://game/items/data/petrol_can_small.tres": 0.55,
	"res://game/items/data/canister_empty.tres": 0.0,
}
const DEFAULT_SHELLS: int = 2

static var _tree: SceneTree


## Starts watching (once per SceneTree) and handles the items already in the tree.
static func ensure_hook(tree: SceneTree) -> void:
	if tree == null or tree == _tree:
		return
	if _tree != null and is_instance_valid(_tree) and _tree.node_added.is_connected(_on_node_added):
		_tree.node_added.disconnect(_on_node_added)
	_tree = tree
	tree.node_added.connect(_on_node_added)
	for node: Node in tree.get_nodes_in_group(WorldItem.GROUP):
		_on_node_added(node)


static func _on_node_added(node: Node) -> void:
	var item: WorldItem = node as WorldItem
	if item != null:
		_attach.call_deferred(item.get_instance_id())


static func _attach(id: int) -> void:
	# The item may be freed before the deferred call runs (a test, a level swap): the id then names nothing.
	var item: WorldItem = instance_from_id(id) as WorldItem
	if item == null or not item.is_inside_tree() or item.data == null:
		return
	if item.data.tool == ItemData.Tool.SHOTGUN and ShotgunState.of(item) == null:
		ShotgunState.attach(item, DEFAULT_SHELLS)
		return
	var path: String = item.data.resource_path
	if DEFAULT_LITRES.has(path) and FuelCan.of(item) == null:
		FuelCan.attach(item, DEFAULT_LITRES[path])
