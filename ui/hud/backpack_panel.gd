class_name BackpackPanel
extends Control
## The backpack, opened with its key (I by default, the right shoulder on a pad): the hand at the top, the things
## in the backpack below. Clicking a thing takes it into the hand, clicking the hand puts its thing away; 1-9 take
## the thing of that number. The world goes on meanwhile. The host decides every move (Inventory asks it).

const WIDTH: float = 560.0
const BACK: Color = Color(0.05, 0.05, 0.06, 0.94)
const ACCENT: Color = Color(0.86, 0.68, 0.36)

## While it is open the pause menu stays away.
static var is_open: bool = false

var _player: Player
var _title: Label
var _hand: Button
var _grid: GridContainer
var _always: Label
var _help: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# While open, a click beside the panel must not reach the game (it would take the mouse back).
	mouse_filter = Control.MOUSE_FILTER_STOP
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACK
	style.border_color = ACCENT
	style.border_width_top = 3
	style.set_content_margin_all(18.0)
	panel.add_theme_stylebox_override(&"panel", style)
	panel.custom_minimum_size = Vector2(WIDTH, 0.0)
	centre.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	panel.add_child(column)
	_title = _label(column, 22, ACCENT)
	_label(column, 14, Color(0.7, 0.7, 0.7)).text = "UI_HAND"
	_hand = Button.new()
	_hand.name = "Hand"
	_hand.custom_minimum_size = Vector2(0.0, 52.0)
	_hand.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hand.pressed.connect(_on_hand)
	column.add_child(_hand)
	_grid = GridContainer.new()
	_grid.name = "Things"
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	column.add_child(_grid)
	_always = _label(column, 15, ACCENT)
	_always.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_always.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_help = _label(column, 15, Color(0.7, 0.7, 0.7))
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	visible = false


func _label(parent: Node, font_size: int, colour: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", colour)
	parent.add_child(label)
	return label


func bind(player: Player) -> void:
	unbind()
	_player = player
	player.inventory.changed.connect(_fill)


func unbind() -> void:
	close()
	if _player != null and is_instance_valid(_player) and _player.inventory.changed.is_connected(_fill):
		_player.inventory.changed.disconnect(_fill)
	_player = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and visible:
		_fill()


func _process(_delta: float) -> void:
	# A scene hides the HUD, a death takes the hands: the backpack closes with them.
	if visible and (_player == null or not is_instance_valid(_player) or _player.is_dead or not is_visible_in_tree()):
		close()
	elif visible and get_parent() is Control and not (get_parent() as Control).is_visible_in_tree():
		close()


func _input(event: InputEvent) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if event.is_action_pressed(Inventory.BACKPACK_ACTION) and not event.is_echo():
		if visible:
			close()
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _player.is_dead and (get_parent() as Control).is_visible_in_tree():
			open()
		else:
			return
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventKey and event.is_pressed() and not event.is_echo():
		var number: int = (event as InputEventKey).physical_keycode - KEY_1
		var things: Array[WorldItem] = _player.inventory.backpack_items()
		if number >= 0 and number < mini(things.size(), 9):
			_player.inventory.ask_take_out(things[number])
			get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	is_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fill()
	_hand.grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	visible = false
	is_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _fill() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var inventory: Inventory = _player.inventory
	var key: String = ControlBindings.label_of(Inventory.BACKPACK_ACTION)
	_title.text = "%s  %d / %d" % [tr("UI_BACKPACK"), inventory.model.room_used(), InventoryModel.CAPACITY]
	var heavy: WorldItem = inventory.held_item() if inventory.model.heavy != "" else null
	var in_hand: WorldItem = inventory.hand_item()
	if heavy != null:
		_hand.text = _filled("UI_BACKPACK_HEAVY", tr(heavy.data.name_key))
	else:
		_hand.text = tr(in_hand.data.name_key) if in_hand != null else tr("UI_HAND_EMPTY")
	_hand.disabled = heavy != null or in_hand == null
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var things: Array[WorldItem] = inventory.backpack_items()
	var places: int = maxi(InventoryModel.CAPACITY, things.size())
	for index: int in places:
		var cell: Button = Button.new()
		cell.custom_minimum_size = Vector2(0.0, 40.0)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if index < things.size():
			var thing: WorldItem = things[index]
			var is_out: bool = _player.flashlight.is_out and _player.flashlight.item == thing
			cell.text = "%d  %s" % [index + 1, _filled("UI_IN_LEFT_HAND", tr(thing.data.name_key)) if is_out else tr(thing.data.name_key)]
			cell.disabled = heavy != null
			cell.pressed.connect(inventory.ask_take_out.bind(thing))
		else:
			cell.text = "—"
			cell.disabled = true
		_grid.add_child(cell)
	_always.text = _always_line()
	_help.text = _filled("UI_BACKPACK_HELP", key)


## What takes no room, with its keys: the phone, the lighter while there is gas in it, the camcorder on its strap.
func _always_line() -> String:
	var line: String = _filled("UI_ALWAYS_WITH_YOU", ControlBindings.label_of(&"phone"))
	if _player.lighter.has_gas():
		line += ", " + tr("UI_WITH_YOU_LIGHTER") % [ControlBindings.label_of(PocketLighter.ACTION), ceili(_player.lighter.gas * 100.0)]
	if _player.camera_strap.camera() != null:
		line += ", " + tr("UI_WITH_YOU_CAMERA") % ControlBindings.label_of(CameraStrap.ACTION)
	return line


## A translated line with its one blank filled; a missing translation (the bare key) is shown as it is.
func _filled(line_key: String, value: String) -> String:
	var line: String = tr(line_key)
	return line % value if line.contains("%s") else line


func _on_hand() -> void:
	if _player != null:
		_player.inventory.ask_put_away()
