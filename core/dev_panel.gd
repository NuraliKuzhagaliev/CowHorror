class_name DevPanel
extends CanvasLayer
## Developer mode (F6, see DevMode and docs/DEV_MODE.md): jumps to any chapter, level and checkpoint, and immortality.
## Only the host (or a lone player) can use them: everybody goes along. With `-- --dev` a line on the screen names the keys.

signal chapter_requested(chapter: int)
signal level_requested(index: int)
signal save_requested(save: Dictionary)

const TOGGLE_KEY: Key = KEY_F6
## Small enough to stay clear of the backpack line in Russian too.
const KEYS_FONT_SIZE: int = 12
const LIST_SIZE: Vector2 = Vector2(420.0, 380.0)
## The levels of the story as it is now: index in Main.LEVELS and name.
const STORY_LEVELS: Dictionary[int, String] = {
	12: "DEV_LEVEL_RIVERSIDE", 13: "DEV_LEVEL_STEPPE", 14: "DEV_LEVEL_FARM", 10: "DEV_LEVEL_VILLAGE", 11: "DEV_LEVEL_FOREST",
}

## The pause menu stays away meanwhile (the mouse is free here too).
static var is_open: bool = false

var _panel: PanelContainer
var _lists: HBoxContainer
var _host_only: Label
var _immortal: CheckButton
var _keys: Label


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_keys = _line("DEV_KEYS", KEYS_FONT_SIZE)
	_keys.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	# No width of its own: it grows to the left with whatever language it is in.
	_keys.offset_left = -12.0
	_keys.offset_right = -12.0
	_keys.offset_top = -10.0
	_keys.offset_bottom = -10.0
	_keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.add_theme_color_override(&"font_color", Color(0.4, 1.0, 0.5))
	_keys.add_theme_color_override(&"font_shadow_color", Color.BLACK)
	_keys.visible = DevMode.is_asked_for()
	add_child(_keys)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.visible = false
	add_child(_panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	_panel.add_child(box)
	box.add_child(_line("DEV_TITLE", 24))
	_host_only = _line("DEV_HOST_ONLY")
	box.add_child(_host_only)
	_lists = HBoxContainer.new()
	_lists.add_theme_constant_override(&"separation", 16)
	box.add_child(_lists)
	_fill_places()
	_fill_checkpoints()
	_immortal = CheckButton.new()
	_immortal.text = "DEV_NO_DEATH"
	_immortal.toggled.connect(func(on: bool) -> void: DevMode.no_death = on)
	box.add_child(_immortal)
	box.add_child(_line("DEV_HELP"))


func _exit_tree() -> void:
	is_open = false


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or not DevMode.is_enabled():
		return
	if key.keycode == TOGGLE_KEY:
		show_panel(not is_open)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE and is_open:
		show_panel(false)
		get_viewport().set_input_as_handled()


func show_panel(on: bool) -> void:
	if on == is_open or (on and _is_in_a_menu()):
		return
	is_open = on
	_panel.visible = on
	var may: bool = multiplayer.is_server()
	_host_only.visible = not may
	_lists.visible = may
	_immortal.visible = may
	_immortal.set_pressed_no_signal(DevMode.no_death)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


## The main menu or the lobby is up: there is no game yet to jump about in.
func _is_in_a_menu() -> bool:
	var ui: Node = get_parent().get_node_or_null(^"UI")
	if ui == null:
		return false
	for child: Node in ui.get_children():
		if (child is MainMenu or child.name in [&"Lobby", &"Loading"]) and (child as Control).visible:
			return true
	return false


func _fill_places() -> void:
	var list: VBoxContainer = _list("DEV_CHAPTERS")
	for chapter: int in range(1, Chapters.count() + 1):
		_button(list, String(Chapters.info(chapter)["title"]), func() -> void: chapter_requested.emit(chapter))
	list.add_child(_line("DEV_LEVELS"))
	for index: int in STORY_LEVELS:
		_button(list, STORY_LEVELS[index], func() -> void: level_requested.emit(index))


func _fill_checkpoints() -> void:
	var list: VBoxContainer = _list("DEV_CHECKPOINTS")
	for save: Dictionary in DevJumps.all():
		var number: int = int(save["chapter"])
		var id: String = str(save["checkpoint_id"])
		_button(list, "", func() -> void: save_requested.emit(DevJumps.find(id)), [number, CheckpointHistory.name_key(id)])


func _list(title: String) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_child(_line(title))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = LIST_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	_lists.add_child(column)
	return list


func _button(list: VBoxContainer, key: String, action: Callable, numbered: Array = []) -> void:
	var button: Button = CheckpointButton.create(numbered[0], numbered[1]) if not numbered.is_empty() else Button.new()
	if numbered.is_empty():
		button.text = key
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.pressed.connect(func() -> void:
		show_panel(false)
		action.call())
	list.add_child(button)


func _line(key: String, font_size: int = 16) -> Label:
	var label: Label = Label.new()
	label.text = key
	label.add_theme_font_size_override(&"font_size", font_size)
	return label
