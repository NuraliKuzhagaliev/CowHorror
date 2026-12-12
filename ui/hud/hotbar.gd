class_name Hotbar
extends Control
## The item bar at the bottom of the screen: four slots, the chosen one lifted and bright.
## A heavy item (both hands) replaces the bar with one wide slot. Pure display: Hud feeds it.

const SLOT_SIZE: Vector2 = Vector2(104.0, 38.0)
const GAP: float = 8.0
const LIFT: float = 12.0
const TWEEN_SECONDS: float = 0.15
const EMPTY_TEXT: String = "—"
const IDLE_COLOUR: Color = Color(0.05, 0.05, 0.06, 0.55)
const CHOSEN_COLOUR: Color = Color(0.22, 0.19, 0.12, 0.88)
const IDLE_TEXT: Color = Color(0.75, 0.75, 0.75, 0.8)
const CHOSEN_TEXT: Color = Color(1.0, 0.93, 0.7)

var _panels: Array[PanelContainer] = []
var _labels: Array[Label] = []
var _chosen: int = -1
var _heavy: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for slot: int in InventoryModel.SLOTS:
		var panel: PanelContainer = PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.custom_minimum_size = SLOT_SIZE
		panel.size = SLOT_SIZE
		var label: Label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		panel.add_child(label)
		add_child(panel)
		_panels.append(panel)
		_labels.append(label)
	resized.connect(_layout)
	show_slots(PackedStringArray(["", "", "", ""]), 0, "")


## Names of the four slots (empty text = empty slot), the chosen slot, and the name of a heavy item or "".
func show_slots(names: PackedStringArray, chosen: int, heavy_name: String) -> void:
	_heavy = heavy_name != ""
	for slot: int in _panels.size():
		_panels[slot].visible = not _heavy or slot == 0
		var text: String = names[slot] if slot < names.size() and names[slot] != "" else EMPTY_TEXT
		_labels[slot].text = "%d  %s" % [slot + 1, text]
	if _heavy:
		_labels[0].text = heavy_name
		chosen = 0
	_chosen = chosen
	_layout()
	for slot: int in _panels.size():
		_style(slot, slot == _chosen)


func chosen_slot() -> int:
	return _chosen


## Whether slot `slot` is raised above the others.
func is_lifted(slot: int) -> bool:
	return slot == _chosen


func _layout() -> void:
	var count: int = 1 if _heavy else _panels.size()
	var width: float = SLOT_SIZE.x * (1.4 if _heavy else 1.0)
	var total: float = width * count + GAP * (count - 1)
	var left: float = (size.x - total) * 0.5
	for slot: int in _panels.size():
		var panel: PanelContainer = _panels[slot]
		panel.size = Vector2(width, SLOT_SIZE.y)
		var lifted: float = LIFT if slot == _chosen else 0.0
		panel.position = Vector2(left + slot * (width + GAP), size.y - SLOT_SIZE.y - lifted)


func _style(slot: int, chosen: bool) -> void:
	var panel: PanelContainer = _panels[slot]
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CHOSEN_COLOUR if chosen else IDLE_COLOUR
	box.set_border_width_all(2 if chosen else 1)
	box.border_color = CHOSEN_TEXT if chosen else Color(1, 1, 1, 0.15)
	box.set_corner_radius_all(3)
	panel.add_theme_stylebox_override(&"panel", box)
	_labels[slot].add_theme_color_override(&"font_color", CHOSEN_TEXT if chosen else IDLE_TEXT)
	var rest: float = size.y - SLOT_SIZE.y
	var target: float = rest - (LIFT if chosen else 0.0)
	if is_inside_tree() and visible:
		create_tween().tween_property(panel, "position:y", target, TWEEN_SECONDS).set_trans(Tween.TRANS_SINE)
	else:
		panel.position.y = target
