class_name LitArea
extends Node3D
## A lit place (yard floodlights, a lit room): a player inside counts as "lit" for the monsters'
## eyes (cow 20 m, farmer 30 m) even with the flashlight off (docs/TECH_ARCHITECTURE.md section 7,
## docs/MECHANICS_AUDIT.md MA-30). Levels add one box per floodlight pool or lit room.

const GROUP: StringName = &"lit_areas"

## The box, centred on the node, in metres.
@export var size: Vector3 = Vector3(10.0, 4.0, 10.0)
## The lamps this pool of light comes from: it counts only while one of them is on. Empty = always lit.
var lamps: Array[Light3D] = []


func _ready() -> void:
	add_to_group(GROUP)


## Whether the place is lit now: no lamps named, or at least one of them on.
func is_lit() -> bool:
	if lamps.is_empty():
		return true
	for lamp: Light3D in lamps:
		if is_instance_valid(lamp) and lamp.is_visible_in_tree():
			return true
	return false


func contains(point: Vector3) -> bool:
	if not is_lit():
		return false
	var local: Vector3 = to_local(point)
	return absf(local.x) <= size.x / 2.0 and absf(local.y) <= size.y / 2.0 and absf(local.z) <= size.z / 2.0


## True when the point is inside any lit area of the tree.
static func any_contains(tree: SceneTree, point: Vector3) -> bool:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as LitArea).contains(point):
			return true
	return false
