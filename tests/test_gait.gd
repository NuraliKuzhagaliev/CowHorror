extends GutTest
## People on their own feet: a planted shoe stays where it came down in every direction and at every speed, no shoe goes
## through the floor, the steps come as often as a real walker's, a stair is no jump and turning round takes steps.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const BODIES: Array[String] = [
	"res://assets/models/characters/timur_skater/timur_skater.glb", "res://assets/models/characters/p2/char_p2.glb",
]
const TICK: float = 1.0 / 60.0
## The lowest points of a shoe seen from its ankle at rest, ahead (measured on the models; metres).
const TIP_AHEAD: Array[float] = [0.165, 0.12]
const HEEL_BEHIND: Array[float] = [0.09, 0.075]

var _steps: Array[int] = []


## Moves a body over the ground each tick, like the level does.
class Mover:
	extends Node3D
	var animator: CharacterAnimator
	var velocity: Vector3 = Vector3.ZERO
	var yaw: float = 0.0
	var yaw_rate: float = 0.0
	var crouched: bool = false

	func _physics_process(delta: float) -> void:
		global_position += velocity * delta
		yaw += yaw_rate * delta
		rotation.y = yaw
		animator.update(velocity, crouched, yaw, 0.0, delta)


func _mover(index: int) -> Mover:
	var mover: Mover = Mover.new()
	var turned: Node3D = Node3D.new()
	var model: Node3D = (load(BODIES[index]) as PackedScene).instantiate() as Node3D
	mover.add_child(turned)
	turned.add_child(model)
	add_child_autofree(mover)
	if HumanRig.is_human(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D):
		model.rotation.y = HumanRig.MODEL_YAW
	var animator: CharacterAnimator = CharacterAnimator.new()
	mover.animator = animator
	mover.add_child(animator)
	animator.setup(turned, false)
	animator.clock.foot_down.connect(func(side: int, _is_soft: bool) -> void: _steps.append(side))
	return mover


func _slab(center: Vector3, size: Vector3, tilt: float = 0.0) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child_autofree(body)
	body.global_position = center
	body.rotation.x = tilt
	return body


func before_each() -> void:
	_steps.clear()


## The ball and the heel of a shoe in the world, as the model is drawn now.
func _shoe(skeleton: Skeleton3D, rig: RigMeasure, side: int, index: int) -> Array[Vector3]:
	var bone: int = rig.foot[side] if rig.human else rig.shin[side]
	var rest: Transform3D = skeleton.get_bone_global_rest(bone)
	var ankle: Vector3 = skeleton.get_bone_global_rest(rig.shin[side]) * rig.shin_vec[side]
	var ahead: Vector3 = rig.to_skeleton(Vector3.FORWARD)
	var shown: Transform3D = RigMeasure.shown(skeleton) * skeleton.get_bone_global_pose(bone) * rest.affine_inverse()
	var sole: Vector3 = Vector3(ankle.x, 0.0, ankle.z)
	return [shown * (sole + ahead * TIP_AHEAD[index]), shown * (sole - ahead * HEEL_BEHIND[index])]


## Walks a body for a while and tells the worst slide of a planted shoe and the lowest point of any shoe.
func _measure(mover: Mover, index: int, seconds: float) -> Dictionary:
	var pose: InteractionPose = mover.animator.pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var rig: RigMeasure = pose.rig
	var gait: GaitPose = mover.animator.gait
	var out: Dictionary = {"slide": 0.0, "lowest": 10.0, "planted": 0, "hips": 0.0, "drop": 0.0}
	var held: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var by_heel: Array[bool] = [false, false]
	var look: Callable = func() -> void:
		for side: int in 2:
			var ends: Array[Vector3] = _shoe(skeleton, rig, side, index)
			out["lowest"] = minf(out["lowest"], minf(ends[0].y, ends[1].y))
			out["hips"] = maxf(out["hips"], gait.hips_down)
			out["drop"] = maxf(out["drop"], -mover.animator._feet.hips_drop)
			if not gait.is_planted[side]:
				held[side] = Vector3.INF
				continue
			# It rolls from the heel over the sole to the ball: the end that is down is the one that must not move.
			var heel_down: bool = ends[1].y < ends[0].y - 0.004
			var now: Vector3 = ends[1] if heel_down else ends[0]
			if not held[side].is_finite() or heel_down != by_heel[side]:
				held[side] = now
				by_heel[side] = heel_down
			out["planted"] += 1
			out["slide"] = maxf(out["slide"], Vector2(now.x - held[side].x, now.z - held[side].z).length())
	skeleton.skeleton_updated.connect(look)
	await wait_seconds(seconds)
	skeleton.skeleton_updated.disconnect(look)
	return out


