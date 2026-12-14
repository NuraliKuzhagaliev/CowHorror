extends GutTest
## The chapter 3 graybox: what is in it, per player count, and what stops whom.

const LEVEL: PackedScene = preload("res://levels/ch3_hunt/ch3_hunt.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player


func before_each() -> void:
	SeedService.seed_value = 4242
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(ChapterDirector.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 5.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _items_named(prefix: String) -> int:
	var count: int = 0
	for node: Node in _level.get_children():
		if node is WorldItem and String(node.name).begins_with(prefix):
			count += 1
	return count


func test_the_level_builds_with_a_spawn_and_three_checkpoints() -> void:
	assert_eq(_level.spawn_point, Ch3Layout.SPAWN)
	var ids: Array[String] = []
	for node: Node in _level.get_children():
		if node is Checkpoint:
			ids.append((node as Checkpoint).checkpoint_id)
			assert_eq((node as Checkpoint).level_index, Chapters.level_index(3))
	ids.sort()
	assert_eq(ids, ["cp3_0", "cp3_1", "cp3_2"] as Array[String])


func test_the_kit_and_the_resources_for_one_player() -> void:
	assert_eq(_level.team, 1)
	assert_eq(_items_named("Kit_flare_pistol"), 1)
	assert_eq(_items_named("Kit_flare_round"), 2)
	assert_eq(_items_named("FoundFlare"), 0)
	assert_eq(_items_named("Battery"), 1)
	assert_eq(_items_named("Firecrackers"), 1)
	assert_eq(_items_named("Bottle"), 8)
	assert_eq(_items_named("Stone"), 8)
	assert_eq(_level.chase.bikes.size(), 1)


func test_the_phone_is_the_evidence_e3_and_the_watch_is_e4() -> void:
	assert_eq(_level.phone.data.evidence_id, &"E3")
	assert_eq((_level.get_node("Wristwatch") as WorldItem).data.evidence_id, &"E4")


func test_zorka_has_no_hiding_spot_checks_and_no_farmer_exists() -> void:
	assert_false(_level.zorka.checks_enabled)
	assert_eq(get_tree().get_nodes_in_group(&"monsters").size(), 1, "one monster only")


func test_the_phone_gate_holds_until_the_phone_is_found() -> void:
	assert_eq(_level.chase.phone_gate.collision_layer, 1)
	ChapterDirector.current.collect_evidence(&"E3")
	await wait_physics_frames(2)
	assert_eq(_level.chase.phone_gate.collision_layer, 0)


func test_the_cutters_follow_the_seed_into_one_of_two_toolboxes() -> void:
	for seed_value: int in [1, 2, 3, 4, 5, 6, 7]:
		SeedService.seed_value = seed_value
		await wait_process_frames(2)
		var spot: Vector3 = Ch3Layout.TOOLBOX_SPOTS[Ch3Rules.toolbox_spot(seed_value)]
		assert_lt((_level.cutters as WorldItem).global_position.distance_to(spot + Vector3(0.0, 0.6, 0.0)), 0.1, "seed %d" % seed_value)


func test_the_navigation_mesh_is_baked_and_the_fence_stops_her() -> void:
	var region: NavigationRegion3D = _level.world.region
	assert_gt(region.navigation_mesh.get_polygon_count(), 50)
	await wait_physics_frames(3)
	var map: RID = region.get_navigation_map()
	var south: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(-70.0, 0.0, -1440.0))
	var north: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(-70.0, 0.0, -1500.0))
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, south, north, true)
	assert_gt(path[path.size() - 1].distance_to(north), 3.0, "the fence is closed and the gate is narrower than she is")
	var ramp_top: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(Ch3Layout.RAMP_SOUTH_X, 0.0, -1136.0))
	var floor_point: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(Ch3Layout.RAMP_SOUTH_X + 10.0, -2.5, -1150.0))
	var down: PackedVector3Array = NavigationServer3D.map_get_path(map, ramp_top, floor_point, true)
	assert_lt(down[down.size() - 1].distance_to(floor_point), 1.5, "she can walk down the south ramp into the canal")


func test_the_sunflower_field_and_the_reeds_are_conceal_volumes() -> void:
	assert_true(ConcealVolume.any_contains(get_tree(), Vector3(-70.0, 0.5, -1250.0)))
	assert_true(ConcealVolume.any_contains(get_tree(), Vector3(Ch3Layout.BRIDGE_X - 28.0, -2.0, Ch3Layout.CANAL_SOUTH_Z - 2.5)))
	assert_false(ConcealVolume.any_contains(get_tree(), Vector3(0.0, 0.5, -100.0)))


func test_two_hiding_spots_hold_two_players_each() -> void:
	for spot_name: String in ["BridgeSpot", "CombineCab"]:
		var spot: HideSpot = _level.get_node(spot_name) as HideSpot
		assert_eq(spot.capacity, 2, spot_name)
	assert_true(get_tree().get_nodes_in_group(&"hide_spots").size() >= 2)
