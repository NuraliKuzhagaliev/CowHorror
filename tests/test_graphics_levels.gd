extends GutTest
## The four graphics levels (GraphicsLevels), what old settings files mean by them, the level of a first start, the limit of
## the frames (FramePace) and the rows of the menu.

const KEYS: Array[String] = ["quality", "frame_limit", "vsync", "show_fps"]

var _kept: Dictionary[String, Variant] = {}


func before_each() -> void:
	for key: String in KEYS:
		_kept[key] = Settings.get(key)


func after_each() -> void:
	for key: String in KEYS:
		Settings.set(key, _kept[key])
	Settings.apply()
	Settings.save()


## Settings as they are read from a file with only this in it.
func _read(rows: Dictionary) -> Node:
	var file: ConfigFile = ConfigFile.new()
	for key: String in rows:
		file.set_value(Settings.SECTION, key, rows[key])
	file.save(Settings.path())
	var fresh: Node = autofree((load("res://autoload/settings.gd") as GDScript).new()) as Node
	fresh.call(&"load_from_disk")
	return fresh


func test_every_level_answers_everything_and_costs_no_less_than_the_one_below() -> void:
	assert_eq(GraphicsLevels.TABLE.size(), Settings.Quality.size())
	assert_eq(GraphicsLevels.NAMES.size(), Settings.Quality.size())
	for level: int in range(1, GraphicsLevels.TABLE.size()):
		assert_eq(GraphicsLevels.TABLE[level].keys(), GraphicsLevels.TABLE[0].keys())
		var below: Dictionary = GraphicsLevels.TABLE[level - 1]
		var here: Dictionary = GraphicsLevels.TABLE[level]
		assert_lte(int(here[GraphicsLevels.SHRINK]), int(below[GraphicsLevels.SHRINK]))
		for what: StringName in [GraphicsLevels.LAMP_SHADOWS, GraphicsLevels.SHADOW_ATLAS, GraphicsLevels.SUN_ATLAS, GraphicsLevels.SPECKS, GraphicsLevels.FRIENDS_SHADOWS, GraphicsLevels.STREET_SHADOWS]:
			assert_gte(int(here[what]), int(below[what]), "%s on level %d" % [what, level])
		assert_true(float(here[GraphicsLevels.DETAIL]) == 0.0 or float(here[GraphicsLevels.DETAIL]) > float(below[GraphicsLevels.DETAIL]))


## Without the shadow of the bulb a room is brighter behind things, and his lantern gives him away less.
func test_no_level_is_without_the_shadows_that_frighten() -> void:
	for level: int in Settings.Quality.values():
		Settings.quality = level
		assert_gte(Settings.lamp_shadows(), 1)
		assert_true(Settings.own_torch_shadow())
		assert_gt(Settings.sun_atlas(), 0, "else the moon shines into the houses")
		assert_gt(Settings.dust_specks(), 0)


func test_an_old_file_keeps_its_meaning() -> void:
	for pair: Array in [[0, Settings.Quality.LOW], [1, Settings.Quality.MEDIUM], [2, Settings.Quality.HIGH], [7, Settings.Quality.HIGH], [-3, Settings.Quality.LOW]]:
		assert_eq(int(_read({"quality": pair[0]}).get(&"quality")), int(pair[1]), "old %d" % pair[0])


func test_a_file_of_today_is_not_moved_again() -> void:
	for level: int in Settings.Quality.values():
		assert_eq(int(_read({"quality": level, Settings.VERSION_KEY: Settings.VERSION}).get(&"quality")), level)
	assert_eq(int(_read({"quality": 9, Settings.VERSION_KEY: Settings.VERSION}).get(&"quality")), Settings.Quality.HIGH as int)
	assert_eq(int(_read({"quality": 1, Settings.VERSION_KEY: "nonsense"}).get(&"quality")), Settings.Quality.MEDIUM as int, "no number: an old one")


