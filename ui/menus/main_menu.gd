class_name MainMenu
extends Control
## The first screen: Play solo, Continue, Host through Steam, Join by address, Settings, Quit.
## It only says what the player chose; Main does the work.

signal solo_requested
signal continue_requested
## Continue from an earlier checkpoint of the saved run (its place in CheckpointHistory.saves).
signal checkpoint_requested(index: int)
signal beginning_requested
## Walk and ride the two new locations (no story).
## The player picked a chapter from the list (only chapters already reached are offered).
signal chapter_requested(chapter: int)
signal steam_host_requested
signal join_requested(address: String)
## A Steam lobby code typed by hand (when no invitation arrives).
signal lobby_code_requested(lobby_id: int)

var _buttons: VBoxContainer
var _chapter_list: VBoxContainer
var _header: Array[Control] = []
var _join_line: HBoxContainer
var _address: LineEdit
var _code: LineEdit
var _code_widgets: Array[Control] = []
var _settings: SettingsMenu
var _credits: CreditsScreen
var _checkpoints: CheckpointList
var _status: Label
## Lines with numbers in them: label -> [key, numbers].
var _counted: Dictionary[Label, Array] = {}


func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.02, 0.025, 0.04, 1.0)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override(&"separation", 10)
	centre.add_child(_buttons)
	var title: Label = Label.new()
	title.text = "COWHORROR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 56)
	title.add_theme_color_override(&"font_color", Color(0.85, 0.2, 0.15))
	_buttons.add_child(title)
	_header.append(title)
	var best: int = Profile.new().best_seconds("barn_east")
	if best >= 0:
		var record: Label = Label.new()
		_counted[record] = ["MENU_BEST", [best / 60, best % 60]]
		record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		record.add_theme_color_override(&"font_color", Color(0.7, 0.7, 0.7))
		_buttons.add_child(record)
		_header.append(record)
	var endings: int = Profile.new().endings_found()
	if endings > 0:
		var seen: Label = Label.new()
		_counted[seen] = ["MENU_ENDINGS", [endings, Profile.ENDINGS_TOTAL]]
		seen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seen.add_theme_color_override(&"font_color", Color(0.7, 0.7, 0.7))
		_buttons.add_child(seen)
		_header.append(seen)
	for entry: Array in [
		["MENU_SOLO", _on_solo], ["MENU_CONTINUE", _on_continue], ["UI_CHECKPOINTS", _open_checkpoints], ["MENU_CHAPTERS", _toggle_chapters], ["MENU_HOST_STEAM", _on_host],
		["MENU_JOIN", _show_join], ["UI_SETTINGS", _open_settings], ["MENU_CREDITS", _open_credits], ["UI_QUIT", _quit],
	]:
		_add_button(entry[0], entry[1])
	_chapter_list = VBoxContainer.new()
	_chapter_list.visible = false
	_buttons.add_child(_chapter_list)
	_join_line = HBoxContainer.new()
	_join_line.visible = false
	_address = LineEdit.new()
	_address.text = "127.0.0.1"
	_address.custom_minimum_size = Vector2(170.0, 0.0)
	_address.text_submitted.connect(func(_text: String) -> void: _on_join())
	_join_line.add_child(_address)
	var go: Button = Button.new()
	go.text = "MENU_JOIN_GO"
	go.pressed.connect(_on_join)
	_join_line.add_child(go)
	_buttons.add_child(_join_line)
	_code = LineEdit.new()
	_code.placeholder_text = "MENU_CODE_HINT"
	_code.custom_minimum_size = Vector2(170.0, 0.0)
	_code.visible = false
	_code.text_submitted.connect(func(_text: String) -> void: _on_join_code())
	_join_line.add_child(_code)
	var go_code: Button = Button.new()
	go_code.text = "MENU_JOIN_GO"
	go_code.pressed.connect(_on_join_code)
	go_code.visible = false
	_join_line.add_child(go_code)
	_code_widgets = [_code, go_code]
	_settings = SettingsMenu.new()
	_settings.set_anchors_preset(Control.PRESET_CENTER)
	_settings.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_settings.grow_vertical = Control.GROW_DIRECTION_BOTH
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	add_child(_settings)
	_credits = CreditsScreen.new()
	_credits.set_anchors_preset(Control.PRESET_CENTER)
	_credits.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_credits.grow_vertical = Control.GROW_DIRECTION_BOTH
	_credits.visible = false
	_credits.closed.connect(_close_credits)
	add_child(_credits)
	_checkpoints = CheckpointList.new()
	_checkpoints.visible = false
	_checkpoints.closed.connect(_close_checkpoints)
	_checkpoints.chosen.connect(func(index: int) -> void:
		checkpoint_requested.emit(index)
		dismiss())
	_checkpoints.beginning_chosen.connect(func() -> void:
		beginning_requested.emit()
		dismiss())
	add_child(_checkpoints)
	if not SaveData.exists() or SaveData.is_old_version():
		_hide_button("UI_CHECKPOINTS")
	# A save of the retired story cannot be continued: the button is hidden and a line says why.
	if SaveData.is_old_version():
		_hide_button("MENU_CONTINUE")
		var old: Label = Label.new()
		old.text = "MSG_SAVE_OLD"
		old.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		old.add_theme_color_override(&"font_color", Color(0.8, 0.5, 0.3))
		_buttons.add_child(old)
	elif _is_saved_in_a_draft():
		# Saved in chapter 3 or 4 before the released game ended after the farm: "Checkpoints" still goes back to the farm.
		_hide_button("MENU_CONTINUE")
	add_child(_version_line())
	_write_counted()
	# The first button takes the focus, so a gamepad or the keyboard can drive the menu at once.
	for child: Node in _buttons.get_children():
		if child is Button:
			(child as Button).grab_focus()
			break


