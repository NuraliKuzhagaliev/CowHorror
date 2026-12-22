extends GutTest
## Real physics on the riverside start of chapter 1 (levels/ch1_steppe): a bike and a walker follow
## Ch1Rules.arman_route() through the real collision of the glb and the graybox steppe, and the
## invisible bounds keep everybody inside. Slow tests (about 2 minutes); numbers are in docs/PHYSICS_AUDIT.md.

const LEVEL: PackedScene = preload("res://levels/ch1_steppe/ch1_steppe.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const LOOKAHEAD: float = 7.0
const PRINT_NUMBERS: bool = true
## Map v15: the grey walkway lies 0.12 m above the red bike path. The last leg to the old steppe (z 14 to 0) leaves the
## path and goes up that kerb; a wheel and a foot must take it, a real step or a gap must still fail.
const KERB: float = 0.13

var _level: Node3D
var _player: Player
var _route: PackedVector3Array = Ch1Rules.arman_route()


func before_each() -> void:
	SeedService.seed_value = 4242
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	add_child_autofree(ChapterDirector.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = (_level.get("spawn_point") as Vector3) + Vector3(0.0, 0.0, 4.0)
	add_child_autofree(_player)
	await get_tree().physics_frame


func after_each() -> void:
	for action: StringName in [&"move_forward", &"move_left", &"move_right", &"sprint"]:
		Input.action_release(action)


## Steering strength (-1 left .. 1 right) that turns the flat `heading` towards `to`.
static func steer_towards(heading: Vector3, from: Vector3, to: Vector3) -> float:
	var want: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
	var flat: Vector3 = Vector3(heading.x, 0.0, heading.z)
	if want.length() < 0.01 or flat.length() < 0.01:
		return 0.0
	return clampf(-flat.signed_angle_to(want, Vector3.UP) * 2.5, -1.0, 1.0)


func _off_route(p: Vector3) -> float:
	var on: Vector3 = PathWalker.point_at(_route, PathWalker.project(_route, p))
	return Vector2(p.x, p.z).distance_to(Vector2(on.x, on.z))


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## The four parked bikes line up on the path; a walker test must not bump into them.
func _park_the_bikes_away() -> void:
	for index: int in 4:
		var parked: Vehicle = _level.get_node("Bike%d" % index) as Vehicle
		parked.collision_layer = 0
		parked.visible = false


func test_a_bike_rides_the_whole_riverside_route_at_full_speed() -> void:
	var bike: Vehicle = _level.get_node("Bike0") as Vehicle
	for index: int in range(1, 4):
		(_level.get_node("Bike%d" % index) as Vehicle).collision_layer = 0
	var seats: Array[int] = [1]
	bike._apply_occupants(seats)
	await get_tree().physics_frame
	var min_y: float = 1000.0
	var max_y: float = -1000.0
	var worst_off: float = 0.0
	var ticks: int = 0
	var seam_min: float = 1000.0
	var seam_max: float = -1000.0
	Input.action_press(&"move_forward")
	while ticks < 60 * 60 and bike.global_position.z > 0.5:
		var along: float = PathWalker.project(_route, bike.global_position)
		var target: Vector3 = PathWalker.point_at(_route, minf(along + LOOKAHEAD, PathWalker.length(_route)))
		var steer: float = steer_towards(-bike.global_basis.z, bike.global_position, target)
		Input.action_release(&"move_left")
		Input.action_release(&"move_right")
		Input.action_press(&"move_right" if steer > 0.0 else &"move_left", absf(steer))
		await get_tree().physics_frame
		ticks += 1
		var p: Vector3 = bike.global_position
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
		if ticks > 240:
			worst_off = maxf(worst_off, _off_route(p))
		if p.z < 30.0:
			seam_min = minf(seam_min, p.y)
			seam_max = maxf(seam_max, p.y)
	if PRINT_NUMBERS:
		print("PHYS bike route: %.1f s, y %.2f..%.2f, worst distance from the route line %.2f m, seam y %.3f..%.3f, end %s" % [
			ticks / 60.0, min_y, max_y, worst_off, seam_min, seam_max, bike.global_position])
	assert_lt(bike.global_position.z, 0.5, "the bike gets across the seam at the origin")
	assert_lt(ticks / 60.0, 36.0, "420 m at 14 m/s is about 31 s: nothing slowed it down")
	assert_gt(min_y, -0.1, "never below the ground")
	assert_between(max_y, 1.4, 1.9, "the 1.5 m hill was climbed")
	assert_lt(worst_off, 0.6, "stays on the 3 m path")
	assert_lt(seam_max - seam_min, KERB, "nothing but the kerb between the road and the steppe")
	assert_eq(bike.crashes, 0)


func _walk_between(from: Vector3, until_z: float, limit_seconds: float) -> Dictionary:
	_player.global_position = from + Vector3(0.0, 0.2, 0.0)
	await get_tree().physics_frame
	var stamina: Stamina = _player.get_node(^"%Stamina") as Stamina
	var ticks: int = 0
	var min_y: float = 1000.0
	var max_y: float = -1000.0
	var worst_off: float = 0.0
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while ticks < int(limit_seconds * 60.0) and _player.global_position.z > until_z:
		stamina.value = Stamina.MAXIMUM
		var along: float = PathWalker.project(_route, _player.global_position)
		var want: Vector3 = PathWalker.point_at(_route, minf(along + 3.0, PathWalker.length(_route))) - _player.global_position
		_player.rotation.y = atan2(-want.x, -want.z)
		await get_tree().physics_frame
		ticks += 1
		min_y = minf(min_y, _player.global_position.y)
		max_y = maxf(max_y, _player.global_position.y)
		if ticks > 120:
			worst_off = maxf(worst_off, _off_route(_player.global_position))
	return {"seconds": ticks / 60.0, "min_y": min_y, "max_y": max_y, "off": worst_off, "end": _player.global_position}


func test_a_walker_climbs_the_hill_and_comes_down_the_other_side() -> void:
	_park_the_bikes_away()
	var start: Vector3 = RiversideKit.ROUTE[2]
	var result: Dictionary = await _walk_between(start, 190.0, 60.0)
	if PRINT_NUMBERS:
		print("PHYS walker hill (sprint 5.2 m/s, z %.0f to 190): %s" % [start.z, result])
	assert_lt((result["end"] as Vector3).z, 190.0, "no getting stuck on the climb or the way down")
	assert_gt(float(result["max_y"]), 1.5, "reached the top of the hill")
	assert_gt(float(result["min_y"]), -0.2, "no falling through the path")
	assert_lt(float(result["off"]), 0.8, "stays on the path")
	assert_lt(float(result["seconds"]), 50.0, "a 1.5 degree hill does not slow a walker")


func test_a_walker_crosses_the_seam_between_the_road_and_the_steppe() -> void:
	_park_the_bikes_away()
	var start: Vector3 = PathWalker.point_at(_route, PathWalker.length(RiversideKit.ROUTE) - 60.0)
	var result: Dictionary = await _walk_between(start, -30.0, 25.0)
	if PRINT_NUMBERS:
		print("PHYS walker seam (60 m before the origin to 30 m after it): %s" % [result])
	assert_lt((result["end"] as Vector3).z, -30.0)
	assert_lt(float(result["max_y"]) - float(result["min_y"]), 0.45, "no step at the seam (the first 0.2 m is the drop onto the ground)")
	assert_lt(float(result["off"]), 0.6)


func test_the_ground_along_the_route_has_no_holes_and_no_steps() -> void:
	var holes: int = 0
	var worst_step: float = 0.0
	var last_y: float = 0.0
	var count: int = 0
	var along: float = 10.0
	while along < PathWalker.length(RiversideKit.ROUTE) + 40.0:
		var at: Vector3 = PathWalker.point_at(_route, along)
		var hit: Dictionary = _ray(at + Vector3(0.0, 1.5, 0.0), at + Vector3(0.0, -4.0, 0.0))
		if hit.is_empty():
			holes += 1
		else:
			var y: float = (hit["position"] as Vector3).y
			if count > 0:
				worst_step = maxf(worst_step, absf(y - last_y))
			last_y = y
			assert_lt(absf(y - at.y), 0.25, "the route's own height matches the ground at %s" % at)
		count += 1
		along += 1.0
	if PRINT_NUMBERS:
		print("PHYS ground along the route: %d samples, holes %d, worst height change per metre %.3f" % [count, holes, worst_step])
	assert_eq(holes, 0)
	assert_lt(worst_step, KERB, "the biggest change of height in one metre is the kerb of the walkway")


func test_the_invisible_bounds_keep_everything_inside_the_riverside() -> void:
	var runners: Array[CharacterBody3D] = []
	var along: float = 5.0
	while along < PathWalker.length(RiversideKit.ROUTE) - 5.0:
		var at: Vector3 = PathWalker.point_at(_route, along) + Vector3(0.0, 0.3, 0.0)
		for angle: int in 8:
			var runner: CharacterBody3D = CharacterBody3D.new()
			runner.collision_layer = 0
			runner.collision_mask = 1
			var shape: CollisionShape3D = CollisionShape3D.new()
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(0.5, 1.0, 1.9)
			shape.shape = box
			shape.position.y = 0.5
			runner.add_child(shape)
			runner.position = at
			runner.set_meta(&"dir", Vector3(sin(angle * PI / 4.0), 0.0, cos(angle * PI / 4.0)))
			_level.add_child(runner)
			runners.append(runner)
		along += 60.0
	for tick: int in 900:
		await get_tree().physics_frame
		for runner: CharacterBody3D in runners:
			var dir: Vector3 = runner.get_meta(&"dir") as Vector3
			runner.velocity.x = dir.x * 14.0
			runner.velocity.z = dir.z * 14.0
			runner.velocity.y -= 20.0 / 60.0
			runner.move_and_slide()
	var min_x: float = 1000.0
	var max_x: float = -1000.0
	var max_z: float = -1000.0
	var min_y: float = 1000.0
	for runner: CharacterBody3D in runners:
		var p: Vector3 = runner.global_position
		min_y = minf(min_y, p.y)
		max_z = maxf(max_z, p.z)
		if p.z > 5.0:
			min_x = minf(min_x, p.x)
			max_x = maxf(max_x, p.x)
	if PRINT_NUMBERS:
		print("PHYS bounds: %d runners at 14 m/s in 8 directions for 15 s: x %.0f..%.0f (while still on the riverside), max z %.0f, min y %.1f" % [
			runners.size(), min_x, max_x, max_z, min_y])
	assert_gt(min_y, -8.0, "nobody fell out of the world (the riverbed is at -6)")
	assert_lt(max_z, 490.0, "the west wall behind the start holds")
	assert_gt(min_x, -75.0, "the north wall holds")
	assert_lt(max_x, 135.0, "the far bank holds")
