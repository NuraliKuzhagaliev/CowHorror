extends GutTest
## Smoke test: proves GUT runs and the key project settings from Stage 0 are still in place.


func test_physics_runs_at_60_ticks() -> void:
	var ticks: int = ProjectSettings.get_setting("physics/common/physics_ticks_per_second")
	assert_eq(ticks, 60)


func test_physics_interpolation_is_on() -> void:
	var enabled: bool = ProjectSettings.get_setting("physics/common/physics_interpolation")
	assert_true(enabled)


func test_core_input_actions_exist() -> void:
	var actions: Array[StringName] = [
		&"move_forward",
		&"move_back",
		&"move_left",
		&"move_right",
		&"interact",
	]
	for action: StringName in actions:
		assert_true(InputMap.has_action(action), "Missing input action: %s" % action)
