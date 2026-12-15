extends GutTest
## The interaction layer: crank, state selection, and that hands and feet can reach what they are given
## for every character at the bike's real dimensions.

## The models of the old 11-bone rig that the game still uses (the first one is the skater Timur).
const RIDER_PATHS: Array[String] = [
	"res://assets/models/characters/timur_skater/timur_skater.glb", "res://assets/models/characters/alina.glb",
	"res://assets/models/characters/danil.glb", "res://assets/models/characters/kira.glb",
]
const CHARACTER_PATHS: Array[String] = [
	"res://assets/models/characters/timur.glb", "res://assets/models/characters/alina.glb",
	"res://assets/models/characters/danil.glb", "res://assets/models/characters/kira.glb",
]


func _rig(index: int) -> RigMeasure:
	var model: Node3D = add_child_autofree((load(CHARACTER_PATHS[index]) as PackedScene).instantiate()) as Node3D
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return RigMeasure.from_skeleton(skeleton)


func _bike() -> Vehicle:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "TestBike"
	add_child_autofree(bike)
	return bike


## Bike markers in the bike's own space (the bike stands at the origin, unrotated).
func _bike_points(bike: Vehicle, phase: float) -> Dictionary:
	var axle: Node3D = RideMarkers.find(bike, RideMarkers.CRANK)
	return {
		"saddle": RideMarkers.find(bike, RideMarkers.SADDLE).global_position,
		"grips": [RideMarkers.find(bike, RideMarkers.GRIP_LEFT).global_position, RideMarkers.find(bike, RideMarkers.GRIP_RIGHT).global_position],
		"pedals": [
			axle.global_transform * BikeCrank.pedal_offset(phase, RigMeasure.LEFT),
			axle.global_transform * BikeCrank.pedal_offset(phase, RigMeasure.RIGHT),
		],
	}


func test_rig_measure_scales_with_each_character() -> void:
	var tall: RigMeasure = _rig(0)
	assert_true(tall.valid)
	assert_almost_eq(tall.scale, 1.0, 0.001)
	for index: int in range(1, 4):
		var rig: RigMeasure = _rig(index)
		assert_true(rig.valid, CHARACTER_PATHS[index])
		assert_lt(rig.scale, 1.0)
		assert_almost_eq(rig.leg_length() / rig.scale, tall.leg_length(), 0.005, "legs scale with the body")
		assert_almost_eq(rig.arm_length() / rig.scale, tall.arm_length(), 0.005, "arms scale with the body")


func test_bike_markers_sit_where_the_model_has_its_parts() -> void:
	var bike: Vehicle = _bike()
	var points: Dictionary = _bike_points(bike, 0.0)
	var grips: Array = points["grips"]
	assert_almost_eq((grips[0] as Vector3).x, -0.25, 0.01)
	assert_almost_eq((grips[1] as Vector3).x, 0.25, 0.01)
	assert_between((grips[1] as Vector3).y, 0.9, 1.0)
	var saddle: Vector3 = points["saddle"]
	assert_between(saddle.y, 0.88, 0.95)
	assert_between(saddle.z, 0.1, 0.4)


func test_grips_follow_the_steering_fork() -> void:
	var bike: Vehicle = _bike()
	var front: Node3D = bike.find_child("Front", true, false) as Node3D
	var before: Vector3 = RideMarkers.find(bike, RideMarkers.GRIP_RIGHT).global_position
	front.basis = Basis(Vector3.UP, 0.4)
	var after: Vector3 = RideMarkers.find(bike, RideMarkers.GRIP_RIGHT).global_position
	assert_gt(before.distance_to(after), 0.05, "a turned fork moves the grips")


