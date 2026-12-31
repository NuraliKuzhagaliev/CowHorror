extends GutTest
## The clouds and the waves in the grass must not jump when the wind gets stronger (they did: the shaders multiplied the
## time since the start of the game by the strength, so every gust threw them forward).


func test_the_clouds_do_not_know_the_wind() -> void:
	var code: String = (load("res://assets/shaders/night_sky.gdshader") as Shader).code
	assert_false(code.contains("wind_strength"), "the sky drifts at one slow speed")


func test_no_shader_multiplies_time_by_the_wind() -> void:
	var pattern: RegEx = RegEx.create_from_string("TIME\\s*\\*\\s*(\\([^)]*)?wind_strength")
	var comments: RegEx = RegEx.create_from_string("//[^\n]*")
	for file: String in DirAccess.get_files_at("res://assets/shaders"):
		if file.ends_with(".gdshader"):
			var code: String = (load("res://assets/shaders/" + file) as Shader).code
			assert_null(pattern.search(comments.sub(code, "", true)), file)


## However the wind blows, the waves go forward, and never by more than a fast wave's step.
func test_the_waves_go_forward_evenly() -> void:
	var wind: WindField = add_child_autofree(WindField.new())
	var last: float = wind.travel_now()
	for step: int in 120:
		wind._process(1.0 / 60.0)
		var now: float = wind.travel_now()
		assert_between(now - last, 0.0, 0.08)
		last = now


## Whoever opens the menu in the middle of a gust finds the same gust afterwards.
func test_a_pause_does_not_move_the_wind() -> void:
	GameClock.stop(get_tree())
	var strength: float = WindField.strength_now()
	var travel: float = WindField.travel_now()
	OS.delay_msec(400)
	assert_eq(WindField.strength_now(), strength, "the grass stands as it stood")
	assert_eq(WindField.travel_now(), travel)
	GameClock.go(get_tree())
	assert_almost_eq(WindField.strength_now(), strength, 0.02, "and goes on from there")
	assert_almost_eq(WindField.travel_now(), travel, 0.08)