func _is_saved_in_a_draft() -> bool:
	if not SaveData.exists():
		return false
	var loaded: Dictionary = SaveData.load_save()
	return bool(loaded["ok"]) and CheckpointHistory.chapter_of(loaded["save"] as Dictionary) > Chapters.last()


func _hide_button(key: String) -> void:
	for child: Node in _buttons.get_children():
		if child is Button and (child as Button).text == key:
			(child as Button).visible = false


func _open_checkpoints() -> void:
	var history: CheckpointHistory = CheckpointHistory.new()
	var loaded: Dictionary = SaveData.load_save()
	if loaded["ok"]:
		history.read_for(loaded["save"] as Dictionary)
	_buttons.get_parent().visible = false
	_checkpoints.open(history, true)


func _close_checkpoints() -> void:
	_checkpoints.visible = false
	_buttons.get_parent().visible = true


## Which build this is, small in the bottom left corner: friends compare it before they play together.
func _version_line() -> Label:
	var line: Label = Label.new()
	line.name = "Version"
	line.text = BuildVersion.label()
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.add_theme_font_size_override(&"font_size", 16)
	line.add_theme_color_override(&"font_color", Color(0.6, 0.6, 0.6))
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	line.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return line


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_write_counted()


func _write_counted() -> void:
	for label: Label in _counted:
		label.text = tr(_counted[label][0]) % _counted[label][1]


func _add_button(key: String, handler: Callable) -> void:
	var button: Button = Button.new()
	button.text = key
	button.custom_minimum_size = Vector2(300.0, 46.0)
	button.pressed.connect(handler)
	_buttons.add_child(button)


## Why the player is back here (no save, the host left, nobody answered), as a translation key.
func show_status(key: String) -> void:
	if _status == null:
		_status = Label.new()
		_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_status.add_theme_color_override(&"font_color", Color(0.9, 0.6, 0.35))
		_buttons.add_child(_status)
		_buttons.move_child(_status, 1)
	_status.text = key


## Out of the way once the player has chosen how to play (Main builds a new one when it is needed again).
func dismiss() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_solo() -> void:
	solo_requested.emit()
	dismiss()


func _on_continue() -> void:
	continue_requested.emit()
	dismiss()


func _on_host() -> void:
	steam_host_requested.emit()
	dismiss()


## Lists the chapters this player has reached; a chapter started from here has no earlier evidence.
func _toggle_chapters() -> void:
	_chapter_list.visible = not _chapter_list.visible
	# The open list needs the room of the title lines to fit a 720 px window.
	for line: Control in _header:
		line.visible = not _chapter_list.visible
	for child: Node in _chapter_list.get_children():
		child.queue_free()
	if not _chapter_list.visible:
		return
	for chapter: int in range(1, chapters_offered(Profile.new().reached_chapter()) + 1):
		var button: Button = Button.new()
		button.text = String(Chapters.info(chapter)["title"])
		button.custom_minimum_size = Vector2(300.0, 34.0)
		button.pressed.connect(_on_chapter.bind(chapter))
		_chapter_list.add_child(button)


## Drafts that an older version has let somebody play are not offered any more.
static func chapters_offered(reached: int, is_dev: bool = DevMode.is_enabled()) -> int:
	return mini(reached, Chapters.last(is_dev))


func _on_chapter(chapter: int) -> void:
	chapter_requested.emit(chapter)
	dismiss()


func _show_join() -> void:
	_join_line.visible = true
	for widget: Control in _code_widgets:
		widget.visible = true
	_address.grab_focus()


func _on_join() -> void:
	var address: String = _address.text.strip_edges()
	if address.is_empty():
		return
	join_requested.emit(address)
	dismiss()


func _on_join_code() -> void:
	var text: String = _code.text.strip_edges()
	if not text.is_valid_int() or text.to_int() <= 0:
		return
	lobby_code_requested.emit(text.to_int())
	dismiss()


func _open_settings() -> void:
	_buttons.get_parent().visible = false
	_settings.visible = true


func _open_credits() -> void:
	_buttons.get_parent().visible = false
	_credits.visible = true


func _close_credits() -> void:
	_credits.visible = false
	_buttons.get_parent().visible = true


func _close_settings() -> void:
	_settings.visible = false
	_buttons.get_parent().visible = true


func _quit() -> void:
	get_tree().quit()
