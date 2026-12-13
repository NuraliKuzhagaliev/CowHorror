class_name ItemKeeper
extends RefCounted
## Nothing can be lost (docs/CHAPTERS_SPEC.md 2.9): an item that falls out of the world goes back to where it
## started. The level remembers each item's home once, and the host calls `return_strays()` every second or so.

const HOME_META: StringName = &"home"
const FLOOR_Y: float = -3.0


static func remember_homes(tree: SceneTree, level: Node) -> void:
	for node: Node in tree.get_nodes_in_group(WorldItem.GROUP):
		if level.is_ancestor_of(node):
			node.set_meta(HOME_META, (node as WorldItem).global_position)


## Host: puts every item that fell below the world back at its home. Returns how many.
static func return_strays(tree: SceneTree, level: Node) -> int:
	var count: int = 0
	for node: Node in tree.get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if level.is_ancestor_of(item) and item.state == WorldItem.State.IN_WORLD and item.global_position.y < FLOOR_Y and item.has_meta(HOME_META):
			item.release(item.get_meta(HOME_META) as Vector3, Vector3.ZERO)
			count += 1
	return count
