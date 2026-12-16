extends GutTest
## The two riverside locations as one walkable level: both pieces are there, the ground holds, the cut at the end of
## location 1 leads to location 2, and chapter 1's copy of the start stretch is open at the far end.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")

var _level: Node3D


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	await wait_physics_frames(4)


func after_all() -> void:
	_level.free()


func _ground_under(point: Vector3) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * 2.0, point + Vector3.DOWN * 3.0, 1)
	var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else -999.0


func test_both_pieces_stand_and_the_clues_are_hidden() -> void:
	assert_not_null(_level.get_node_or_null(^"Riverside"))
	var far: Node = _level.get_node_or_null(^"RiversideFar")
	assert_not_null(far)
	var clues: Array[Node] = far.find_children("event_tree_*", "", true, false)
	assert_gt(clues.size(), 0)
	for clue: Node in clues:
		assert_false((clue as Node3D).visible, String(clue.name))


func test_there_is_ground_at_both_starts_and_along_the_first_path() -> void:
	assert_almost_eq(_ground_under(_level.spawn_point), _level.spawn_point.y, 1.0, "start of location 1")
	for index: int in 5:
		var spot: Vector3 = _level.far_spot(index)
		assert_almost_eq(_ground_under(spot), spot.y, 1.0, "start of location 2, place %d" % index)
	for point: Vector3 in RiversideKit.ROUTE.slice(0, -2):
		assert_gt(_ground_under(point), -1.0, "path at %s" % point)


func test_only_the_end_of_location_one_sets_off_the_cut() -> void:
	assert_false(_level.is_past_the_end(_level.spawn_point))
	assert_true(_level.is_past_the_end(Vector3(0.0, 0.0, 10.0)))
	assert_false(_level.is_past_the_end(_level.far_spot(0)), "not again in location 2")


func test_the_cut_takes_the_bikes_to_location_two() -> void:
	_level.cut_to_far()
	await wait_physics_frames(3)
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	assert_lt(bike.global_position.distance_to(_level.far_spot(0)), 2.0)


func test_the_start_stretch_of_chapter_one_is_open_at_the_far_end() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var open: Node3D = RiversideKit.place(holder, true)
	assert_eq(open.find_children("env_seg01_bounds_e*", "", true, false).size(), 0)
	var closed: Node3D = RiversideKit.place(holder)
	assert_gt(closed.find_children("env_seg01_bounds_e*", "", true, false).size(), 0)


func test_the_menu_button_takes_the_player_there() -> void:
	var main: Node = add_child_autofree((load("res://core/main.tscn") as PackedScene).instantiate())
	await wait_physics_frames(3)
	var menu: MainMenu = add_child_autofree(MainMenu.new())
	menu.maps_requested.connect(main._go_to_level.bind(main.NEW_MAPS_LEVEL))
	menu.maps_requested.emit()
	await wait_physics_frames(6)
	var level: Node = main.get_node(^"Screen/SubViewport/Level")
	assert_eq(level.scene_file_path, "res://levels/riverside_road/riverside_road.tscn")
	var player: Player = get_tree().get_first_node_in_group(&"players") as Player
	assert_lt(player.global_position.distance_to(level.spawn_point), 3.0, "the player stands at the start")


func test_the_three_toilet_doors_open() -> void:
	for door_name: String in ["DoorWc", "WcStallDoor1", "WcStallDoor2"]:
		var door: Door = _level.get_node_or_null("RiversideFar/" + door_name) as Door
		assert_not_null(door, door_name)
		if door == null:
			continue
		var panel: Node3D = door.get_node(^"Panel") as Node3D
		var middle: Vector3 = panel.global_position
		var through: Vector3 = panel.global_basis.z
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			middle + through * 0.25, middle - through * 0.25, 1)
		var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
		assert_false(space.intersect_ray(query).is_empty(), "%s blocks the way when closed" % door_name)
		var player: Player = add_child_autofree((load("res://game/player/player.tscn") as PackedScene).instantiate())
		player.global_position = middle + through * 0.8
		(panel.get_node(^"Interactable") as Interactable).interact(player)
		player.global_position = Vector3(0.0, 50.0, 0.0)
		await wait_seconds(Door.OPEN_SECONDS + 0.2)
		assert_true(door.is_open, door_name)
		assert_true(space.intersect_ray(query).is_empty(), "%s lets through when open" % door_name)
