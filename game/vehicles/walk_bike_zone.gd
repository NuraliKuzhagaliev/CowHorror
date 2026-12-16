class_name WalkBikeZone
extends Node
## A stretch where bikes are only walked (the broken bridge): riding into it puts the riders on their feet with the
## bike in their hands, and E on a bike there takes it by the handlebar instead of mounting. Host only.

const GROUP: StringName = &"walk_bike_zones"

var box: AABB


static func covers(tree: SceneTree, point: Vector3) -> bool:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as WalkBikeZone).box.has_point(point):
			return true
	return false


func _ready() -> void:
	add_to_group(GROUP)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike == null or bike.kind != Vehicle.Kind.BIKE or not box.has_point(bike.global_position):
			continue
		for peer: int in bike.occupants.duplicate():
			if peer != 0:
				bike.dismount_to_walk(peer)
