class_name ControlsMenu
extends PanelContainer
## Key rebinding: click a key, press the new one (Esc cancels). Gamepad buttons are fixed.

signal closed

var _waiting: StringName = &""
var _buttons: Dictionary[StringName, Button] = {}
var _hint: Label


func _ready() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	add_child(box)
	var title: Label = Label.new()
	title.text = "UI_CONTROLS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for action: StringName in ControlBindings.REBINDABLE:
		var line: HBoxContainer = HBoxContainer.new()
		var label: Label = Label.new()
		label.text = "ACT_" + String(action).to_upper()
		label.custom_minimum_size = Vector2(240.0, 0.0)
		line.add_child(label)
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(150.0, 0.0)
		button.pressed.connect(_start_waiting.bind(action))
		line.add_child(button)
		box.add_child(line)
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
	_refresh()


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