func test_every_character_reaches_grips_and_pedals_on_the_bike() -> void:
	var bike: Vehicle = _bike()
	for index: int in 4:
		var rig: RigMeasure = _rig(index)
		for step: int in 8:
			var points: Dictionary = _bike_points(bike, TAU * float(step) / 8.0)
			var grips: Array[Vector3] = [(points["grips"] as Array)[0], (points["grips"] as Array)[1]]
			var pedals: Array[Vector3] = [(points["pedals"] as Array)[0], (points["pedals"] as Array)[1]]
			var targets: PoseTargets = PosePlanner.bike(rig, points["saddle"], grips, pedals, 0.0)
			for side: int in 2:
				var shoulder: Vector3 = PosePlanner.shoulder_position(rig, targets.hips_position, targets.hips_pitch, targets.spine_pitch, side)
				var arm: TwoBoneIk.Solution = TwoBoneIk.solve(
					shoulder, targets.arm_target[side], rig.upper_arm_vec[side].length(), rig.forearm_vec[side].length(), targets.arm_pole[side]
				)
				assert_true(arm.reached, "%s arm %d phase %d" % [CHARACTER_PATHS[index], side, step])
				var hip: Vector3 = targets.hips_position + (rig.hip_joint_rest[side] - rig.hips_rest)
				var leg: TwoBoneIk.Solution = TwoBoneIk.solve(
					hip, targets.leg_target[side], rig.thigh_vec[side].length(), rig.shin_vec[side].length(), targets.leg_pole[side]
				)
				assert_true(leg.reached, "%s leg %d phase %d" % [CHARACTER_PATHS[index], side, step])


func test_pelvis_sits_on_the_saddle_for_every_character() -> void:
	var bike: Vehicle = _bike()
	var points: Dictionary = _bike_points(bike, 0.0)
	for index: int in 4:
		var rig: RigMeasure = _rig(index)
		var grips: Array[Vector3] = [(points["grips"] as Array)[0], (points["grips"] as Array)[1]]
		var pedals: Array[Vector3] = [(points["pedals"] as Array)[0], (points["pedals"] as Array)[1]]
		var targets: PoseTargets = PosePlanner.bike(rig, points["saddle"], grips, pedals, 0.0)
		var saddle: Vector3 = points["saddle"]
		var buttocks: float = targets.hips_position.y - rig.seat_depth()
		assert_between(buttocks, saddle.y - 0.10, saddle.y + 0.001, "%s sits on the saddle, not above it or deep inside" % CHARACTER_PATHS[index])
		assert_between(targets.hips_pitch + targets.spine_pitch, PosePlanner.BIKE_LEAN_MIN, PosePlanner.BIKE_LEAN_MAX)


func test_crank_cadence_is_capped_and_never_backwards() -> void:
	assert_almost_eq(BikeCrank.cadence(0.0), 0.0, 0.0001)
	assert_almost_eq(BikeCrank.cadence(-3.0), 0.0, 0.0001)
	assert_almost_eq(BikeCrank.cadence(2.0), 0.5, 0.0001)
	assert_almost_eq(BikeCrank.cadence(14.0), BikeCrank.MAX_TURNS_PER_SECOND, 0.0001)


func test_crank_turns_when_riding_and_stops_level_when_coasting() -> void:
	var crank: BikeCrank = BikeCrank.new()
	for i: int in 30:
		crank.step(5.0, 0.0, 0.05)
	assert_false(crank.coasting)
	var moved: float = crank.phase
	assert_gt(moved, 0.1)
	for i: int in 200:
		crank.step(5.0, -4.0, 0.05)
	assert_true(crank.coasting, "braking hard means coasting")
	assert_almost_eq(fposmod(crank.phase - PI * 0.5, PI), 0.0, 0.01, "pedals level (3 and 9 o'clock)")
	var level: float = crank.phase
	crank.step(0.0, 0.0, 0.05)
	assert_almost_eq(crank.phase, level, 0.0001, "standing still keeps them put")


func test_pedals_are_opposite_and_on_the_circle() -> void:
	var left: Vector3 = BikeCrank.pedal_offset(0.7, RigMeasure.LEFT)
	var right: Vector3 = BikeCrank.pedal_offset(0.7, RigMeasure.RIGHT)
	assert_almost_eq(Vector2(left.y, left.z).length(), BikeCrank.RADIUS, 0.0001)
	assert_almost_eq(left.y, -right.y, 0.0001)
	assert_almost_eq(left.z, -right.z, 0.0001)
	assert_almost_eq(BikeCrank.pedal_offset(0.0, RigMeasure.RIGHT).y, BikeCrank.RADIUS, 0.0001, "phase 0: right pedal on top")


