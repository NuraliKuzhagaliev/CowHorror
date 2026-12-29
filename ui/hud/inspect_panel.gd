class_name InspectPanel
extends Control
## The words around a thing that is being looked over (ItemInspect): its name and the keys below, and beside it what the
## label says, once the player has turned the label to the camera and pressed E.

const TEXT_WIDTH: float = 340.0
## Where the line with the keys is (shares of the height): over the messages (0.72), the subtitles and the hand, which are
## all there at the same time (`hud.tscn`).
const LINE_FROM_TO: Vector2 = Vector2(0.665, 0.715)
const BACK: Color = Color(0.05, 0.05, 0.06, 0.88)
const ACCENT: Color = Color(0.86, 0.68, 0.36)

var _inspect: ItemInspect
var _hint: Label
var _panel: PanelContainer
var _text: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint = _label(20)
	_hint.name = "Hint"
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.anchor_top = LINE_FROM_TO.x
	_hint.anchor_bottom = LINE_FROM_TO.y
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# The hands are right behind these words.
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = Color(BACK, 0.6)
	plate.set_content_margin_all(4.0)
	plate.content_margin_left = 12.0
	plate.content_margin_right = 12.0
	_hint.add_theme_stylebox_override(&"normal", plate)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACK
	style.border_color = ACCENT
	style.border_width_left = 3
	style.set_content_margin_all(18.0)
	_panel.add_theme_stylebox_override(&"panel", style)
	_panel.anchor_left = 0.68
	_panel.anchor_right = 0.68
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	_text = _label(22)
	_text.name = "Text"
	_text.custom_minimum_size = Vector2(TEXT_WIDTH, 0.0)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_text)
	_write()


func _label(font_size: int) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 5)
	return label


func bind(player: Player) -> void:
	unbind()
	_inspect = player.inspect
	if _inspect != null:
		_inspect.changed.connect(_write)
	_write()


func unbind() -> void:
	if is_instance_valid(_inspect) and _inspect.changed.is_connected(_write):
		_inspect.changed.disconnect(_write)
	_inspect = null
	if is_node_ready():
		_write()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_write()


func _write() -> void:
	visible = is_instance_valid(_inspect) and _inspect.is_open()
	if not visible:
		return
	_panel.visible = _inspect.is_reading
	_text.text = tr(_inspect.text_key)
	var key: String = "UI_INSPECT_READ" if _inspect.is_readable() and not _inspect.is_reading else "UI_INSPECT_TURN"
	_hint.text = tr(key).format({"key": ControlBindings.label_of(&"interact")})
