class_name ShopMenu
extends CanvasLayer
## The till's menu (AzsShop): what the team has taken from the shelves and not paid for, one line for each good with a
## button to give one back, the sum, the team's purse, and Pay / Leave. It only asks the host (AzsShop.request_pay and
## request_put_back); what it shows is the host's book. Esc or Leave closes it; it opens again when the player comes back
## to the counter. Built in code, no scene, sharp on top of the low-resolution world (a CanvasLayer at the root).

signal closed

const FONT: Font = preload("res://assets/fonts/pt_sans/PT_Sans-Web-Regular.ttf")
const MONO: Font = preload("res://assets/fonts/pt_mono/PTM55FT.ttf")
const PAPER: Color = Color(0.86, 0.82, 0.72)
const DIM: Color = Color(0.62, 0.58, 0.5)
const WARN: Color = Color(0.9, 0.42, 0.3)
const BACK: Color = Color(0.06, 0.055, 0.05, 0.9)
const MARGIN: float = 40.0

var _shop: AzsShop
var _player: Player
var _lines: GridContainer
var _shown: PackedInt32Array = PackedInt32Array()
var _money: Label
var _total: Label
var _pay: Button


static func create(shop: AzsShop, player: Player) -> ShopMenu:
	var menu: ShopMenu = ShopMenu.new()
	menu.name = "ShopMenu"
	menu._shop = shop
	menu._player = player
	shop.get_tree().root.add_child(menu)
	return menu


func _ready() -> void:
	layer = 20
	_player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_to_group(PauseMenu.HAS_THE_MOUSE)
	_build()
	refresh()
	_pay.grab_focus()


func _exit_tree() -> void:
	# During a scene the scene holds the player; AzsShop gives the lock back when it ends.
	if is_instance_valid(_player) and _player.is_inside_tree():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if not CutscenePlayer.is_any_running():
			_player.input_locked = false
	closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		queue_free()


func _process(_delta: float) -> void:
	if not is_instance_valid(_shop) or not is_instance_valid(_player) or _player.is_dead:
		queue_free()
		return
	# A scripted scene takes the player over: the menu steps aside before the scene notes the lock as its own.
	if CutscenePlayer.is_any_running():
		queue_free()


func _build() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Panel"
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = BACK
	box.border_color = Color(0.42, 0.36, 0.26)
	box.set_border_width_all(2)
	box.set_content_margin_all(22.0)
	panel.add_theme_stylebox_override(&"panel", box)
	# At the side: what the team has taken lies on the counter in the middle of the view (CounterShow).
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -MARGIN
	panel.offset_right = -MARGIN
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	panel.add_child(column)
	column.add_child(_label("SHOP_TITLE", 30, PAPER, HORIZONTAL_ALIGNMENT_CENTER))
	_money = _label("", 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(_money)
	column.add_child(HSeparator.new())
	_lines = GridContainer.new()
	_lines.name = "Lines"
	_lines.columns = 4
	_lines.add_theme_constant_override(&"h_separation", 16)
	_lines.add_theme_constant_override(&"v_separation", 6)
	column.add_child(_lines)
	column.add_child(HSeparator.new())
	_total = _label("", 22, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	column.add_child(_total)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 18)
	column.add_child(row)
	_pay = _button(tr("SHOP_PAY"), _on_pay)
	_pay.custom_minimum_size = Vector2(160.0, 44.0)
	_pay.name = "Pay"
	row.add_child(_pay)
	var leave: Button = _button(tr("SHOP_LEAVE"), queue_free)
	leave.custom_minimum_size = Vector2(160.0, 44.0)
	row.add_child(leave)


## The hand with the money goes over the counter, the host does the rest.
func _on_pay() -> void:
	(_player.get_node(^"Sync") as PlayerSync).gesture(&"take", _shop.to_global(CounterShow.FIRST + Vector3.UP * 0.12))
	_shop.request_pay.rpc_id(1)


func _label(text: String, size: int, colour: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_override(&"font", FONT)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", colour)
	return label


func _button(text: String, on_press: Callable, tooltip: String = "") -> Button:
	var button: Button = Button.new()
	button.text = text
	button.add_theme_font_override(&"font", FONT)
	button.add_theme_font_size_override(&"font_size", 22)
	button.custom_minimum_size = Vector2(40.0, 36.0)
	if tooltip != "":
		button.tooltip_text = tooltip
	button.pressed.connect(on_press)
	return button


## The host's book in the labels.
func refresh() -> void:
	if _money == null:
		return
	var bill: PackedInt32Array = _shop.ledger.unpaid()
	var total: int = ShopGoods.cost(bill)
	_money.text = tr("SHOP_MONEY") % _shop.ledger.purse
	_total.text = tr("SHOP_TOTAL") % total
	_total.add_theme_color_override(&"font_color", WARN if total > _shop.ledger.purse else PAPER)
	if bill != _shown:
		_shown = bill
		_write_lines(bill)
	if total <= 0:
		# Paid, or everything given back: there is nothing to do here.
		queue_free()


func _write_lines(bill: PackedInt32Array) -> void:
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	for slot: int in bill.size():
		if bill[slot] <= 0:
			continue
		var good: ShopGoods.Good = ShopGoods.ALL[slot]
		var title: Label = _label(ShopGoods.data(good).name_key, 22, PAPER)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lines.add_child(title)
		var count: Label = _label("×%d" % bill[slot], 22, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
		count.add_theme_font_override(&"font", MONO)
		_lines.add_child(count)
		var price: Label = _label(tr("SHOP_PRICE") % (ShopGoods.PRICES[good] * bill[slot]), 20, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		price.add_theme_font_override(&"font", MONO)
		price.custom_minimum_size = Vector2(110.0, 0.0)
		_lines.add_child(price)
		_lines.add_child(_button("−", func() -> void: _shop.request_put_back.rpc_id(1, slot), "SHOP_LESS"))
