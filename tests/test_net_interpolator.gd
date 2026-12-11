extends GutTest
## Blending between snapshots of a remote body.

var _interpolator: NetInterpolator


func before_each() -> void:
	_interpolator = NetInterpolator.new()


func test_has_nothing_to_show_before_the_first_snapshot() -> void:
	assert_false(_interpolator.sample(1.0))


func test_shows_the_point_between_two_snapshots_a_little_in_the_past() -> void:
	_interpolator.push(1.0, Vector3.ZERO, 0.0)
	_interpolator.push(1.1, Vector3(1.0, 0.0, 0.0), 1.0)
	assert_true(_interpolator.sample(1.05 + NetInterpolator.DELAY))
	assert_almost_eq(_interpolator.position.x, 0.5, 0.001)
	assert_almost_eq(_interpolator.yaw, 0.5, 0.001)


func test_does_not_run_past_the_newest_snapshot() -> void:
	_interpolator.push(1.0, Vector3.ZERO, 0.0)
	_interpolator.push(1.1, Vector3(1.0, 0.0, 0.0), 0.0)
	_interpolator.sample(5.0)
	assert_almost_eq(_interpolator.position.x, 1.0, 0.001)


func test_a_teleport_is_not_blended() -> void:
	_interpolator.push(1.0, Vector3.ZERO, 0.0)
	_interpolator.push(1.1, Vector3(20.0, 0.0, 0.0), 0.0)
	_interpolator.sample(1.05 + NetInterpolator.DELAY)
	assert_almost_eq(_interpolator.position.x, 20.0, 0.001)
