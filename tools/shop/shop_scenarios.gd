extends RefCounted
## What the shop bot does (not shipped): every public function is a scenario for `run=<name>`. Results are logged as
## "PASS ..." or "FAIL ..." lines; the run ends with "RESULT n passed, m failed".

var bot: Node
var passed: int = 0
var failed: int = 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		bot.log_("PASS " + what)
	else:
		failed += 1
		bot.log_("FAIL " + what)
		bot.shot("fail_" + what.left(30))


func _result() -> void:
	bot.log_("RESULT %d passed, %d failed" % [passed, failed])


# ---- helpers ------------------------------------------------------------------------------------------------

func _to_riverside() -> AzsShop:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	bot.main.call(&"_go_to_level", 12)
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside level")
	await bot.wait(5.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	bot.level().call(&"set_night", true)
	return bot.level().get(&"shop") as AzsShop


func _in_shop(shop: AzsShop, model_point: Vector3) -> Vector3:
	return shop.to_global(model_point)


func _goods(player: Player) -> Array[int]:
	var counts: Array[int] = [0, 0, 0, 0]
	for pair: Variant in ShopService.pockets_of([player]):
		counts[int(pair[1])] += 1
	return counts


## Stands in front of a shelf, on the customer's side, looks at it and presses E `times` times.
func _take_from(shop: AzsShop, good: int, stand: Vector3, times: int) -> void:
	var shelf: ShopShelf = shop.shelves[good]
	bot.teleport(_in_shop(shop, stand))
	await bot.wait(0.4)
	for i: int in times:
		bot.look_at_point(shelf.global_position)
		await bot.frames_(3)
		bot.log_("prompt at shelf %d: %s" % [good, bot._prompt()])
		await bot.tap(&"interact")
		await bot.wait(0.4)


## The menu lives on the root (not under Main): presses its Pay button the way a click does.
func _press_pay(menu: ShopMenu) -> bool:
	for node: Node in menu.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.text == bot.tr("SHOP_PAY") and not button.disabled:
			button.pressed.emit()
			return true
	return false


## A real left click (the use button), pressed and let go.
func _use_held() -> void:
	for down: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		Input.parse_input_event(click)
		for i: int in 4:
			await bot.get_tree().process_frame
	await bot.wait(0.5)


func _select_good(player: Player, good: int) -> bool:
	for slot: int in InventoryModel.SLOTS:
		var path: String = player.inventory.model.slots[slot]
		var item: WorldItem = player.get_node_or_null(NodePath(path)) as WorldItem if path != "" else null
		if item != null and ShopGoods.good_of(item.data) == good:
			player.inventory.ask_select(slot)
			await bot.wait(0.4)
			return true
	return false


# ---- scenarios ----------------------------------------------------------------------------------------------

## One player: the menu, paying, the limits, taking from the shelves, eating, then on to the steppe with the goods.
func shop() -> void:
	var shop_node: AzsShop = await _to_riverside()
	check(shop_node != null, "the shop is built in the riverside level")
	if shop_node == null:
		_result()
		return
	var me: Player = bot.player()
	var start_money: int = shop_node.ledger.money_of(me.character)
	bot.log_("character %d starts with %d" % [me.character, start_money])
	check(start_money == ShopGoods.money_at_start(me.character), "starting money is the character's own")
	bot.teleport(_in_shop(shop_node, Vector3(1576.5, 9.3, -97.6)))
	bot.look_at_point(_in_shop(shop_node, Vector3(1574.0, 10.2, -106.0)))
	await bot.wait(1.0)
	bot.shot("shop_hall")
	check(not is_instance_valid(shop_node.menu), "no menu away from the counter")
	await bot.go([_in_shop(shop_node, AzsShop.COUNTER_SPOT)], 0.9)
	await bot.wait_for(func() -> bool: return is_instance_valid(shop_node.menu), 3.0, "menu opens at the counter")
	check(is_instance_valid(shop_node.menu), "the menu opens on coming up to the counter")
	if not is_instance_valid(shop_node.menu):
		_result()
		return
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the mouse is free in the menu")
	var menu: ShopMenu = shop_node.menu
	# A basket the character can afford: two chocolates, a soda and the batteries (450 tg for Timur).
	var basket: PackedInt32Array = PackedInt32Array([1, 2, 0, 1])
	while ShopGoods.cost(basket) > start_money:
		basket[3] = 0
		basket[0] = 0
	for slot: int in basket.size():
		for n: int in basket[slot]:
			menu.call(&"_step", slot, 1)
	await bot.wait(0.3)
	bot.shot("menu_basket")
	check(_press_pay(menu), "Pay is pressed")
	await bot.wait(0.8)
	bot.shot("menu_paid")
	var spent: int = ShopGoods.cost(basket)
	check(shop_node.ledger.money_of(me.character) == start_money - spent, "the host took %d tg" % spent)
	check(shop_node.ledger.owed(me.character, ShopGoods.Good.CHOCOLATE) == basket[1], "the chocolates are owed")
	# More than the money: refused, nothing changes.
	var left: int = shop_node.ledger.money_of(me.character)
	shop_node.request_buy.rpc_id(1, PackedInt32Array([0, 0, 4, 0]))
	await bot.wait(0.5)
	check(shop_node.ledger.money_of(me.character) == left, "a basket over the money is refused")
	await bot.tap(&"pause")
	await bot.wait(0.4)
	check(not is_instance_valid(shop_node.menu), "Esc closes the menu")
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not me.input_locked, "the player walks and looks again")
	# Takes one chocolate more than paid for: the last press gives nothing.
	await _take_from(shop_node, ShopGoods.Good.CHOCOLATE, Vector3(1580.0, 9.3, -98.7), basket[1] + 1)
	bot.shot("took_chocolate")
	check(_goods(me)[ShopGoods.Good.CHOCOLATE] == basket[1], "took the paid chocolates and not one more (%d)" % _goods(me)[ShopGoods.Good.CHOCOLATE])
	check(shop_node.shelves[ShopGoods.Good.CHOCOLATE].count == ShopGoods.STOCK[ShopGoods.Good.CHOCOLATE] - basket[1], "the shelf shows fewer")
	await _take_from(shop_node, ShopGoods.Good.ENERGY, Vector3(1574.95, 9.3, -105.2), 1)
	check(_goods(me)[ShopGoods.Good.ENERGY] == 0, "nothing paid, no energy drink")
	if basket[0] > 0:
		await _take_from(shop_node, ShopGoods.Good.SODA, Vector3(1575.99, 9.3, -105.2), 1)
		bot.shot("took_soda")
		check(_goods(me)[ShopGoods.Good.SODA] == 1, "took the soda from the fridge")
	if basket[3] > 0:
		await _take_from(shop_node, ShopGoods.Good.BATTERY, Vector3(1582.35, 9.3, -98.5), 1)
		check(_goods(me)[ShopGoods.Good.BATTERY] == 1, "took the batteries from the counter")
	# Sweets calm: the stress is forced on for this.
	var stress: StressDirector = StressDirector.current
	stress.forced_active = true
	await bot.wait(0.3)
	stress.meters[me.get_multiplayer_authority()].value = 60.0
	await bot.wait(1.0)
	var before: float = stress.value_of(me.get_multiplayer_authority())
	check(await _select_good(me, ShopGoods.Good.CHOCOLATE), "a chocolate is in the hands")
	var held: WorldItem = me.inventory.held_item()
	bot.log_("held %s tool %s handler %s mouse %s" % [held.data.name_key if held != null else "-", held.data.tool if held != null else -1, ItemTools.handler_of(held), Input.mouse_mode])
	await _use_held()
	var after: float = stress.value_of(me.get_multiplayer_authority())
	bot.log_("stress %.1f -> %.1f after a chocolate" % [before, after])
	check(after <= before - ShopGoods.data(ShopGoods.Good.CHOCOLATE).calm + 1.0, "the chocolate took the stress down")
	check(_goods(me)[ShopGoods.Good.CHOCOLATE] == basket[1] - 1, "the eaten chocolate is gone")
	stress.forced_active = false
	# On to the steppe: what was bought goes along, in the same hands.
	var carried: Array[int] = _goods(me)
	bot.main.call(&"_go_to_level", 13)
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory, 60.0, "steppe level")
	await bot.wait(4.0)
	bot.log_("carried %s, now %s" % [carried, _goods(bot.player())])
	check(_goods(bot.player()) == carried, "the goods came along to the steppe")
	# The stress starts when Arman walks off to the tree.
	var s: SteppeStory = bot.story() as SteppeStory
	await bot.wait(1.0)
	check(not stress.active, "no stress before he leaves for the tree (phase %s)" % SteppeStory.Phase.keys()[s.phase])
	s.call(&"_enter", SteppeStory.Phase.LEAVES)
	await bot.wait(1.0)
	check(stress.active, "the stress is on once he leaves for the tree")
	await bot.wait(1.5)
	var bar: Control = bot.main.get_node_or_null(^"UI/Hud/StressBar") as Control
	check(bar != null and bar.visible, "the bar shows on the HUD")
	bot.shot("steppe_bar")
	_result()


