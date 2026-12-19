extends GutTest
## One of two players is away from the keyboard during a ride: the other one is not held up for ever (the review of
## 2026-12-19 found him waiting without end), and a few more states that must not be left behind.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func _player(peer: int, at: Vector3) -> Player:
	var made: Player = PLAYER.instantiate() as Player
	made.name = str(peer)
	made.set_multiplayer_authority(peer)
	add_child_autofree(made)
	made.set_physics_process(false)
	made.global_position = at
	return made


func _level(path: String) -> Node3D:
	return add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D


func _steppe() -> SteppeStory:
	var level: Node3D = _level("res://levels/steppe_road/steppe_road.tscn")
	var story: SteppeStory = level.get(&"story") as SteppeStory
	story.set_physics_process(false)
	return story


## The active one always rides right beside him; the idle one never moves by themself.
func _ride(story: Node, friend: RoadFriend, active: Player, seconds: float) -> void:
	for step: int in int(seconds * 10.0):
		active.global_position = friend.global_position + Vector3(0.0, 0.2, 1.0)
		story.call(&"tick", 0.1)
		friend.advance(0.1)


func test_the_steppe_ride_goes_on_without_the_idle_one() -> void:
	var story: SteppeStory = _steppe()
	await wait_physics_frames(6)
	for bike: Vehicle in story._bikes():
		bike.hurt(1000.0)
	var at: Vector3 = SteppeKit.marker(story._steppe, "spawn_loc03") + Vector3(0.0, 0.2, 0.0)
	var idle: Player = _player(1, at)
	var active: Player = _player(2, at + Vector3(3.0, 0.0, 0.0))
	story.friend.set_physics_process(false)
	story.phase_time = 2.0
	story.tick(0.1)
	assert_eq(story.phase, SteppeStory.Phase.RIDE)
	_ride(story, story.friend, active, 120.0)
	assert_gt(story.phase, SteppeStory.Phase.RIDE, "two minutes later the ride is over")
	assert_lt(idle.global_position.distance_to(SteppeKit.marker(story._steppe, "marker_bikes_parked")), 20.0, "and they came along")


func test_the_first_ride_goes_on_without_the_idle_one() -> void:
	var level: Node3D = _level("res://levels/riverside_road/riverside_road.tscn")
	var story: RiversideStory = level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	level.set_physics_process(false)
	await wait_physics_frames(6)
	_player(1, RiversideKit.ROUTE[0] + Vector3(0.0, 0.2, 0.0))
	var active: Player = _player(2, RiversideKit.ROUTE[0] + Vector3(1.0, 0.2, 0.0))
	story.friend.set_physics_process(false)
	story._go(RiversideKit.ROUTE, RiversideStory.RIDE_SPEED, RiversideStory.Phase.RIDE, false)
	_ride(story, story.friend, active, 120.0)
	assert_gt(story.friend.distance, 200.0)


func test_whoever_is_brought_stays_in_the_saddle() -> void:
	var story: SteppeStory = _steppe()
	await wait_physics_frames(6)
	var idle: Player = _player(1, SteppeKit.marker(story._steppe, "spawn_loc03"))
	var bike: Vehicle = story._bikes()[0]
	bike.seat(idle)
	var to: Vector3 = bike.global_position + Vector3(30.0, 0.0, 0.0)
	TeamPatience.bring(idle, to, 1.0)
	await wait_physics_frames(2)
	assert_eq(Vehicle.of_peer(1, get_tree()), bike)
	assert_lt(bike.global_position.distance_to(to), 1.5)


func test_a_watched_camera_has_no_prompt_after_continue() -> void:
	var story: SteppeStory = _steppe()
	await wait_physics_frames(6)
	_player(1, SteppeKit.marker(story._steppe, "marker_tree_evidence"))
	story.set_state({"phase": int(SteppeStory.Phase.AFTER)})
	await wait_physics_frames(2)
	assert_eq((story.clues.get_node(^"CameraZone") as StaticBody3D).collision_layer, 0)


func test_nobody_stays_invisible_after_the_recording() -> void:
	var story: SteppeStory = _steppe()
	await wait_physics_frames(6)
	var one: Player = _player(1, Vector3(0.0, 8.0, 0.0))
	story.clues.shown = true
	story.clues._hide_players(true)
	assert_false(one.visible)
	one.set_dead(true)
	story.clues._hide_players(false)
	one.set_dead(false)
	assert_true(one.visible, "killed during it, then revived")
	story.clues._hide_players(true)
	story.clues.get_parent().remove_child(story.clues)
	assert_true(one.visible, "the level went away during it")


func test_the_cow_that_turned_is_not_bumped_into() -> void:
	var story: SteppeStory = _steppe()
	var one: HerdCow = story.herd[0]
	var shape: CollisionShape3D = one.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D
	story._hide_herd_cow(one.get_path())
	await wait_physics_frames(2)
	assert_true(shape.disabled)
	story._show_herd_cow(one.get_path())
	await wait_physics_frames(2)
	assert_false(shape.disabled)


## Leaving in the middle of a restart: the old game no longer reaches the new one.
func test_an_abandoned_game_restarts_nothing() -> void:
	var deaths: DeathDirector = add_child_autofree(DeathDirector.new())
	watch_signals(deaths)
	deaths._fail_team()
	deaths.abandon()
	await wait_seconds(DeathDirector.FADE_SECONDS + 0.3)
	assert_signal_not_emitted(deaths, "restart_requested")
