extends GutTest
## The screen setting: which windows are offered, what the file may hold, and a picture that fills any window.


func test_only_windows_that_fit_are_offered() -> void:
	assert_eq(ScreenMode.sizes_for(Vector2i(1920, 1040)).back(), Vector2i(1600, 900), "a Full HD screen: Full HD is the full screen")
	assert_eq(ScreenMode.sizes_for(Vector2i(2560, 1550)).back(), Vector2i(2560, 1440))
	assert_has(ScreenMode.sizes_for(Vector2i(3840, 2160)), Vector2i(3840, 2160))
	assert_eq(ScreenMode.sizes_for(Vector2i(800, 480)).size(), 1, "the smallest is always there")


func test_a_choice_is_read_back_and_nonsense_is_not() -> void:
	for size: Vector2i in ScreenMode.SIZES:
		assert_eq(ScreenMode.size_of(ScreenMode.text_of(size)), size)
	assert_true(ScreenMode.is_choice(""))
	assert_true(ScreenMode.is_choice(ScreenMode.FULL))
	for bad: String in ["1x1", "99999x99999", "fullscreen", "-1920x1080"]:
		assert_false(ScreenMode.is_choice(bad), bad)


func test_players_see_the_names_they_know() -> void:
	assert_eq(ScreenMode.label_of(Vector2i(1920, 1080)), "1920 × 1080 (Full HD)")
	assert_eq(ScreenMode.label_of(Vector2i(2560, 1600)), "2560 × 1600")


func test_the_choice_is_kept_in_the_file() -> void:
	var before: String = Settings.screen
	Settings.choose_screen("1600x900")
	Settings.screen = ""
	Settings.load_from_disk()
	assert_eq(Settings.screen, "1600x900")
	Settings.choose_screen("broken")
	assert_eq(Settings.screen, "1600x900")
	Settings.screen = before
	Settings.save()


func test_the_picture_is_stretched_to_any_size_and_not_in_whole_steps() -> void:
	assert_eq(get_window().content_scale_stretch, Window.CONTENT_SCALE_STRETCH_FRACTIONAL)
