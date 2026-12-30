extends GutTest
## Stage 11, the small life: the dog's and the cashier's feet stand where they were put down, the farmer's stand on the
## stairs, a body moves to its line when its hands are free, and moths leave the lamp before she is there.

const TICK: float = 1.0 / 60.0
const HIPS: PackedVector3Array = [Vector3(0.075, 0.42, 0.2), Vector3(-0.075, 0.42, 0.2), Vector3(0.075, 0.44, -0.24), Vector3(-0.075, 0.44, -0.24)]


func _ground(size: Vector3, at: Vector3) -> void:
	var body: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at


# ---- the dog ---------------------------------------------------------------------------------------------------------

func test_a_foot_of_the_dog_that_is_down_stays_there(pace: float = use_parameters([0.8, 1.6, 4.0, 9.0])) -> void:
	var gait: DogGait = DogGait.new(HIPS)
	var at: Transform3D = Transform3D.IDENTITY
	gait.stand(at)
	var most_down: int = 0
	for tick: int in 240:
		var before: PackedVector3Array = gait.feet.duplicate()
		var was_down: Array[bool] = gait.is_down.duplicate()
		at.origin.z += pace * TICK
		gait.advance(at, TICK)
		most_down = maxi(most_down, gait.is_down.count(true))
		for leg: int in 4:
			if was_down[leg] and gait.is_down[leg]:
				assert_eq(gait.feet[leg], before[leg])
			if tick > 60:
				assert_lt(absf(gait.ahead[leg]), DogGait.FURTHEST, "no leg is torn off")
	assert_gt(most_down, 0)
	var steps_a_second: float = gait.steps / 4.0 / 4.0
	assert_between(steps_a_second, 0.8, 4.5, "steps of each foot in a second at %.1f m/s" % pace)


func test_the_dog_turns_with_steps_and_closes_up_when_it_stops() -> void:
	var gait: DogGait = DogGait.new(HIPS)
	var at: Transform3D = Transform3D.IDENTITY
	gait.stand(at)
	for tick: int in 60:
		at.basis = at.basis.rotated(Vector3.UP, 1.5 * TICK)
		gait.advance(at, TICK)
		assert_gte(gait.is_down.count(true), 3, "one foot at a time")
	assert_gt(gait.steps, 3)
	for tick: int in 60:
		at.origin.z += 3.0 * TICK
		gait.advance(at, TICK)
	for tick: int in 90:
		gait.advance(at, TICK)
	assert_eq(gait.is_down.count(true), 4)
	for leg: int in 4:
		assert_lt(gait._off(at, leg), DogGait.OUT_OF_PLACE + 0.001, "under it again")


# ---- the cashier -----------------------------------------------------------------------------------------------------

func test_the_cashier_goes_on_his_own_feet() -> void:
	_ground(Vector3(40.0, 1.0, 40.0), Vector3(0.0, -0.5, 0.0))
	var narrator: StoryNarrator = add_child_autofree(StoryNarrator.new())
	var stage: Node3D = add_child_autofree(Node3D.new())
	var man: CashierNpc = CashierNpc.create(stage, narrator, Vector3(0.0, 0.0, -10.0), 0.0)
	man.leave_counter(true)
	var skeleton: Skeleton3D = man.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var z: float = 0.0
	var slid: float = 0.0
	var before: Array[Vector3] = [Vector3.INF, Vector3.INF]
	for tick: int in 150:
		z += CashierScare.WALK_SPEED * TICK
		man.place_figure(Vector3(0.0, 0.0, z), Vector3.BACK, false)
		await get_tree().physics_frame
		for side: int in 2:
			var foot: Vector3 = man.figure.global_transform * man.gait.pose.rig.to_skeleton(man.gait.pose.ankle_out[side])
			if tick > 40 and man.gait.pose.is_planted[side] and before[side].is_finite():
				slid = maxf(slid, (foot - before[side]).length())
			before[side] = foot if man.gait.pose.is_planted[side] else Vector3.INF
	assert_not_null(skeleton)
	assert_gt(man.gait.heard, 2, "his steps are heard")
	assert_lt(slid, CashierScare.WALK_SPEED * TICK, "a shoe on the floor does not go with him")
	man.place_figure(Vector3(0.0, 0.0, z), Vector3.RIGHT, false)
	assert_lt(man.figure.global_rotation.y, 0.2, "he turns, he does not snap round")
	man.return_to_counter()
	assert_false(man.gait.on_foot)


# ---- the farmer ------------------------------------------------------------------------------------------------------

func test_the_farmers_feet_stand_on_the_steps_and_he_goes_up_evenly() -> void:
	var walker: CharacterBody3D = add_child_autofree(CharacterBody3D.new())
	for step: int in 12:
		_ground(Vector3(3.0, 1.0, 0.3), Vector3(0.0, 0.22 * (step + 1) - 0.5, -2.0 - 0.3 * step))
	_ground(Vector3(6.0, 1.0, 8.0), Vector3(0.0, -0.5, 2.15))
	_ground(Vector3(6.0, 1.0, 8.0), Vector3(0.0, 0.22 * 12 - 0.5, -2.0 - 0.3 * 11 - 4.15))
	var rig: GiantRig = FarmsteadFarmer.dress(walker)
	rig.walk_on_ground(walker)
	await wait_physics_frames(3)
	var shown_before: float = 0.0
	var fastest: float = 0.0
	var z: float = 1.5
	var on_steps: int = 0
	for tick: int in 330:
		z -= 1.5 * TICK
		var step: int = clampi(floori((-1.85 - z) / 0.3) + 1, 0, 12)
		walker.global_position = Vector3(0.0, 0.22 * step, z)
		rig.drive(TICK, 1.5, INF)
		await get_tree().physics_frame
		var shown: float = walker.global_position.y + rig._model.position.y
		if tick > 1:
			fastest = maxf(fastest, absf(shown - shown_before))
		shown_before = shown
		for side: int in 2:
			if step > 1 and not rig.stride._is_up[side]:
				on_steps += 1
				var over: float = fposmod(rig.stride.sole[side] + 0.01, 0.22)
				assert_lt(over, 0.03, "tick %d, foot %d stands on a step: %.2f" % [tick, side, rig.stride.sole[side]])
	assert_gt(on_steps, 60)
	assert_lt(fastest, 0.05, "he is lifted 0.22 m a step, but he is not seen to jump")
	assert_almost_eq(shown_before, 0.22 * 12, 0.03, "at the top he stands on the floor")


