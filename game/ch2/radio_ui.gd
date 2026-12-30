class_name RadioUi
extends CanvasLayer
## The dial of the base radio: a frequency read-out and buttons that move it. It only asks the host;
## the display always shows the host's dial. Esc or Close leaves. Built in code, no scene.

const STEPS: Array[float] = [-1.0, -0.1, -0.025, 0.025, 0.1, 1.0]

var _radio: RadioSet
var _player: Player
var _display: Label
var _note: Label


func setup(radio: RadioSet, player: Player) -> void:
	_radio = radio
	_player = player


func _ready() -> void:
	layer = 20
	_player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_to_group(PauseMenu.HAS_THE_MOUSE)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(520.0, 0.0)
	add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	panel.add_child(column)
	var title: Label = Label.new()
	title.text = tr("C2_UI_RADIO_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_display = Label.new()
	_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_display.add_theme_font_size_override(&"font_size", 42)
	column.add_child(_display)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for step: float in STEPS:
		var button: Button = Button.new()
		button.text = "%+.3f" % step if absf(step) < 0.1 else "%+.1f" % step
		button.pressed.connect(_nudge.bind(step))
		row.add_child(button)
	_note = Label.new()
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.text = tr("C2_UI_RADIO_NOTE")
	column.add_child(_note)
	var close: Button = Button.new()
	close.text = tr("C2_UI_CLOSE")
	close.pressed.connect(queue_free)
	column.add_child(close)
	_refresh()


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.input_locked = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if not is_instance_valid(_radio) or not is_instance_valid(_player):
		queue_free()
		return
	if _player.global_position.distance_to(_radio.global_position) > RadioSet.MAX_DISTANCE + 0.5 or not _radio.has_power:
		queue_free()
		return
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		queue_free()


func _nudge(step: float) -> void:
	_radio.request_frequency(_radio.frequency + step)


func _refresh() -> void:
	_display.text = "%s MHz" % Ch2Rules.frequency_text(_radio.frequency)
