class_name ControlsMenu
extends PanelContainer
## Key rebinding: click a key, press the new one (Esc cancels). Gamepad buttons are fixed.

signal closed

## Wide enough for "Raise / lower the camcorder" in Russian.
const LABEL_WIDTH: float = 420.0
const KEY_WIDTH: float = 180.0

var _waiting: StringName = &""
var _buttons: Dictionary[StringName, Button] = {}
var _hint: Label
var _box: VBoxContainer
var _scroll: ScrollContainer
var _rows: VBoxContainer


func _ready() -> void:
	GrimTheme.wear(self)
	# It lies inside the panel of the settings.
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	var box: VBoxContainer = VBoxContainer.new()
	add_child(box)
	var title: Label = Label.new()
	title.text = "UI_CONTROLS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GrimTheme.as_title(title)
	box.add_child(title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	box.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	for action: StringName in ControlBindings.REBINDABLE:
		var line: HBoxContainer = HBoxContainer.new()
		var label: Label = Label.new()
		label.text = "ACT_" + String(action).to_upper()
		label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
		line.add_child(label)
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(KEY_WIDTH, 0.0)
		button.pressed.connect(_start_waiting.bind(action))
		line.add_child(button)
		_rows.add_child(line)
		_buttons[action] = button
	_hint = Label.new()
	box.add_child(_hint)
	var reset: Button = Button.new()
	reset.text = "UI_RESET"
	reset.pressed.connect(_reset)
	box.add_child(reset)
	var back: Button = Button.new()
	back.text = "UI_BACK"
	back.pressed.connect(_close)
	box.add_child(back)
	_box = box
	_refresh()
	if not get_viewport().size_changed.is_connected(_fit_to_screen):
		get_viewport().size_changed.connect(_fit_to_screen)
	_fit_to_screen()


## The keys are as many as they are: what does not fit the window is scrolled to, the title and the buttons stay in sight.
func _fit_to_screen() -> void:
	_scroll.custom_minimum_size.y = 0.0
	var others: float = _box.get_combined_minimum_size().y + (GrimTheme.ROOM + SettingsMenu.SCREEN_MARGIN) * 2.0
	_scroll.custom_minimum_size.y = maxf(minf(_rows.get_combined_minimum_size().y, get_viewport_rect().size.y - others), 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _input(event: InputEvent) -> void:
	if _waiting == &"" or not visible:
		return
	var key: InputEventKey = event as InputEventKey
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if key != null and key.pressed and not key.echo:
		get_viewport().set_input_as_handled()
		if key.physical_keycode != KEY_ESCAPE:
			ControlBindings.rebind(_waiting, event)
		_stop_waiting()
	elif mouse != null and mouse.pressed:
		get_viewport().set_input_as_handled()
		ControlBindings.rebind(_waiting, event)
		_stop_waiting()


func _start_waiting(action: StringName) -> void:
	_waiting = action
	_hint.text = "UI_PRESS_KEY"
	_refresh()


func _stop_waiting() -> void:
	_waiting = &""
	_hint.text = ""
	_refresh()


func _reset() -> void:
	ControlBindings.reset()
	_stop_waiting()


func _close() -> void:
	_stop_waiting()
	closed.emit()


func _refresh() -> void:
	for action: StringName in _buttons:
		_buttons[action].text = "..." if action == _waiting else ControlBindings.label_of(action)
