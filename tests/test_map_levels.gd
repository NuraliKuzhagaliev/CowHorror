extends GutTest
## The automated level check (docs/MAP_RULES.md): every level of `Main.LEVELS` is built in its own physics world and
## checked for map bounds, holes in the ground, spawn points inside geometry and a closed wall ring. A new level is
## checked as soon as it is added to that list. One level only:
##   -gselect=test_map_levels -gunit_test_name=n1_station  (parameter index printed in the log)

const MAIN: Script = preload("res://core/main.gd")
const HOLE_STEP: float = 3.0
const RING_STEP: float = 1.0
## Gaps between two fixed boxes narrower than this but wider than a crack can catch a body (report only).
const NARROW: float = 0.6
const CRACK: float = 0.08

var _view: SubViewport
var _level: Node3D
var _bounds: MapBounds


func after_each() -> void:
	if is_instance_valid(_view):
		_view.free()
	_view = null
	await wait_process_frames(2)


func _build(path: String) -> void:
	SeedService.seed_value = 4242
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.size = Vector2i(64, 64)
	add_child(_view)
	for helper: Node in [NoiseSystem.new(), Notebook.new(), TapeLog.new(), DialogueDirector.new(), ChapterDirector.new()]:
		_view.add_child(helper)
	_level = (load(path) as PackedScene).instantiate() as Node3D
	_view.add_child(_level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var found: Array[Node] = _level.find_children(MapBounds.NODE_NAME, "Node3D", true, false)
	_bounds = null if found.is_empty() else found[0] as MapBounds


func _space() -> PhysicsDirectSpaceState3D:
	return _level.get_world_3d().direct_space_state


func _spawns() -> Array[Vector3]:
	var first: Vector3 = _level.get(&"spawn_point") as Vector3 if _level.get(&"spawn_point") is Vector3 else MAIN.SPAWN_POINT
	var step: Vector3 = _level.get(&"spawn_step") as Vector3 if _level.get(&"spawn_step") is Vector3 else Vector3.RIGHT
	var found: Array[Vector3] = []
	for slot: int in 4:
		found.append(first + step * MAIN.SPAWN_SPACING * slot)
	if _level.scene_file_path.ends_with("farm.tscn"):
		for slot: int in 4:
			found.append(FarmLayout.SPAWN_CH5 + FarmLayout.SPAWN_STEP_CH5 * slot)
	return found


## Everything a player has to be able to reach, and every place a monster is sent to.
func _key_points() -> Dictionary:
	var found: Dictionary = {}
	for node: Node in _level.find_children("*", "Node3D", true, false):
		if node is Interactable or node is Checkpoint or node is Vehicle:
			found[str(_level.get_path_to(node))] = (node as Node3D).global_position
		elif node is WorldItem and not (node as WorldItem).dormant and (node as WorldItem).state == WorldItem.State.IN_WORLD:
			found[str(_level.get_path_to(node))] = (node as Node3D).global_position
		elif node is Marker3D and not node.get_groups().is_empty():
			found[str(_level.get_path_to(node))] = (node as Node3D).global_position
	return found


func _holes() -> PackedVector2Array:
	var holes: PackedVector2Array = PackedVector2Array()
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	ray.exclude = [_bounds.body.get_rid()]
	for one: PackedVector2Array in _bounds.rings:
		var box: Rect2 = Rect2(one[0], Vector2.ZERO)
		for corner: Vector2 in one:
			box = box.expand(corner)
		var x: float = box.position.x + 0.37
		while x < box.end.x:
			var z: float = box.position.y + 0.41
			while z < box.end.y:
				var at: Vector3 = Vector3(x, 0.0, z)
				if _bounds.contains(at) and _bounds.edge_distance(at) > 0.6:
					ray.from = Vector3(x, 2.5, z)
					ray.to = Vector3(x, _bounds.config.kill_y, z)
					if _space().intersect_ray(ray).is_empty():
						holes.append(Vector2(x, z))
				z += HOLE_STEP
			x += HOLE_STEP
	return holes


func _in_wall(at: Vector3) -> bool:
	var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	query.position = at
	query.collision_mask = 1
	for hit: Dictionary in _space().intersect_point(query, 8):
		if hit["collider"] == _bounds.body:
			return true
	return false


## Samples along the ring that are not backed by a wall, or where the wall sticks into the map.
func _ring_faults() -> PackedStringArray:
	var faults: PackedStringArray = PackedStringArray()
	for ring: PackedVector2Array in _bounds.rings:
		_faults_of(ring, faults)
	return faults


func _faults_of(ring: PackedVector2Array, faults: PackedStringArray) -> void:
	for index: int in ring.size():
		var from: Vector2 = ring[index]
		var to: Vector2 = ring[(index + 1) % ring.size()]
		var along: Vector2 = (to - from).normalized()
		var out: Vector2 = Vector2(-along.y, along.x)
		if Geometry2D.is_point_in_polygon((from + to) / 2.0 + out * 0.05, ring):
			out = -out
		var walked: float = 0.05
		while walked < from.distance_to(to):
			var on: Vector2 = from + along * walked
			for height: float in [_bounds.config.kill_y + 0.5, 1.0, 20.0]:
				if not _in_wall(Vector3(on.x + out.x * 0.1, height, on.y + out.y * 0.1)):
					faults.append("open at %s y %.0f" % [on, height])
			var inner: Vector2 = on - out * 0.3
			if _bounds.edge_distance(Vector3(inner.x, 0.0, inner.y)) > 0.25 and _in_wall(Vector3(inner.x, 1.0, inner.y)):
				faults.append("wall sticks in at %s" % inner)
			walked += RING_STEP


func _narrow_gaps() -> PackedStringArray:
	var boxes: Array[AABB] = []
	for node: Node in _level.find_children("*", "CollisionShape3D", true, false):
		var shape: CollisionShape3D = node as CollisionShape3D
		var owner_body: StaticBody3D = shape.get_parent() as StaticBody3D
		if owner_body == null or owner_body == _bounds.body or owner_body is AnimatableBody3D or owner_body.collision_layer & 1 == 0:
			continue
		var box: BoxShape3D = shape.shape as BoxShape3D
		if box == null:
			continue
		var world: AABB = shape.global_transform * AABB(-box.size / 2.0, box.size)
		# Only what reaches into the height of a walking body.
		if world.end.y > 0.4 and world.position.y < 1.5:
			boxes.append(world)
	var found: PackedStringArray = PackedStringArray()
	for a: int in boxes.size():
		for b: int in range(a + 1, boxes.size()):
			var first: AABB = boxes[a]
			var second: AABB = boxes[b]
			var gap_x: float = maxf(second.position.x - first.end.x, first.position.x - second.end.x)
			var gap_z: float = maxf(second.position.z - first.end.z, first.position.z - second.end.z)
			var overlap: float = 0.0
			var gap: float = 0.0
			if gap_x > CRACK and gap_x < NARROW:
				gap = gap_x
				overlap = -gap_z
			elif gap_z > CRACK and gap_z < NARROW:
				gap = gap_z
				overlap = -gap_x
			if gap > 0.0 and overlap > 0.3:
				var middle: Vector3 = (first.get_center() + second.get_center()) / 2.0
				found.append("%.2f m near (%.1f, %.1f)" % [gap, middle.x, middle.z])
	return found


func test_level(path: String = use_parameters(MAIN.LEVELS)) -> void:
	await _build(path)
	# Known, harmless engine warnings of the navigation bakes (docs/PROJECT_CONTEXT.md).
	for error: Variant in get_errors():
		if error.contains_text("voxel units"):
			error.handled = true
	var level_name: String = path.get_file().get_basename()
	assert_not_null(_bounds, "%s has map bounds (MapBounds.add_to at the end of its _ready)" % level_name)
	if _bounds == null:
		return

	for spawn: Vector3 in _spawns():
		assert_true(_bounds.contains(spawn) and _bounds.edge_distance(spawn) > 1.0, "%s: spawn %s is inside the walls" % [level_name, spawn])
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = 0.3
		capsule.height = Stance.STAND_HEIGHT
		var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.collision_mask = 1
		query.transform = Transform3D(Basis(), spawn + Vector3.UP * (Stance.STAND_HEIGHT / 2.0 + 0.05))
		var inside: PackedStringArray = PackedStringArray()
		for hit: Dictionary in _space().intersect_shape(query, 4):
			if not hit["collider"] is Vehicle:
				inside.append(str(_level.get_path_to(hit["collider"] as Node)))
		assert_eq(inside.size(), 0, "%s: spawn %s is inside %s" % [level_name, spawn, inside])

	var outside: PackedStringArray = PackedStringArray()
	var points: Dictionary = _key_points()
	for key: String in points:
		if not _bounds.contains(points[key] as Vector3):
			outside.append("%s %s" % [key, points[key]])
	assert_eq(outside.size(), 0, "%s: outside the walls: %s" % [level_name, "; ".join(outside.slice(0, 12))])

	var faults: PackedStringArray = _ring_faults()
	assert_eq(faults.size(), 0, "%s: wall ring: %s" % [level_name, "; ".join(faults.slice(0, 8))])

	var holes: PackedVector2Array = _holes()
	if not holes.is_empty():
		var rows: Dictionary = {}
		for hole: Vector2 in holes:
			var row: float = snappedf(hole.y, 40.0)
			var span: Vector2 = rows.get(row, Vector2(hole.x, hole.x))
			rows[row] = Vector2(minf(span.x, hole.x), maxf(span.y, hole.x))
		gut.p("HOLEROWS %s %s" % [level_name, rows])
	assert_eq(holes.size(), 0, "%s: %d holes in the ground, first %s" % [level_name, holes.size(), holes.slice(0, 12)])

	var narrow: PackedStringArray = _narrow_gaps()
	gut.p("MAPCHECK %s: ring %d corners, %d key points, %d holes, %d narrow gaps %s" % [
		level_name, _bounds.ring.size(), points.size(), holes.size(), narrow.size(), "; ".join(narrow.slice(0, 20))])