func test_steps_come_as_often_as_a_real_walkers() -> void:
	assert_almost_eq(GaitClock.steps_a_minute(1.4), 120.0, 3.0)
	for case: Vector2 in [Vector2(3.74, 172.0), Vector2(5.2, 181.0)]:
		var clock: GaitClock = GaitClock.new()
		var count: Array[int] = [0]
		clock.foot_down.connect(func(_side: int, _soft: bool) -> void: count[0] += 1)
		for i: int in 60 * 20:
			clock.advance(Vector3(0.0, 0.0, -case.x * TICK), TICK)
		assert_almost_eq(float(count[0]) * 3.0, case.y, case.y * 0.1, "steps a minute at %.2f m/s" % case.x)


func test_a_planted_shoe_stays_and_none_goes_through_the_floor() -> void:
	_slab(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0))
	for index: int in 2:
		for speed: float in [1.4, 2.8, 3.74, 5.2]:
			var worst: float = 0.0
			var lowest: float = 1.0
			var hips: float = 0.0
			for eighth: int in 8:
				var mover: Mover = _mover(index)
				mover.velocity = Vector3.FORWARD.rotated(Vector3.UP, TAU * float(eighth) / 8.0) * speed
				await wait_seconds(0.6)
				var seen: Dictionary = await _measure(mover, index, 0.7)
				worst = maxf(worst, seen["slide"])
				lowest = minf(lowest, seen["lowest"])
				hips = maxf(hips, seen["hips"])
				if seen["hips"] > 0.17 or seen["slide"] > 0.03 or seen["lowest"] < -0.02:
					gut.p("%d at %.2f m/s, way %d: slide %.3f lowest %.3f planted %d hips %.3f" % [index, speed, eighth * 45, seen["slide"], seen["lowest"], seen["planted"], seen["hips"]])
				assert_gt(int(seen["planted"]), 5, "it touches the ground")
				mover.free()
			gut.p("body %d at %.2f m/s: worst slide %.3f m, lowest %.3f m, hips down %.3f m" % [index, speed, worst, lowest, hips])
			assert_lt(worst, 0.03, "body %d at %.2f m/s: a planted shoe stays" % [index, speed])
			assert_lt(hips, 0.2, "nobody walks on bent knees")
			assert_gt(lowest, -0.02, "body %d at %.2f m/s: no shoe in the floor" % [index, speed])


