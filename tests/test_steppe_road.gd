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
	assert_eq(get_tree().get_nodes_in_group(&"vehicles").size(), 1, "as many bikes as players")


func test_every_marker_the_story_needs_is_in_the_model() -> void:
	var steppe: Node3D = _level.get(&"steppe") as Node3D
	for marker: String in [
			"spawn_loc03", "path_road_01", "path_road_10", "trigger_thorns", "marker_bikes_parked", "marker_bike_01",
			"marker_friend_leaves_bike", "marker_friend_path_01", "marker_friend_path_03", "marker_group_wait",
			"marker_arman_film", "marker_arman_camera", "path_arman_drag_04", "path_arman_drag_05", "marker_tree_evidence",
			"marker_field_edge_shout", "marker_field_steps_source", "trigger_cow_reveal", "marker_cow_stage4",
			"marker_cow_lock_look", "marker_cow_vanish", "trigger_herd_cow_burst", "marker_cow_herd_behind",
			"trigger_turn_right_field", "trigger_herd_warn", "trigger_field_enter", "path_swath_01", "path_field_guide_20",
			"marker_field_to_farm", "marker_fog_start", "marker_fog_peak"]:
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
	var ride: PackedVector3Array = story.ground_route(story.road_way())
	story.friend.place(_mark("marker_bikes_parked"), 0.0)
	var walk: PackedVector3Array = story.tree_way()
	for named: Array in [["ride", ride], ["walk", walk]]:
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


## Every flat bike mended by hand of the test.
func _mend(story: SteppeStory) -> void:
	for bike: Vehicle in story.thorns.bikes_here():
		if bike.tyres.is_flat():
			bike.tyres.set_to(BikeTyres.State.MENDED)