func test_an_old_file_read_saved_and_read_again_stays() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(Settings.SECTION, "quality", 0)
	file.save(Settings.path())
	for turn: int in 3:
		Settings.load_from_disk()
		assert_eq(Settings.quality, Settings.Quality.LOW as int)
		Settings.save()


func test_a_first_start_takes_the_level_of_the_card_and_a_choice_is_left_alone() -> void:
	assert_eq(GraphicsLevels.for_card(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU), GraphicsLevels.Level.MEDIUM)
	assert_eq(GraphicsLevels.for_card(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU), GraphicsLevels.Level.VERY_LOW)
	assert_eq(GraphicsLevels.for_card(RenderingDevice.DEVICE_TYPE_OTHER), GraphicsLevels.Level.MEDIUM)
	var here: int = GraphicsLevels.for_card(RenderingServer.get_video_adapter_type())
	assert_eq(int(_read({"language": "ru"}).get(&"quality")), here, "a file that says nothing about it")
	DirAccess.remove_absolute(Settings.path())
	var fresh: Node = autofree((load("res://autoload/settings.gd") as GDScript).new()) as Node
	fresh.call(&"load_from_disk")
	assert_eq(int(fresh.get(&"quality")), here, "no file")
	assert_eq(int(_read({"quality": Settings.Quality.HIGH, Settings.VERSION_KEY: 2}).get(&"quality")), Settings.Quality.HIGH as int)


func test_the_limit_of_the_frames() -> void:
	assert_eq(FramePace.cap(120, false, 240.0), 120)
	assert_eq(FramePace.cap(120, true, 240.0), 60, "a menu needs no more")
	assert_eq(FramePace.cap(30, true, 240.0), 30, "but never more than was asked for")
	assert_eq(FramePace.cap(FramePace.NO_LIMIT, false, 240.0), 0)
	assert_eq(FramePace.cap(FramePace.NO_LIMIT, true, 240.0), 60)
	assert_eq(FramePace.cap(FramePace.AS_THE_SCREEN, false, 143.9), 144)
	assert_eq(FramePace.cap(FramePace.AS_THE_SCREEN, false, -1.0), 60, "a screen that does not tell")
	assert_eq(int(_read({"frame_limit": 77}).get(&"frame_limit")), int(_read({}).get(&"frame_limit")), "no such choice")
	assert_eq(int(_read({"frame_limit": 0}).get(&"frame_limit")), 0)


func test_the_menu_offers_them_by_name() -> void:
	Settings.quality = Settings.Quality.LOW
	Settings.frame_limit = 120
	var menu: SettingsMenu = add_child_autofree(SettingsMenu.new())
	var level: OptionButton = _row(menu, "SET_QUALITY").get_child(1) as OptionButton
	assert_eq(level.item_count, 4)
	assert_eq(level.selected, Settings.Quality.LOW as int)
	level.item_selected.emit(Settings.Quality.VERY_LOW)
	assert_eq(Settings.quality, Settings.Quality.VERY_LOW as int)
	var limit: OptionButton = _row(menu, "SET_FRAME_LIMIT").get_child(1) as OptionButton
	assert_eq(FramePace.LIMITS[limit.selected], 120)
	limit.item_selected.emit(FramePace.LIMITS.find(FramePace.AS_THE_SCREEN))
	assert_eq(Settings.frame_limit, FramePace.AS_THE_SCREEN)
	assert_not_null(_row(menu, "SET_VSYNC"))
	assert_not_null(_row(menu, "SET_SHOW_FPS"))


func test_every_word_has_both_languages() -> void:
	for language: String in ["en", "ru"]:
		var words: Translation = load("res://localization/light.%s.translation" % language) as Translation
		for key: String in GraphicsLevels.NAMES + FramePace.NAMES + (["SET_FRAME_LIMIT", "SET_VSYNC", "SET_SHOW_FPS"] as Array[String]):
			assert_ne(String(words.get_message(key)), "", "%s %s" % [key, language])


func _row(menu: SettingsMenu, key: String) -> Control:
	for node: Node in menu.find_children("*", "Label", true, false):
		if (node as Label).text == key:
			return node.get_parent() as Control
	return null
