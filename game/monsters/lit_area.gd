class_name LitArea
extends Node3D
## A lit place (yard floodlights, a lit room): a player inside counts as "lit" for the monsters'
## eyes (cow 20 m, farmer 30 m) even with the flashlight off (docs/TECH_ARCHITECTURE.md section 7,
## docs/MECHANICS_AUDIT.md MA-30). Levels add one box per floodlight pool or lit room.

const GROUP: StringName = &"lit_areas"

## The box, centred on the node, in metres.
@export var size: Vector3 = Vector3(10.0, 4.0, 10.0)


func _ready() -> void:
	add_to_group(GROUP)


func contains(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	return absf(local.x) <= size.x / 2.0 and absf(local.y) <= size.y / 2.0 and absf(local.z) <= size.z / 2.0


## True when the point is inside any lit area of the tree.
static func any_contains(tree: SceneTree, point: Vector3) -> bool:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as LitArea).contains(point):
			return true
	return false
