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


## The triangle under the roof at the end of a building has a side for those within too: one stood in the barn and saw the sky.
func test_the_gables_are_shut_from_within_and_without() -> void:
	for gable: Array in [
		["farm_barn-col", Vector3(9.0, 4.2, -68.0)], ["farm_barn-col", Vector3(23.0, 4.2, -68.0)],
		["farm_house-col", Vector3(46.85, 8.5, -45.0)], ["farm_house-col", Vector3(72.15, 8.5, -45.0)],
	]:
		var at: Vector3 = gable[1] as Vector3
		var looks: Array[float] = _sides_of(str(gable[0]), at)
		assert_true(looks.has(1.0) and looks.has(-1.0), "%s at %s is seen from %s" % [gable[0], at, looks])


## Which way along X the faces look that are here: 1, -1.
func _sides_of(called: String, at: Vector3) -> Array[float]:
	var found: Array[float] = []
	for node: Node in _level.find_children(called.trim_suffix("-col") + "*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var faces: PackedVector3Array = mesh.global_transform * mesh.mesh.get_faces()
		for first: int in range(0, faces.size(), 3):
			if Geometry3D.segment_intersects_triangle(at - Vector3(0.05, 0.0, 0.0), at + Vector3(0.05, 0.0, 0.0), faces[first], faces[first + 1], faces[first + 2]) != null:
				found.append(signf((faces[first + 2] - faces[first]).cross(faces[first + 1] - faces[first]).x))
	return found