## From the stop to the corn: flat tyres, he goes behind the tree, they mend, he screams, the camera is watched, she
## stands behind the bikes and grows, the road, the corn and the end of the chapter.
func test_the_story_from_the_stop_to_the_farm() -> void:
	var player: Player = _player_at(_mark("spawn_loc03") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.set_physics_process(false)
	_tick(story, SteppeStory.SEAT_DELAY + 0.2)
	assert_eq(story.phase, SteppeStory.Phase.RIDE, "everybody is in a saddle and the ride begins")
	var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	assert_not_null(bike, "the player sits on a bike")
	bike.global_position = _mark("marker_bikes_parked") + Vector3(0.0, 0.4, 1.0)
	story.player_stops_for_test()
	assert_eq(story.phase, SteppeStory.Phase.STOP)
	_tick(story, SteppeStory.DISMOUNT_AFTER + 0.5)
	assert_null(Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()), "put on his feet")
	# He says his line to its end, and goes.
	while story.goodbye.step < ArmanGoodbye.Step.WALKS:
		_tick(story, 0.1)
	_tick(story, SteppeStory.REPAIR_AFTER + 0.2)
	assert_eq(story.phase, SteppeStory.Phase.REPAIR)
	assert_true(bike.tyres.is_flat(), "the thorns: a flat tyre")
	_tick(story, 5.0)
	assert_eq(story.phase, SteppeStory.Phase.REPAIR, "nobody goes on with flat tyres")
	story.friend.halt()
	_tick(story, 0.2)
	assert_eq(story.footage.recording, ArmanFootage.Part.TREE, "behind the tree he films")
	_mend(story)
	_tick(story, 0.2)
	assert_eq(story.phase, SteppeStory.Phase.MENDED)
	story.talk.stop()
	for step: int in 400:
		if story.phase != SteppeStory.Phase.MENDED:
			break
		_tick(story, 0.1)
		if story.loss.hum.is_processing():
			story.loss.hum._process(0.1)
	assert_eq(story.phase, SteppeStory.Phase.SCREAM, "after his humming has broken off")
	while story.loss.is_running:
		story.loss.advance(0.05)
	assert_false(story.friend.visible, "he is gone")
	_tick(story, SteppeStory.QUIET_AFTER - 0.5)
	assert_eq(story.phase, SteppeStory.Phase.SCREAM, "a moment of quiet first")
	assert_eq(story.footage.recording, ArmanFootage.Part.TAKEN, "the camera in the grass films on")
	_tick(story, 1.0)
	assert_eq(story.phase, SteppeStory.Phase.SEARCH)
	assert_false(story.cow.visible, "no cow yet")
	player.global_position = story.loss.spot + Vector3(1.0, 0.5, 0.0)
	_tick(story, 0.2)
	assert_has(story.narrator.heard, "S9_THINGS_S")
	story._on_camera_taken(player)
	assert_eq(story.phase, SteppeStory.Phase.GATHER, "they come together first")
	player.global_position = story.clues.camera_at + Vector3(0.0, 0.3, 1.0)
	story.talk.stop()
	_tick(story, 0.2)
	assert_eq(story.phase, SteppeStory.Phase.PHONE, "the recording is over (no scene in a test)")
	story.talk.stop()
	assert_false(player.keys_go_elsewhere(), "the circle has let go")
	# The camera goes back to its strap before the phone comes out.
	await wait_until(func() -> bool: return not player.camera_strap.is_out(), 4.0)
	player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_gte(PhoneMemory.time_now(), PhoneMemory.THE_TAPE_PLAYS, "later than the last file of his camera")
	_tick(story, 0.2)
	story.talk.stop()
	_tick(story, 3.0)
	assert_eq(story.phase, SteppeStory.Phase.AFTER, "she waits until they run back")
	for parked: Vehicle in story._bikes():
		assert_eq(parked.not_yet, "CH1_BIKES_ALL")
		parked._on_interacted(player)
		assert_false(parked.occupants.has(1), "nobody rides off before it")
	player.global_position = _mark("marker_bikes_parked") + Vector3(0.0, 0.3, 2.0)
	_tick(story, 0.2)
	assert_eq(story.phase, SteppeStory.Phase.REVEAL)
	assert_eq(player.pocket_light.kind, PocketLight.Kind.NONE, "the phone is not before their eyes when she comes")
	assert_true(story.cow.visible, "she stands behind them")
	assert_lt(story.cow.global_position.distance_to(_mark("marker_cow_stage4")), CowReveal.STEPS_IN + 1.0, "she comes under the lamp")
	assert_almost_eq(story.fog.cleared, 0.0, 0.05, "the fog only begins to part")
	assert_eq(story.cow.leg_length, 0.0, "not grown yet")
	assert_false(story.cow.is_in_tentacle_form(), "an ordinary cow")
	assert_false(player.feet_locked, "they see a lamp, and may stand as they like")
	_tick(story, CowReveal.LOOKS_AT + 0.1)
	assert_true(player.feet_locked, "nobody walks away from it")
	_tick(story, CowReveal.OVER_AT - CowReveal.LOOKS_AT + 0.1)
	assert_eq(story.cow.leg_length, Zorka.GIANT_LEGS, "before their eyes")
	assert_false(player.feet_locked)
	assert_eq(story.phase, SteppeStory.Phase.WALK)
	player.global_position = _mark("trigger_field_enter")
	_tick(story, 0.2)
	assert_true(story._bikes().all(func(parked: Vehicle) -> bool: return parked.not_yet == ""), "now they may")
	assert_eq(story.phase, SteppeStory.Phase.FIELD)
	player.global_position = _mark("path_field_guide_20")
	story.field.begin([player] as Array[Player])
	story.field.hunt._enter(FieldHunt.Act.LULL)
	story.field.hunt.is_away = true
	_tick(story, 0.5)
	assert_eq(story.phase, SteppeStory.Phase.DONE, "end of the chapter at the far edge of the field")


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


