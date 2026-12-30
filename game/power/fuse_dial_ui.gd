class_name FuseDialUi
extends CanvasLayer
## The time relay dial of a fuse panel (docs/story/NEW_MECHANICS.md M15.1): the mouse wheel, A / D or the arrows change the
## time in steps of 5 s (Q / E or the big buttons by 30 s), Enter or "Start" starts the relay, Esc closes. Below the dial
## the line monitor lists the relay of every panel, so a player who walks the line alone can read what is left on the
## panels he has already set and set the next one to the same time.

const FONT: FontFile = preload("res://assets/fonts/pt_sans/PT_Sans-Web-Regular.ttf")
const BIG_STEP: float = 30.0
const DEFAULT_SECONDS: float = 120.0

var _panel: FusePanel
var _player: Player
var _seconds: float = DEFAULT_SECONDS
var _value: Label
var _status: Label


func setup(panel: FusePanel, player: Player) -> void:
	_panel = panel
	_player = player
	_seconds = _first_value()


## The value the dial opens at: what the longest-running other relay still has (snapped), else two minutes.
func _first_value() -> float:
	var longest: float = 0.0
	for other: FusePanel in _panel.get_tree().get_nodes_in_group(FusePanel.GROUP):
		if other != _panel:
			longest = maxf(longest, other.relay_left)
	if longest <= 0.0:
		return DEFAULT_SECONDS
	return clampf(roundf(longest / TimeRelay.STEP_SECONDS) * TimeRelay.STEP_SECONDS, TimeRelay.MIN_SECONDS, TimeRelay.MAX_SECONDS)


func _ready() -> void:
	layer = 20
	_player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_to_group(PauseMenu.HAS_THE_MOUSE)
	_build()
	_refresh()


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.input_locked = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if not is_instance_valid(_panel) or not is_instance_valid(_player) or _player.is_dead:
		queue_free()
	elif _player.global_position.distance_to(_panel.global_position) > FusePanel.MAX_REACH:
		queue_free()
	elif _panel.is_on or _panel.relay_left > 0.0:
		queue_free()
	else:
		_status.text = status_text(_panel.get_tree(), _panel)


func _unhandled_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_change(TimeRelay.STEP_SECONDS)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_change(-TimeRelay.STEP_SECONDS)
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	match key.keycode:
		KEY_D, KEY_RIGHT:
			_change(TimeRelay.STEP_SECONDS)
		KEY_A, KEY_LEFT:
			_change(-TimeRelay.STEP_SECONDS)
		KEY_E, KEY_UP:
			_change(BIG_STEP)
		KEY_Q, KEY_DOWN:
			_change(-BIG_STEP)
		KEY_ENTER, KEY_KP_ENTER:
			_start()
		KEY_ESCAPE:
			queue_free()


## The line monitor: one row per panel, "A  143 s" for a running relay, "A  on" for a thrown switch.
static func status_text(tree: SceneTree, mine: FusePanel) -> String:
	var rows: Array[String] = []
	var panels: Array[Node] = tree.get_nodes_in_group(FusePanel.GROUP)
	panels.sort_custom(func(a: Node, b: Node) -> bool: return (a as FusePanel).label < (b as FusePanel).label)
	for node: Node in panels:
		var other: FusePanel = node as FusePanel
		var state: String = "ON" if other.is_on else (("%d s" % ceili(other.relay_left)) if other.relay_left > 0.0 else "--")
		rows.append("%s%s   %s" % [">" if other == mine else " ", other.label, state])
	return "\n".join(rows)


func _change(amount: float) -> void:
	_seconds = clampf(_seconds + amount, TimeRelay.MIN_SECONDS, TimeRelay.MAX_SECONDS)
	WalkieSfx.play_at(_panel, "dial_click", _panel.global_position, -10.0, 10.0)
	_refresh()


func _start() -> void:
	_panel.ask_relay(_seconds)
	queue_free()


func _refresh() -> void:
	_value.text = tr("UI_SECONDS") % roundi(_seconds)


func _build() -> void:
	var theme: Theme = Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 26
	var box: PanelContainer = PanelContainer.new()
	box.name = "Panel"
	box.theme = theme
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(470.0, 0.0)
	box.offset_left = -235.0
	box.offset_right = 235.0
	box.offset_top = -230.0
	box.offset_bottom = 230.0
	add_child(box)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	box.add_child(column)
	var title: Label = Label.new()
	title.text = tr("PANEL_DIAL_TITLE") % _panel.label
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_value = Label.new()
	_value.name = "Value"
	_value.add_theme_font_size_override(&"font_size", 72)
	_value.add_theme_color_override(&"font_color", FusePanel.AMBER)
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_value)
	var steps: HBoxContainer = HBoxContainer.new()
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	steps.add_theme_constant_override(&"separation", 8)
	column.add_child(steps)
	for amount: float in [-BIG_STEP, -TimeRelay.STEP_SECONDS, TimeRelay.STEP_SECONDS, BIG_STEP]:
		var step: Button = Button.new()
		step.text = "%+d" % int(amount)
		step.focus_mode = Control.FOCUS_NONE
		step.pressed.connect(_change.bind(amount))
		steps.add_child(step)
	var monitor_title: Label = Label.new()
	monitor_title.text = tr("PANEL_DIAL_LINE")
	monitor_title.add_theme_font_size_override(&"font_size", 20)
	column.add_child(monitor_title)
	_status = Label.new()
	_status.name = "Status"
	_status.text = status_text(_panel.get_tree(), _panel)
	column.add_child(_status)
	var help: Label = Label.new()
	help.text = tr("PANEL_DIAL_HELP")
	help.add_theme_font_size_override(&"font_size", 18)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(help)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 16)
	column.add_child(buttons)
	var start: Button = Button.new()
	start.name = "Start"
	start.text = tr("PANEL_DIAL_START")
	start.focus_mode = Control.FOCUS_NONE
	start.pressed.connect(_start)
	buttons.add_child(start)
	var close: Button = Button.new()
	close.name = "Close"
	close.text = tr("PANEL_DIAL_CLOSE")
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(queue_free)
	buttons.add_child(close)
