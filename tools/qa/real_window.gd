extends Node
## The real game in a real window, level after level: the shaders are compiled only here, never headless. For each level and
## each setting of the graphics one picture as it starts and one with the torch, both to be looked at. Being under
## `tools/qa/` it counts as a test run: the settings and saves of whoever owns this computer are not touched.
## godot --path . --resolution 1280x720 res://tools/qa/real_window.tscn -- OUT_FOLDER [levels=12,13,14] [quality=0,1]

const MAIN: PackedScene = preload("res://core/main.tscn")
const NAMES: Dictionary[int, String] = {0: "low", 1: "medium", 2: "high"}
const LOADS_WITHIN: float = 90.0
const SETTLES: float = 9.0

var _out: String
var _main: Node


func _ready() -> void:
	var levels: PackedStringArray = ["12", "13", "14"]
	var qualities: PackedStringArray = ["0", "1"]
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	for arg: String in args.slice(1):
		if arg.begins_with("levels="):
			levels = arg.trim_prefix("levels=").split(",")
		elif arg.begins_with("quality="):
			qualities = arg.trim_prefix("quality=").split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().unfocusable = true
	# As the owner plays.
	Settings.camera_shake = 0.0
	Settings.head_bob = false
	Settings.brightness_seen = true
	_main = MAIN.instantiate()
	add_child(_main)
	await _wait(1.0)
	for menu: Node in _main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	# The mouse stays free, which the game takes for a pause.
	var pause: CanvasItem = _main.get_node(^"%PauseMenu") as CanvasItem
	pause.process_mode = Node.PROCESS_MODE_DISABLED
	pause.modulate.a = 0.0
	for quality: String in qualities:
		Settings.quality = int(quality)
		Settings.apply()
		for level: String in levels:
			await _look_at_level(int(level), NAMES[int(quality)])
	get_tree().quit()


func _load_level(level: int) -> void:
	_main.call(&"_go_to_level", level)
	await _wait(1.0)
	var loading: CanvasItem = _main.get(&"_loading") as CanvasItem
	var since: int = Time.get_ticks_msec()
	while loading.visible and Time.get_ticks_msec() - since < LOADS_WITHIN * 1000.0:
		await get_tree().process_frame
	await _wait(SETTLES)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _look_at_level(level: int, called: String) -> void:
	await _load_level(level)
	await _shoot("%d_%s_start" % [level, called])
	var player: Player = get_tree().get_first_node_in_group(&"players") as Player
	if player.flashlight.is_on:
		player.flashlight.toggle()
	# All the way round, so that everything near has been drawn once.
	for turn: int in 8:
		player.turn_view(PI / 4.0, 0.0)
		await _wait(0.4)
	player.flashlight.toggle()
	await _wait(1.0)
	await _shoot("%d_%s_torch" % [level, called])
	print("LEVEL %d %s fps %d at %s" % [level, called, Engine.get_frames_per_second(), player.global_position])


func _shoot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
