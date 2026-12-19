extends GutTest
## A bike's headlamp, its balance while one hand holds the torch, its speed beside the friend's, and the goal card.

const STEP: float = 1.0 / 60.0
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")


## Rides for up to `seconds`; `steering` gets the lean and gives the steer. Returns when the rider lost it (INF: never).
func _ride(start: float, steering: Callable, seconds: float = 60.0) -> float:
	var balance: BikeBalance = BikeBalance.new(start)
	var time: float = 0.0
	while time < seconds:
		if balance.step(true, 5.0, steering.call(balance.lean) as float, STEP):
			return time
		time += STEP
	return INF


func test_one_hand_left_alone_falls_but_not_at_once() -> void:
	for start: int in 20:
		var fell: float = _ride(start * 3.1, func(_lean: float) -> float: return 0.0)
		assert_between(fell, 1.5, 15.0, "start %d" % start)


func test_steering_against_the_lean_keeps_it_up() -> void:
	for start: int in 20:
		# A person: nothing until it is clearly off, then the whole key.
		var fell: float = _ride(start * 3.1, func(lean: float) -> float: return -signf(lean) if absf(lean) > 0.25 else 0.0)
		assert_eq(fell, INF, "start %d" % start)


func test_two_hands_do_not_wobble() -> void:
	var balance: BikeBalance = BikeBalance.new(1.0)
	for i: int in 600:
		assert_false(balance.step(false, 6.0, 1.0, STEP))
	assert_eq(balance.yaw_rate(), 0.0)


func test_a_lost_balance_stops_the_pedalling_and_rights_itself() -> void:
	var balance: BikeBalance = BikeBalance.new()
	while not balance.step(true, 5.0, 1.0, STEP):
		pass
	assert_gt(balance.foot_left, 0.0)
	for i: int in 60:
		assert_false(balance.step(true, 5.0, 0.0, STEP) and i < 50)
	assert_lt(absf(balance.lean), 0.2)


func test_the_lamp_shines_from_its_glass_and_turns_with_the_bars() -> void:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(bike)
	var light: SpotLight3D = bike.lamp.get_node(^"Light") as SpotLight3D
	assert_true(light.visible)
	assert_eq(bike.find_children("*", "SpotLight3D", true, false).size(), 1, "no second light in the air")
	var front: Node3D = bike.lamp.get_parent() as Node3D
	assert_lt(light.global_position.distance_to(front.global_position), 0.15, "the light is on the stem")
	bike.limb.set_process(false)
	var before: Vector3 = -light.global_basis.z
	front.rotate_y(0.4)
	assert_almost_eq((-light.global_basis.z).angle_to(before), 0.4, 0.01)
	bike.lamp.set_lit(false)
	assert_false(light.visible)


