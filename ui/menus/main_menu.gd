class_name MainMenu
extends Control
## The first screen: a place of the game, the one where the team stopped last time, and before it Arman's camcorder with the
## menu on its flip screen (`MenuStage`, `CameraPanel`): Play solo, Continue, Checkpoints, Chapters, Host through Steam, Join
## by address, Settings, Credits, Quit. It only says what the player chose; Main does the work.

signal solo_requested
signal continue_requested
## Continue from an earlier checkpoint of the saved run (its place in CheckpointHistory.saves).
signal checkpoint_requested(index: int)
signal beginning_requested
## The player picked a chapter from the list (only chapters already reached are offered).
signal chapter_requested(chapter: int)
signal steam_host_requested
signal join_requested(address: String)
## A Steam lobby code typed by hand (when no invitation arrives).
signal lobby_code_requested(lobby_id: int)

const MAIN: String = "main"
const CHAPTERS: String = "chapters"
const JOIN: String = "join"
const TITLE: String = "COWHORROR"
const TITLE_SCALE: int = 6
## In the picture: the title and the lines under it, and where a message stands under the camcorder.
const TITLE_AT: Rect2 = Rect2(126.0, 30.0, 216.0, 32.0)
const LINES_AT: Rect2 = Rect2(126.0, 60.0, 216.0, 60.0)
const MESSAGE_AT: Rect2 = Rect2(392.0, 304.0, 352.0, 60.0)
const EDGE: int = 12

## How many levels the game has (Main says it): a save that leads to none of them cannot be continued.
var level_count: int = 1000

var _stage: MenuStage
var _screen: CameraPanel
var _buttons: VBoxContainer
var _chapter_list: VBoxContainer
var _address: LineEdit
var _code: LineEdit
var _settings: SettingsMenu
var _credits: CreditsScreen
var _checkpoints: CheckpointList
## Words on the picture itself: gone while a panel lies over it.
var _title: Control
var _lines: VBoxContainer
var _message: VBoxContainer
var _status: Label
## The line a panel was opened from.
var _opener: Control
## Lines with numbers in them: label -> [key, numbers].
var _counted: Dictionary[Label, Array] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_stage = MenuStage.create(MenuPlace.of_the_save())
	add_child(_stage)
	_screen = CameraPanel.create(_stage)
	_build_main_page()
	_build_chapter_page()
	_build_join_page()
	_build_words()
	_build_panels()
	add_child(_version_line())
	_say_what_the_save_is()
	_write_counted()
	_stage.laid_out.connect(_lay_out_words)
	_lay_out_words()
	# The first line takes the keys, so a gamepad or the keyboard can drive the menu at once.
	_screen.turn_to(MAIN)


# ---- the pages of the camcorder -----------------------------------------------------------------------------------------

func _build_main_page() -> void:
	_buttons = _screen.add_page(MAIN, "MENU_TITLE")
	for entry: Array in [
		["MENU_SOLO", _on_solo], ["MENU_CONTINUE", _on_continue], ["UI_CHECKPOINTS", _open_checkpoints], ["MENU_CHAPTERS", _toggle_chapters], ["MENU_HOST_STEAM", _on_host],
		["MENU_JOIN", _show_join], ["UI_SETTINGS", _open_settings], ["MENU_CREDITS", _open_credits], ["UI_QUIT", _quit],
	]:
		_buttons.add_child(CameraRow.create(entry[0], entry[1]))


func _build_chapter_page() -> void:
	var page: VBoxContainer = _screen.add_page(CHAPTERS, "MENU_CHAPTERS")
	_chapter_list = VBoxContainer.new()
	_chapter_list.add_theme_constant_override(&"separation", 0)
	_chapter_list.visible = false
	page.add_child(_chapter_list)
	page.add_child(CameraRow.create("UI_BACK", _back_to_the_main_page))


func _build_join_page() -> void:
	var page: VBoxContainer = _screen.add_page(JOIN, "MENU_JOIN_TITLE")
	page.add_theme_constant_override(&"separation", 4)
	_address = _add_field(page, "MENU_ADDRESS", _on_join)
	_address.text = "127.0.0.1"
	page.add_child(CameraRow.create("MENU_JOIN_GO", _on_join))
	_code = _add_field(page, "MENU_CODE_HINT", _on_join_code)
	page.add_child(CameraRow.create("MENU_JOIN_BY_CODE", _on_join_code))
	page.add_child(CameraRow.create("UI_BACK", _back_to_the_main_page))


