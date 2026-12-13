class_name ConcealVolume
extends Node3D
## Tall plants (sunflowers, reeds): a crouching player inside cannot be SEEN, but still be
## heard (docs/GDD.md 9.2, 9.7). `Zorka._has_line_of_sight` asks every volume in the group before it looks (cow and farmer).

const GROUP: StringName = &"conceal_volumes"

## The box, centred on the node, in metres.
@export var size: Vector3 = Vector3(10.0, 2.2, 10.0)


func _ready() -> void:
	add_to_group(GROUP)


## Whether a world point is inside the box.
func contains(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	return absf(local.x) <= size.x / 2.0 and absf(local.y) <= size.y / 2.0 and absf(local.z) <= size.z / 2.0


## True when the point is inside any volume of the tree.
static func any_contains(tree: SceneTree, point: Vector3) -> bool:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as ConcealVolume).contains(point):
			return true
	return false


## Whether a player is hidden from a monster's EYES by tall plants: crouched inside a volume and
## not right next to the monster (`Ch3Rules.is_concealed`). Every monster uses this, not only the
## chapter 3 cow (docs/GDD.md 9.2, 9.7). Ears are not affected.
static func hides(tree: SceneTree, player: Player, distance: float) -> bool:
	var stance: Stance = player.get_node_or_null(^"%Stance") as Stance
	var crouched: bool = stance != null and stance.is_crouched
	var inside: bool = any_contains(tree, player.global_position + Vector3.UP * 0.5)
	return Ch3Rules.is_concealed(inside, crouched, distance)