func test_the_torch_takes_one_hand_off_the_bars(params: Array = use_parameters([[0], [2]])) -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new()) as StaticBody3D
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(bike)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	player.character = params[0]
	add_child_autofree(player)
	bike.occupants[0] = 1
	player.board(bike, 0)
	var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
	(player.get_node(^"%Flashlight") as Flashlight).set_on(false)
	await wait_seconds(0.6)
	assert_false(animator.torch_in_hand())
	assert_false(Vehicle.holds_torch(player))
	(player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	await wait_seconds(0.8)
	assert_true(animator.torch_in_hand())
	assert_true(Vehicle.holds_torch(player))
	var hands: HeldHands = animator.pose_modifier().hands
	assert_gt(hands.weight[RigMeasure.RIGHT], 0.9, "the right hand has the torch")
	assert_eq(hands.weight[RigMeasure.LEFT], 0.0, "the left one stays on the bars")
	var pose: InteractionPose = animator.pose_modifier()
	var palm: Vector3 = RigMeasure.shown(pose.get_skeleton()) * pose.rig.to_skeleton(pose.hand_position[RigMeasure.RIGHT])
	assert_lt(palm.distance_to(hands.target[RigMeasure.RIGHT]), 0.06, "held up before the eyes, not down at the grip")
	assert_gt(pose.targets.arm_weight[RigMeasure.LEFT], 0.9)
	assert_almost_eq(pose.targets.arm_weight[RigMeasure.RIGHT], 0.0, 0.01)


func test_players_ride_a_little_faster_than_their_friend() -> void:
	assert_between(VehicleRules.FRIEND_LEAD, 1.05, 1.1)
	assert_almost_eq(VehicleRules.FRIEND_LEAD * BikeBalance.PACE, 1.0, 0.02, "with the torch out: just their friend's pace")
	for top: float in [RiversideStory.RIDE_SPEED, SteppeStory.RIDE_SPEED]:
		for surface: StringName in [&"road", &"dirt", &"grass", &"ruts"]:
			assert_gt(VehicleRules.bike_cap(surface, top * VehicleRules.FRIEND_LEAD), top * 1.049, String(surface))


func test_a_bike_wrecked_under_its_rider_is_lit_like_any_other() -> void:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(bike)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	bike.occupants[0] = 1
	player.board(bike, 0)
	var mesh: GeometryInstance3D = bike.lamp.get_parent().get_child(0) as GeometryInstance3D if bike.lamp.get_parent().get_child(0) is GeometryInstance3D else bike.lamp.get_parent() as GeometryInstance3D
	await wait_physics_frames(3)
	assert_eq(mesh.layers, CharacterAnimator.OWN_BODY_LAYER, "the own torch does not burn the own bars")
	bike.call(&"_apply_wreck")
	await wait_physics_frames(3)
	assert_eq(mesh.layers, 1)
	assert_false(bike.lamp.is_lit)


func _card() -> GoalHint:
	var card: GoalHint = GoalHint.new()
	add_child_autofree(card)
	return card


func test_the_goal_card_comes_after_a_long_wait_and_goes() -> void:
	var card: GoalHint = _card()
	card.advance(0.1, "FR_OBJ_ROAD", true, false)
	card.advance(GoalHint.WAIT - 1.0, "FR_OBJ_ROAD", true, false)
	assert_false(card.is_called())
	card.advance(1.5, "FR_OBJ_ROAD", true, false)
	assert_true(card.is_called())
	card.advance(GoalHint.SLIDE, "FR_OBJ_ROAD", true, false)
	assert_true(card.visible)
	assert_almost_eq(card.offset_right, -GoalHint.MARGIN, 0.1)
	card.advance(GoalHint.SHOWN, "FR_OBJ_ROAD", true, false)
	card.advance(GoalHint.SLIDE, "FR_OBJ_ROAD", true, false)
	assert_false(card.visible)


func test_the_goal_card_starts_over_with_a_new_goal_or_an_open_notebook() -> void:
	var card: GoalHint = _card()
	card.advance(GoalHint.WAIT - 1.0, "A", true, false)
	card.advance(1.5, "B", true, false)
	assert_false(card.is_called(), "a new goal")
	card.advance(GoalHint.WAIT, "B", true, false)
	assert_true(card.is_called())
	card.advance(0.1, "B", true, true)
	assert_false(card.is_called(), "they looked")
	card.advance(GoalHint.WAIT + 1.0, "B", true, false)
	assert_false(card.is_called(), "the second time waits longer")


func test_the_goal_card_stays_away_without_hints_or_a_goal() -> void:
	var card: GoalHint = _card()
	var hints: bool = Settings.hints
	Settings.hints = false
	card.advance(GoalHint.WAIT * 2.0, "A", true, false)
	card.advance(GoalHint.WAIT * 2.0, "A", true, false)
	assert_false(card.is_called())
	Settings.hints = hints
	card.advance(GoalHint.WAIT * 2.0, "", true, false)
	card.advance(GoalHint.WAIT * 2.0, "", true, false)
	assert_false(card.is_called())
	card.advance(1.0, "A", false, false)
	card.advance(GoalHint.WAIT * 2.0, "A", false, false)
	assert_false(card.is_called(), "dead players and scenes do not count")
