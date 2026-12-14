extends GutTest
## The analytic two-bone solver: lengths are kept, reachable targets are hit, the pole picks the side.

const LENGTH_A: float = 0.30
const LENGTH_B: float = 0.40


func test_reachable_target_is_hit_and_lengths_kept() -> void:
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ZERO, Vector3(0.3, -0.2, -0.3), LENGTH_A, LENGTH_B, Vector3.BACK)
	assert_true(solution.reached)
	assert_almost_eq(solution.end, Vector3(0.3, -0.2, -0.3), Vector3.ONE * 0.0001)
	assert_almost_eq(solution.joint.length(), LENGTH_A, 0.0001)
	assert_almost_eq(solution.joint.distance_to(solution.end), LENGTH_B, 0.0001)


func test_unreachable_target_stretches_along_the_line_without_locking() -> void:
	var target: Vector3 = Vector3(0.0, 0.0, -2.0)
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ZERO, target, LENGTH_A, LENGTH_B, Vector3.UP)
	assert_false(solution.reached)
	assert_almost_eq(solution.end.length(), TwoBoneIk.max_reach(LENGTH_A, LENGTH_B), 0.0001)
	assert_lt(solution.end.length(), LENGTH_A + LENGTH_B, "never locked fully straight")
	assert_almost_eq(solution.end.normalized(), target.normalized(), Vector3.ONE * 0.0001)


func test_target_too_close_does_not_fold_the_limb_flat() -> void:
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ZERO, Vector3(0.0, 0.0, -0.02), LENGTH_A, LENGTH_B, Vector3.UP)
	assert_false(solution.reached)
	assert_gte(solution.interior, TwoBoneIk.MIN_INTERIOR - 0.001)


func test_pole_decides_the_side_of_the_joint() -> void:
	var target: Vector3 = Vector3(0.0, 0.0, -0.5)
	var up: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ZERO, target, LENGTH_A, LENGTH_B, Vector3.UP)
	var down: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ZERO, target, LENGTH_A, LENGTH_B, Vector3.DOWN)
	var left: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ZERO, target, LENGTH_A, LENGTH_B, Vector3.LEFT)
	assert_gt(up.joint.y, 0.05)
	assert_lt(down.joint.y, -0.05)
	assert_lt(left.joint.x, -0.05)
	assert_almost_eq(up.joint.x, 0.0, 0.0001)


func test_pole_along_the_limb_axis_falls_back_to_something_finite() -> void:
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ZERO, Vector3(0.0, 0.0, -0.5), LENGTH_A, LENGTH_B, Vector3.FORWARD)
	assert_true(solution.joint.is_finite())
	assert_almost_eq(solution.joint.length(), LENGTH_A, 0.0001)


func test_target_on_the_root_is_finite() -> void:
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ONE, Vector3.ONE, LENGTH_A, LENGTH_B, Vector3.UP)
	assert_true(solution.joint.is_finite() and solution.end.is_finite())


func test_solver_is_deterministic() -> void:
	var first: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3(1, 2, 3), Vector3(1.2, 1.7, 2.6), LENGTH_A, LENGTH_B, Vector3(0.3, 1.0, 0.2))
	var second: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3(1, 2, 3), Vector3(1.2, 1.7, 2.6), LENGTH_A, LENGTH_B, Vector3(0.3, 1.0, 0.2))
	assert_eq(first.joint, second.joint)
	assert_eq(first.end, second.end)


func test_interior_angle_matches_the_law_of_cosines() -> void:
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(Vector3.ZERO, Vector3(0.0, -0.5, 0.0), LENGTH_A, LENGTH_B, Vector3.BACK)
	var expected: float = acos((LENGTH_A * LENGTH_A + LENGTH_B * LENGTH_B - 0.25) / (2.0 * LENGTH_A * LENGTH_B))
	assert_almost_eq(solution.interior, expected, 0.0001)


func test_aim_basis_points_the_segment_along_the_direction() -> void:
	var parent: Basis = Basis(Vector3.UP, 0.7)
	var segment: Vector3 = Vector3(0.086, -0.275, 0.0)
	var wanted: Vector3 = Vector3(0.3, -0.5, -0.8).normalized()
	var local: Basis = TwoBoneIk.aim_basis(parent, segment, wanted)
	var result: Vector3 = (parent * local * segment).normalized()
	assert_almost_eq(result, wanted, Vector3.ONE * 0.0001)


func test_aim_basis_handles_the_opposite_direction() -> void:
	var segment: Vector3 = Vector3(0.0, -1.0, 0.0)
	var local: Basis = TwoBoneIk.aim_basis(Basis.IDENTITY, segment, Vector3.UP)
	assert_almost_eq((local * segment).normalized(), Vector3.UP, Vector3.ONE * 0.0001)
