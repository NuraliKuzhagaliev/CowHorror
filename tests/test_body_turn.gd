extends GutTest
## The head turns first and the body follows.

const STEP: float = 1.0 / 60.0


func test_a_small_look_turns_only_the_head() -> void:
	var turn: BodyTurn = BodyTurn.new()
	var twist: float = turn.step(deg_to_rad(40.0), false, STEP)
	assert_almost_eq(turn.yaw, 0.0, 0.001)
	assert_almost_eq(twist, deg_to_rad(40.0), 0.001)


func test_a_large_look_brings_the_body_round() -> void:
	var turn: BodyTurn = BodyTurn.new()
	for i: int in 90:
		turn.step(deg_to_rad(60.0), false, STEP)
	assert_almost_eq(turn.yaw, deg_to_rad(60.0), BodyTurn.DONE_ANGLE)


func test_the_neck_never_twists_too_far() -> void:
	var turn: BodyTurn = BodyTurn.new()
	var twist: float = turn.step(deg_to_rad(170.0), false, STEP)
	assert_almost_eq(twist, BodyTurn.MAX_TWIST, 0.001)


func test_a_moving_body_follows_the_look() -> void:
	var turn: BodyTurn = BodyTurn.new()
	for i: int in 30:
		turn.step(deg_to_rad(30.0), true, STEP)
	assert_almost_eq(turn.yaw, deg_to_rad(30.0), BodyTurn.DONE_ANGLE)
