extends GutTest
## MA-28: mic detection is Off / Reduced / Full, Reduced by default; an old saved bool still loads.

var _saved_mode: Settings.MicDetection
var _saved_file: String = ""


func before_each() -> void:
	_saved_mode = Settings.mic_detection
	_saved_file = FileAccess.get_file_as_string(Settings.path()) if FileAccess.file_exists(Settings.path()) else ""


func after_each() -> void:
	Settings.mic_detection = _saved_mode
	var file: FileAccess = FileAccess.open(Settings.path(), FileAccess.WRITE)
	file.store_string(_saved_file)
	file.close()


func _write(value: Variant) -> void:
	var config: ConfigFile = ConfigFile.new()
	if value != null:
		config.set_value(Settings.SECTION, "mic_detection", value)
	config.save(Settings.path())


func test_the_default_is_reduced() -> void:
	var fresh: Node = (load("res://autoload/settings.gd") as GDScript).new() as Node
	assert_eq(fresh.get(&"mic_detection"), Settings.MicDetection.REDUCED)
	fresh.free()


func test_the_radius_is_off_halved_or_full() -> void:
	assert_eq(VoiceChat.detection_scale(Settings.MicDetection.OFF), 0.0)
	assert_eq(VoiceChat.detection_scale(Settings.MicDetection.REDUCED), 0.5)
	assert_eq(VoiceChat.detection_scale(Settings.MicDetection.FULL), 1.0)
	assert_eq(VoiceChat.detection_scale(77), 0.5, "an unknown value counts as the default")
	var shout: float = VoiceChat.noise_radius(1.0)
	assert_eq(shout * VoiceChat.detection_scale(Settings.MicDetection.REDUCED), 6.0, "a shout carries 6 m when reduced")
	assert_eq(shout * VoiceChat.detection_scale(Settings.MicDetection.FULL), 12.0)


func test_an_old_bool_on_becomes_reduced_and_off_stays_off() -> void:
	_write(true)
	Settings.mic_detection = Settings.MicDetection.FULL
	Settings.load_from_disk()
	assert_eq(Settings.mic_detection, Settings.MicDetection.REDUCED)
	_write(false)
	Settings.load_from_disk()
	assert_eq(Settings.mic_detection, Settings.MicDetection.OFF)


func test_the_enum_is_saved_and_loaded_and_bad_values_are_repaired() -> void:
	Settings.mic_detection = Settings.MicDetection.FULL
	Settings.save()
	Settings.mic_detection = Settings.MicDetection.OFF
	Settings.load_from_disk()
	assert_eq(Settings.mic_detection, Settings.MicDetection.FULL)
	_write(9)
	Settings.load_from_disk()
	assert_eq(Settings.mic_detection, Settings.MicDetection.REDUCED)
	_write("loud")
	Settings.load_from_disk()
	assert_eq(Settings.mic_detection, Settings.MicDetection.REDUCED)


func test_no_file_entry_keeps_the_current_value() -> void:
	_write(null)
	Settings.mic_detection = Settings.MicDetection.FULL
	Settings.load_from_disk()
	assert_eq(Settings.mic_detection, Settings.MicDetection.FULL)


func test_the_settings_menu_has_a_row_with_three_choices_that_changes_the_setting() -> void:
	var menu: SettingsMenu = add_child_autofree(SettingsMenu.new())
	var choices: Array[Node] = menu.find_children("*", "OptionButton", true, false).filter(
		func(node: Node) -> bool: return (node as OptionButton).item_count == 3)
	assert_eq(choices.size(), 1, "one row has the three mic choices (the PS1 effect row has four)")
	var choice: OptionButton = choices[0] as OptionButton
	assert_eq(choice.item_count, 3)
	assert_eq(choice.selected, int(Settings.mic_detection))
	choice.item_selected.emit(Settings.MicDetection.FULL)
	assert_eq(Settings.mic_detection, Settings.MicDetection.FULL)


func test_the_labels_exist_in_english_and_russian() -> void:
	var old: String = TranslationServer.get_locale()
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for key: String in ["SET_MIC_DETECTION", "SET_MIC_OFF", "SET_MIC_REDUCED", "SET_MIC_FULL"]:
			assert_ne(TranslationServer.translate(key), key, "%s in %s" % [key, locale])
	TranslationServer.set_locale(old)
