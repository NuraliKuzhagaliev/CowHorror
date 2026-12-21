extends GutTest
## Chapter 1: one of the herd is her. She flickers out of a cow, breaks out, throws the cows in her way aside, and runs
## the team down into the corn at a speed that follows the living team (owner, 2026-12-21).

var _level: Node3D


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	await wait_seconds(0.4)


func _story() -> SteppeStory:
	return _level.get(&"story") as SteppeStory


func _mark(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.get(&"steppe") as Node3D, name_of)


func _player_at(at: Vector3, peer: int = 1) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = str(peer)
	player.set_multiplayer_authority(peer)
	add_child_autofree(player)
	player.global_position = at
	return player


func _tick(story: SteppeStory, seconds: float) -> void:
	for step: int in int(seconds * 20.0):
		story.tick(0.05)


func test_it_starts_at_the_turn_from_a_cow_of_the_herd_on_the_road() -> void:
	_player_at(_mark("trigger_herd_cow_burst") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.enter_walk_for_test()
	_tick(story, 0.1)
	assert_true(story.stampede.is_on(), "at the turn the herd breaks")
	var she: HerdCow = story.stampede.get(&"_she") as HerdCow
	assert_not_null(she)
	assert_gt(she.global_position.y, HerdStampede.ROAD_HEIGHT, "one that stands on the road")
	var gap: float = she.global_position.distance_to(_mark("trigger_herd_cow_burst"))
	assert_between(gap, HerdStampede.FROM_NEAR, HerdStampede.FROM_FAR, "not on top of them, not out of sight")
	_tick(story, HerdStampede.TURN_SECONDS + 0.1)
	await wait_physics_frames(2)
	assert_false(she.visible, "the cow is gone")
	assert_true(story.cow.visible, "she is there instead")
	assert_eq(story.cow.state, Zorka.State.CHASE, "running: the run clip plays, she breathes and roars")


func test_she_throws_the_cows_in_her_way_aside_and_the_others_shy() -> void:
	var player: Player = _player_at(_mark("trigger_herd_cow_burst") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.enter_walk_for_test()
	_tick(story, HerdStampede.TURN_SECONDS + 0.2)
	# She runs the road west through the cows that stand on it.
	var before: Dictionary[HerdCow, Vector3] = {}
	for one: HerdCow in story.herd:
		before[one] = one.global_position
	for step: int in 200:
		story.cow.global_position += Vector3(-0.3, 0.0, 0.0)
		story.cow.global_position.z = -3.0
		story.cow.rotation.y = PI / 2.0
		story.stampede._throw_the_herd()
		if story.cow.global_position.x < player.global_position.x + 6.0:
			break
	assert_gt(story.stampede.thrown, 0, "cows on the road were thrown")
	assert_gt(story.stampede.shied, 0, "the others shied")
	await wait_seconds(HerdStampede.TOSS_SECONDS + 0.2)
	var moved: int = 0
	for one: HerdCow in story.herd:
		if one.visible and one.global_position.distance_to(before[one]) > 2.0:
			moved += 1
	assert_gt(moved, 1, "and they are no longer where they stood")


func test_her_speed_follows_the_living_team() -> void:
	var player: Player = _player_at(_mark("trigger_herd_cow_burst") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.enter_walk_for_test()
	_tick(story, HerdStampede.TURN_SECONDS + 0.2)
	assert_almost_eq(story.cow.drive_speed, HerdStampede.SPEED * DifficultyTable.pace_for(1), 0.01, "solo")
	assert_lt(story.cow.drive_speed, 5.2, "solo she is a little slower than a sprint")
	story.stampede.reset()
	for peer: int in [2, 3, 4]:
		_player_at(_mark("trigger_camlock_03") + Vector3(-30.0, 0.3, peer), peer)
	await wait_physics_frames(2)
	story.stampede.begin(Graybox.players(get_tree()))
	_tick(story, HerdStampede.TURN_SECONDS + 0.2)
	assert_almost_eq(story.cow.drive_speed, HerdStampede.SPEED, 0.01, "four")


func test_she_gets_whoever_she_reaches_and_solo_they_start_again_before_the_turn() -> void:
	var player: Player = _player_at(_mark("trigger_herd_cow_burst") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.enter_walk_for_test()
	_tick(story, HerdStampede.TURN_SECONDS + 0.2)
	story.cow.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
	_tick(story, 0.1)
	assert_eq(story.stampede.phase, HerdStampede.Phase.DONE)
	assert_true(story.get(&"_restarting"), "solo a catch starts the run again")
	assert_almost_eq(story.get(&"_retry_at") as Vector3, _mark("trigger_camlock_03") + SteppeStory.STAMPEDE_RETRY, Vector3.ONE * 0.01)


func test_deep_in_the_corn_she_loses_them() -> void:
	var player: Player = _player_at(_mark("trigger_herd_cow_burst") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.enter_walk_for_test()
	_tick(story, HerdStampede.TURN_SECONDS + 0.2)
	player.global_position = _mark("path_field_guide_04") + Vector3.UP * 0.3
	_tick(story, 0.1)
	assert_false(story.stampede.is_on(), "lost in the corn")


func test_a_retry_puts_the_herd_back() -> void:
	_player_at(_mark("trigger_herd_cow_burst") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.set_physics_process(false)
	var homes: Dictionary[HerdCow, Vector3] = {}
	for one: HerdCow in story.herd:
		homes[one] = one.global_position
	story.enter_walk_for_test()
	_tick(story, HerdStampede.TURN_SECONDS + 0.2)
	story.stampede._toss(story.herd[0].get_path(), Vector3(4.0, 0.0, 0.0), 1.0)
	await wait_seconds(0.4)
	story.stampede.reset()
	await wait_physics_frames(2)
	assert_eq(story.stampede.phase, HerdStampede.Phase.READY)
	for one: HerdCow in story.herd:
		assert_almost_eq(one.global_position, homes[one], Vector3.ONE * 0.01, str(one.name))
		assert_true(one.visible, str(one.name))


func test_at_a_watch_point_she_flickers_out_before_their_eyes() -> void:
	var player: Player = _player_at(_mark("trigger_camlock_02") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.set_physics_process(false)
	story.stage.cut_to(player.global_position + Vector3(0.0, 0.0, -20.0), player.global_position)
	await wait_physics_frames(2)
	assert_true(story.cow.visible)
	story.stampede.flicker_away()
	var blinked: bool = false
	for frame: int in 30:
		await wait_physics_frames(1)
		blinked = blinked or not story.cow.form.visible
	assert_true(blinked, "she blinks")
	await wait_seconds(HerdStampede.FLICKER_SECONDS)
	assert_false(story.cow.visible, "and is gone")
	assert_true(story.cow.form.visible, "her body is whole again for the next time")


## She flickers out while the story already wants her elsewhere (the silhouette after the tape): she comes there.
func test_a_flicker_keeps_the_next_wish() -> void:
	var player: Player = _player_at(_mark("trigger_camlock_02") + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(4)
	var story: SteppeStory = _story()
	story.set_physics_process(false)
	story.stage.cut_to(player.global_position + Vector3(0.0, 0.0, -20.0), player.global_position)
	story.stampede.flicker_away()
	story.stage.appear(_mark("marker_cow_silhouette"), _mark("marker_bikes_parked"))
	await wait_seconds(HerdStampede.FLICKER_SECONDS + 0.2)
	assert_ne(story.stage.phase, CowStage.Phase.GONE, "the silhouette is still wanted")
