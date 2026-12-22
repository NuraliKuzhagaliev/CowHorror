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


## The cashier's scene is over, he stands at the till; the story keeps out of the way (the scene itself: tools/qa).
func _till_is_open(shop: AzsShop) -> void:
	var ride: RiversideStory = bot.story() as RiversideStory
	ride.set_physics_process(false)
	ride.scare.skip()
	shop.open_till(true)
	await bot.wait(0.4)


func _in_shop(shop: AzsShop, model_point: Vector3) -> Vector3:
	return shop.to_global(model_point)


func _goods(player: Player) -> Array[int]:
	var counts: Array[int] = []
	counts.resize(ShopGoods.ALL.size())
	counts.fill(0)
	for row: Variant in ShopService.pockets_of([player]):
		var data: ItemData = ShopService.item_of_row(row)
		for good: ShopGoods.Good in ShopGoods.ALL:
			if ShopGoods.data(good) == data:
				counts[good] += 1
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
	var hand: WorldItem = player.inventory.hand_item()
	if hand != null and ShopGoods.good_of(hand.data) == good:
		return true
	for item: WorldItem in player.inventory.backpack_items():
		if ShopGoods.good_of(item.data) == good:
			player.inventory.ask_take_out(item)
			await bot.wait(0.4)
			return true
	return false


## Where a customer stands for each shelf (model coordinates).
func _stands() -> Dictionary[int, Vector3]:
	return {
		ShopGoods.Good.CHOCOLATE: Vector3(1580.3, 9.3, -98.3), ShopGoods.Good.SODA: Vector3(1574.95, 9.3, -105.1),
		ShopGoods.Good.ENERGY: Vector3(1575.8, 9.3, -105.1), ShopGoods.Good.WATER: Vector3(1576.4, 9.3, -105.1),
		ShopGoods.Good.BATTERY: Vector3(1582.35, 9.3, -98.2), ShopGoods.Good.FLASHLIGHT: Vector3(1582.8, 9.3, -98.2),
		ShopGoods.Good.TAPE: Vector3(1576.9, 9.3, -101.0), ShopGoods.Good.DOG_FOOD: Vector3(1574.4, 9.3, -100.6),
		ShopGoods.Good.SEEDS: Vector3(1579.0, 9.3, -100.3), ShopGoods.Good.FIRECRACKER: Vector3(1578.8, 9.3, -100.8),
		ShopGoods.Good.FLARE: Vector3(1579.0, 9.3, -101.6),
	}


# ---- scenarios ----------------------------------------------------------------------------------------------

