extends GutTest
## Heavy breathing starts no earlier than 7 s of non-stop sprinting (the owner, 2026-12-21).

const BREATHING: GDScript = preload("res://game/player/breathing.gd")

var _stamina: Stamina


func before_each() -> void:
	_stamina = autofree(Stamina.new())


func _sprint(seconds: float) -> void:
	for _i: int in roundi(seconds * 60.0):
		_stamina.tick(1.0 / 60.0, true)


func test_not_winded_before_seven_seconds_of_sprint() -> void:
	_sprint(6.8)
	assert_false(_stamina.is_winded)
	assert_eq(BREATHING.effort_of(_stamina.value / Stamina.MAXIMUM, _stamina.is_winded, _stamina.is_exhausted), 0.0)


func test_winded_after_seven_seconds_of_sprint() -> void:
	_sprint(7.05)
	assert_true(_stamina.is_winded)
	assert_gt(BREATHING.effort_of(_stamina.value / Stamina.MAXIMUM, _stamina.is_winded, _stamina.is_exhausted), 0.0)


func test_short_dashes_with_breaks_never_wind() -> void:
	for _i: int in 5:
		_sprint(4.0)
		for _j: int in 120:
			_stamina.tick(1.0 / 60.0, false)
	assert_false(_stamina.is_winded)


func test_running_dry_by_a_dash_and_jumps_does_not_pant() -> void:
	_sprint(2.0)
	_stamina.spend(40.0)
	_stamina.spend(40.0)
	_sprint(0.5)
	assert_true(_stamina.is_exhausted)
	assert_false(_stamina.is_winded)


func test_held_breath_that_runs_out_pants() -> void:
	_stamina.spend(Stamina.MAXIMUM)
	assert_true(_stamina.is_winded)


func test_the_wind_comes_back_with_the_stamina() -> void:
	_sprint(7.5)
	assert_true(_stamina.is_winded)
	for _i: int in 60 * 8:
		_stamina.tick(1.0 / 60.0, false)
	assert_false(_stamina.is_winded)
