extends Node
## Pictures of the main menu and the lobby in every state, to look at. Not shipped. Needs a settings folder of its own.
##   godot --path . --resolution 1280x720 res://tools/menu/shoot_menu.tscn -- OUT_FOLDER en|ru [state ...]

const LOBBY: PackedScene = preload("res://ui/lobby/lobby.tscn")
const SAVES: Dictionary[String, Array] = {"night": ["cp1_2", 1, 12], "tree": ["cp1_5", 1, 13], "farm": ["cp2_1", 2, 14]}

var _out: String
var _tag: String
var _ui: CanvasLayer


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	if not OS.get_user_data_dir().contains("test"):
		# It writes saves and removes them again: never those of somebody who plays here.
		push_error("shoot_menu needs a settings folder of its own (override.cfg)")
		get_tree().quit(1)
		return
	Settings.choose_language(args[1])
	_tag = "%s_%dx%d" % [args[1], get_window().size.x, get_window().size.y]
	DirAccess.make_dir_recursive_absolute(_out)
	_ui = CanvasLayer.new()
	add_child(_ui)
	var states: PackedStringArray = args.slice(2) if args.size() > 2 else PackedStringArray(["sunset", "night", "tree", "farm", "join", "status", "settings", "credits", "chapters", "lobby"])
	for state: String in states:
		await _state(state)
	SaveData.remove(SaveData.PATH)
	get_tree().quit()


func _state(state: String) -> void:
	SaveData.remove(SaveData.PATH)
	if SAVES.has(state):
		var save: Array = SAVES[state]
		SaveData.write({"save_version": SaveData.VERSION, "checkpoint_id": save[0], "chapter": save[1], "level_index": save[2], "seed": 1,
			"play_time_s": 1.0, "spawn": [0.0, 0.0, 0.0], "world": {}, "inventories": {}, "flags": {}, "notebook": {}})
		print("SHOOT %s %s" % [state, SaveData.load_save()["ok"]])
	if state == "lobby":
		await _lobby()
		return
	var menu: MainMenu = MainMenu.new()
	_ui.add_child(menu)
	await _wait(0.4)
	match state:
		"join":
			menu.call(&"_show_join")
		"status":
			menu.show_status("MSG_OTHER_VERSION")
		"settings":
			menu.call(&"_open_settings")
		"credits":
			menu.call(&"_open_credits")
		"chapters":
			menu.call(&"_toggle_chapters")
	await _shot(state)
	menu.queue_free()
	await _wait(0.1)


func _lobby() -> void:
	Net.host(24999)
	var lobby: Lobby = LOBBY.instantiate() as Lobby
	_ui.add_child(lobby)
	lobby.open()
	await _wait(1.0)
	await _shot("lobby_rolls")
	await _wait(2.5)
	await _shot("lobby_alone")
	Net.registry.entries[7] = {"character": 1, "ready": false, "account": "NomadicFox"}
	Net.registry_changed.emit()
	await _wait(0.6)
	Net.registry.entries[8] = {"character": 3, "ready": false, "account": "Кирилл ♥ 2006 and a very long name"}
	Net.registry_changed.emit()
	await _wait(3.5)
	Net.registry.entries[7]["ready"] = true
	Net.registry_changed.emit()
	await _wait(0.6)
	await _shot("lobby_wave")
	Net.registry.entries[9] = {"character": 2, "ready": true, "account": ""}
	Net.registry.entries[8]["ready"] = true
	Net.steam.lobby_id = 109775240000000001
	Net.registry_changed.emit()
	await _wait(3.5)
	await _shot("lobby_full")
	Net.steam.lobby_id = 0
	Net.registry.entries.clear()
	Net.registry_changed.emit()
	await _shot("lobby_waiting")
	Net.leave()
	lobby.queue_free()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(called: String) -> void:
	await _wait(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, called, _tag])