## Screenshots of the thresholds (night, the hall of the shop and the dark road) and the heart attack.
func stress_levels() -> void:
	var shop_node: AzsShop = await _to_riverside()
	var me: Player = bot.player()
	var stress: StressDirector = StressDirector.current
	stress.forced_active = true
	bot.teleport(_in_shop(shop_node, Vector3(1577.0, 9.3, -98.0)))
	for value: float in [15.0, 50.0, 85.0, 100.0]:
		bot.look_at_point(_in_shop(shop_node, Vector3(1573.0, 10.4, -106.5)))
		stress.meters[me.get_multiplayer_authority()].value = value
		await bot.wait(2.2)
		bot.look_at_point(_in_shop(shop_node, Vector3(1573.0, 10.4, -106.5)))
		var fx: StressFx = stress.get_node(^"StressFx") as StressFx
		if value > StressMeter.PANIC_FROM:
			await bot.wait_for(func() -> bool: return fx.throb_now() > 0.85, 3.0, "a heartbeat")
		bot.shot("stress_%d" % int(value))
		bot.log_("shown %.1f band %s" % [(stress.get_node(^"StressFx") as StressFx).shown, StressMeter.Band.keys()[StressMeter.band_of(value)]])
	# Held at the top: the heart gives out.
	var seen: Array[bool] = [false]
	stress.heart_attack.connect(func(_peer: int) -> void: seen[0] = true)
	var clock: float = 0.0
	while clock < StressMeter.HEART_SECONDS + 3.0 and not me.is_dead:
		stress.meters[me.get_multiplayer_authority()].add(5.0)
		await bot.get_tree().physics_frame
		clock += 1.0 / 60.0
	await bot.wait(0.5)
	bot.shot("heart_attack")
	check(seen[0], "heart_attack fired")
	check(me.is_dead, "the player died of it after %.1f s at the top" % clock)
	_result()


