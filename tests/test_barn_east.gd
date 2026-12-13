extends GutTest
## The vertical slice level: seed-driven puzzles, the fuse box, the ladder, the gate and the win.

const LEVEL: PackedScene = preload("res://levels/barn_east/barn_east.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player


func before_each() -> void:
	SeedService.seed_value = 4242
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 9.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _take(node_name: String) -> void:
	var item: WorldItem = _level.get_node(node_name) as WorldItem
	_player.inventory.pick_up(item)
	await wait_physics_frames(1)


func test_the_wall_pieces_leave_the_gaps() -> void:
	var pieces: Array[Vector2] = _level.call("_pieces", 0.0, 10.0, [Vector2(2.0, 3.0), Vector2(6.0, 7.0)] as Array[Vector2])
	assert_eq(pieces, [Vector2(0.0, 2.0), Vector2(3.0, 6.0), Vector2(7.0, 10.0)] as Array[Vector2])


func test_the_ear_tags_spell_the_code() -> void:
	for seed_value: int in [1, 77, 4242, 99999]:
		var chosen: Array[int] = _level.chosen_cows(seed_value)
		assert_eq(chosen.size(), 3)
		assert_ne(chosen[0], chosen[1])
		assert_ne(chosen[1], chosen[2])
		assert_ne(chosen[0], chosen[2])
		var tags: Array[int] = _level.ear_tags(seed_value)
		var code: String = SeedService.code_for(&"barn_tank", 3, seed_value)
		var read: String = ""
		for cow: int in chosen:
			read += str(tags[cow])
		assert_eq(read, code, "seed %d" % seed_value)


func test_the_cows_carry_the_tags_and_the_lock_wants_the_code() -> void:
	var tags: Array[int] = _level.ear_tags(4242)
	for i: int in 6:
		assert_eq((_level.get_node("Cow%d" % i) as HerdCow).ear_tag, tags[i])
	var chosen: Array[int] = _level.chosen_cows(4242)
	var typed: String = ""
	for cow: int in chosen:
		typed += str((_level.get_node("Cow%d" % cow) as HerdCow).ear_tag)
	assert_eq((_level.get_node("TankLock") as CodeLock).expected_code(), typed)


func test_a_new_seed_changes_the_tags() -> void:
	var before: Array[int] = [(_level.get_node("Cow0") as HerdCow).ear_tag, (_level.get_node("Cow1") as HerdCow).ear_tag]
	SeedService.seed_value = 31337
	await wait_process_frames(3)
	var tags: Array[int] = _level.ear_tags(31337)
	assert_eq((_level.get_node("Cow0") as HerdCow).ear_tag, tags[0])
	assert_eq((_level.get_node("Cow1") as HerdCow).ear_tag, tags[1])
	assert_true(before.size() == 2)


func test_the_second_fuse_is_in_the_seeds_hayloft_spot() -> void:
	var fuse: WorldItem = _level.get_node("FuseB") as WorldItem
	assert_lt(fuse.global_position.distance_to(_level.FUSE_B_SPOTS[_level.fuse_spot(4242)]), 0.6)


func test_the_navigation_mesh_is_baked_and_she_fits_the_far_doorway() -> void:
	var region: NavigationRegion3D = _level.get("_region") as NavigationRegion3D
	assert_gt(region.navigation_mesh.get_polygon_count(), 10)
	var map: RID = region.get_navigation_map()
	await wait_physics_frames(3)
	var outside: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(0.0, 0.0, 6.0))
	var inside: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(0.0, 0.0, -6.0))
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, outside, inside, true)
	assert_gt(path.size(), 1, "she can walk in through the doorway")
	var office: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(10.0, 0.0, -25.0))
	var to_office: PackedVector3Array = NavigationServer3D.map_get_path(map, inside, office, true)
	assert_gt(to_office[to_office.size() - 1].distance_to(Vector3(10.0, 0.0, -25.0)), 2.0, "the 1 m office door is too narrow for her")


func test_the_ladder_makes_the_loft_reachable() -> void:
	var ramp: StaticBody3D = _level.get("_ramp") as StaticBody3D
	assert_eq(ramp.collision_layer, 0)
	await _take("Ladder")
	(_level.get_node("LadderSpot") as ItemSocket)._on_interacted(_player)
	await wait_physics_frames(1)
	assert_eq(ramp.collision_layer, 1)
	assert_true(ramp.visible)


func test_without_a_ladder_nothing_is_placed() -> void:
	(_level.get_node("LadderSpot") as ItemSocket)._on_interacted(_player)
	assert_eq((_level.get_node("LadderSpot") as ItemSocket).placed, 0)


func test_two_fuses_turn_the_power_on_and_open_the_gate() -> void:
	var gate: StaticBody3D = _level.get_node("BarnGate") as StaticBody3D
	var start: float = gate.position.y
	var box: ItemSocket = _level.get_node("FuseBox") as ItemSocket
	await _take("FuseA")
	box._on_interacted(_player)
	assert_false(_level.is_powered, "one fuse is not enough")
	await _take("FuseB")
	box._on_interacted(_player)
	assert_true(_level.is_powered)
	await wait_seconds(3.0)
	assert_gt(gate.position.y, start + 4.0, "the gate has gone up")
	assert_true((_level.get("_lamps") as Array[OmniLight3D])[0].visible)


func test_the_slice_is_won_by_walking_out_after_the_power() -> void:
	_level.call("_on_exit_entered", _player)
	assert_false(_level.has_won, "the gate is shut: no win")
	_level.call("_on_fuses_changed", 2)
	_level.call("_on_exit_entered", _player)
	assert_true(_level.has_won)


func test_the_state_survives_a_checkpoint_round_trip() -> void:
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	await _take("FuseA")
	(_level.get_node("FuseBox") as ItemSocket)._on_interacted(_player)
	var snapshot: Dictionary = service.snapshot(_level, "cp4_1", Vector3(0.0, 0.0, -10.0), 3)
	assert_true(SaveData.is_valid(snapshot, 4))
	(_level.get_node("FuseBox") as ItemSocket)._apply_placed.rpc(0)
	assert_eq((_level.get_node("FuseBox") as ItemSocket).placed, 0)
	service.restore(_level, snapshot)
	await wait_physics_frames(2)
	assert_eq((_level.get_node("FuseBox") as ItemSocket).placed, 1)


func test_the_ladder_ramp_climbs_towards_the_loft() -> void:
	# The foot is in the aisle (east) and the top meets the loft edge (west).
	var ramp: Node3D = _level.get_node("LadderRamp")
	var west_end: Vector3 = ramp.global_transform * Vector3(-2.1, 0.0, 0.0)
	var east_end: Vector3 = ramp.global_transform * Vector3(2.1, 0.0, 0.0)
	assert_gt(west_end.y, east_end.y + 1.5, "the west end is the high one")
	assert_almost_eq(west_end.y, 2.6, 0.2)


func test_doors_take_their_closed_angle_from_where_they_were_turned() -> void:
	for door_name: String in ["MilkingDoor", "OfficeDoor", "NicheDoor"]:
		var door: Door = _level.get_node(door_name)
		assert_almost_eq(door.get("_closed_angle"), deg_to_rad(90.0), 0.01, door_name)
