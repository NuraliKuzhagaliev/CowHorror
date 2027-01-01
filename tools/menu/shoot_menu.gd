extends Node
## Pictures of the main menu and the lobby in every state, to look at. Not shipped. Needs a settings folder of its own.
##   godot --path . --resolution 1280x720 res://tools/menu/shoot_menu.tscn -- OUT_FOLDER en|ru [state ...]
## A place may be followed by what happens in it: road-near, tree-gone, farm-dark, road-pass, road-tear, night-drop.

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
	var states: PackedStringArray = args.slice(2) if args.size() > 2 else PackedStringArray(["road", "night", "tree", "farm", "join", "status", "settings", "credits", "chapters", "lobby"])
	for state: String in states:
		await _state(state)
	SaveData.remove(SaveData.PATH)
	get_tree().quit()


func _state(wanted: String) -> void:
	SaveData.remove(SaveData.PATH)
	var state: String = wanted.get_slice("-", 0)
	var happens: String = wanted.get_slice("-", 1) if wanted.contains("-") else ""
	if SAVES.has(state):
		var save: Array = SAVES[state]
		SaveData.write({"save_version": SaveData.VERSION, "checkpoint_id": save[0], "chapter": save[1], "level_index": save[2], "seed": 1,
			"play_time_s": 1.0, "spawn": [0.0, 0.0, 0.0], "world": {}, "inventories": {}, "flags": {}, "notebook": {}})
		print("SHOOT %s %s" % [state, SaveData.load_save()["ok"]])
	if state == "lobby":
		await _lobby()
		return
	if has_method(StringName("_" + state)):
		await call(StringName("_" + state))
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
	_happen((menu.get(&"_stage") as MenuStage), happens)
	await _shot(wanted)
	menu.queue_free()
	await _wait(0.1)


func _happen(stage: MenuStage, what: String) -> void:
	match what:
		"near":
			stage.haunt.figure = MenuHaunt.Figure.NEAR
		"gone":
			stage.haunt.figure = MenuHaunt.Figure.AWAY
		"dark":
			stage.haunt.is_dark = true
			stage.haunt.set(&"_light_back", 9.0)
		"pass":
			stage.haunt.set(&"_pass", MenuHaunt.PASS_SECONDS * 0.25)
		"drop":
			stage.haunt.set(&"_drop", MenuHaunt.DROP_RUNS * 0.55)
		"tear":
			stage.tape_tore.emit(2.0)
	stage.redraw()


## Nobody touches it: for a film (--write-movie, --quit-after).
func _live() -> void:
	_ui.add_child(MainMenu.new())
	await _wait(100000.0)


## Over a picture as bright as the game gets.
func _pause() -> void:
	var game: TextureRect = TextureRect.new()
	game.texture = load("res://assets/menu/lobby.png") as Texture2D
	game.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	game.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	game.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(game)
	var menu: PauseMenu = PauseMenu.new()
	menu.stops_the_game = false
	_ui.add_child(menu)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(0.4)
	await _shot("pause")
	menu.call(&"_open_settings")
	(menu.get(&"_settings") as SettingsMenu).call(&"_show_controls")
	await _shot("controls")
	menu.queue_free()
	game.queue_free()


func _checkpoints() -> void:
	var list: CheckpointList = CheckpointList.new()
	_ui.add_child(list)
	var history: CheckpointHistory = CheckpointHistory.new()
	history.clear(1)
	for id: String in ["cp1_1", "cp1_3", "cp1_5", "cp1_6"]:
		history.add({"save_version": SaveData.VERSION, "checkpoint_id": id, "chapter": 1, "level_index": 12, "seed": 1, "play_time_s": 1.0,
			"spawn": [0.0, 0.0, 0.0], "world": {}, "inventories": {}, "flags": {}, "notebook": {}})
	list.open(history, true)
	await _shot("checkpoints")
	list.queue_free()


func _cards() -> void:
	var info: Dictionary = Chapters.info(2)
	var card: ChapterCard = ChapterCard.show_on(_ui, str(info["title"]), str(info["subtitle"]), 6.0)
	await _wait(1.4)
	await _shot("card")
	card.queue_free()
	var loading: Control = (load("res://ui/loading/loading.tscn") as PackedScene).instantiate() as Control
	_ui.add_child(loading)
	loading.visible = true
	await _wait(6.4)
	await _shot("loading")
	loading.queue_free()
	var end: EndingScreen = EndingScreen.show_on(_ui, &"none", {"seconds": 4210, "deaths": 3, "survivors": 2, "team": 3, "endings": 1})
	await _shot("ending")
	end.queue_free()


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
