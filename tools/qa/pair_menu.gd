extends Node
## Two copies of the real game meet by the buttons of the menu: the guest types the address, joins, tries another hero, gets
## ready; the host sees them come and presses Start; both look for their bodies in chapter 1. Every button is pressed with
## the keys a player has. (There is no button to host without Steam: the host calls what the developer's menu calls.)
##   godot --path . --resolution 1280x720 res://tools/qa/pair_menu.tscn -- host|join OUT_FOLDER [leave] [lost]
## "leave": the guest rides away from the lobby first and comes back. "lost" (both): the host rides away before the start.

const MAIN: String = "res://core/main.tscn"
const WITHIN: float = 60.0

var _role: String
var _out: String
var _main: Node


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_role = args[0]
	_out = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.brightness_seen = true
	_main = (load(MAIN) as PackedScene).instantiate()
	add_child(_main)
	await _wait(1.5)
	if _role == "host":
		await _host(args.has("lost"))
	else:
		await _join(args.has("leave"))
	if args.has("lost"):
		await _until("the menu with the reason", func() -> bool: return _menu() != null and _menu().visible)
		await _wait(0.5)
		_shot("%s_lost" % _role)
		get_tree().quit()
		return
	await _in_the_game()
	get_tree().quit()


func _host(leaves: bool) -> void:
	_menu().dismiss()
	_main.call(&"_host")
	await _wait(1.0)
	_say("lobby open %s, world drawn %s" % [_lobby().visible, (_main.get_node(^"Screen") as Control).visible])
	_lobby().voice.unpack = func(data: PackedByteArray) -> PackedByteArray: return data
	await _until("a voice", func() -> bool: return Net.registry.entries.keys().any(func(peer: int) -> bool: return peer != 1 and _lobby().voice.is_speaking(peer)))
	_shot("host_hears")
	await _until("a guest who is ready", func() -> bool: return Net.registry.entries.size() == 2 and Net.registry.can_start())
	await _wait(1.0)
	_shot("host_lobby")
	await _press_line(_lobby(), "Leave" if leaves else "Start")


func _join(leaves: bool) -> void:
	await _press_line(_menu(), "MENU_JOIN")
	_shot("join_page")
	await _press_line(_menu(), "MENU_JOIN_GO")
	await _until("let in", _is_in)
	if leaves:
		await _press_line(_lobby(), "Leave")
		await _until("the menu again", func() -> bool: return _menu() != null and _menu().visible)
		_say("left; lobby open %s, mouse free %s" % [_lobby().visible, Input.mouse_mode == Input.MOUSE_MODE_VISIBLE])
		await _wait(1.0)
		await _press_line(_menu(), "MENU_JOIN")
		await _press_line(_menu(), "MENU_JOIN_GO")
		await _until("let in again", _is_in)
	await _wait(1.0)
	await _press_line(_lobby(), "Hero3")
	await _until("another hero", func() -> bool: return int(Net.registry.entries[multiplayer.get_unique_id()]["character"]) == 3)
	await _wait(2.5)
	# No microphone: sound made here goes the way of a voice.
	var sound: PackedByteArray = PackedByteArray()
	sound.resize(1200)
	for packet: int in 20:
		_lobby().voice.rpc(&"_receive", sound)
		await _wait(0.05)
	await _press_line(_lobby(), "Ready")
	await _until("ready", func() -> bool: return bool(Net.registry.entries[multiplayer.get_unique_id()]["ready"]))
	await _wait(0.5)
	_shot("guest_lobby")


func _is_in() -> bool:
	return Net.registry.entries.has(multiplayer.get_unique_id()) and not multiplayer.is_server()


func _in_the_game() -> void:
	await _until("the loading screen", func() -> bool: return Net.is_started)
	await _until("both bodies", func() -> bool:
		return get_tree().get_node_count_in_group(&"players") == 2 and not (_main.get(&"_loading") as Control).visible)
	await _wait(3.0)
	_say("lobby open %s, world drawn %s, hud %s, voice open %s, low processor mode %s" % [_lobby().visible, (_main.get_node(^"Screen") as Control).visible,
		(_main.get_node(^"%Hud") as Control).visible, _lobby().voice.is_open, OS.low_processor_usage_mode])
	_shot("%s_game" % _role)
	# The host goes last, so that the guest is not thrown out before it has looked.
	await _wait(6.0 if _role == "host" else 1.0)


# ---- the hands ------------------------------------------------------------------------------------------------------------

func _menu() -> MainMenu:
	for child: Node in _main.get_node(^"UI").get_children():
		if child is MainMenu and not child.is_queued_for_deletion():
			return child as MainMenu
	return null


func _lobby() -> Lobby:
	return _main.get_node(^"%Lobby") as Lobby


## Goes down the lines with the arrow until the keys are on the wanted one (by its key or its name), and presses it.
func _press_line(root: Node, wanted: String) -> void:
	for step: int in 20:
		var held: Control = get_viewport().gui_get_focus_owner()
		if held != null and root.is_ancestor_of(held) and (held.name == StringName(wanted) or (held is Button and (held as Button).text == wanted)):
			await _key(KEY_ENTER)
			_say("pressed %s" % wanted)
			return
		await _key(KEY_DOWN if step < 10 else KEY_UP)
	_say("FAILED: no way to %s with the keys" % wanted)


func _key(code: Key) -> void:
	for is_down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = is_down
		Input.parse_input_event(event)
		await _wait(0.06)


func _until(what: String, is_so: Callable) -> void:
	var from: int = Time.get_ticks_msec()
	while not bool(is_so.call()):
		if Time.get_ticks_msec() - from > WITHIN * 1000.0:
			_say("FAILED: %s" % what)
			get_tree().quit(1)
			return
		await get_tree().process_frame
	_say("%s after %d ms" % [what, Time.get_ticks_msec() - from])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _say(what: String) -> void:
	print("PAIR %s: %s" % [_role, what])


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])