func test_turning_on_the_spot_takes_steps() -> void:
	_slab(Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	for index: int in 2:
		var mover: Mover = _mover(index)
		await wait_seconds(0.4)
		_steps.clear()
		mover.yaw_rate = 3.0
		await wait_seconds(PI / 2.0 / 3.0)
		mover.yaw_rate = 0.0
		await wait_seconds(1.2)
		assert_between(_steps.size(), 2, 4, "body %d: a quarter turn takes a few steps, not a slide" % index)
		gut.p("body %d turns a quarter in %d steps" % [index, _steps.size()])
		mover.free()


func test_coming_to_a_stop_closes_the_feet_and_then_nothing_moves() -> void:
	_slab(Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	for index: int in 2:
		var mover: Mover = _mover(index)
		mover.velocity = Vector3(0.0, 0.0, -3.0)
		await wait_seconds(0.9)
		mover.velocity = Vector3.ZERO
		await wait_seconds(1.0)
		_steps.clear()
		var seen: Dictionary = await _measure(mover, index, 0.4)
		assert_eq(_steps.size(), 0, "it stands still")
		assert_lt(float(seen["slide"]), 0.01)
		mover.free()


## Stairs are taken in shorter, quicker steps, and it is over as soon as the floor is level again.
func test_stairs_shorten_the_steps() -> void:
	var clock: GaitClock = GaitClock.new()
	for i: int in 60:
		clock.advance(Vector3(0.0, 0.0, -1.5 * TICK), TICK)
	var level: float = clock.stride()
	for i: int in 60:
		clock.advance(Vector3(0.0, -0.91 * TICK, -1.5 * TICK), TICK)
	assert_almost_eq(clock.slope, -0.607, 0.01)
	assert_almost_eq(clock.stride(), level / GaitClock.STAIR_PACE, 0.02)
	for i: int in 30:
		clock.advance(Vector3(0.0, 0.0, -1.5 * TICK), TICK)
	assert_almost_eq(clock.stride(), level, 0.01, "half a second on the level")


## Down and up a real flight: a shoe stays on its tread, and the hips do not drop onto the heels.
func test_a_shoe_stays_on_its_tread() -> void:
	for up: float in [-1.0, 1.0]:
		var flight: StaticBody3D = StaticBody3D.new()
		for i: int in range(-6, 24):
			var shape: CollisionShape3D = CollisionShape3D.new()
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(3.0, 1.0, 0.28)
			shape.shape = box
			shape.position = Vector3(0.0, 0.17 * up * i - 0.5, -0.28 * i - 0.14 * up)
			flight.add_child(shape)
		add_child(flight)
		for index: int in 2:
			var mover: Mover = _mover(index)
			mover.velocity = Vector3(0.0, 0.91 * up, -1.5)
			await wait_seconds(0.8)
			var seen: Dictionary = await _measure(mover, index, 1.4)
			gut.p("body %d %s stairs: slide %.3f m, planted %d, hips down %.3f and %.3f m" % [index, "up" if up > 0.0 else "down", seen["slide"], seen["planted"], seen["hips"], seen["drop"]])
			assert_gt(int(seen["planted"]), 5)
			# The older body's shoe is one piece with its shin: bent for a tread it tips over its toes, the ankle stays.
			assert_lt(float(seen["slide"]), 0.08 if index == 0 else 0.03, "a shoe stays on its tread")
			assert_lt(float(seen["hips"]) + float(seen["drop"]), 0.36)
			mover.free()
		flight.free()


## Another player's body goes down a ramp with the network's word only: it walks, it does not hop into the air.
func test_a_ramp_is_no_jump_for_another_player() -> void:
	for tilt: float in [26.0, 30.0, 36.0, 42.0]:
		var angle: float = deg_to_rad(tilt)
		var ramp: StaticBody3D = _slab(Vector3(0.0, 0.0, 0.0), Vector3(4.0, 0.2, 40.0), -angle)
		var player: Player = PLAYER_SCENE.instantiate() as Player
		player.name = "2"
		add_child_autofree(player)
		var top: Vector3 = Vector3(0.0, 0.1 / cos(angle), 0.0)
		player.global_position = top
		(player.get_node(^"Sync") as PlayerSync).net_body = PlayerSync.BODY_STANDS
		var clips: AnimationPlayer = player.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		await wait_physics_frames(3)
		var most_air: float = 0.0
		for i: int in 60:
			var along: float = 3.74 * TICK * float(i)
			player.global_position = top + Vector3(0.0, -along * tan(angle), -along)
			(player.get_node(^"%Animator") as CharacterAnimator).update(Vector3(0.0, -3.74 * tan(angle), -3.74), false, 0.0, 0.0, TICK)
			most_air = maxf(most_air, player.gait.air_for)
			assert_ne(clips.assigned_animation, &"jump")
			await wait_physics_frames(1)
		assert_lt(most_air, GaitPose.AIR_AFTER, "%d degrees: on the ground all the way" % int(tilt))
		player.free()
		ramp.free()


func test_a_jump_lifts_the_knees_and_a_landing_bends_them() -> void:
	_slab(Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	var mover: Mover = _mover(1)
	await wait_seconds(0.3)
	mover.velocity = Vector3(0.0, 4.0, 0.0)
	await wait_seconds(0.35)
	assert_false(mover.animator.gait.is_planted[0], "off the ground")
	mover.velocity = Vector3(0.0, -4.0, 0.0)
	await wait_seconds(0.35)
	mover.velocity = Vector3.ZERO
	mover.global_position.y = 0.0
	await wait_physics_frames(6)
	assert_gt(mover.animator.gait.landing(), 0.03, "the knees take the landing")
	await wait_seconds(0.6)
	assert_almost_eq(mover.animator.gait.landing(), 0.0, 0.001)
