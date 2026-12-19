extends GutTest
## The steppe level (chapter 1 after the time skip): it stands, the story's markers exist, the herd and the bikes are in
## place and the road runs through to the corn.

var _level: Node3D


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	await wait_seconds(0.4)


func test_the_level_stands_with_its_story_and_herd() -> void:
	assert_not_null(_level.get(&"story"))
	var story: SteppeStory = _level.get(&"story") as SteppeStory
	assert_eq(story.herd.size(), 18, "eighteen ordinary cows stand about")
	assert_true(story.cow != null and not story.cow.visible, "the dark cow is not shown yet")
	assert_eq(get_tree().get_nodes_in_group(&"vehicles").size(), 4, "four bikes")


func test_every_marker_the_story_needs_is_in_the_model() -> void:
	var steppe: Node3D = _level.get(&"steppe") as Node3D
	for marker: String in [
			"spawn_loc03", "marker_bikes_parked", "marker_friend_leaves_bike", "marker_group_wait", "marker_tree_scream_source",
			"marker_tree_evidence", "marker_bikes_cow_attack", "marker_cow_silhouette", "marker_herd_transform",
			"marker_field_to_farm", "marker_slide_down_04", "marker_slide_bottom_04", "marker_tree_friend_goes",
			"marker_friend_path_01", "marker_friend_path_02", "marker_friend_path_03", "trigger_cow_resist", "trigger_cow_kill",
			"trigger_herd_warn", "trigger_herd_kill", "trigger_field_enter", "event_tree_camcorder", "marker_cow_watch_01",
			"marker_cow_watch_02", "marker_cow_watch_03", "marker_cow_watch_04", "trigger_camlock_02", "trigger_camlock_03",
			"trigger_camlock_04", "path_swath_01"]:
		assert_true(SteppeKit.marker(steppe, marker).is_finite(), marker)


func test_the_level_is_the_next_one_after_the_riverside_road() -> void:
	var main: Script = load("res://core/main.gd") as Script
	var levels: Array = main.get_script_constant_map()["LEVELS"]
	assert_eq(levels[SteppeStory.LEVEL_INDEX], "res://levels/steppe_road/steppe_road.tscn")
	assert_eq(levels[12], "res://levels/riverside_road/riverside_road.tscn")


func _story() -> SteppeStory:
	return _level.get(&"story") as SteppeStory


func _player_at(at: Vector3) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.global_position = at
	return player


func _tick(story: SteppeStory, seconds: float) -> void:
	for step: int in int(seconds * 20.0):
		story.tick(0.05)


func _mark(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.get(&"steppe") as Node3D, name_of)


