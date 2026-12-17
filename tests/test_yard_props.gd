extends GutTest
## The clutter of the station's yard: solid, standing on something, inside nothing, and out of everyone's way.

## Half a body and a little air (m).
const CLEAR: float = 0.55
## How far a prop's bottom may be from what carries it (m).
const REST: float = 0.04
var _level: Node3D
var _props: Node3D


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/riverside_road/riverside_road.tscn").instantiate())
	await wait_physics_frames(3)
	_props = _level.get_node(^"RiversideFar/YardProps") as Node3D


## A prop's tight box in the shop's own frame (x along its front, z out of its door, y above the yard).
func _box_of(model: Node3D) -> AABB:
	return YardProps.bounds_of(model, YardProps.shop_frame().affine_inverse() * model.transform)


func test_every_prop_is_placed_and_solid() -> void:
	assert_eq(_props.get_child_count(), YardProps.PLACES.size())
	for model: Node in _props.get_children():
		assert_eq(model.find_children("*", "StaticBody3D", true, false).size(), 1, str(model.name))


func test_every_prop_rests_on_something() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var station: Node3D = _props.get_parent() as Node3D
	for model: Node3D in _props.get_children():
		var own: StaticBody3D = model.find_children("*", "StaticBody3D", true, false)[0] as StaticBody3D
		var at: Vector3 = model.position
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			station.to_global(at + Vector3.UP * 0.1), station.to_global(at + Vector3.DOWN), 1, [own.get_rid()])
		var hit: Dictionary = space.intersect_ray(query)
		assert_false(hit.is_empty(), "%s at %s: nothing under it" % [model.name, at])
		if not hit.is_empty():
			var under: float = station.to_local(hit["position"] as Vector3).y
			assert_almost_eq(at.y, under, REST, "%s at %s floats or sinks" % [model.name, at])


func test_no_prop_is_inside_a_wall_or_another_prop() -> void:
	var shop: Rect2 = Rect2(-YardProps.WALL_U, YardProps.WALL_BACK, 2.0 * YardProps.WALL_U,
		YardProps.WALL_FRONT - YardProps.WALL_BACK)
	var models: Array[Node] = _props.get_children()
	for index: int in models.size():
		var model: Node3D = models[index] as Node3D
		var box: AABB = _box_of(model).grow(-0.005)
		assert_false(shop.intersects(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)),
			"%s at %s is in the shop's wall" % [model.name, box.position])
		for other: int in range(index + 1, models.size()):
			assert_false(box.intersects(_box_of(models[other] as Node3D).grow(-0.005)), "%s %s cuts into %s %s" % [
				model.name, box.position, models[other].name, _box_of(models[other] as Node3D).position])


func test_a_prop_by_a_wall_stands_by_it() -> void:
	for model: Node3D in _props.get_children():
		var box: AABB = _box_of(model)
		var off: float = 0.0
		match str(model.get_meta(&"side")):
			"east":
				off = box.position.x - YardProps.WALL_U
			"back":
				off = YardProps.WALL_BACK - box.end.z
			"front":
				off = box.position.z - YardProps.WALL_FRONT
			_:
				continue
		assert_almost_eq(off, float(model.get_meta(&"gap")), 0.005, "%s at %s" % [model.name, box.position])


## The numbers above must match the walls that are seen, or every gap is wrong.
func test_the_walls_are_where_the_props_think() -> void:
	var station: Node3D = _props.get_parent() as Node3D
	var faces: PackedVector3Array = []
	for name_of: String in ["azs_shop_walls_out", "azs_shop_glass"]:
		var mesh: MeshInstance3D = station.find_child(name_of, true, false) as MeshInstance3D
		var to: Transform3D = (YardProps.shop_frame().affine_inverse() * station.global_transform.affine_inverse()
			* mesh.global_transform)
		for vertex: Vector3 in mesh.mesh.get_faces():
			faces.append(to * vertex)
	for ray: Array in [[Vector3(20, 0.5, 2.0), Vector3.LEFT, YardProps.WALL_U],
			[Vector3(2.0, 0.5, -20), Vector3.BACK, YardProps.WALL_BACK],
			[Vector3(4.7, 0.5, 20), Vector3.FORWARD, YardProps.WALL_FRONT]]:
		var from: Vector3 = ray[0]
		var best: float = INF
		for index: int in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(from, ray[1], faces[index], faces[index + 1],
				faces[index + 2])
			if hit != null:
				best = minf(best, from.distance_to(hit as Vector3))
		var at: Vector3 = from + (ray[1] as Vector3) * best
		var found: float = at.x if absf((ray[1] as Vector3).x) > 0.5 else at.z
		assert_almost_eq(found, float(ray[2]), 0.06, "the wall met from %s" % from)


func test_the_bench_has_its_back_to_the_wall() -> void:
	for model: Node3D in _props.get_children():
		if not model.scene_file_path.ends_with("bench.glb"):
			continue
		var frame: Transform3D = YardProps.shop_frame().affine_inverse()
		assert_almost_eq(model.rotation.y, YardProps.SHOP_YAW, 0.001, "parallel to the wall")
		# The backrest is the tall side: its topmost vertices say where it is.
		var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var top: Vector3 = Vector3.ZERO
		var count: int = 0
		for vertex: Vector3 in mesh.mesh.get_faces():
			if vertex.y > mesh.get_aabb().end.y - 0.1:
				top += vertex
				count += 1
		var back: Vector3 = frame * (model.transform * (top / count))
		assert_lt(back.z, (frame * model.position).z, "the backrest is on the shop's side")
		assert_gt(back.z, YardProps.WALL_FRONT, "and not inside the wall")


func test_no_prop_stands_in_anyones_way() -> void:
	var ways: Array[PackedVector3Array] = [
		RiversideStory.ROUTE_FAR, RiversideStory.WAY_IN, RiversideStory.ROUTE_BACK]
	for model: Node3D in _props.get_children():
		var box: AABB = _box_of(model)
		var flat: Rect2 = Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(CLEAR)
		for way: PackedVector3Array in ways:
			for index: int in way.size() - 1:
				for step: int in 101:
					var at: Vector3 = way[index].lerp(way[index + 1], step / 100.0)
					if flat.has_point(Vector2(at.x, at.z)):
						fail_test("%s at %s is in the way at %s" % [model.name, model.position, at])
						return
	pass_test("the ways are clear")