## She comes through the wall that closes the herd off, and the corn is always the way out.
func test_the_herd_never_locks_the_road() -> void:
	var player: Player = _player_at(_mark("trigger_herd_kill") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	var wall: Node = (_level.get(&"steppe") as Node3D).find_child("loc03_herd_barrier", true, false)
	assert_has(story.cow.get_collision_exceptions(), wall)
	story.enter_walk_for_test()
	player.global_position = _mark("trigger_field_enter")
	_tick(story, 0.1)
	assert_eq(story.phase, SteppeStory.Phase.FIELD)


func test_nobody_is_hunted_while_the_team_is_being_put_back() -> void:
	var player: Player = _player_at(_mark("marker_cow_stage4") + Vector3(3.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.set_physics_process(false)
	story.enter_walk_for_test()
	story._caught(player)
	_tick(story, 1.0)
	assert_false(story.chase.is_on(), "not while the card is up")


## Her own pose updates must not show her again on a peer the story has hidden her from.
func test_a_hidden_cow_stays_hidden() -> void:
	var story: SteppeStory = _story()
	story.stage.cut_to(_mark("marker_cow_stage4"), _mark("marker_bikes_parked"))
	assert_true(story.cow.visible)
	story._hide_cow()
	story.cow._apply_pose(story.cow.global_transform, Zorka.State.PATROL, false)
	assert_false(story.cow.visible)


## A death puts her back on the road behind the black card; every other change goes through the stage.
func test_the_cow_at_the_bikes_comes_running_when_they_are_watched() -> void:
	var player: Player = _player_at(_mark("marker_bikes_parked") + Vector3(18.0, 0.5, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	var place: Vector3 = _mark("marker_cow_stage4")
	player.look_at(Vector3(place.x, player.global_position.y, place.z), Vector3.UP)
	player.reset_physics_interpolation()
	await wait_process_frames(2)
	var team: Array[Player] = [player]
	assert_true(story.stage.is_watched(team, place))
	story.stage.appear(place, player.global_position, CowStage.RUN)
	story.stage.tick(0.05, team)
	assert_true(story.cow.visible)
	assert_false(story.stage.is_watched(team, story.cow.global_position), "she starts where he cannot see her")


## The first light of the ride is nearly clear air, the tree stands in the thick of it, and it never thins on the way back.
func test_the_fog_thickens_towards_the_tree() -> void:
	var from: Vector3 = _mark("marker_fog_start")
	var to: Vector3 = _mark("marker_fog_peak")
	assert_eq(RoadFog.thickness_at(_mark("spawn_loc03"), from, to), 0.0)
	assert_lt(RoadFog.sight_at(1.0 - RoadFog.CLOSED), 12.0, "closed: nobody sees the tree from the bikes")
	assert_eq(RoadFog.thickness_at(_mark("marker_bikes_parked"), from, to), 1.0)
	assert_between(RoadFog.thickness_at(_mark("path_road_05"), from, to), 0.35, 0.65)
	assert_gt(RoadFog.sight_at(0.0), 150.0)
	assert_lt(RoadFog.sight_at(1.0), 30.0)
	assert_gt(RoadFog.sight_at(1.0), 12.0, "a bubble in which one still sees the others")


## "The lights of the farm glimmer ahead": from the corn, not from the road, and right where the farm has its lanterns.
func test_the_lights_of_the_farm_come_up_in_the_corn() -> void:
	assert_eq(FarmAhead.strength_at(FarmAhead.FIRST_SEEN + 1.0), 0.0, "not from the road")
	assert_almost_eq(FarmAhead.strength_at(FarmAhead.FULL), FarmAhead.FAR_STRENGTH, 0.001)
	assert_almost_eq(FarmAhead.strength_at(0.0), FarmAhead.STRENGTH, 0.001, "at the cut as the farm's own")
	assert_eq(FarmAhead.size_at(50.0), 1.0)
	assert_almost_eq(FarmAhead.size_at(FarmAhead.NEAR * 2.0), 2.0, 0.001)
	assert_gt(FarmAhead.strength_at(200.0), 0.0)
	var ahead: FarmAhead = _level.get_node(^"FarmAhead") as FarmAhead
	assert_eq(ahead._far.size(), 4, "three stakes and the high lamp of the artist")
	var mark: Vector3 = SteppeKit.marker(_level.steppe, "path_field_guide_20")
	for mesh: MeshInstance3D in ahead._far:
		assert_gt((mesh.global_position - mark).z, 15.0, "ahead of the riders")
	for index: int in range(2, 21):
		assert_gt(ahead.strength_for(SteppeKit.marker(_level.steppe, "path_field_guide_%02d" % index)), 0.1 if index < 5 else 0.5, "all the way, %d" % index)
	for place: String in ["marker_bikes_parked", "marker_tree_evidence", "trigger_herd_warn"]:
		assert_eq(ahead.strength_for(SteppeKit.marker(_level.steppe, place)), 0.0, place)
	assert_eq(ahead.strength_for(mark + Vector3(-78.0, 0.0, -200.0)), 0.0, "nor beside the field")