func test_state_selection_picks_the_pose_for_the_seat() -> void:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	add_child_autofree(bike)
	add_child_autofree(car)
	assert_eq(InteractionDriver.mode_for(null, 0), InteractionDriver.Mode.NONE)
	assert_eq(InteractionDriver.mode_for(bike, 0), InteractionDriver.Mode.BIKE)
	assert_eq(InteractionDriver.mode_for(car, 0), InteractionDriver.Mode.CAR_DRIVER)
	for seat: int in range(1, 4):
		assert_eq(InteractionDriver.mode_for(car, seat), InteractionDriver.Mode.CAR_PASSENGER)
	assert_eq(car.seat_offsets.size(), 4)


func test_arm_layer_selection() -> void:
	assert_eq(InteractionDriver.base_for(false, false), InteractionDriver.Base.NONE)
	assert_eq(InteractionDriver.base_for(true, true), InteractionDriver.Base.HIDE, "hiding wins")
	assert_eq(InteractionDriver.base_for(false, true), InteractionDriver.Base.THROW_READY)


func test_gesture_selection() -> void:
	assert_eq(InteractionDriver.gesture_for(&"throw", false, false), InteractionDriver.Gesture.THROW)
	assert_eq(InteractionDriver.gesture_for(&"climb", false, true), InteractionDriver.Gesture.CLIMB)
	assert_eq(InteractionDriver.gesture_for(&"interact", false, true), InteractionDriver.Gesture.REACH)
	assert_eq(InteractionDriver.gesture_for(&"interact", true, true), InteractionDriver.Gesture.PICKUP)
	assert_eq(InteractionDriver.gesture_for(&"interact", true, false), InteractionDriver.Gesture.NONE, "no known point, no reach")
	assert_eq(InteractionDriver.gesture_for(&"wave", false, true), InteractionDriver.Gesture.NONE)


func test_arm_direction_keeps_the_arm_in_front_of_the_body() -> void:
	var behind: Vector3 = PosePlanner.arm_direction(Vector3.BACK)
	assert_lt(behind.z, 0.0, "never points backwards")
	var left: Vector3 = PosePlanner.arm_direction(Vector3.LEFT)
	assert_gt(left.x, -0.5, "never across the chest")
	assert_almost_eq(PosePlanner.arm_direction(Vector3.FORWARD), Vector3.FORWARD, Vector3.ONE * 0.001)


func test_car_wheel_hands_turn_with_the_wheel() -> void:
	var rig: RigMeasure = _rig(0)
	var wheel: Transform3D = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-30.0)), Vector3(0.0, 1.0, -0.6))
	var straight: PoseTargets = PosePlanner.car_driver(rig, wheel, 0.0, 0.0, 0.0)
	var left: PoseTargets = PosePlanner.car_driver(rig, wheel, 1.0, 0.0, 0.0)
	var right: PoseTargets = PosePlanner.car_driver(rig, wheel, -1.0, 0.0, 0.0)
	assert_gt(straight.arm_target[RigMeasure.RIGHT].x, 0.0)
	assert_gt(straight.arm_target[RigMeasure.LEFT].x, -1.0)
	assert_gt(left.arm_target[RigMeasure.RIGHT].y, straight.arm_target[RigMeasure.RIGHT].y, "turning left lifts the right hand")
	assert_lt(right.arm_target[RigMeasure.RIGHT].y, straight.arm_target[RigMeasure.RIGHT].y, "turning right lowers it")
	for side: int in 2:
		var distance: float = straight.arm_target[side].distance_to(wheel.origin)
		assert_almost_eq(distance, PosePlanner.WHEEL_RADIUS, 0.001)