func _add_field(page: VBoxContainer, key: String, done: Callable) -> LineEdit:
	page.add_child(CameraPanel.make_note(key))
	var field: LineEdit = LineEdit.new()
	field.custom_minimum_size = Vector2(0.0, CameraRow.HEIGHT)
	field.text_submitted.connect(func(_text: String) -> void: done.call())
	field.gui_input.connect(_leave_field.bind(field))
	page.add_child(field)
	return field


## A field that is being written in keeps the arrows for itself: up and down lead out of it all the same.
func _leave_field(event: InputEvent, field: LineEdit) -> void:
	for way: Array in [[&"ui_down", SIDE_BOTTOM], [&"ui_up", SIDE_TOP]]:
		if event.is_action_pressed(way[0] as StringName):
			var next: Control = field.find_valid_focus_neighbor(way[1] as Side)
			if next != null:
				next.grab_focus()
			field.accept_event()


func _back_to_the_main_page() -> void:
	_chapter_list.visible = false
	_screen.turn_to(MAIN)


## Lists the chapters this player has reached; a chapter started from here has no earlier evidence.
func _toggle_chapters() -> void:
	if _chapter_list.visible:
		_back_to_the_main_page()
		return
	for child: Node in _chapter_list.get_children():
		_chapter_list.remove_child(child)
		child.queue_free()
	for chapter: int in range(1, chapters_offered(Profile.new().reached_chapter()) + 1):
		_chapter_list.add_child(CameraRow.create(String(Chapters.info(chapter)["title"]), _on_chapter.bind(chapter)))
	_chapter_list.visible = true
	_screen.turn_to(CHAPTERS)


func _show_join() -> void:
	_screen.turn_to(JOIN)
	_address.grab_focus()


# ---- the words on the picture --------------------------------------------------------------------------------------------

func _build_words() -> void:
	_title = Control.new()
	_title.name = "Title"
	_title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.draw.connect(_draw_title)
	add_child(_title)
	_lines = _make_lines()
	var profile: Profile = Profile.new()
	var best: int = profile.best_seconds("barn_east")
	if best >= 0:
		_count("MENU_BEST", [best / 60, best % 60])
	var endings: int = profile.endings_found()
	if endings > 0:
		_count("MENU_ENDINGS", [endings, Profile.ENDINGS_TOTAL])
	_message = _make_lines()


func _make_lines() -> VBoxContainer:
	var made: VBoxContainer = VBoxContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"separation", 4)
	add_child(made)
	return made


func _count(key: String, numbers: Array) -> void:
	var line: Label = CameraPanel.make_strip(TapeDraw.INK)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_counted[line] = [key, numbers]
	_lines.add_child(line)


func _draw_title() -> void:
	for x: int in range(-1, 2):
		for y: int in range(-1, 3):
			Pixel.text(_title, Vector2(x, y) * 3.0, TITLE, Color(0.05, 0.01, 0.02), TITLE_SCALE)
	Pixel.text(_title, Vector2.ZERO, TITLE, TapeDraw.INK, TITLE_SCALE)


func _lay_out_words() -> void:
	for pair: Array in [[_title, TITLE_AT], [_lines, LINES_AT], [_message, MESSAGE_AT]]:
		var words: Control = pair[0] as Control
		var there: Rect2 = _stage.on_screen(pair[1] as Rect2)
		words.position = there.position
		words.size = there.size


## Only a save that really loads can be continued. One of the retired story or a broken one cannot: the line is hidden and
## another says why.
func _say_what_the_save_is() -> void:
	var loaded: Dictionary = SaveData.load_save(SaveData.PATH, level_count)
	if loaded["ok"]:
		if CheckpointHistory.chapter_of(loaded["save"] as Dictionary) <= Chapters.last():
			# An evening goes on: that is what somebody comes back for, so it is the first line and has the keys.
			_buttons.move_child(_find_button("MENU_CONTINUE"), 0)
		else:
			# Saved in chapter 3 or 4 before the released game ended after the farm: "Checkpoints" still goes back to the farm.
			_hide_button("MENU_CONTINUE")
		return
	_hide_button("MENU_CONTINUE")
	if _whole_checkpoints(loaded).saves.is_empty():
		_hide_button("UI_CHECKPOINTS")
	if loaded["error"] != SaveData.NO_SAVE:
		_add_message(loaded["error"])


## The checkpoints of the saved run, or what is left of them when only the save itself is broken.
func _whole_checkpoints(loaded: Dictionary) -> CheckpointHistory:
	var history: CheckpointHistory = CheckpointHistory.new()
	if loaded["ok"]:
		history.read_for(loaded["save"] as Dictionary, level_count)
	elif loaded["error"] == SaveData.DAMAGED:
		history.read_alone(level_count)
	return history


