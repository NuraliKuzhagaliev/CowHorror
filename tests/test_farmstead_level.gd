extends GutTest
## The artist's farm as a level: closed, every place of chapter 2 can be reached, and its doors work.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const LEVEL_INDEX: int = 14
## Where the story of the chapter sends players on foot.
const PLACES: Array[String] = [
	"spawn_farm", "trigger_cow_stop_fence", "marker_fence_crawl_out", "marker_fence_crawl_in", "marker_farmer_first_seen",
	"marker_farmer_spawn", "marker_house_main_door", "marker_house_north_door", "marker_house_west_door", "marker_bedroom_door",
	"marker_cellar_hatch", "marker_friend_body", "marker_garage_back_door", "marker_passage_house_cowshed", "marker_gate_lock",
	"marker_exit_stall", "marker_exit_end", "trigger_cowshed_heads", "cage_barn_01", "cage_barn_02", "cage_barn_03",
	"part_spawn_battery_01", "part_spawn_wheel_01", "part_spawn_fuel_can_01", "farmer_hangar_patrol_04",
]

var _level: Node3D


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	await wait_physics_frames(4)


func after_all() -> void:
	_level.free()


func test_it_is_in_the_list_of_levels() -> void:
	var levels: Array = (load("res://core/main.gd") as Script).get_script_constant_map()["LEVELS"]
	assert_eq(levels[LEVEL_INDEX], LEVEL.resource_path)


func test_the_doors_of_the_map_are_hung() -> void:
	var farm: Node3D = _level.get(&"farm") as Node3D
	for entry: Array in FarmsteadKit.DOORS.values():
		var door: Door = farm.get_node_or_null(NodePath(String(entry[0]))) as Door
		assert_not_null(door, entry[0])
		if door != null:
			assert_eq(door.is_locked, String(entry[0]) in FarmsteadKit.LOCKED, entry[0])


## Runs last: the doors are taken out of the way for it.
func test_a_walk_over_the_farm_finds_no_way_out_and_reaches_every_place() -> void:
	var farm: Node3D = _level.get(&"farm") as Node3D
	for entry: Array in FarmsteadKit.DOORS.values():
		if not String(entry[0]) in FarmsteadKit.LOCKED:
			(farm.get_node(NodePath(String(entry[0]))) as Door).free()
	await wait_physics_frames(3)
	var bounds: MapBounds = _level.get_node(MapBounds.NODE_NAME) as MapBounds
	var reached: PackedVector3Array = []
	# Standing up, from the corn: the fence is closed all round (the gap is for crouching, the gate for the pickup).
	var outside: PackedVector3Array = []
	var out: PackedVector3Array = WalkFlood.leaks(bounds, [_level.get(&"spawn_point") as Vector3], -4.4, outside)
	assert_eq(out.size(), 0, "ways out of the map, by 20 m square: %s, the first %s" % [WalkFlood.summary(out), out.slice(0, 12)])
	# Steps right on the fence line are the walk's grid touching the planks; a way in goes deeper.
	var yard: Rect2 = FarmFence.YARD.grow(-1.0)
	for step: Vector3 in outside:
		if yard.has_point(Vector2(step.x, step.z)) and step.y > -1.0:
			fail_test("a way into the yard at %s" % step)
			break
	# Through the gap: the yard.
	out = WalkFlood.leaks(bounds, [FarmFence.inside_spot() + Vector3.UP * 0.4], -4.4, reached)
	assert_eq(out.size(), 0, "ways out of the map, by 20 m square: %s, the first %s" % [WalkFlood.summary(out), out.slice(0, 12)])
	for place: String in PLACES:
		var at: Vector3 = SteppeKit.marker(farm, place)
		var best: float = INF
		# The way in through the corn and the road out past the gate are both outside the fence.
		for step: Vector3 in reached if FarmFence.is_inside(at) else outside:
			best = minf(best, step.distance_to(at))
		assert_lt(best, 1.6, "%s is reachable" % place)
	for step: Vector3 in reached:
		if step.y < -2.0 and step.x > 78.0 and step.z < -82.0:
			fail_test("the basement is open at %s" % step)
			break


func test_no_plaster_hangs_in_the_middle_of_the_living_room() -> void:
	var farm: Node3D = autofree(FarmsteadKit.MODEL.instantiate()) as Node3D
	var plaster: MeshInstance3D = farm.find_child(FarmsteadKit.PLASTER_MESH, true, false) as MeshInstance3D
	var box: AABB = plaster.transform.affine_inverse() * FarmsteadKit.LOOSE_PLASTER
	var before: int = _corners(plaster.mesh)
	var after: int = _corners(FarmsteadKit.without_inside(plaster.mesh, box))
	assert_between(before - after, 100 * 3, 400 * 3, "the ring is gone and nothing else")


func _corners(mesh: Mesh) -> int:
	var total: int = 0
	for surface: int in mesh.get_surface_count():
		total += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	return total


## On foot, with nothing but the forward key: over the thresholds of all three open doors of the house.
func test_a_player_walks_into_the_house_through_every_door() -> void:
	add_child_autofree(DeathDirector.new())
	(_level.get(&"story") as Node).set_physics_process(false)
	var player: Player = add_child_autofree((load("res://game/player/player.tscn") as PackedScene).instantiate()) as Player
	var ways: Dictionary[String, Array] = {
		"main": [Vector3(75.2, 0.3, -39.9), Vector3(-1.0, 0.0, 0.0)], "north": [Vector3(67.1, 0.4, -61.0), Vector3(0.0, 0.0, 1.0)],
		"west": [Vector3(43.8, 0.3, -50.0), Vector3(1.0, 0.0, 0.0)],
	}
	for door: Node in (_level.get(&"farm") as Node).find_children("House*Door", "", false, false):
		(door as Door).process_mode = Node.PROCESS_MODE_DISABLED
		for shape: Node in door.find_children("*", "CollisionShape3D", true, false):
			(shape as CollisionShape3D).disabled = true
	for way: String in ways:
		var ahead: Vector3 = ways[way][1]
		player.respawn.rpc_id(1, ways[way][0] as Vector3)
		player.rotation.y = atan2(-ahead.x, -ahead.z)
		await wait_physics_frames(6)
		Input.action_press(&"move_forward")
		await wait_seconds(1.1)
		Input.action_release(&"move_forward")
		assert_gt((player.global_position - (ways[way][0] as Vector3)).dot(ahead), 2.3, "%s: stopped at %s" % [way, player.global_position])
		assert_gt(player.global_position.y, 0.5, "%s: on the floor of the house" % way)