## A rider built the way the game builds one: a model with a CharacterAnimator on a vehicle seat.
func _rider(index: int, vehicle: Vehicle, seat: int) -> Dictionary:
	var holder: Node3D = add_child_autofree(Node3D.new()) as Node3D
	holder.global_transform = vehicle.seat_transform(seat)
	var model: Node3D = (load(RIDER_PATHS[index]) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var animator: CharacterAnimator = CharacterAnimator.new()
	holder.add_child(animator)
	animator.setup(model, false)
	animator.ride = vehicle
	animator.ride_seat = seat
	animator.seated = true
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return {"animator": animator, "skeleton": skeleton, "model": model}


func _run_rider(animator: CharacterAnimator, frames: int) -> void:
	for i: int in frames:
		animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
		await wait_process_frames(1)


func _hand(rider: Dictionary, side: int) -> Vector3:
	var skeleton: Skeleton3D = rider["skeleton"]
	var modifier: InteractionPose = skeleton.find_children("*", "InteractionPose", false, false)[0] as InteractionPose
	return skeleton.global_transform * modifier.rig.to_skeleton(modifier.hand_position[side])


func test_hands_end_up_on_the_grips_for_every_character() -> void:
	var bike: Vehicle = _bike()
	bike.set_physics_process(false)
	for index: int in 4:
		var rider: Dictionary = _rider(index, bike, 0)
		await _run_rider(rider["animator"], 30)
		for side: int in 2:
			var grip: Node3D = RideMarkers.find(bike, RideMarkers.GRIP_LEFT if side == RigMeasure.LEFT else RideMarkers.GRIP_RIGHT)
			var gap: float = _hand(rider, side).distance_to(grip.global_position)
			assert_lt(gap, 0.03, "%s hand %d is %.3f m off its grip" % [CHARACTER_PATHS[index], side, gap])


func test_feet_follow_the_pedals() -> void:
	var bike: Vehicle = _bike()
	bike.set_physics_process(false)
	var rider: Dictionary = _rider(0, bike, 0)
	var animator: CharacterAnimator = rider["animator"]
	var skeleton: Skeleton3D = rider["skeleton"]
	var modifier: InteractionPose = skeleton.find_children("*", "InteractionPose", false, false)[0] as InteractionPose
	var rig: RigMeasure = RigMeasure.from_skeleton(skeleton)
	await _run_rider(animator, 30)
	for phase: float in [0.0, 1.6, 3.2, 4.7]:
		animator.set_crank_phase(phase)
		bike.speed = 0.0
		await _run_rider(animator, 3)
		var axle: Node3D = RideMarkers.find(bike, RideMarkers.CRANK)
		for side: int in 2:
			var pedal: Vector3 = axle.global_transform * BikeCrank.pedal_offset(animator._driver.crank.phase, side)
			var ankle: Vector3 = skeleton.global_transform * modifier.foot_position[side]
			var wanted: Vector3 = pedal + Vector3(0.0, rig.ankle_drop() + 0.02, rig.ball_ahead())
			assert_lt(ankle.distance_to(wanted), 0.04, "foot %d at phase %.1f" % [side, phase])


func test_ride_blends_in_and_out_instead_of_popping() -> void:
	var bike: Vehicle = _bike()
	bike.set_physics_process(false)
	var rider: Dictionary = _rider(0, bike, 0)
	var animator: CharacterAnimator = rider["animator"]
	await _run_rider(animator, 3)
	var early: float = animator.ride_weight()
	assert_between(early, 0.01, 0.5, "mounting starts gently")
	await _run_rider(animator, 40)
	assert_almost_eq(animator.ride_weight(), 1.0, 0.001)
	animator.ride = null
	animator.seated = false
	await _run_rider(animator, 3)
	assert_between(animator.ride_weight(), 0.5, 0.99, "dismounting fades out, it does not jump")
	await _run_rider(animator, 40)
	assert_almost_eq(animator.ride_weight(), 0.0, 0.001)


func test_driver_hands_land_on_the_wheel_in_a_car() -> void:
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	car.name = "TestCarDrive"
	add_child_autofree(car)
	car.set_physics_process(false)
	var wheel: Node3D = RideMarkers.find(car, RideMarkers.WHEEL)
	assert_not_null(wheel)
	for index: int in 4:
		var rider: Dictionary = _rider(index, car, 0)
		await _run_rider(rider["animator"], 30)
		for side: int in 2:
			var distance: float = _hand(rider, side).distance_to(wheel.global_position)
			assert_between(distance, PosePlanner.WHEEL_RADIUS - 0.045, PosePlanner.WHEEL_RADIUS + 0.045, "%s hand %d on the rim" % [CHARACTER_PATHS[index], side])


func test_passengers_use_the_seated_pose_without_hands_on_a_wheel() -> void:
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	car.name = "TestCarPassengers"
	add_child_autofree(car)
	car.set_physics_process(false)
	var wheel: Node3D = RideMarkers.find(car, RideMarkers.WHEEL)
	for seat: int in range(1, 4):
		var rider: Dictionary = _rider(1, car, seat)
		await _run_rider(rider["animator"], 30)
		var animator: CharacterAnimator = rider["animator"]
		assert_eq(animator._driver.mode, InteractionDriver.Mode.CAR_PASSENGER)
		for side: int in 2:
			assert_gt(_hand(rider, side).distance_to(wheel.global_position), 0.35, "a passenger is not holding the wheel")


func test_front_fork_steers_the_way_the_bike_turns() -> void:
	var bike: Vehicle = _bike()
	bike.set_physics_process(false)
	var front: Node3D = bike.find_child("Front", true, false) as Node3D
	for i: int in 40:
		bike.rotation.y += 0.02
		bike.global_position += -bike.global_basis.z * 0.1
		bike.limb._process(1.0 / 60.0)
	# Turning left (counter-clockwise from above) must point the wheel to the left.
	assert_gt(front.rotation.y, 0.0, "left turn, wheel to the left")


## A standing body (no vehicle) with the same wiring.
func _walker(index: int) -> Dictionary:
	var holder: Node3D = add_child_autofree(Node3D.new()) as Node3D
	var model: Node3D = (load(RIDER_PATHS[index]) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var animator: CharacterAnimator = CharacterAnimator.new()
	holder.add_child(animator)
	animator.setup(model, false)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return {"animator": animator, "skeleton": skeleton, "holder": holder}


## The models of every rig in the game: the old-rig ones and the human-rig ones the game plays (P2-P4).
const ALL_BODIES: Array[String] = [
	"res://assets/models/characters/timur_skater/timur_skater.glb", "res://assets/models/characters/alina.glb",
	"res://assets/models/characters/danil.glb", "res://assets/models/characters/kira.glb",
	"res://assets/models/characters/p2/char_p2.glb", "res://assets/models/characters/p3/char_p3.glb",
	"res://assets/models/characters/p4/char_p4.glb",
]


func _grip(kind: StringName) -> ItemGrip:
	var data: ItemData = load("res://game/items/data/%s.tres" % kind) as ItemData
	var model: Node3D = data.model.instantiate() as Node3D
	var bounds: AABB = ItemGrip.bounds_of(model)
	model.free()
	return ItemGrip.make(kind, bounds)


func _rig_of(path: String) -> RigMeasure:
	var model: Node3D = add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D
	return RigMeasure.from_skeleton(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)


## A palm held up in front of the eyes is within an arm's reach for every body, seen by others (the body under the
## eyes) and by its owner (the body a little behind the camera).
func test_every_held_item_is_within_reach_for_every_character() -> void:
	var eyes: Vector3 = Vector3(0.0, Stance.STAND_EYE, 0.0)
	for path: String in ALL_BODIES:
		var rig: RigMeasure = _rig_of(path)
		assert_true(rig.valid, path)
		for kind: StringName in [&"bottle", &"flashlight", &"shotgun", &"camcorder", &"phone", &"walkie_talkie"]:
			var grip: ItemGrip = _grip(kind)
			for pitch: float in [-30.0, 0.0, 30.0]:
				var view: Transform3D = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(pitch)), eyes)
				var frame: Transform3D = HeldPose.palm_frame(view, grip, RigMeasure.RIGHT, 0.0)
				var palms: Array[Vector3] = [Vector3.INF, frame.origin]
				if grip.style == ItemGrip.Style.TWO_HANDS:
					palms[RigMeasure.LEFT] = HeldPose.item_from_palm(frame, grip) * grip.palm_left
				for back: float in [0.0, CharacterAnimator.OWN_HOLDING_OFFSET.z]:
					for side: int in 2:
						if not palms[side].is_finite():
							continue
						var shoulder: Vector3 = rig.shoulder_rest[side] + Vector3(0.0, 0.0, back)
						var reach: float = TwoBoneIk.max_reach(rig.upper_arm_vec[side].length(), rig.forearm_vec[side].length())
						assert_lt(shoulder.distance_to(palms[side]), reach, "%s %s pitch %d hand %d" % [path.get_file(), kind, pitch, side])


