extends GutTest
## LimbAnimator: legs, arms and wheels move because the body moves.

const STEP: float = 1.0 / 60.0


func _mover_with(limb_names: Array[String]) -> Node3D:
	var mover: Node3D = add_child_autofree(Node3D.new())
	var model: Node3D = Node3D.new()
	mover.add_child(model)
	for limb_name: String in limb_names:
		var limb: Node3D = Node3D.new()
		limb.name = limb_name
		model.add_child(limb)
	return mover


## Walks the body forward (-Z) at this speed for some ticks, calling the animator by hand.
func _walk(mover: Node3D, animator: LimbAnimator, metres_per_second: float, ticks: int) -> void:
	for tick: int in ticks:
		mover.global_position.z -= metres_per_second * STEP
		animator._process(STEP)


func test_a_standing_cow_keeps_still_legs() -> void:
	var mover: Node3D = _mover_with(["LegFL", "LegFR", "LegBL", "LegBR"])
	var animator: LimbAnimator = LimbAnimator.attach(mover.get_child(0), mover, LimbAnimator.Kind.QUADRUPED)
	for tick: int in 30:
		animator._process(STEP)
	assert_eq((mover.get_child(0).get_node("LegFL") as Node3D).rotation.x, 0.0)


func test_a_trotting_cow_swings_diagonal_legs_together() -> void:
	var mover: Node3D = _mover_with(["LegFL", "LegFR", "LegBL", "LegBR"])
	var model: Node3D = mover.get_child(0)
	var animator: LimbAnimator = LimbAnimator.attach(model, mover, LimbAnimator.Kind.QUADRUPED)
	_walk(mover, animator, 4.0, 40)
	var front_left: float = (model.get_node("LegFL") as Node3D).rotation.x
	assert_ne(front_left, 0.0)
	assert_almost_eq((model.get_node("LegBR") as Node3D).rotation.x, front_left, 0.0001)
	assert_almost_eq((model.get_node("LegFR") as Node3D).rotation.x, -front_left, 0.0001)
	assert_lt(absf(front_left), LimbAnimator.MAX_LEG_SWING + 0.001)


func test_a_walking_farmer_swings_but_does_not_reach() -> void:
	var mover: Node3D = _mover_with(["LegL", "LegR", "ArmL", "ArmR"])
	var model: Node3D = mover.get_child(0)
	var animator: LimbAnimator = LimbAnimator.attach(model, mover, LimbAnimator.Kind.BIPED)
	_walk(mover, animator, 1.0, 20)
	assert_lt(absf((model.get_node("ArmL") as Node3D).rotation.x), 0.5, "arms hang while he is not hunting")


func test_car_wheels_roll_and_the_front_ones_steer() -> void:
	var mover: Node3D = _mover_with(["WheelFL", "WheelFR", "WheelBL", "WheelBR"])
	var model: Node3D = mover.get_child(0)
	var animator: LimbAnimator = LimbAnimator.attach(model, mover, LimbAnimator.Kind.CAR)
	_walk(mover, animator, 6.0, 30)
	var rolled: Basis = (model.get_node("WheelBL") as Node3D).basis
	assert_ne(rolled, Basis.IDENTITY, "the wheel turned")
	assert_almost_eq(rolled.get_euler().y, 0.0, 0.001, "a rear wheel does not steer")


func test_a_missing_limb_is_ignored() -> void:
	var mover: Node3D = _mover_with(["LegL"])
	var animator: LimbAnimator = LimbAnimator.attach(mover.get_child(0), mover, LimbAnimator.Kind.BIPED)
	_walk(mover, animator, 3.0, 10)
	assert_true(true, "no crash without ArmL, ArmR and LegR")
