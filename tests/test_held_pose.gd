extends GutTest
## Held items sit in a hand in front of the body, never in the lap, each the way its grip says.


func _view(pitch_degrees: float, yaw_degrees: float = 30.0) -> Transform3D:
	var basis: Basis = Basis.from_euler(Vector3(deg_to_rad(pitch_degrees), deg_to_rad(yaw_degrees), 0.0), EULER_ORDER_YXZ)
	return Transform3D(basis, Vector3(0.0, 1.62, 0.0))


func _grip(kind: StringName) -> ItemGrip:
	var data: ItemData = load("res://game/items/data/%s.tres" % kind) as ItemData
	var model: Node3D = data.model.instantiate() as Node3D
	var bounds: AABB = ItemGrip.bounds_of(model)
	model.free()
	return ItemGrip.make(kind, bounds)


func test_the_hands_follow_the_turning_but_only_part_of_the_tilt() -> void:
	var level: Basis = HeldPose.steady_basis(_view(0.0))
	var down: Basis = HeldPose.steady_basis(_view(-60.0))
	assert_almost_eq(level.get_euler(EULER_ORDER_YXZ).y, down.get_euler(EULER_ORDER_YXZ).y, 0.001, "turns fully")
	assert_almost_eq(rad_to_deg(down.get_euler(EULER_ORDER_YXZ).x), -60.0 * HeldPose.PITCH_FOLLOW, 0.5, "tilts only a part")


func test_a_held_item_stays_in_front_of_the_body_and_above_the_knees() -> void:
	for kind: StringName in [&"bottle", &"flashlight", &"shotgun", &"phone", &"camcorder"]:
		var grip: ItemGrip = _grip(kind)
		for pitch: float in [-80.0, -30.0, 0.0, 45.0]:
			var view: Transform3D = _view(pitch)
			var palm: Vector3 = HeldPose.palm_frame(view, grip, RigMeasure.RIGHT, HeldPose.tuck(view, INF)).origin
			var flat: Vector3 = HeldPose.heading_basis(view).inverse() * (palm - view.origin)
			assert_lt(flat.z, -0.1, "%s in front at pitch %d" % [kind, pitch])
			assert_gt(palm.y, 0.75, "%s above the knees at pitch %d" % [kind, pitch])


func test_the_item_palm_point_lands_on_the_palm() -> void:
	var grip: ItemGrip = _grip(&"bottle")
	var frame: Transform3D = HeldPose.palm_frame(_view(0.0), grip, RigMeasure.RIGHT, 0.0)
	var item: Transform3D = HeldPose.item_from_palm(frame, grip)
	assert_almost_eq((item * grip.palm).distance_to(frame.origin), 0.0, 0.0001)


func test_a_torch_or_a_gun_points_where_the_eyes_look_a_bottle_stays_upright() -> void:
	var view: Transform3D = _view(40.0, 0.0)
	var torch: Transform3D = HeldPose.palm_frame(view, _grip(&"flashlight"), RigMeasure.RIGHT, 0.0)
	assert_almost_eq((-torch.basis.z).angle_to(-view.basis.z), 0.0, 0.01, "the torch aims with the look")
	var bottle: Transform3D = HeldPose.palm_frame(view, _grip(&"bottle"), RigMeasure.RIGHT, 0.0)
	assert_lt(rad_to_deg(bottle.basis.y.angle_to(Vector3.UP)), 25.0, "the bottle only tips a little")


func test_the_left_hand_is_the_mirror_of_the_right() -> void:
	var grip: ItemGrip = _grip(&"flashlight")
	var view: Transform3D = _view(0.0, 0.0)
	var right: Vector3 = HeldPose.palm_frame(view, grip, RigMeasure.RIGHT, 0.0).origin
	var left: Vector3 = HeldPose.palm_frame(view, grip, RigMeasure.LEFT, 0.0).origin
	assert_almost_eq(left.x, -right.x, 0.0001)
	assert_almost_eq(left.y, right.y, 0.0001)


func test_the_pocket_is_out_of_the_picture() -> void:
	var view: Transform3D = _view(0.0)
	assert_lt(HeldPose.pocket_transform(view).origin.y, view.origin.y - 0.7, "far below the eyes")


func test_hands_lower_looking_steeply_down_or_at_a_wall() -> void:
	var level: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0))
	assert_eq(HeldPose.tuck(level, INF), 0.0)
	assert_eq(HeldPose.tuck(level, 0.3), 1.0, "wall at arm's length")
	assert_between(HeldPose.tuck(level, 0.7), 0.1, 0.9)
	var down: Transform3D = Transform3D(Basis.from_euler(Vector3(-1.2, 0, 0)), Vector3(0, 1.6, 0))
	assert_eq(HeldPose.tuck(down, INF), 1.0)
	var grip: ItemGrip = _grip(&"bottle")
	var up: Vector3 = HeldPose.palm_frame(level, grip, RigMeasure.RIGHT, 0.0).origin
	var lowered: Vector3 = HeldPose.palm_frame(level, grip, RigMeasure.RIGHT, 1.0).origin
	assert_lt(lowered.y, up.y - 0.4, "a lowered hand drops by the hip")