## One player: the menu, paying, the limits, taking from the shelves, eating, then on to the steppe with the goods.
func shop() -> void:
	var shop_node: AzsShop = await _to_riverside()
	check(shop_node != null, "the shop is built in the riverside level")
	if shop_node == null:
		_result()
		return
	var me: Player = bot.player()
	var start_money: int = shop_node.ledger.purse
	bot.log_("character %d starts with %d" % [me.character, start_money])
	check(start_money == ShopGoods.START_PURSE, "the team starts with one purse")
	bot.teleport(_in_shop(shop_node, Vector3(1576.5, 9.3, -97.6)))
	bot.look_at_point(_in_shop(shop_node, Vector3(1574.0, 10.2, -106.0)))
	await bot.wait(1.0)
	bot.shot("shop_hall")
	var stands: Dictionary[int, Vector3] = _stands()
	# Two chocolates, a soda and batteries off the shelves, onto the bill.
	var basket: Dictionary[int, int] = {ShopGoods.Good.CHOCOLATE: 2, ShopGoods.Good.SODA: 1, ShopGoods.Good.BATTERY: 1, ShopGoods.Good.TAPE: 1}
	var spent: int = 0
	for good: int in basket:
		await _take_from(shop_node, good, stands[good], basket[good])
		bot.shot("took_%d" % good)
		check(_goods(me)[good] == basket[good], "took %d of %s (%d)" % [basket[good], bot.tr(ShopGoods.data(good).name_key), _goods(me)[good]])
		spent += basket[good] * ShopGoods.PRICES[good as ShopGoods.Good]
	check(shop_node.ledger.bill() == spent, "the bill comes to %d tg" % spent)
	check(shop_node.shelves[ShopGoods.Good.CHOCOLATE].count == ShopGoods.STOCK[ShopGoods.Good.CHOCOLATE] - 2, "the shelf shows fewer")
	check(not is_instance_valid(shop_node.menu), "nobody at the till, no menu")
	await _till_is_open(shop_node)
	bot.teleport(_in_shop(shop_node, Vector3(1578.4, 9.3, -98.3)))
	await bot.go([_in_shop(shop_node, AzsShop.COUNTER_SPOT)], 0.9, false, func() -> bool: return is_instance_valid(shop_node.menu))
	await bot.wait_for(func() -> bool: return is_instance_valid(shop_node.menu), 3.0, "menu opens at the counter")
	bot.log_("at the counter %s: till %s, bill %d, locked %s, scenes %s" % [shop_node.is_at_counter(me.global_position),
		shop_node.is_till_open, shop_node.ledger.bill(), me.input_locked, CutscenePlayer.is_any_running()])
	check(is_instance_valid(shop_node.menu), "the menu opens on coming up to the counter")
	if not is_instance_valid(shop_node.menu):
		_result()
		return
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the mouse is free in the menu")
	await bot.wait(0.3)
	bot.shot("menu_bill")
	shop_node.request_put_back.rpc_id(1, ShopGoods.ALL.find(ShopGoods.Good.BATTERY))
	await bot.wait(0.4)
	spent -= ShopGoods.PRICES[ShopGoods.Good.BATTERY]
	check(shop_node.ledger.bill() == spent and _goods(me)[ShopGoods.Good.BATTERY] == 0, "the batteries went back")
	await bot.tap(&"pause")
	await bot.wait(0.4)
	check(not is_instance_valid(shop_node.menu), "Esc closes the menu")
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not me.input_locked, "the player walks and looks again")
	bot.teleport(_in_shop(shop_node, Vector3(1577.5, 9.3, -103.0)))
	await bot.wait(0.4)
	bot.teleport(_in_shop(shop_node, AzsShop.COUNTER_SPOT + Vector3.UP * 0.1))
	await bot.wait_for(func() -> bool: return is_instance_valid(shop_node.menu), 3.0, "menu opens again")
	bot.shot("menu_again")
	check(_press_pay(shop_node.menu), "Pay is pressed")
	await bot.wait(0.8)
	check(shop_node.ledger.purse == start_money - spent, "the host took %d tg" % spent)
	check(not is_instance_valid(shop_node.menu) and not me.input_locked, "the menu closes when all is paid")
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
	check(_goods(me)[ShopGoods.Good.CHOCOLATE] == 1, "the eaten chocolate is gone")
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


