extends GutTest
## The stamina maths, without a player.

const STEP: float = 0.1

var _stamina: Stamina


func before_each() -> void:
	_stamina = Stamina.new()
	add_child_autofree(_stamina)


func test_a_full_bar_lasts_about_seven_seconds() -> void:
	_run(7.0, true)
	assert_false(_stamina.is_exhausted)
	_run(0.3, true)
	assert_true(_stamina.is_exhausted)


func test_running_out_is_announced_once() -> void:
	watch_signals(_stamina)
	_run(9.0, true)
	assert_signal_emit_count(_stamina, "exhausted", 1)


func test_regeneration_waits_after_the_last_use() -> void:
	_run(2.0, true)
	var spent: float = _stamina.value
	_run(1.0, false)
	assert_almost_eq(_stamina.value, spent, 0.01)
	_run(1.0, false)
	assert_gt(_stamina.value, spent)


func test_exhaustion_lasts_until_the_recovery_threshold() -> void:
	_run(7.5, true)
	_run(2.5, false)
	assert_true(_stamina.is_exhausted)
	_run(1.0, false)
	assert_false(_stamina.is_exhausted)


func test_never_exceeds_the_maximum() -> void:
	_run(10.0, false)
	assert_eq(_stamina.value, Stamina.MAXIMUM)


func _run(seconds: float, is_draining: bool) -> void:
	for i: int in roundi(seconds / STEP):
		_stamina.tick(STEP, is_draining)
