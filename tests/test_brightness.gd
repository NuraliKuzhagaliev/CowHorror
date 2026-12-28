extends GutTest
## The brightness (Settings.brightness) and the screen that asks for it once: three figures in the dark (BrightnessScreen).

const KEYS: Array[String] = ["brightness", "brightness_seen", "quality"]

var _kept: Dictionary[String, Variant] = {}
var _behind: Control


func before_each() -> void:
	for key: String in KEYS:
		_kept[key] = Settings.get(key)
	Settings.set_brightness(1.0)
	Settings.brightness_seen = false
	Settings.save()
	_behind = add_child_autofree(Control.new()) as Control


func after_each() -> void:
	for key: String in KEYS:
		Settings.set(key, _kept[key])
	Settings.apply()
	Settings.save()


func _press(screen: BrightnessScreen, action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	screen._input(event)


## The owner plays on this computer too.
func test_a_test_run_never_touches_the_file_of_the_player() -> void:
	assert_eq(Settings.path(), Settings.TEST_PATH)
	assert_ne(Settings.TEST_PATH, Settings.PATH)


func test_it_survives_the_file_and_nonsense_is_put_right() -> void:
	Settings.set_brightness(1.35)
	Settings.save()
	Settings.brightness = 1.0
	Settings.load_from_disk()
	assert_almost_eq(Settings.brightness, 1.35, 0.001)
	for pair: Array in [[9.0, Settings.BRIGHTNESS.y], [0.1, Settings.BRIGHTNESS.x], [NAN, 1.0]]:
		var file: ConfigFile = ConfigFile.new()
		file.set_value(Settings.SECTION, "brightness", pair[0])
		file.save(Settings.path())
		Settings.load_from_disk()
		assert_almost_eq(Settings.brightness, float(pair[1]), 0.001, "stored %s" % pair[0])


func test_somebody_with_an_old_file_is_asked_once() -> void:
	var old: ConfigFile = ConfigFile.new()
	old.set_value(Settings.SECTION, "quality", Settings.Quality.LOW)
	old.save(Settings.path())
	var fresh: Node = autofree((load("res://autoload/settings.gd") as GDScript).new()) as Node
	fresh.call(&"load_from_disk")
	assert_false(bool(fresh.get(&"brightness_seen")))
	var screen: BrightnessScreen = BrightnessScreen.open(self)
	screen.skip()
	fresh.call(&"load_from_disk")
	assert_true(bool(fresh.get(&"brightness_seen")))
	assert_eq(int(fresh.get(&"quality")), Settings.quality, "the rest of the file is kept")


func test_the_slider_is_seen_at_once_and_the_button_keeps_it() -> void:
	var screen: BrightnessScreen = BrightnessScreen.open(self)
	var closed: Array[bool] = []
	screen.closed.connect(func() -> void: closed.append(true))
	assert_eq(screen.find_children("*", "HSlider", true, false).size(), 1)
	assert_eq(screen.find_children("*", "Label", true, false).size(), 1, "one line of text")
	assert_true(screen._slider.has_focus(), "the keys and the pad move it")
	screen._slider.value = 1.4
	assert_almost_eq(float(Settings.shader_value(&"psx_gamma")), 1.4, 0.001)
	_press(screen, &"ui_accept")
	_press(screen, &"ui_accept")
	await wait_seconds(0.6)
	assert_eq(closed.size(), 1, "pressed twice, it closes once")
	Settings.load_from_disk()
	assert_almost_eq(Settings.brightness, 1.4, 0.001)


func test_one_key_skips_it_and_leaves_it_as_it_was() -> void:
	var screen: BrightnessScreen = BrightnessScreen.open(self)
	screen._slider.value = 1.6
	_press(screen, &"ui_cancel")
	assert_almost_eq(Settings.brightness, 1.0, 0.001)
	assert_almost_eq(float(Settings.shader_value(&"psx_gamma")), 1.0, 0.001)
	assert_true(Settings.brightness_seen)
	assert_true(screen.is_queued_for_deletion())


func test_the_settings_open_it_and_it_goes_with_them() -> void:
	var menu: SettingsMenu = SettingsMenu.new()
	_behind.add_child(menu)
	(menu.find_child("Brightness", true, false) as Button).pressed.emit()
	var screen: BrightnessScreen = menu.get_node(^"BrightnessScreen") as BrightnessScreen
	assert_eq(screen._button.text, "UI_BACK")
	await wait_process_frames(2)
	assert_false(screen.is_queued_for_deletion())
	_behind.visible = false
	await wait_process_frames(2)
	assert_false(is_instance_valid(screen), "a cut or a reload took the menu away")


func test_each_is_harder_to_see_than_the_one_before() -> void:
	assert_eq(BrightnessFigures.SHADES.size(), 3)
	assert_eq(BrightnessFigures.PLACES.size(), 3)
	for index: int in 2:
		assert_lt(BrightnessFigures.SHADES[index + 1], BrightnessFigures.SHADES[index] / 2 + 1)
		assert_gt(BrightnessFigures.PLACES[index + 1].z, BrightnessFigures.PLACES[index].z, "and stands nearer")


func test_the_words_are_there_in_both_languages() -> void:
	var old: String = TranslationServer.get_locale()
	var english: Dictionary[String, String] = {}
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for key: String in ["BRIGHT_TITLE", "BRIGHT_OK", "BRIGHT_SET", "SET_BRIGHTNESS", "UI_BACK"]:
			var said: String = TranslationServer.translate(key)
			assert_ne(said, key, "%s in %s" % [key, locale])
			assert_ne(said, english.get(key, ""), "%s is translated" % key)
			english[key] = said
	TranslationServer.set_locale(old)
