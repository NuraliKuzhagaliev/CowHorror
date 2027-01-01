class_name PauseMenu
extends Control
## Esc frees the mouse and this appears, over the game. Alone the game stands still behind it (`GameClock`); with others it
## goes on, and a line says so.
## Resume, the checkpoints, "I am stuck", the players (host), Settings, the temporary multiplayer tools, and Quit.

## What takes the mouse for its own buttons (a keypad, the till): no menu appears over it.
const HAS_THE_MOUSE: StringName = &"has_the_mouse"
## Over everything else on the screen: the screen of a camera, a scene's black bars (CutsceneOverlay.LAYER_ABOVE_HUD).
const LAYER: int = CutsceneOverlay.LAYER_ABOVE_HUD + 5
const WIDTH: float = 380.0

signal main_menu_requested
## The host picked a checkpoint of this run (its place in CheckpointHistory.saves), or its first chapter's start.
signal checkpoint_requested(index: int)
signal beginning_requested

## The development menu (host, join, debug buttons) shows only after "Multiplayer".
static var dev_open: bool = false

var _front: CanvasLayer
var _main_panel: PanelContainer
## Whether the game waits for them or not.
var _state: Label
## Without a window the mouse is always free: there nothing stops unless a test asks for it.
var stops_the_game: bool = DisplayServer.get_name() != "headless"
var is_mouse_free: Callable = func() -> bool: return Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
var _settings: SettingsMenu
var _checkpoints: CheckpointList
var _players: PlayerList
## Only for the host, and only when somebody else plays along.
var _players_button: Button
## Only in a Steam game: friends can come in while it runs.
var _invite_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front = CanvasLayer.new()
	_front.name = "Front"
	_front.layer = LAYER
	_front.visible = is_visible_in_tree()
	visibility_changed.connect(func() -> void: _front.visible = is_visible_in_tree())
	add_child(_front)
	_front.add_child(GrimTheme.shade())
	_main_panel = PanelContainer.new()
	GrimTheme.wear(_main_panel)
	_main_panel.set_anchors_preset(Control.PRESET_CENTER)
	_main_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_main_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box: VBoxContainer = VBoxContainer.new()
	_main_panel.add_child(box)
	_state = Label.new()
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state.custom_minimum_size = Vector2(WIDTH, 0.0)
	_state.theme_type_variation = GrimTheme.QUIET_LABEL
	box.add_child(_state)
	for entry: Array in [
		["UI_RESUME", _resume], ["UI_RETURN_TO_CHECKPOINT", _open_checkpoints], ["UI_STUCK", _free_me], ["UI_INVITE", _invite], ["UI_PLAYERS", _open_players], ["UI_SETTINGS", _open_settings], ["UI_MULTIPLAYER", _toggle_dev],
		["UI_MAIN_MENU", _to_main_menu], ["UI_QUIT", _quit],
	]:
		var button: Button = Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(WIDTH, 44.0)
		button.pressed.connect(entry[1])
		box.add_child(button)
		if entry[0] == "UI_INVITE":
			_invite_button = button
		elif entry[0] == "UI_PLAYERS":
			_players_button = button
	_front.add_child(_main_panel)
	_settings = SettingsMenu.new()
	_settings.set_anchors_preset(Control.PRESET_CENTER)
	_settings.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_settings.grow_vertical = Control.GROW_DIRECTION_BOTH
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	_front.add_child(_settings)
	_checkpoints = CheckpointList.new()
	_checkpoints.visible = false
	_checkpoints.closed.connect(_close_checkpoints)
	_checkpoints.chosen.connect(func(index: int) -> void:
		_resume()
		checkpoint_requested.emit(index))
	_checkpoints.beginning_chosen.connect(func() -> void:
		_resume()
		beginning_requested.emit())
	_front.add_child(_checkpoints)
	_players = PlayerList.new()
	_players.visible = false
	_players.closed.connect(_close_players)
	_players.removed.connect(Net.remove_player)
	_front.add_child(_players)
	Net.registry_changed.connect(_on_registry_changed)


