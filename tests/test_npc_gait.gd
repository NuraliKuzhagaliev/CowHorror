extends GutTest
## Arman on his own feet: his shoes stay on the ground, his steps are heard as he makes them, and stop when he does.

const FLOOR: Vector3 = Vector3(200.0, 1.0, 200.0)

var _friend: RoadFriend


func before_each() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = FLOOR
	shape.shape = box
	ground.add_child(shape)
	StepSurface.mark(ground, &"grass")
	add_child_autofree(ground)
	ground.global_position = Vector3(0.0, -0.5, 0.0)
	_friend = RoadFriend.new()
	_friend.name = "Friend"
	add_child_autofree(_friend)
	_friend.dismount(Transform3D.IDENTITY)


func _gait() -> NpcGait:
	return _friend.body.get_node(^"Gait") as NpcGait


func test_a_planted_shoe_stays_and_the_body_faces_its_way() -> void:
	for speed: float in [1.5, 2.55, 4.8]:
		_friend.start(PackedVector3Array([Vector3.ZERO, Vector3(12.0, 0.0, 16.0)]), speed)
		await wait_seconds(0.8)
		var gait: GaitPose = _gait().pose
		var skeleton: Skeleton3D = gait.get_skeleton()
		var held: Array[Vector3] = [Vector3.INF, Vector3.INF]
		var out: Dictionary = {"slide": 0.0, "planted": 0}
		var look: Callable = func() -> void:
			for side: int in 2:
				if not gait.is_planted[side]:
					held[side] = Vector3.INF
					continue
				# The sole under the ankle, as if it did not roll.
				var toe: int = skeleton.find_bone(&"toe.L" if side == 0 else &"toe.R")
				var now: Vector3 = RigMeasure.shown(skeleton) * skeleton.get_bone_global_pose(toe).origin
				held[side] = now if not held[side].is_finite() else held[side]
				out["planted"] += 1
				out["slide"] = maxf(out["slide"], Vector2(now.x - held[side].x, now.z - held[side].z).length())
		skeleton.skeleton_updated.connect(look)
		await wait_seconds(1.2)
		skeleton.skeleton_updated.disconnect(look)
		gut.p("%.2f m/s: slide %.3f m, planted %d, way %.2f" % [speed, out["slide"], out["planted"], gait.way])
		assert_gt(int(out["planted"]), 10)
		assert_lt(float(out["slide"]), 0.05, "%.2f m/s" % speed)
		assert_almost_eq(gait.way, 0.0, 0.1, "he goes the way he faces")


func test_his_steps_go_on_and_stop_with_him() -> void:
	_friend.start(PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, 6.0)]), 2.55)
	watch_signals(_friend)
	await wait_seconds(2.0)
	var going: int = _gait().heard
	assert_between(going, 4, 7, "about 165 a minute")
	assert_eq(_gait().last_floor, &"grass")
	assert_true(await wait_for_signal(_friend.arrived, 2.0))
	await wait_seconds(0.5)
	var last: int = _gait().heard
	await wait_seconds(1.5)
	assert_eq(_gait().heard, last, "and then they stop")


func test_in_the_saddle_nobody_hears_shoes() -> void:
	_friend.mount()
	_friend.start(PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, 20.0)]), 5.0)
	await wait_seconds(1.0)
	assert_eq(_gait().heard, 0)
	assert_almost_eq(_gait().pose.weight, 0.0, 0.001)
