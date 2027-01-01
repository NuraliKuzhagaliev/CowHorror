extends GutTest
## Nothing that is to be found on the farm hangs in the air: under every item's model, where it is seen, is what it lies on. (The petrol can stood
## 23 cm over the floor: its model was not in the middle of its box.) The artist's own things are searched by tools/farm/farm_faults.py.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
## A model may end so far over what it lies on, or so deep in it.
const AIR: float = 0.035
const DEEP: float = 0.06

var _level: Node3D


func before_each() -> void:
	_level = add_child_autofree(LEVEL.instantiate()) as Node3D
	(_level.get(&"story") as Node).set_physics_process(false)
	(_level.get(&"scares") as Node).set_physics_process(false)
	await wait_seconds(2.5)


## The box round everything of the item that is drawn, in the world.
func _seen(item: WorldItem) -> AABB:
	var whole: AABB = AABB()
	for node: Node in item.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		whole = box if whole.size == Vector3.ZERO else whole.merge(box)
	return whole


func test_every_item_lies_on_something() -> void:
	var looked_at: int = 0
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if item == null or not _level.is_ancestor_of(item) or item.dormant or item.is_hung or not item.visible:
			continue
		if item.freeze and item.name == "PartKey":
			# On its nail.
			continue
		var box: AABB = _seen(item)
		if box.size == Vector3.ZERO:
			continue
		looked_at += 1
		var is_held_up: bool = false
		for across: Vector2 in [Vector2.ZERO, Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, -0.3)]:
			var from: Vector3 = box.get_center() + Vector3(box.size.x * across.x, 0.0, box.size.z * across.y)
			from.y = box.position.y + DEEP
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (DEEP + AIR))
			var without: Array[RID] = [item.get_rid()]
			query.exclude = without
			if not space.intersect_ray(query).is_empty():
				is_held_up = true
				break
		assert_true(is_held_up, "%s at %s lies on nothing" % [item.name, item.global_position])
	assert_gt(looked_at, 20)