func _process(_delta: float) -> void:
	var is_open: bool = _wants_to_show()
	if is_open != visible:
		visible = is_open
		_invite_button.visible = Net.steam.lobby_id != 0 and Net.steam.has_overlay()
		_on_registry_changed()
		if not is_open:
			_close_players()
			_close_settings()
			_close_checkpoints()
	_stop_the_game(is_open and stops_the_game and stops_for(multiplayer.is_server(), multiplayer.get_peers().size(), SeamlessCut.is_crossing))
	if is_open:
		_state.text = "UI_GAME_STOPPED" if GameClock.is_stopped() else "UI_GAME_GOES_ON"


func _exit_tree() -> void:
	GameClock.go(get_tree())


## Nobody else is here, and none of them is on the way from one level into the next: that has to come to its end.
static func stops_for(is_host: bool, others: int, is_crossing: bool) -> bool:
	return is_host and others == 0 and not is_crossing


func _stop_the_game(stop: bool) -> void:
	if stop:
		GameClock.stop(get_tree())
	else:
		GameClock.go(get_tree())


## Behind a stopped game nobody else hears the keys: Esc goes one step back, a click beside the menu goes on.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_step_back()
	elif event is InputEventMouseButton and event.is_pressed() and _main_panel.visible:
		get_viewport().set_input_as_handled()
		_resume()


func _step_back() -> void:
	if _main_panel.visible:
		_resume()
	elif _settings.visible:
		_settings.step_back()
	elif _checkpoints.visible:
		_close_checkpoints()
	else:
		_close_players()


## Whenever the mouse is free and nothing else (lobby, keypad, loading) has it.
func _wants_to_show() -> bool:
	if not bool(is_mouse_free.call()):
		return false
	for sibling: String in ["Lobby", "Loading"]:
		var other: Control = get_parent().get_node_or_null(sibling) as Control
		if other != null and other.visible:
			return false
	# Whoever is carried, dreams, is shoved or watches a scene cannot walk, but Esc is theirs all the same.
	if get_tree().get_first_node_in_group(HAS_THE_MOUSE) != null or BackpackPanel.is_open or DevPanel.is_open:
		return false
	for child: Node in get_parent().get_children():
		# The last card has the mouse for its own button.
		if (child is MainMenu or child is EndingScreen) and (child as Control).visible:
			return false
	return true


func _to_main_menu() -> void:
	_stop_the_game(false)
	main_menu_requested.emit()


func _resume() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_stop_the_game(false)


func _open_checkpoints() -> void:
	if CheckpointService.current == null:
		return
	_main_panel.visible = false
	_checkpoints.open(CheckpointService.current.history, multiplayer.is_server())


func _close_checkpoints() -> void:
	_checkpoints.visible = false
	_main_panel.visible = true


func _open_players() -> void:
	_main_panel.visible = false
	_show_players()


func _show_players() -> void:
	var accounts: Dictionary[int, String] = {}
	for peer_id: int in Net.registry.entries:
		var steam_id: int = Net.steam_id_of(peer_id) if peer_id != 1 else 0
		if steam_id != 0:
			accounts[peer_id] = Steam.getFriendPersonaName(steam_id)
	_players.open(Net.registry, accounts)


func _close_players() -> void:
	_players.visible = false
	_main_panel.visible = true


## Somebody came or left: the list, when it is open, follows.
func _on_registry_changed() -> void:
	_players_button.visible = multiplayer.is_server() and Net.registry.entries.size() > 1
	if not _players.visible:
		return
	if _players_button.visible:
		_show_players()
	else:
		_close_players()


## The host looks whether it is true and puts this player on free ground beside them.
func _free_me() -> void:
	_resume()
	var bounds: MapBounds = MapBounds.of(self)
	if bounds != null:
		bounds.ask_unstuck()


func _invite() -> void:
	Net.steam.open_invite_overlay()


func _open_settings() -> void:
	_main_panel.visible = false
	_settings.visible = true


func _close_settings() -> void:
	_settings.visible = false
	_main_panel.visible = true


func _toggle_dev() -> void:
	dev_open = not dev_open


func _quit() -> void:
	get_tree().quit()
