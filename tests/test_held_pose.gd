extends GutTest
## Carried items sit in front of the body, never in the lap.


func _view(pitch_degrees: float) -> Transform3D:
	var basis: Basis = Basis.from_euler(Vector3(deg_to_rad(pitch_degrees), deg_to_rad(30.0), 0.0), EULER_ORDER_YXZ)
	return Transform3D(basis, Vector3(0.0, 1.6, 0.0))


func test_the_item_follows_the_turning_but_only_part_of_the_tilt() -> void:
	var level: Basis = HeldPose.steady_basis(_view(0.0))
	var down: Basis = HeldPose.steady_basis(_view(-60.0))
	var level_angles: Vector3 = level.get_euler(EULER_ORDER_YXZ)
	var down_angles: Vector3 = down.get_euler(EULER_ORDER_YXZ)
	assert_almost_eq(level_angles.y, down_angles.y, 0.001, "turns fully")
	assert_almost_eq(rad_to_deg(down_angles.x), -60.0 * HeldPose.PITCH_FOLLOW, 0.5, "tilts only a part")


func test_looking_straight_down_keeps_it_in_front_of_the_body_and_above_the_knees() -> void:
	for pitch: float in [-80.0, -60.0, -30.0, 0.0, 45.0]:
		var view: Transform3D = _view(pitch)
		for heavy: bool in [false, true]:
			var at: Vector3 = HeldPose.hand_transform(view, heavy).origin
			var flat: float = Vector2(at.x, at.z).length()
			assert_gt(flat, 0.35, "clear of the body at pitch %d" % pitch)
			assert_gt(at.y, 0.8, "above the knees at pitch %d" % pitch)


func test_the_pocket_is_out_of_the_picture() -> void:
	var view: Transform3D = _view(0.0)
	var pocket: Vector3 = HeldPose.pocket_transform(view).origin
	assert_lt(pocket.y, view.origin.y - 0.8, "far below the eyes")


func test_hands_tuck_away_looking_steeply_down_or_at_a_wall() -> void:
	var level: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0))
	assert_eq(HeldPose.tuck(level, INF), 0.0)
	assert_eq(HeldPose.tuck(level, 0.3), 1.0, "wall at arm's length")
	assert_between(HeldPose.tuck(level, 0.7), 0.1, 0.9)
	var down: Transform3D = Transform3D(Basis.from_euler(Vector3(-1.2, 0, 0)), Vector3(0, 1.6, 0))
	assert_eq(HeldPose.tuck(down, INF), 1.0)
	var slight: Transform3D = Transform3D(Basis.from_euler(Vector3(-0.2, 0, 0)), Vector3(0, 1.6, 0))
	assert_eq(HeldPose.tuck(slight, INF), 0.0)
