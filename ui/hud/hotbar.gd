class_name Hotbar
extends Control
## The bottom of the screen: what is in the hand, and the key and fill of the backpack under it. Pure display: Hud
## feeds it. A heavy item shows as the thing in both hands, wider.

const SLOT_SIZE: Vector2 = Vector2(220.0, 38.0)
const HEAVY_WIDTH: float = 300.0
const IDLE_COLOUR: Color = Color(0.05, 0.05, 0.06, 0.55)
const FULL_COLOUR: Color = Color(0.22, 0.19, 0.12, 0.88)
const IDLE_TEXT: Color = Color(0.75, 0.75, 0.75, 0.8)
const FULL_TEXT: Color = Color(1.0, 0.93, 0.7)
const EMPTY_TEXT: String = "—"

var _panel: PanelContainer
var _label: Label
var _count: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.name = "Hand"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.clip_text = true
	_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_panel.add_child(_label)
	add_child(_panel)
	_count = Label.new()
	_count.name = "Count"
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_color_override(&"font_color", IDLE_TEXT)
	_count.add_theme_font_size_override(&"font_size", 14)
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	resized.connect(_layout)
	show_hand("", false, "")


## The name of the thing in the hand ("" = empty), whether it is heavy, and the backpack line under it.
func show_hand(item_name: String, heavy: bool, backpack_line: String) -> void:
	_label.text = item_name if item_name != "" else EMPTY_TEXT
	_count.text = backpack_line
	_panel.custom_minimum_size = Vector2(HEAVY_WIDTH if heavy else SLOT_SIZE.x, SLOT_SIZE.y)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = FULL_COLOUR if item_name != "" else IDLE_COLOUR
	box.set_border_width_all(2 if item_name != "" else 1)
	box.border_color = FULL_TEXT if item_name != "" else Color(1, 1, 1, 0.15)
	box.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override(&"panel", box)
	_label.add_theme_color_override(&"font_color", FULL_TEXT if item_name != "" else IDLE_TEXT)
	_layout()


func hand_text() -> String:
	return _label.text


func backpack_text() -> String:
	return _count.text


func _layout() -> void:
	_panel.size = _panel.custom_minimum_size
	_panel.position = Vector2((size.x - _panel.size.x) * 0.5, size.y - _panel.size.y - 16.0)
	_count.size = Vector2(size.x, 16.0)
	_count.position = Vector2(0.0, size.y - 16.0)