# ---- two processes -------------------------------------------------------------------------------------------

## Two players at the till: the client pays and takes; the host's book and the client's hands agree. role=host|join.
func shop_net() -> void:
	if bot.role == "host":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(bot.out + "/../shop_board.json"))
	var script: GDScript = load("res://tools/qa/scenarios.gd") as GDScript
	var base: RefCounted = script.new() as RefCounted
	base.set(&"bot", bot)
	await base.call(&"_lobby")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside on both")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await bot.wait(6.0)
	var shop_node: AzsShop = bot.level().get(&"shop") as AzsShop
	var me: Player = bot.player()
	var start_money: int = shop_node.ledger.money_of(me.character)
	if bot.role == "join":
		bot.teleport(_in_shop(shop_node, Vector3(1578.6, 9.3, -97.9)))
		await bot.go([_in_shop(shop_node, AzsShop.COUNTER_SPOT)], 0.9)
		await bot.wait_for(func() -> bool: return is_instance_valid(shop_node.menu), 4.0, "menu (client)")
		check(is_instance_valid(shop_node.menu), "client: the menu opens")
		if is_instance_valid(shop_node.menu):
			shop_node.menu.call(&"_step", ShopGoods.Good.CHOCOLATE, 1)
			bot.shot("client_menu")
			_press_pay(shop_node.menu)
		await bot.wait(1.5)
		check(shop_node.ledger.money_of(me.character) == start_money - ShopGoods.PRICES[ShopGoods.Good.CHOCOLATE], "client: the host's book reached the client")
		await bot.tap(&"pause")
		await _take_from(shop_node, ShopGoods.Good.CHOCOLATE, Vector3(1580.0, 9.3, -98.7), 2)
		check(_goods(me)[ShopGoods.Good.CHOCOLATE] == 1, "client: one paid, one taken, the second press refused")
		bot.shot("client_took")
		# A forged request from the far end of the hall: the host refuses it (not at the counter).
		bot.teleport(_in_shop(shop_node, Vector3(1572.0, 9.3, -100.0)))
		await bot.wait(0.5)
		var money_now: int = shop_node.ledger.money_of(me.character)
		shop_node.request_buy.rpc_id(1, PackedInt32Array([1, 0, 0, 0]))
		await bot.wait(1.0)
		check(shop_node.ledger.money_of(me.character) == money_now, "client: a request away from the counter is refused")
		_post_done()
	else:
		await bot.wait_for(func() -> bool: return _board().get("done", false), 90.0, "client done")
		var client: Player = null
		for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
			if not node.is_multiplayer_authority():
				client = node as Player
		check(client != null, "host: the client is here")
		if client != null:
			check(shop_node.ledger.money_of(client.character) == ShopGoods.money_at_start(client.character) - ShopGoods.PRICES[ShopGoods.Good.CHOCOLATE], "host: the client's money is counted on the host")
			check(_goods(client)[ShopGoods.Good.CHOCOLATE] == 1, "host: the chocolate is in the client's hands on the host")
			check(shop_node.ledger.money_of(me.character) == start_money, "host: the host's own money is untouched")
	await bot.wait(2.0)
	_result()


func _post_done() -> void:
	var file: FileAccess = FileAccess.open(bot.out + "/../shop_board.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"done": true}))
		file.close()


func _board() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(bot.out + "/../shop_board.json")
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	return parsed as Dictionary if parsed is Dictionary else {}