# ---- who speaks ------------------------------------------------------------------------------------------------------

func _player(number: int) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = str(number)
	player.character = 1
	player.set_multiplayer_authority(number)
	add_child_autofree(player)
	return player


## Nobody sends word of this teammate: it stands.
func _stand(player: Player, seconds: float) -> void:
	for tick: int in ceili(seconds / TICK):
		player.animator.update(Vector3.ZERO, false, player.rotation.y, 0.0, TICK)
		await get_tree().physics_frame


func test_whoever_speaks_moves_and_falls_silent_with_a_cut() -> void:
	_ground(Vector3(40.0, 1.0, 40.0), Vector3(0.0, -0.5, 0.0))
	var director: DialogueDirector = add_child_autofree(DialogueDirector.new())
	var friend: Player = _player(2)
	director.line_began.emit(PlayerRegistry.CHARACTERS[1], "S4_SMART", 3.0)
	assert_not_null(friend.animator.speech)
	friend.animator.speech.kind = SpeechGesture.Kind.OPEN_HAND
	friend.animator.speech.side = RigMeasure.RIGHT
	await _stand(friend, 0.7)
	assert_gt(friend.animator._driver.current_targets().arm_weight[RigMeasure.RIGHT], 0.8, "the hand is open")
	director.speech_cut.emit()
	await _stand(friend, 0.7)
	assert_null(friend.animator.speech)
	assert_eq(friend.animator._driver.current_targets().arm_weight[RigMeasure.RIGHT], 0.0)


func test_a_busy_hand_does_not_talk() -> void:
	var speech: SpeechGesture = SpeechGesture.new()
	speech.kind = SpeechGesture.Kind.SHRUG
	speech.seconds = 3.0
	speech.side = RigMeasure.RIGHT
	speech.advance(0.6, true)
	var player: Player = _player(2)
	var rig: RigMeasure = player.animator._driver.rig
	var out: PoseTargets = PoseTargets.new()
	speech.pose_arms(rig, out, [true, false] as Array[bool])
	assert_gt(out.arm_weight[RigMeasure.LEFT], 0.8, "the other one does it")
	assert_eq(out.arm_weight[RigMeasure.RIGHT], 0.0)
	out = PoseTargets.new()
	speech.pose_arms(rig, out, [false, false] as Array[bool])
	assert_eq(out.arm_weight[RigMeasure.LEFT], 0.0)
	speech.advance(0.3, false)
	speech.pose_arms(rig, out, [true, true] as Array[bool])
	assert_eq(out.arm_weight[RigMeasure.LEFT], 0.0, "on a bike only the head")
	var moved: float = 0.0
	for step: int in 60:
		speech.advance(TICK, false)
		moved = maxf(moved, speech.head().length())
	assert_gt(moved, 0.03)


# ---- the moths -------------------------------------------------------------------------------------------------------

class QuietLevel:
	extends Node3D
	var share: float = 1.0

	func insect_share() -> float:
		return share


func test_the_moths_go_when_the_night_is_silent_and_with_the_lamp() -> void:
	var level: QuietLevel = add_child_autofree(QuietLevel.new())
	var anchor: Node3D = Node3D.new()
	anchor.name = "light_test"
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "Light"
	anchor.add_child(light)
	level.add_child(anchor)
	var moths: LampMoths = LampMoths.create(level, level, ["light_test"])[0]
	moths._process(LampMoths.LOOK_EVERY)
	assert_true(moths._moths.visible)
	light.visible = false
	moths._process(0.1)
	assert_false(moths._moths.visible, "a dark lamp has none")
	light.visible = true
	level.share = 0.0
	moths._process(LampMoths.LOOK_EVERY)
	moths._process(LampMoths.FLEE_SECONDS)
	assert_false(moths._moths.visible, "after the locusts there is not one")


func test_she_drives_them_off_before_anybody_hears_her() -> void:
	var level: QuietLevel = add_child_autofree(QuietLevel.new())
	var anchor: Node3D = Node3D.new()
	anchor.name = "light_test"
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "Light"
	anchor.add_child(light)
	level.add_child(anchor)
	var moths: LampMoths = LampMoths.create(level, level, ["light_test"])[0]
	var cow: Zorka = Zorka.new()
	cow.position = Vector3(LampMoths.FEAR + 20.0, 0.0, 0.0)
	add_child_autofree(cow)
	cow.set_physics_process(false)
	assert_false(moths._is_she_near())
	cow.global_position = Vector3(LampMoths.FEAR - 5.0, 0.0, 0.0)
	assert_true(moths._is_she_near())