func _add_message(key: String) -> Label:
	var line: Label = CameraPanel.make_strip(TapeDraw.AMBER)
	line.text = key
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_child(line)
	return line


## Why the player is back here (no save, the host left, nobody answered), as a translation key.
func show_status(key: String) -> void:
	if _status == null:
		_status = _add_message(key)
		_message.move_child(_status, 0)
	_status.text = key


func _hide_button(key: String) -> void:
	_find_button(key).visible = false


func _find_button(key: String) -> Button:
	for child: Node in _buttons.get_children():
		if (child as Button).text == key:
			return child as Button
	return null


## Which build this is, small in the bottom left corner: friends compare it before they play together.
func _version_line() -> Label:
	var line: Label = CameraPanel.make_strip(CameraPanel.QUIET)
	line.name = "Version"
	line.text = BuildVersion.label()
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, EDGE)
	line.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return line


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_write_counted()


func _write_counted() -> void:
	for label: Label in _counted:
		label.text = tr(_counted[label][0]) % _counted[label][1]


# ---- the panels over it ---------------------------------------------------------------------------------------------------

func _build_panels() -> void:
	_settings = SettingsMenu.new()
	_settings.closed.connect(_close_settings)
	_credits = CreditsScreen.new()
	_credits.closed.connect(_close_credits)
	for panel: Control in [_settings, _credits] as Array[Control]:
		panel.set_anchors_preset(Control.PRESET_CENTER)
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_checkpoints = CheckpointList.new()
	_checkpoints.closed.connect(_close_checkpoints)
	_checkpoints.chosen.connect(func(index: int) -> void:
		checkpoint_requested.emit(index)
		dismiss())
	_checkpoints.beginning_chosen.connect(func() -> void:
		beginning_requested.emit()
		dismiss())
	for panel: Control in [_settings, _credits, _checkpoints] as Array[Control]:
		panel.visible = false
		add_child(panel)


## A panel lies over the picture, or is gone again: then the keys go back to the line it was opened from.
func _cover(panel: Control, is_open: bool) -> void:
	if is_open:
		_opener = get_viewport().gui_get_focus_owner()
	panel.visible = is_open
	_stage.dim(is_open)
	_screen.visible = not is_open
	for words: Control in [_title, _lines, _message] as Array[Control]:
		words.visible = not is_open
	if is_open:
		var first: Control = CameraPanel.first_line(panel)
		if first != null:
			first.grab_focus()
	elif is_instance_valid(_opener) and _opener.is_visible_in_tree():
		_opener.grab_focus()
	else:
		_screen.take_the_keys()


## As long as it is there the mouse is a pointer. The body of the room behind it takes the mouse for itself when it comes into the
## world, and that is now and then later than the menu.
func _process(_delta: float) -> void:
	if is_visible_in_tree() and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Esc, or B on a gamepad: one step back.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		return
	get_viewport().set_input_as_handled()
	if _settings.visible:
		_settings.step_back()
	elif _credits.visible:
		_close_credits()
	elif _checkpoints.visible:
		_close_checkpoints()
	elif _screen.page != MAIN:
		_back_to_the_main_page()


func _open_checkpoints() -> void:
	_cover(_checkpoints, true)
	_checkpoints.open(_whole_checkpoints(SaveData.load_save(SaveData.PATH, level_count)), true)


func _close_checkpoints() -> void:
	_cover(_checkpoints, false)


func _open_settings() -> void:
	_cover(_settings, true)


func _close_settings() -> void:
	_cover(_settings, false)


func _open_credits() -> void:
	_cover(_credits, true)


func _close_credits() -> void:
	_cover(_credits, false)


# ---- what was chosen ----------------------------------------------------------------------------------------------------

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
	dismiss()
	steam_host_requested.emit()


## Drafts that an older version has let somebody play are not offered any more.
static func chapters_offered(reached: int, is_dev: bool = DevMode.is_enabled()) -> int:
	return mini(reached, Chapters.last(is_dev))


func _on_chapter(chapter: int) -> void:
	chapter_requested.emit(chapter)
	dismiss()


func _on_join() -> void:
	var address: String = _address.text.strip_edges()
	if address.is_empty():
		return
	dismiss()
	join_requested.emit(address)


func _on_join_code() -> void:
	var text: String = _code.text.strip_edges()
	if not text.is_valid_int() or text.to_int() <= 0:
		return
	dismiss()
	lobby_code_requested.emit(text.to_int())


func _quit() -> void:
	get_tree().quit()