## The ways he takes go through open air: the ride along the road and the walk down the slope to the tree.
func test_his_ways_go_through_no_wall() -> void:
	var player: Player = _player_at(_mark("spawn_loc03") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var ride: PackedVector3Array = story.ground_route([_mark("spawn_loc03") + Vector3(5.0, 0.0, 0.0), _mark("marker_bikes_parked")])
	var walk: PackedVector3Array = story.tree_way()
	for named: Array in [["ride", ride], ["walk", walk], ["run", story.taking.run_way]]:
		var way: PackedVector3Array = named[1]
		var hits: PackedStringArray = []
		for index: int in way.size() - 1:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				way[index] + Vector3.UP * 0.9, way[index + 1] + Vector3.UP * 0.9, 1)
			query.exclude = [player.get_rid(), (story.friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				hits.append("%s %s" % [hit["position"], (hit["collider"] as Node).name])
		assert_eq(hits.size(), 0, "%s way: %s" % [named[0], "; ".join(hits.slice(0, 4))])


## From the stop to the corn: he goes to the tree, calls, is taken (nobody came), the bikes are broken, the camera is watched,
## the cow on the hill vanishes when nobody looks, the road ahead, the herd, the corn and the end of the chapter.
func test_the_story_from_the_stop_to_the_farm() -> void:
	var player: Player = _player_at(_mark("spawn_loc03") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	_tick(story, SteppeStory.SEAT_DELAY + 0.2)
	assert_eq(story.phase, SteppeStory.Phase.RIDE, "everybody is in a saddle and the ride begins")
	assert_not_null(Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()), "the player sits on a bike")
	# At the stop they get off (the host puts those who stay on the bike on their feet) and he goes down to the tree.
	story.player_stops_for_test()
	assert_eq(story.phase, SteppeStory.Phase.STOP)
	_tick(story, SteppeStory.DISMOUNT_AFTER + 0.5)
	assert_null(Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()), "put on his feet")
	_tick(story, 2.0)
	assert_eq(story.phase, SteppeStory.Phase.LEAVES, "he walks off")
	story.friend.halt()
	_tick(story, 0.2)
	assert_eq(story.phase, SteppeStory.Phase.WAIT)
	assert_true(story.friend.visible, "he stands at the tree")
	# He is taken, then it is quiet, then the bikes.
	_tick(story, SteppeStory.WAIT_SECONDS + 0.2)
	assert_eq(story.phase, SteppeStory.Phase.SCREAM)
	_tick(story, SteppeStory.ATTACK_AFTER + 1.0)
	assert_false(story.cow.visible, "nothing at the bikes while he is being dragged off")
	while story.taking.is_running:
		story.taking.advance(0.05)
	assert_false(story.friend.visible, "he is gone")
	_tick(story, SteppeStory.ATTACK_AFTER + 0.3)
	assert_true(story.cow.visible, "the cow stands at the bikes")
	_tick(story, 1.5)
	for bike: Node in get_tree().get_nodes_in_group(&"vehicles"):
		assert_true((bike as Vehicle).is_wrecked, "%s is broken" % bike.name)
	_tick(story, SteppeStory.ATTACK_SECONDS + 0.5)
	assert_eq(story.phase, SteppeStory.Phase.SEARCH)
	assert_false(story.cow.visible, "she is gone again")
	# At the tree: his camera.
	player.global_position = _mark("marker_tree_evidence") + Vector3(0.0, 0.3, 1.0)
	_tick(story, 0.2)
	story._on_camera_taken(player)
	assert_eq(story.phase, SteppeStory.Phase.AFTER, "the recording is over (no scene in a test)")
	assert_true(story.cow.visible, "a cow on the hill")
	# She is looked at while somebody looks and gone a moment after everybody turns away.
	assert_lt(story.cow.global_position.distance_to(player.global_position), 40.0, "near enough to be more than a dark dot")
	player.global_position = story.cow.global_position + Vector3(0.0, 0.0, -20.0)
	player.look_at(story.cow.global_position, Vector3.UP)
	await wait_seconds(0.4)
	_tick(story, SteppeStory.SEEN_AT_LEAST + 0.5)
	assert_true(story.cow.visible, "still looked at: she stays")
	player.rotation.y += PI
	await wait_seconds(0.4)
	_tick(story, SteppeStory.GONE_AFTER + 0.5)
	assert_eq(story.phase, SteppeStory.Phase.WALK, "nobody looks: she is gone and the road goes on")
	assert_true(story.cow.visible, "the dark cow stands far behind, on the road")
	assert_true(story.cow.global_position.distance_to(_mark("marker_cow_silhouette")) < 1.0)
	# Forward: the cow at the herd, then the corn.
	player.global_position = _mark("trigger_herd_warn")
	_tick(story, 0.2)
	player.global_position = _mark("trigger_field_enter")
	_tick(story, 0.2)
	assert_eq(story.phase, SteppeStory.Phase.FIELD)
	player.global_position = _mark("marker_field_to_farm")
	_tick(story, SteppeStory.FARM_AFTER + 0.5)
	assert_eq(story.phase, SteppeStory.Phase.DONE, "end of the chapter at the far edge of the field")


## Back towards the cow on the road: first they refuse, then she tears them apart and the team is put back.
func test_the_cow_behind_kills_whoever_walks_to_her() -> void:
	var player: Player = _player_at(_mark("marker_bikes_parked") + Vector3(0.0, 0.5, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.enter_walk_for_test()
	assert_true(story.cow.visible)
	player.global_position = _mark("trigger_cow_resist") + Vector3(-1.0, 0.3, 0.0)
	_tick(story, 0.2)
	assert_true(story._resisted, "they refuse")
	player.global_position = _mark("trigger_cow_kill") + Vector3(-1.0, 0.3, 0.0)
	_tick(story, 0.2)
	assert_true(story._charging, "she runs at him")
	story.cow.global_position = player.global_position + Vector3(0.5, 0.0, 0.0)
	_tick(story, 0.2)
	await wait_seconds(SteppeStory.RETRY_AFTER + 0.5)
	assert_false(story._charging)
	assert_false(story.cow.visible and story.phase != SteppeStory.Phase.WALK)


## The only way on, down the trampled strip and through the corn to the farm, is open air for a walker.
func test_the_strip_and_the_corn_lead_to_the_farm() -> void:
	var player: Player = _player_at(_mark("spawn_loc03") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var steppe: Node3D = _level.get(&"steppe") as Node3D
	var way: PackedVector3Array = _story().ground_route(
		[_mark("path_swath_01")] + Array(SteppeKit.markers(steppe, "path_swath_")).slice(1)
		+ Array(SteppeKit.markers(steppe, "path_field_guide_")) + [_mark("marker_field_to_farm")])
	var hits: PackedStringArray = []
	for index: int in way.size() - 1:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			way[index] + Vector3.UP * 0.9, way[index + 1] + Vector3.UP * 0.9, 1)
		query.exclude = [player.get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			hits.append("%s %s" % [hit["position"], (hit["collider"] as Node).name])
	assert_eq(hits.size(), 0, "strip and corn: %s" % "; ".join(hits.slice(0, 4)))


## She comes through the wall that closes the herd off, a charge that gets nowhere ends, and the corn is always the way out.
func test_the_herd_never_locks_the_road() -> void:
	var player: Player = _player_at(_mark("trigger_herd_kill") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	var wall: Node = (_level.get(&"steppe") as Node3D).find_child("loc03_herd_barrier", true, false)
	assert_has(story.cow.get_collision_exceptions(), wall)
	story.enter_walk_for_test()
	_tick(story, 0.1)
	assert_true(story._charging, "one of the herd is no cow")
	player.global_position = _mark("marker_herd_transform") + Vector3(-60.0, 0.3, 0.0)
	_tick(story, SteppeStory.CHARGE_LIMIT + 0.5)
	assert_false(story._charging, "she did not reach him: it is over")
	story._begin_charge(player)
	player.global_position = _mark("trigger_field_enter")
	_tick(story, 0.1)
	assert_eq(story.phase, SteppeStory.Phase.FIELD)


func test_nobody_is_hunted_while_the_team_is_being_put_back() -> void:
	var player: Player = _player_at(_mark("trigger_cow_kill") + Vector3(-1.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.enter_walk_for_test()
	_tick(story, 0.1)
	story._caught(player)
	_tick(story, 1.0)
	assert_false(story._charging, "not while the card is up")


## Her own pose updates must not show her again on a peer the story has hidden her from.
func test_a_hidden_cow_stays_hidden() -> void:
	var story: SteppeStory = _story()
	story._show_cow(_mark("marker_cow_silhouette"), _mark("marker_bikes_parked"))
	assert_true(story.cow.visible)
	story._hide_cow()
	story.cow._apply_pose(story.cow.global_transform, Zorka.State.PATROL, false)
	assert_false(story.cow.visible)


## All the bikes that stay behind are broken, Arman's too.
func test_the_bike_he_left_is_broken_with_the_others() -> void:
	var story: SteppeStory = _story()
	story.friend.dismount(Transform3D(Basis.IDENTITY, _mark("marker_bikes_parked")))
	var parked: Node3D = story.friend.get_parent().get_node(NodePath(RoadFriend.PARKED_NODE)) as Node3D
	story.friend.wreck_parked()
	story.friend.wreck_parked()
	assert_lt(parked.global_basis.y.y, 0.5, "it lies on its side")
	assert_almost_eq(parked.global_position.distance_to(_mark("marker_bikes_parked")), 0.48, 0.05, "and was laid down once")
