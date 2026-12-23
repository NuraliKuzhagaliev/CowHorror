class_name PauseMenu
extends Control
## Esc frees the mouse and this appears, over the game (the game keeps running in co-op).
## Resume, the checkpoints, "I am stuck", Settings, the temporary multiplayer tools, and Quit.

signal main_menu_requested
## The host picked a checkpoint of this run (its place in CheckpointHistory.saves), or its first chapter's start.
signal checkpoint_requested(index: int)
signal beginning_requested

## The development menu (host, join, debug buttons) shows only after "Multiplayer".
static var dev_open: bool = false

var _main_panel: PanelContainer
var _settings: SettingsMenu
var _checkpoints: CheckpointList
## Only in a Steam game: friends can come in while it runs.
var _invite_button: Button


func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_panel = PanelContainer.new()
	_main_panel.set_anchors_preset(Control.PRESET_CENTER)
	_main_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_main_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box: VBoxContainer = VBoxContainer.new()
	_main_panel.add_child(box)
	for entry: Array in [
		["UI_RESUME", _resume], ["UI_RETURN_TO_CHECKPOINT", _open_checkpoints], ["UI_STUCK", _free_me], ["UI_INVITE", _invite], ["UI_SETTINGS", _open_settings], ["UI_MULTIPLAYER", _toggle_dev],
		["UI_MAIN_MENU", _to_main_menu], ["UI_QUIT", _quit],
	]:
		var button: Button = Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(320.0, 44.0)
		button.pressed.connect(entry[1])
		box.add_child(button)
		if entry[0] == "UI_INVITE":
			_invite_button = button
	add_child(_main_panel)
	_settings = SettingsMenu.new()
	_settings.set_anchors_preset(Control.PRESET_CENTER)
	_settings.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_settings.grow_vertical = Control.GROW_DIRECTION_BOTH
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	add_child(_settings)
	_checkpoints = CheckpointList.new()
	_checkpoints.visible = false
	_checkpoints.closed.connect(_close_checkpoints)
	_checkpoints.chosen.connect(func(index: int) -> void:
		_resume()
		checkpoint_requested.emit(index))
	_checkpoints.beginning_chosen.connect(func() -> void:
		_resume()
		beginning_requested.emit())
	add_child(_checkpoints)


func _process(_delta: float) -> void:
	var is_open: bool = _wants_to_show()
	if is_open != visible:
		visible = is_open
		_invite_button.visible = Net.steam.lobby_id != 0 and Net.steam.has_overlay()
		if not is_open:
			_close_settings()
			_close_checkpoints()


## Whenever the mouse is free and nothing else (lobby, keypad, loading) has it.
func _wants_to_show() -> bool:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		return false
	for sibling: String in ["Lobby", "Loading"]:
		var other: Control = get_parent().get_node_or_null(sibling) as Control
		if other != null and other.visible:
			return false
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		# Sitting on a bike locks the walking, not the menu.
		var player: Player = node as Player
		if player.is_multiplayer_authority() and player.input_locked and player.vehicle == null:
			return false
	if BackpackPanel.is_open or DevPanel.is_open:
		return false
	for child: Node in get_parent().get_children():
		if child is MainMenu and (child as MainMenu).visible:
			return false
	return true


func _to_main_menu() -> void:
	main_menu_requested.emit()


func _resume() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_checkpoints() -> void:
	if CheckpointService.current == null:
		return
	_main_panel.visible = false
	_checkpoints.open(CheckpointService.current.history, multiplayer.is_server())


func _close_checkpoints() -> void:
	_checkpoints.visible = false
	_main_panel.visible = true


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