func test_both_rigs_measure_the_same_way_round() -> void:
	var old: RigMeasure = _rig_of(ALL_BODIES[0])
	var human: RigMeasure = _rig_of(ALL_BODIES[4])
	assert_false(old.human)
	assert_true(human.human)
	for rig: RigMeasure in [old, human]:
		assert_gt(rig.shoulder_rest[RigMeasure.RIGHT].x, 0.1, "the right shoulder is on +X")
		assert_lt(rig.shoulder_rest[RigMeasure.LEFT].x, -0.1, "the left shoulder is on -X")
		assert_between(rig.arm_length(), 0.5, 0.75)
		assert_between(rig.leg_length(), 0.75, 0.95)


func test_a_hugged_item_sits_between_both_hands_in_front_of_the_belly() -> void:
	for index: int in [0, 1]:
		var walker: Dictionary = _walker(index)
		var animator: CharacterAnimator = walker["animator"]
		var holder: Node3D = walker["holder"]
		var item: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
		item.data = load("res://game/items/data/car_battery.tres") as ItemData
		add_child_autofree(item)
		item.freeze = true
		item.set(&"_draw", 1.0)
		item.state = WorldItem.State.HELD
		animator.held = item
		animator.view_source = func() -> Transform3D: return Transform3D(Basis.IDENTITY, holder.global_position + Vector3.UP * Stance.STAND_EYE)
		for i: int in 30:
			animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
			await wait_process_frames(1)
		var rig: RigMeasure = (walker["skeleton"] as Skeleton3D).find_children("*", "InteractionPose", false, false)[0].get(&"rig") as RigMeasure
		for side: int in 2:
			var hand: Vector3 = _hand(walker, side) - holder.global_position
			assert_lt(hand.z, -0.15 * rig.scale, "hand %d is in front" % side)
			assert_between(hand.y, 0.75 * rig.scale, 1.25 * rig.scale, "hand %d at the belly" % side)
		var middle: Vector3 = (_hand(walker, 0) + _hand(walker, 1)) / 2.0
		var grip: ItemGrip = item.hold_grip()
		var palms_on_item: Vector3 = item.global_transform * ((grip.palm + grip.palm_left) / 2.0)
		assert_lt(palms_on_item.distance_to(middle), 0.01, "the item sits between the palms")


