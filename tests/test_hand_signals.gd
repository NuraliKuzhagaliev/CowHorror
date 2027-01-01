extends GutTest
## The wave (HandSignals): on foot with a free hand, not in a saddle; and Arman's last shot, for which they wave
## (ArmanGoodbye).

const STEP: float = 0.05
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: SteppeStory


func _player_at(at: Vector3, peer: int = 1) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	add_child_autofree(player)
	player.global_position = at
	return player


func _build() -> Player:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	await wait_physics_frames(4)
	return _player_at(SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_group_wait") + Vector3.UP * 0.3)


func _tick(seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		_story.tick(STEP)
		_story.friend._physics_process(STEP)


func _tick_until(is_so: Callable, longest: float = 40.0) -> void:
	var spent: float = 0.0
	while not bool(is_so.call()) and spent < longest:
		_tick(STEP)
		spent += STEP
	assert_lt(spent, longest, "it comes to that")


func test_the_free_hand_waves() -> void:
	var player: Player = _player_at(Vector3.ZERO)
	await wait_physics_frames(2)
	assert_false(player.signals.is_waving())
	assert_true(player.signals.wave())
	assert_true(player.signals.is_waving())
	assert_false(player.signals.wave(), "not twice at once")
	var driver: InteractionDriver = player.animator.get(&"_driver") as InteractionDriver
	assert_eq(driver.gesture_kind, InteractionDriver.Gesture.WAVE)
	player.signals._process(HandSignals.SECONDS + 0.1)
	assert_false(player.signals.is_waving())


func test_nobody_waves_without_a_hand_for_it() -> void:
	var player: Player = _player_at(Vector3.ZERO)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike1"
	add_child_autofree(bike)
	await wait_physics_frames(2)
	bike.seat(player)
	assert_false(player.signals.may_wave(), "in a saddle")
	bike.release_rider(1)
	player.vehicle = null
	player.input_locked = false
	assert_true(player.signals.may_wave())
	player.feet_locked = true
	assert_true(player.signals.may_wave(), "under the bridge nobody walks, but everybody can wave")
	player.set_dead(true)
	assert_false(player.signals.may_wave())


func test_the_hand_goes_up_beside_the_head_on_either_side() -> void:
	var player: Player = _player_at(Vector3.ZERO)
	await wait_physics_frames(2)
	var rig: RigMeasure = (player.animator.get(&"_driver") as InteractionDriver).rig
	for side: int in 2:
		var pose: PoseTargets = PoseTargets.new()
		PosePlanner.wave(rig, 0.5, pose, side)
		assert_gt(pose.arm_weight[side], 0.95)
		assert_eq(pose.arm_weight[1 - side], 0.0, "one hand")
		assert_gt(pose.arm_target[side].y, rig.shoulder_rest[side].y + 0.2)
		assert_lt((pose.arm_target[side] - rig.shoulder_rest[side]).length(), rig.arm_length(side), "within the arm's reach")
		assert_gt(pose.arm_target[side].x * (1.0 if side == RigMeasure.RIGHT else -1.0), 0.0)
		for tenth: int in range(3, 12):
			PosePlanner.wave(rig, tenth * 0.1, pose, side)
			assert_gt(pose.arm_target[side].x * (1.0 if side == RigMeasure.RIGHT else -1.0), 0.16, "never before the face")
	assert_eq(InteractionDriver.gesture_seconds(InteractionDriver.Gesture.WAVE), HandSignals.SECONDS)


## He says his line first, goes, turns round at the edge of the fog, films them, and goes on.
func test_he_asks_for_a_wave_and_gets_one() -> void:
	var player: Player = await _build()
	var goodbye: ArmanGoodbye = _story.goodbye
	_story.friend.place(SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_bikes_parked"), -PI / 2.0)
	_story.player_stops_for_test()
	assert_false(_story.footage.is_closed(ArmanFootage.Part.RIDE), "the ride is not the end of that recording")
	_tick_until(func() -> bool: return goodbye.step == ArmanGoodbye.Step.TELLS)
	var stood: Vector3 = _story.friend.global_position
	_tick(1.0)
	assert_lt(_story.friend.global_position.distance_to(stood), 0.05, "he does not walk off in the middle of his line")
	_tick_until(func() -> bool: return goodbye.step == ArmanGoodbye.Step.FILMS)
	assert_almost_eq(_story.friend.distance, ArmanGoodbye.TURNS_AFTER, 0.3)
	_tick(0.1)
	assert_eq(_story.footage.recording, ArmanFootage.Part.RIDE, "this is on the tape")
	assert_has(_story.narrator.heard, "C1_LAST_SHOT_S")
	_tick(1.0)
	player.signals.wave()
	_tick(0.1)
	assert_eq(goodbye.waved, [1] as Array[int])
	_tick_until(func() -> bool: return goodbye.step == ArmanGoodbye.Step.OVER)
	_tick(0.1)
	assert_has(_story.narrator.heard, "C1_THERE")
	assert_true(_story.footage.is_closed(ArmanFootage.Part.RIDE))
	_tick_until(func() -> bool: return _story._behind_for >= 0.0)
	assert_eq(_story.footage.recording, ArmanFootage.Part.TREE)


func test_a_tough_crowd() -> void:
	await _build()
	_story.friend.place(SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_bikes_parked"), -PI / 2.0)
	_story.player_stops_for_test()
	_tick_until(func() -> bool: return _story.goodbye.step == ArmanGoodbye.Step.FILMS)
	_tick(ArmanGoodbye.MOST + 0.2)
	assert_eq(_story.goodbye.step, ArmanGoodbye.Step.OVER, "he does not wait for ever")
	assert_has(_story.narrator.heard, "C1_TOUGH")
	assert_true(_story.goodbye.waved.is_empty())


## On the way back to the bikes one who waved remembers it; who did not has nothing to remember.
func test_somebody_remembers_the_wave() -> void:
	var player: Player = await _build()
	for has_waved: bool in [false, true]:
		_story.set_state({"phase": 9})
		player.global_position = _story.loss.spot + Vector3(1.0, 0.5, 0.0)
		if has_waved:
			_story.goodbye.waved.append(1)
		_tick(2.0)
		assert_eq(_story.narrator.heard.has("C1_ASKED_S"), has_waved)