## The goods of 2026-12-22: the full menu, the new shelves, seeds that shield from fear, a firecracker that bangs.
func shop_more() -> void:
	var shop_node: AzsShop = await _to_riverside()
	var me: Player = bot.player()
	# A test aid: enough money for one of each new thing (the till itself is what is checked).
	shop_node.ledger.purse = ShopGoods.START_PURSE
	var wanted: Array[int] = [ShopGoods.Good.SEEDS, ShopGoods.Good.FIRECRACKER, ShopGoods.Good.DOG_FOOD, ShopGoods.Good.FLARE, ShopGoods.Good.TAPE]
	# The new shelves, seen from the shop floor.
	bot.teleport(_in_shop(shop_node, Vector3(1578.4, 9.3, -100.6)))
	bot.look_at_point(_in_shop(shop_node, Vector3(1580.15, 10.0, -100.6)))
	await bot.wait(1.0)
	bot.shot("shelf_wing")
	bot.teleport(_in_shop(shop_node, Vector3(1580.6, 9.3, -103.2)))
	bot.look_at_point(_in_shop(shop_node, Vector3(1581.8, 9.7, -105.07)))
	await bot.wait(1.0)
	bot.shot("shelf_corner")
	var stands: Dictionary[int, Vector3] = _stands()
	var price: int = 0
	for good: int in wanted:
		await _take_from(shop_node, good, stands[good], 1)
		check(_goods(me)[good] == 1, "took the %s" % bot.tr(ShopGoods.data(good).name_key))
		price += ShopGoods.PRICES[good as ShopGoods.Good]
	await _till_is_open(shop_node)
	bot.teleport(_in_shop(shop_node, AzsShop.COUNTER_SPOT + Vector3.UP * 0.1))
	await bot.wait_for(func() -> bool: return is_instance_valid(shop_node.menu), 3.0, "menu opens at the counter")
	check(is_instance_valid(shop_node.menu), "the menu opens")
	if not is_instance_valid(shop_node.menu):
		_result()
		return
	await bot.wait(0.3)
	bot.shot("menu_all_goods")
	var panel: Control = shop_node.menu.get_node(^"Panel") as Control
	var view: Vector2 = shop_node.menu.get_viewport().get_visible_rect().size
	bot.log_("menu %s in %s" % [panel.get_global_rect(), view])
	check(Rect2(Vector2.ZERO, view).encloses(panel.get_global_rect()), "the whole menu fits the screen")
	check(_press_pay(shop_node.menu), "Pay is pressed")
	await bot.wait(0.8)
	check(shop_node.ledger.purse == ShopGoods.START_PURSE - price, "the host took %d tg" % price)
	# Seeds: a little fear off at once, and a while of less fear.
	var stress: StressDirector = StressDirector.current
	stress.forced_active = true
	await bot.wait(0.3)
	var peer: int = me.get_multiplayer_authority()
	stress.meters[peer].value = 50.0
	await bot.wait(0.5)
	var before: float = stress.value_of(peer)
	check(await _select_good(me, ShopGoods.Good.SEEDS), "the seeds are in the hands")
	await _use_held()
	var meter: StressMeter = stress.meters[peer]
	bot.log_("stress %.1f -> %.1f, shield %.2f for %.0f s" % [before, meter.value, meter.shield_share, meter.shield_left])
	check(meter.value <= before - ShopGoods.data(ShopGoods.Good.SEEDS).calm + 1.0, "the seeds took the fear down")
	check(meter.is_shielded() and is_equal_approx(meter.shield_share, ShopGoods.data(ShopGoods.Good.SEEDS).shield), "the seeds shield from fear")
	var shown_before: float = meter.value
	stress.add_stress(peer, 20.0)
	check(absf(meter.value - shown_before - 20.0 * (1.0 - meter.shield_share)) < 0.5, "a fright of 20 counts less (%.1f)" % (meter.value - shown_before))
	await bot.wait(0.6)
	var frame: ColorRect = bot.main.get_node_or_null(^"UI/Hud/StressBar/Frame") as ColorRect
	check(frame != null and frame.color == StressFx.SHIELD_COLOUR, "the bar's frame turns blue while shielded")
	bot.teleport(_in_shop(shop_node, Vector3(1577.0, 9.3, -98.0)))
	bot.look_at_point(_in_shop(shop_node, Vector3(1573.0, 10.4, -106.5)))
	await bot.wait(0.8)
	bot.shot("shielded_bar")
	stress.forced_active = false
	# A firecracker thrown goes off with a bang heard far around: the decoy.
	var heard: Array[float] = [0.0]
	NoiseSystem.current.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void: heard[0] = maxf(heard[0], radius))
	check(await _select_good(me, ShopGoods.Good.FIRECRACKER), "a firecracker is in the hands")
	bot.teleport(_in_shop(shop_node, Vector3(1576.0, 9.3, -92.0)))
	bot.look_at_point(_in_shop(shop_node, Vector3(1576.0, 9.5, -84.0)))
	await bot.wait(0.5)
	var eyes: Node3D = me.get_node(^"%Camera") as Node3D
	me.inventory._request_throw.rpc_id(1, 1.0, -eyes.global_basis.z)
	await bot.wait(1.9)
	bot.shot("firecracker_bang")
	await bot.wait(1.5)
	bot.log_("loudest noise after the throw: %.1f m" % heard[0])
	check(heard[0] >= ShopGoods.data(ShopGoods.Good.FIRECRACKER).burst_radius - 0.1, "the firecracker banged for the monsters to hear")
	check(_goods(me)[ShopGoods.Good.DOG_FOOD] == 1 and _goods(me)[ShopGoods.Good.FLARE] == 1, "dog food and the flare stay in the hands")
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
	var start_money: int = shop_node.ledger.purse
	if bot.role == "join":
		await _take_from(shop_node, ShopGoods.Good.TAPE, _stands()[ShopGoods.Good.TAPE], 1)
		await _take_from(shop_node, ShopGoods.Good.CHOCOLATE, _stands()[ShopGoods.Good.CHOCOLATE], 1)
		check(_goods(me)[ShopGoods.Good.CHOCOLATE] == 1 and shop_node.ledger.bill() == 200, "client: two things on the team's bill")
		# Out of the door unpaid: back on the shelf (then taken again).
		bot.teleport(_in_shop(shop_node, Vector3(1577.0, 9.3, -94.5)))
		await bot.wait(1.2)
		check(_goods(me)[ShopGoods.Good.TAPE] == 0 and shop_node.ledger.bill() == 0, "client: nothing unpaid leaves the shop")
		bot.shot("client_put_back")
		await _take_from(shop_node, ShopGoods.Good.TAPE, _stands()[ShopGoods.Good.TAPE], 1)
		_post("took")
		await bot.wait_for(func() -> bool: return shop_node.is_till_open, 20.0, "the till opens")
		check((bot.story() as RiversideStory).cashier.figure.visible, "client: the cashier is at the till")
		# From the far end of the hall the host refuses to take the money.
		shop_node.request_pay.rpc_id(1)
		await bot.wait(1.0)
		check(shop_node.ledger.purse == start_money, "client: a request away from the counter is refused")
		bot.teleport(_in_shop(shop_node, AzsShop.COUNTER_SPOT + Vector3.UP * 0.1))
		await bot.wait_for(func() -> bool: return is_instance_valid(shop_node.menu), 4.0, "menu (client)")
		check(is_instance_valid(shop_node.menu), "client: the menu opens")
		# The host has to see the teleported client at the counter before it takes the money.
		await bot.wait(0.6)
		bot.shot("client_menu")
		if is_instance_valid(shop_node.menu):
			_press_pay(shop_node.menu)
		await bot.wait(1.5)
		check(shop_node.ledger.purse == start_money - ShopGoods.PRICES[ShopGoods.Good.TAPE], "client: the host's book reached the client")
		_post("done")
	else:
		await bot.wait_for(func() -> bool: return _board().get("took", false), 90.0, "client took")
		await _till_is_open(shop_node)
		await bot.wait_for(func() -> bool: return _board().get("done", false), 90.0, "client done")
		var client: Player = null
		for node: Node in bot.get_tree().get_nodes_in_group(&"players"):
			if not node.is_multiplayer_authority():
				client = node as Player
		check(client != null, "host: the client is here")
		if client != null:
			check(shop_node.ledger.purse == start_money - ShopGoods.PRICES[ShopGoods.Good.TAPE], "host: the money is taken from the one purse")
			check(_goods(client)[ShopGoods.Good.TAPE] == 1, "host: the tape is in the client's hands on the host")
	await bot.wait(2.0)
	_result()


func _post(what: String) -> void:
	var file: FileAccess = FileAccess.open(bot.out + "/../shop_board.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"took": true, what: true}))
		file.close()


func _board() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(bot.out + "/../shop_board.json")
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	return parsed as Dictionary if parsed is Dictionary else {}