func test_the_torch_hand_rises_with_the_look_pitch() -> void:
	var walker: Dictionary = _walker(0)
	var animator: CharacterAnimator = walker["animator"]
	var holder: Node3D = walker["holder"]
	var look: Array[float] = [0.0]
	animator.view_source = func() -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, look[0]), holder.global_position + Vector3.UP * Stance.STAND_EYE)
	animator.light_on = true
	var heights: Array[float] = []
	for pitch: float in [-0.7, 0.0, 0.7]:
		look[0] = pitch
		for i: int in 25:
			animator.update(Vector3.ZERO, false, 0.0, pitch, 1.0 / 60.0)
			await wait_process_frames(1)
		heights.append(_hand(walker, RigMeasure.RIGHT).y)
	assert_lt(heights[0], heights[1])
	assert_lt(heights[1], heights[2])


func test_throw_whips_the_hand_past_the_release_point_and_ends() -> void:
	var rig: RigMeasure = _rig(0)
	var look: Vector3 = Vector3.FORWARD
	var early: PoseTargets = PoseTargets.new()
	PosePlanner.throw_arm(rig, look, 0.02, early)
	var release: PoseTargets = PoseTargets.new()
	PosePlanner.throw_arm(rig, look, PosePlanner.THROW_RELEASE, release)
	var late: PoseTargets = PoseTargets.new()
	PosePlanner.throw_arm(rig, look, PosePlanner.THROW_SECONDS - 0.01, late)
	assert_gt(early.arm_target[RigMeasure.RIGHT].z, release.arm_target[RigMeasure.RIGHT].z + 0.4, "cocked back first, then forward")
	assert_almost_eq(release.arm_weight[RigMeasure.RIGHT], 1.0, 0.01)
	assert_lt(late.arm_weight[RigMeasure.RIGHT], 0.05, "the arm is released back to the animation")
	assert_lt(release.arm_target[RigMeasure.RIGHT].z, -0.5, "at release the hand is out in front")


