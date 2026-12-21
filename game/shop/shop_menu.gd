class_name ShopMenu
extends CanvasLayer
## The till's menu (AzsShop): the goods (ShopGoods.ALL, in two columns) with their prices, a count for each, the player's own money, the sum, and
## Pay / Leave. It only asks the host (AzsShop.request_buy); what it shows is the host's book. Below: what the player
## paid for and still has to take from the shelves. Esc or Leave closes it; it opens again when the player comes back
## to the counter. Built in code, no scene, sharp on top of the low-resolution world (a CanvasLayer at the root).

signal closed

const FONT: Font = preload("res://assets/fonts/pt_sans/PT_Sans-Web-Regular.ttf")
const MONO: Font = preload("res://assets/fonts/pt_mono/PTM55FT.ttf")
const PAPER: Color = Color(0.86, 0.82, 0.72)
const DIM: Color = Color(0.62, 0.58, 0.5)
const WARN: Color = Color(0.9, 0.42, 0.3)
const BACK: Color = Color(0.06, 0.055, 0.05, 0.9)

var _shop: AzsShop
var _player: Player
var _counts: PackedInt32Array = empty_basket()
var _count_labels: Array[Label] = []
var _money: Label
var _total: Label
var _owed: Label
var _pay: Button


## A count of 0 for every good (follows ShopGoods.ALL).
static func empty_basket() -> PackedInt32Array:
	var basket: PackedInt32Array = PackedInt32Array()
	basket.resize(ShopGoods.ALL.size())
	basket.fill(0)
	return basket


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
	_build()
	refresh()
	_pay.grab_focus()


func _exit_tree() -> void:
	# During a scene the scene holds the player; AzsShop gives the lock back when it ends.
	if is_instance_valid(_player) and _player.is_inside_tree() and not CutscenePlayer.is_any_running():
		_player.input_locked = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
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
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(860.0, 0.0)
	add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	panel.add_child(column)
	column.add_child(_label("SHOP_TITLE", 30, PAPER, HORIZONTAL_ALIGNMENT_CENTER))
	_money = _label("", 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(_money)
	column.add_child(HSeparator.new())
	# Two columns of goods side by side, so the whole list fits a 16:9 screen.
	var halves: HBoxContainer = HBoxContainer.new()
	halves.add_theme_constant_override(&"separation", 36)
	column.add_child(halves)
	var grids: Array[GridContainer] = []
	for half: int in 2:
		var grid: GridContainer = GridContainer.new()
		grid.columns = 5
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override(&"h_separation", 10)
		grid.add_theme_constant_override(&"v_separation", 8)
		halves.add_child(grid)
		grids.append(grid)
	var per_column: int = ceili(ShopGoods.ALL.size() / 2.0)
	for slot: int in ShopGoods.ALL.size():
		var good: int = ShopGoods.ALL[slot]
		var grid: GridContainer = grids[slot / per_column]
		var title: Label = _label(ShopGoods.data(good).name_key, 20, PAPER)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(title)
		var price: Label = _label(tr("SHOP_PRICE") % ShopGoods.PRICES[good as ShopGoods.Good], 18, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		price.add_theme_font_override(&"font", MONO)
		grid.add_child(price)
		grid.add_child(_button("−", _step.bind(slot, -1), "SHOP_LESS"))
		var count: Label = _label("0", 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		count.custom_minimum_size = Vector2(30.0, 0.0)
		count.add_theme_font_override(&"font", MONO)
		grid.add_child(count)
		_count_labels.append(count)
		grid.add_child(_button("+", _step.bind(slot, 1), "SHOP_MORE"))
	column.add_child(HSeparator.new())
	_total = _label("", 22, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	column.add_child(_total)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 18)
	column.add_child(row)
	_pay = _button(tr("SHOP_PAY"), _on_pay)
	_pay.custom_minimum_size = Vector2(160.0, 44.0)
	row.add_child(_pay)
	var leave: Button = _button(tr("SHOP_LEAVE"), queue_free)
	leave.custom_minimum_size = Vector2(160.0, 44.0)
	row.add_child(leave)
	_owed = _label("", 18, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_owed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_owed)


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


func _step(slot: int, by: int) -> void:
	var left: int = _shop.ledger.for_sale(slot)
	_counts[slot] = clampi(_counts[slot] + by, 0, left)
	refresh()


func _on_pay() -> void:
	if ShopGoods.cost(_counts) <= 0:
		return
	_shop.request_buy.rpc_id(1, _counts)
	_counts = empty_basket()
	refresh()


## Writes the host's book and the basket into the labels.
func refresh() -> void:
	if _money == null:
		return
	var character: int = _player.character
	var money: int = _shop.ledger.money_of(character)
	var total: int = ShopGoods.cost(_counts)
	_money.text = tr("SHOP_MONEY") % money
	for slot: int in _count_labels.size():
		_counts[slot] = mini(_counts[slot], _shop.ledger.for_sale(slot))
		_count_labels[slot].text = str(_counts[slot])
	total = ShopGoods.cost(_counts)
	_total.text = tr("SHOP_TOTAL") % total
	_total.add_theme_color_override(&"font_color", WARN if total > money else PAPER)
	_pay.disabled = total <= 0 or total > money
	var owed: PackedStringArray = PackedStringArray()
	for slot: int in ShopGoods.ALL.size():
		var left: int = _shop.ledger.owed(character, slot)
		if left > 0:
			owed.append("%s ×%d" % [tr(ShopGoods.data(ShopGoods.ALL[slot]).name_key), left])
	_owed.text = tr("SHOP_OWED") % ", ".join(owed) if not owed.is_empty() else tr("SHOP_HINT")
