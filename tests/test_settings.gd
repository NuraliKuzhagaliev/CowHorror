extends GutTest
## Settings: saved, loaded, applied.

var _backup: Dictionary = {}


func before_each() -> void:
	for key: String in ["language", "volume_master", "volume_sfx", "mouse_sensitivity", "psx_dither", "hints"]:
		_backup[key] = Settings.get(key)


func after_each() -> void:
	for key: String in _backup:
		Settings.set(key, _backup[key])
	Settings.apply()
	Settings.save()


func test_volume_reaches_the_audio_bus() -> void:
	Settings.volume_sfx = 0.5
	Settings.apply()
	var bus: int = AudioServer.get_bus_index(Settings.BUS_SFX)
	assert_gte(bus, 0)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5), 0.01)
	Settings.volume_sfx = 0.0
	Settings.apply()
	assert_true(AudioServer.is_bus_mute(bus))


func test_settings_survive_the_file() -> void:
	Settings.mouse_sensitivity = 4.5
	Settings.psx_dither = false
	Settings.hints = false
	Settings.save()
	Settings.mouse_sensitivity = 1.0
	Settings.psx_dither = true
	Settings.hints = true
	Settings.load_from_disk()
	assert_eq(Settings.mouse_sensitivity, 4.5)
	assert_false(Settings.psx_dither)
	assert_false(Settings.hints)


func test_the_menu_changes_a_setting() -> void:
	var menu: SettingsMenu = add_child_autofree(SettingsMenu.new())
	var sliders: Array[Node] = menu.find_children("*", "HSlider", true, false)
	assert_eq(sliders.size(), 10)
	(sliders[0] as HSlider).value = 0.25
	assert_eq(Settings.volume_master, 0.25)
