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


func test_both_pieces_stand_and_what_is_in_the_toilet_window_is_hidden() -> void:
	assert_not_null(_level.get_node_or_null(^"Riverside"))
	var far: Node = _level.get_node_or_null(^"RiversideFar")
	assert_not_null(far)
	var tentacles: Node3D = far.find_child("event_wc_tentacles", true, false) as Node3D
	assert_not_null(tentacles)
	assert_false(tentacles.visible, "nothing is in the window until he is in the room")
	assert_eq(tentacles.get_child_count(), 5, "five tentacles hang from the window")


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
	assert_false(_level.is_night, "the ride starts near sunset")
	_level.cut_to_far()
	# Long enough for the bounds watcher to have looked several times: it must leave them there.
	await wait_seconds(4.0)
	assert_true(_level.is_night, "evening after the time skip")
	for index: int in _level.BIKE_COUNT:
		var bike: Vehicle = _level.get_node("Bike%d" % index) as Vehicle
		# Nobody rides them here, so they are left on the grass beside the riders' file.
		assert_lt(bike.global_position.distance_to(_level.far_spot(index) + _level.SPARE_BIKES), 2.0, bike.name)


## Riding along either road must never count as leaving the map.
func test_the_roads_and_paths_lie_inside_the_bounds() -> void:
	var bounds: MapBounds = _level.get_node(MapBounds.NODE_NAME) as MapBounds
	var outside: int = 0
	var seen: int = 0
	for pattern: String in ["*_road", "*_bikepath", "env_seg02_road_old", "env_seg02_dirt_track"]:
		for node: Node in _level.find_children(pattern, "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			# The city's flat ground and the land past both ends of the map are scenery behind the walls.
			if String(mesh.name).contains("city") or String(mesh.name).contains("_ground_") or String(mesh.name).contains("_far_"):
				continue
			# So is the highway over the start: it ends far away in the fog, and nobody gets up to it.
			if mesh.name == &"env_bridge_road":
				continue
			for vertex: Vector3 in mesh.mesh.get_faces():
				seen += 1
				if not bounds.contains(mesh.global_transform * vertex):
					outside += 1
	assert_gt(seen, 0)
	assert_eq(outside, 0, "road and path corners outside the walls")


func test_the_start_stretch_of_chapter_one_is_open_at_the_far_end() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var open: Node3D = RiversideKit.place(holder, true)
	assert_eq(open.find_children("env_seg01_bounds_e*", "", true, false).size(), 0)
	var closed: Node3D = RiversideKit.place(holder)
	assert_gt(closed.find_children("env_seg01_bounds_e*", "", true, false).size(), 0)


func test_a_new_game_starts_on_these_maps() -> void:
	# The level of the other tests is past its time skip and would fetch this player there.
	_level.process_mode = Node.PROCESS_MODE_DISABLED
	var main: Node = add_child_autofree((load("res://core/main.tscn") as PackedScene).instantiate())
	main.set("play_scenes", false)
	await wait_physics_frames(3)
	main.call(&"_start_story")
	await wait_physics_frames(8)
	var level: Node = main.get_node(^"Screen/SubViewport/Level")
	assert_eq(level.scene_file_path, "res://levels/riverside_road/riverside_road.tscn")
	var player: Player = get_tree().get_first_node_in_group(&"players") as Player
	_level.process_mode = Node.PROCESS_MODE_INHERIT
	assert_lt(player.global_position.distance_to(level.spawn_point), 3.0, "the player stands at the start (%s)" % player.global_position)


func test_the_toilet_door_opens() -> void:
	for door_name: String in ["DoorWc"]:
		var door: Door = _level.get_node_or_null("RiversideFar/" + door_name) as Door
		assert_not_null(door, door_name)
		if door == null:
			continue
		assert_true(door.is_locked, "locked until the cashier bursts out of it")
		door.lock(false)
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


## The whole map on foot: nothing leads out of it, and every place the story needs can be reached.
func test_a_walk_over_the_whole_map_finds_no_way_out_and_no_closed_passage() -> void:
	var bounds: MapBounds = _level.get_node(MapBounds.NODE_NAME) as MapBounds
	var from_first: PackedVector3Array = []
	var from_far: PackedVector3Array = []
	# The builders' fence is open: the whole map is walked (test_station_leads walks it shut).
	_level.gate.open_at_once()
	await wait_physics_frames(3)
	var out: PackedVector3Array = WalkFlood.leaks(bounds, [RiversideKit.SPAWN + Vector3.UP * 0.4], -4.4, from_first)
	out.append_array(WalkFlood.leaks(bounds, [_level.far_spot(0)], -4.4, from_far))
	assert_eq(_level.spawn_point, _level.far_spot(0), "after the cut whoever leaves the map comes back on the night half")
	assert_eq(out.size(), 0, "ways out of the map, by 20 m square: %s" % WalkFlood.summary(out))
	assert_true(_reaches(from_first, Vector3(0.0, 0.0, 15.0)), "the end of location 1, where the cut is")
	# Model coordinates of the artist's markers.
	var places: Dictionary = {
		"bridge view": Vector3(1434.7, 9.6, -70.6), "bridge far end": Vector3(1495.9, 5.5, 23.8),
		"shop entrance": Vector3(1576.5, 9.2, -96.7), "where they get on": Vector3(1501.0, 3.4, 53.6), "the blue sign": Vector3(1523.6, 1.3, 55.7),
		"the time skip": Vector3(1575.0, 0.1, 62.6),
	}
	for place: String in places:
		assert_true(_reaches(from_far, RiversideKit.to_world(places[place])), "%s is reachable" % place)


## A handlebar used to catch on our invisible wall where it stuck out of the concrete block: the gap is the blocks only.
func test_a_bike_in_hand_does_not_catch_on_the_gap_between_the_blocks() -> void:
	await wait_physics_frames(2)
	var ahead: Vector3 = RiversideKit.to_world(Vector3(1505.6, 9.5, -53.0)) - RiversideKit.to_world(Vector3(1505.6, 9.5, -59.0))
	var turn: Basis = Basis(Vector3.UP, atan2(-ahead.x, -ahead.z))
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var caught: int = 0
	var stopped_by_block: bool = false
	# From the middle of the gap towards the left block, until the frame of the bike touches the block itself.
	for step: int in 30:
		var at: Vector3 = Vector3(1505.6 - step * 0.05, 9.52, -55.5)
		stopped_by_block = not _touched(space, BikePush.BOX_SIZE, turn, at + Vector3.UP * BikePush.BOX_HEIGHT).is_empty()
		if stopped_by_block:
			break
		caught += _touched(space, BikePush.BAR_SIZE, turn, at + Vector3.UP * BikePush.BAR_HEIGHT).size()
	assert_true(stopped_by_block, "the block is there")
	assert_eq(caught, 0, "the handlebar meets nothing before the frame meets the block")


func _touched(space: PhysicsDirectSpaceState3D, size: Vector3, turn: Basis, at: Vector3) -> Array[Dictionary]:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 1
	query.transform = Transform3D(turn, RiversideKit.to_world(at))
	return space.intersect_shape(query)


func _reaches(walked: PackedVector3Array, place: Vector3) -> bool:
	for at: Vector3 in walked:
		if at.distance_to(place) < 2.5:
			return true
	return false