func test_gesture_runs_for_its_length_then_stops() -> void:
	var walker: Dictionary = _walker(0)
	var animator: CharacterAnimator = walker["animator"]
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
	animator.gesture(&"interact", (walker["holder"] as Node3D).global_position + Vector3(0.0, 1.2, -1.5))
	assert_eq(animator._driver.gesture_kind, InteractionDriver.Gesture.REACH)
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 0.3)
	assert_eq(animator._driver.gesture_kind, InteractionDriver.Gesture.REACH)
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 0.6)
	assert_eq(animator._driver.gesture_kind, InteractionDriver.Gesture.NONE)


func test_a_low_point_is_a_pickup_and_bends_the_body() -> void:
	var walker: Dictionary = _walker(0)
	var animator: CharacterAnimator = walker["animator"]
	var holder: Node3D = walker["holder"]
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
	animator.gesture(&"interact", holder.global_position + Vector3(0.0, 0.05, -0.5))
	assert_eq(animator._driver.gesture_kind, InteractionDriver.Gesture.PICKUP)
	for i: int in 21:
		animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
		await wait_process_frames(1)
	var skeleton: Skeleton3D = walker["skeleton"]
	var rig: RigMeasure = RigMeasure.from_skeleton(skeleton)
	var modifier: InteractionPose = skeleton.find_children("*", "InteractionPose", false, false)[0] as InteractionPose
	assert_lt(modifier.hips_out.y, rig.hips_rest.y - 0.15, "the knees bend")
	assert_lt(_hand(walker, RigMeasure.RIGHT).y, 0.7, "the hand goes down towards the item")


func test_climbing_puts_both_hands_on_the_ledge_edge() -> void:
	var walker: Dictionary = _walker(0)
	var animator: CharacterAnimator = walker["animator"]
	var holder: Node3D = walker["holder"]
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
	var landing: Vector3 = Vector3(0.0, 1.05, -0.75)
	animator.gesture(&"climb", landing)
	assert_eq(animator._driver.gesture_kind, InteractionDriver.Gesture.CLIMB)
	for i: int in 15:
		animator.update(Vector3.ZERO, false, 0.0, 0.0, 1.0 / 60.0)
		await wait_process_frames(1)
	var edge: Vector3 = landing - Vector3(0.0, 0.0, -1.0) * 0.3
	for side: int in 2:
		var expected: Vector3 = edge + Vector3(0.18 if side == RigMeasure.RIGHT else -0.18, 0.0, 0.0)
		assert_lt(_hand(walker, side).distance_to(expected), 0.06, "hand %d on the ledge edge" % side)
