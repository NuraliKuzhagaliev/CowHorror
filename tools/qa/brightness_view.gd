extends Node
## Pictures of the brightness screen at its darkest, as it comes and at its brightest, in both languages and two sizes of
## the window, and how bright each of the three figures is in them. In tools/qa, so that the settings of whoever owns this
## computer are neither read nor written (Settings.path).
## godot --path . --resolution 1280x720 res://tools/qa/brightness_view.tscn -- OUT_FOLDER [clean=1]
##   start=1: starts the real game twice as somebody who has never seen the screen: it comes, Esc skips it, it does not
##   come again.

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1366, 768)]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	assert(Settings.path() == Settings.TEST_PATH)
	get_window().unfocusable = true
	if args.has("start=1"):
		_watch_the_start.call_deferred(args[0])
		return
	Settings.quality = Settings.Quality.MEDIUM
	Settings.psx_dither = true
	Settings.psx_vignette = true
	if args.has("clean=1"):
		Settings.quality = Settings.Quality.LOW
		Settings.psx_dither = false
		Settings.psx_vignette = false
	Settings.brightness = 1.0
	Settings.apply()
	for size: Vector2i in SIZES:
		get_window().size = size
		for code: String in Settings.LANGUAGES:
			TranslationServer.set_locale(code)
			var screen: BrightnessScreen = BrightnessScreen.open(self)
			for value: float in [0.8, 1.0, 1.6]:
				screen._slider.value = value
				await _shoot("%s/bright_%d_%s_%d.png" % [args[0], size.x, code, int(value * 10.0)], value)
			screen.free()
			var menu: SettingsMenu = SettingsMenu.new()
			menu.set_anchors_preset(Control.PRESET_CENTER)
			menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
			menu.grow_vertical = Control.GROW_DIRECTION_BOTH
			add_child(menu)
			await _shoot("%s/settings_%d_%s.png" % [args[0], size.x, code], 0.0)
			menu.free()
	get_tree().quit()


func _watch_the_start(folder: String) -> void:
	Settings.screen = "1280x720"
	Settings.brightness = 1.0
	Settings.brightness_seen = false
	Settings.save()
	# This node stays while the scene changes under it.
	reparent(get_tree().root)
	get_tree().current_scene = null
	for start: int in 2:
		get_tree().change_scene_to_file("res://core/main.tscn")
		await get_tree().create_timer(2.5).timeout
		var game: Node = get_tree().current_scene
		var screen: Node = game.get_node_or_null(^"BrightnessScreen")
		print("START %d asks %s" % [start + 1, screen != null])
		await _shoot("%s/start_%d.png" % [folder, start + 1], 0.0)
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = true
		Input.parse_input_event(key)
		await get_tree().create_timer(0.5).timeout
		print("START %d after Esc: asks %s, seen %s, the keys are at %s" % [
			start + 1, game.get_node_or_null(^"BrightnessScreen") != null, Settings.brightness_seen, get_viewport().gui_get_focus_owner()])
		await _shoot("%s/start_%d_after.png" % [folder, start + 1], 0.0)
	get_tree().quit()


func _shoot(file: String, value: float) -> void:
	for frame: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(file)
	if value <= 0.0:
		return
	var said: String = "BRIGHT %s" % file.get_file()
	for place: Vector3 in BrightnessFigures.PLACES:
		# The middle of the chest, a patch of a few pixels: the dither is averaged away.
		var tall: float = image.get_height()
		var at: Vector2i = Vector2i(int(image.get_width() * 0.5 + place.x * tall), int((place.y - place.z * 0.68) * tall))
		var sum: float = 0.0
		for y: int in 16:
			for x: int in 16:
				sum += image.get_pixel(at.x + x - 8, at.y + y - 8).get_luminance()
		said += "  %.1f" % (sum / 256.0 * 255.0)
	print(said)
