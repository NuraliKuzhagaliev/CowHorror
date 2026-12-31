extends GutTest
## The petrol-station shop (the owner's list of 2026-12-21): one purse for the team; things are taken
## from the shelves onto the bill, which can always be paid; the book survives a save, and sweets calm.


func test_the_team_starts_with_one_purse() -> void:
	var book: ShopLedger = ShopLedger.new()
	assert_eq(book.purse, 500)
	_take(book, ShopGoods.Good.TAPE)
	_take(book, ShopGoods.Good.WATER)
	assert_eq(book.purse, 500, "nothing is paid for on taking it")
	assert_eq(book.bill(), 200)
	assert_eq(book.pay(), "")
	assert_eq(book.purse, 300)
	assert_eq(book.bill(), 0)


## The owner, 2026-12-25: 500 for one player and 200 for every further one.
func test_the_purse_grows_with_the_team() -> void:
	for row: Array in [[0, 500], [1, 500], [2, 700], [3, 900], [4, 1100], [9, 1100]]:
		assert_eq(ShopGoods.purse_for(row[0]), row[1], "%d players" % row[0])
		var book: ShopLedger = ShopLedger.new()
		book.fit_purse(row[0])
		assert_eq(book.purse, row[1])


func test_who_joins_before_paying_brings_money_and_who_leaves_takes_no_debt_along() -> void:
	var book: ShopLedger = ShopLedger.new()
	assert_false(book.fit_purse(1), "nothing new")
	assert_true(book.fit_purse(4))
	_take(book, ShopGoods.Good.FLASHLIGHT)
	_take(book, ShopGoods.Good.FLASHLIGHT)
	_take(book, ShopGoods.Good.DOG_FOOD)
	book.fit_purse(1)
	assert_eq(book.purse, 700, "what is on the bill, and the tape")
	assert_ne(_take(book, ShopGoods.Good.TAPE), -1)
	book.fit_purse(1)
	assert_eq(book.pay(), "")
	assert_eq(book.purse, 0)
	assert_false(book.fit_purse(4), "paid: nobody brings anything any more")
	assert_eq(book.purse, 0)


func test_the_purse_of_four_survives_a_save() -> void:
	var book: ShopLedger = ShopLedger.new()
	book.fit_purse(4)
	var again: ShopLedger = ShopLedger.new()
	again.set_state(JSON.parse_string(JSON.stringify(book.get_state())) as Dictionary)
	assert_eq(again.purse, 1100)


## The story needs the tape: the last money cannot go on anything else until one is taken.
func test_enough_is_kept_for_the_tape() -> void:
	var book: ShopLedger = ShopLedger.new()
	book.purse = 250
	assert_eq(book.refusal(_slot(ShopGoods.Good.FLASHLIGHT)), ShopLedger.ERR_TAPE)
	assert_eq(_take(book, ShopGoods.Good.FLASHLIGHT), -1)
	assert_eq(book.bill(), 0)
	assert_ne(_take(book, ShopGoods.Good.TAPE), -1)
	assert_ne(_take(book, ShopGoods.Good.WATER), -1, "with the tape taken the rest may go")
	assert_eq(book.refusal(_slot(ShopGoods.Good.ENERGY)), ShopLedger.ERR_MONEY)


func _slot(good: ShopGoods.Good) -> int:
	return ShopGoods.ALL.find(good)


func _take(book: ShopLedger, good: ShopGoods.Good) -> int:
	return book.take(_slot(good))


func test_the_shop_sells_the_seven_goods_of_the_script_and_each_loads() -> void:
	assert_eq(ShopGoods.ALL.size(), 7)
	assert_eq(ShopGoods.PRICES.size(), 7)
	for good: int in ShopGoods.ALL:
		var data: ItemData = ShopGoods.data(good)
		assert_not_null(data)
		assert_not_null(data.model)
		assert_eq(ShopGoods.good_of(data), good)
		assert_gt(ShopGoods.PRICES[good as ShopGoods.Good], 0)
		assert_gt(ShopGoods.STOCK[good as ShopGoods.Good], 0)
		assert_true(AzsShop.BOXES.has(good), "a box for %d" % good)
		assert_ne(tr("SHOP_TAKE_%d" % good), "SHOP_TAKE_%d" % good)
	assert_eq(ShopGoods.good_of(load("res://game/items/data/bottle.tres") as ItemData), -1)


func test_snacks_calm_and_shield() -> void:
	# The owner's note of 2026-12-22: an instant drop and a while of less fear, from seeds up to the energy drink.
	var snacks: Array[int] = [ShopGoods.Good.SEEDS, ShopGoods.Good.CHOCOLATE, ShopGoods.Good.SODA, ShopGoods.Good.ENERGY]
	var last: ItemData = null
	for good: int in snacks:
		var data: ItemData = ShopGoods.data(good)
		assert_eq(data.tool, ItemData.Tool.EAT)
		assert_gt(data.calm, 0.0)
		assert_gt(data.shield, 0.0)
		assert_lte(data.shield, StressMeter.SHIELD_MAX)
		assert_gt(data.shield_seconds, 0.0)
		if last != null:
			assert_gt(data.calm, last.calm)
			assert_gte(data.shield, last.shield)
		last = data
	assert_almost_eq(ShopGoods.data(ShopGoods.Good.CHOCOLATE).calm, 10.0, 0.01, "the owner's bar: -10")
	assert_almost_eq(ShopGoods.data(ShopGoods.Good.SODA).calm, 15.0, 0.01, "the owner's soda: -15")


func test_the_snacks_of_the_script_do_what_it_says() -> void:
	var bar: ItemData = ItemCatalog.data(&"bar")
	assert_eq(bar.energy, Stamina.MAXIMUM)
	assert_eq(bar.thrift, 0.5)
	assert_eq(bar.thrift_seconds, 60.0)
	var volt: ItemData = ItemCatalog.data(&"energy")
	assert_almost_eq(volt.haste, 0.15, 0.001)
	assert_eq(volt.haste_seconds, 40.0)
	assert_eq(ItemCatalog.data(&"water").calm, 40.0)
	var kurt: ItemData = ItemCatalog.data(ItemCatalog.KURT)
	assert_eq(kurt.hush_seconds, 45.0)
	for food: ItemData in [bar, volt, ItemCatalog.data(&"water")]:
		assert_eq(food.hush, 0.0, "only kurt makes the breath quieter")
	assert_eq([kurt.calm, kurt.energy, kurt.haste, kurt.thrift, kurt.shield], [0.0, 0.0, 0.0, 0.0, 0.0], "and does nothing else")


func test_the_other_goods_do_their_own_jobs() -> void:
	assert_eq(ShopGoods.data(ShopGoods.Good.BATTERY).tool, ItemData.Tool.BATTERY)
	var bang: ItemData = ShopGoods.data(ShopGoods.Good.FIRECRACKER)
	assert_eq(bang.tool, ItemData.Tool.FIRECRACKER)
	assert_gt(bang.burst_radius, 20.0, "a decoy heard far off")
	assert_gt(ShopGoods.data(ShopGoods.Good.FLARE).burn_seconds, 0.0)
	# The props-art dog knows its food by this path (the shared id `dog_food`).
	assert_eq(ShopGoods.DATA[ShopGoods.Good.DOG_FOOD], "res://game/items/data/dog_food.tres")
	assert_false(ShopGoods.data(ShopGoods.Good.DOG_FOOD).is_heavy)


func test_the_purse_buys_the_basics_but_not_everything() -> void:
	var everything: int = 0
	for good: int in ShopGoods.ALL:
		everything += ShopGoods.PRICES[good as ShopGoods.Good] * ShopGoods.STOCK[good as ShopGoods.Good]
	assert_lt(ShopGoods.purse_for(4), everything)
	var book: ShopLedger = ShopLedger.new()
	for good: ShopGoods.Good in [ShopGoods.Good.TAPE, ShopGoods.Good.FLASHLIGHT, ShopGoods.Good.DOG_FOOD]:
		assert_ne(_take(book, good), -1)
	assert_eq(book.pay(), "")


## However the shelves are emptied, the bill never comes to more than the purse, and the tape stays within reach.
func test_the_bill_can_always_be_paid() -> void:
	seed(4)
	for round_number: int in 40:
		var book: ShopLedger = ShopLedger.new()
		for step: int in 60:
			book.take(randi_range(0, ShopGoods.ALL.size() - 1))
		assert_lte(book.bill(), book.purse)
		if not book.has_tape():
			assert_ne(_take(book, ShopGoods.Good.TAPE), -1)
		assert_eq(book.pay(), "")


func test_nothing_or_no_tape_is_not_paid_for() -> void:
	var book: ShopLedger = ShopLedger.new()
	assert_eq(book.pay(), ShopLedger.ERR_EMPTY)
	_take(book, ShopGoods.Good.WATER)
	assert_eq(book.pay(), ShopLedger.ERR_NO_TAPE)
	assert_eq(book.purse, ShopGoods.purse_for(1))


func test_nobody_takes_more_than_the_shop_has() -> void:
	var book: ShopLedger = ShopLedger.new()
	book.purse = 10000
	for number: int in ShopGoods.STOCK[ShopGoods.Good.TAPE]:
		assert_ne(_take(book, ShopGoods.Good.TAPE), -1)
	assert_eq(_take(book, ShopGoods.Good.TAPE), -1)
	assert_eq(book.refusal(_slot(ShopGoods.Good.TAPE)), ShopLedger.ERR_STOCK)
	assert_eq(book.take(-1), -1)
	assert_eq(book.take(99), -1)


func test_unpaid_goes_back_paid_does_not() -> void:
	var book: ShopLedger = ShopLedger.new()
	var slot: int = _slot(ShopGoods.Good.CHOCOLATE)
	var index: int = book.take(slot)
	assert_true(book.put_back(slot, index))
	assert_eq(book.on_shelf(slot), ShopGoods.STOCK[ShopGoods.Good.CHOCOLATE])
	assert_false(book.put_back(slot, index), "it is there already")
	index = book.take(slot)
	_take(book, ShopGoods.Good.TAPE)
	book.pay()
	assert_false(book.put_back(slot, index), "paid for: theirs")
	assert_false(book.put_back(-1, 0))
	assert_false(book.put_back(slot, 99))


func test_one_eaten_thing_is_charged_alone() -> void:
	var book: ShopLedger = ShopLedger.new()
	var slot: int = _slot(ShopGoods.Good.WATER)
	var index: int = book.take(slot)
	book.charge(slot, index)
	book.charge(slot, index)
	assert_eq(book.purse, ShopGoods.purse_for(1) - 100, "once only")
	assert_eq(book.bill(), 0)


func test_the_book_survives_a_save_through_json() -> void:
	var book: ShopLedger = ShopLedger.new()
	_take(book, ShopGoods.Good.TAPE)
	book.pay()
	_take(book, ShopGoods.Good.CHOCOLATE)
	var again: ShopLedger = ShopLedger.new()
	again.set_state(JSON.parse_string(JSON.stringify(book.get_state())) as Dictionary)
	assert_eq(again.purse, book.purse)
	assert_eq(again.count(_slot(ShopGoods.Good.TAPE), ShopLedger.Where.PAID), 1)
	assert_eq(again.unpaid(), book.unpaid())


func test_a_book_of_the_old_shop_keeps_the_tape() -> void:
	var rows: Array = []
	for good: int in ShopLedger.OLD_ROWS:
		rows.append([ShopLedger.Where.PAID, 0] if good == ShopGoods.Good.TAPE else [0, 0])
	var book: ShopLedger = ShopLedger.new()
	book.set_state({"purse": 1500, "things": rows})
	assert_eq(book.purse, ShopGoods.purse_for(4), "no richer than the richest team")
	assert_eq(book.on_shelf(_slot(ShopGoods.Good.KURT)), ShopGoods.STOCK[ShopGoods.Good.KURT])
	assert_eq(book.count(_slot(ShopGoods.Good.TAPE), ShopLedger.Where.PAID), 1)
	assert_eq(book.bill(), 0)


func test_a_broken_save_does_not_break_the_book() -> void:
	var book: ShopLedger = ShopLedger.new()
	book.set_state({"purse": -40, "things": [["x", 7, NAN], 5, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]]})
	assert_eq(book.purse, 0)
	assert_eq(book.where(0, 0), ShopLedger.Where.SHELF)
	assert_eq(book.where(0, 1), ShopLedger.Where.PAID, "too big a number is the last state")
	book.set_state({"purse": "rich", "things": "none"})
	assert_eq(book.purse, ShopGoods.purse_for(1))
	assert_eq(book.bill(), 0)


func test_full_hands_take_nothing() -> void:
	var model: InventoryModel = InventoryModel.new()
	assert_true(AzsShop.has_room(model, false))
	for index: int in InventoryModel.CAPACITY + 1:
		model.add("thing%d" % index, false)
	assert_false(AzsShop.has_room(model, false))
	assert_false(model.has("trial"), "the trial does not change the real model")


func test_pockets_go_on_but_never_into_the_shop_level_or_a_reload() -> void:
	assert_true(ShopService.hands_out(ShopService.SHOP_LEVEL, "res://levels/steppe_road/steppe_road.tscn"))
	assert_false(ShopService.hands_out("res://levels/steppe_road/steppe_road.tscn", "res://levels/steppe_road/steppe_road.tscn"))
	assert_false(ShopService.hands_out("", ShopService.SHOP_LEVEL))


func test_pocket_rows_name_items_and_old_saves_still_read() -> void:
	assert_eq(ItemCatalog.id_of(ShopService.item_of_row([1, "tape", 1.0])), ItemCatalog.TAPE)
	assert_eq(ItemCatalog.id_of(ShopService.item_of_row([1, float(ShopGoods.Good.SODA)])), &"soda")
	assert_null(ShopService.item_of_row([1, "camcorder", 1.0]), "the chapters give the camcorder themselves")
	assert_null(ShopService.item_of_row([1, 99]))
	assert_null(ShopService.item_of_row([1, "../../core/main"]))
	assert_null(ShopService.item_of_row("junk"))


## The list and the first motion of what lies there reach a guest in the same moment, before the guest has built any of it: until the host has
## handed them out nothing of it falls, so nothing is told of it.
func test_what_comes_along_hangs_still_until_it_is_handed_out() -> void:
	var before: ChapterDirector = ChapterDirector.current
	var chapter: ChapterDirector = add_child_autofree(ChapterDirector.new())
	ChapterDirector.current = chapter
	var service: ShopService = add_child_autofree(ShopService.new())
	service.set_process(false)
	var level: Node3D = add_child_autofree(Node3D.new())
	level.scene_file_path = "res://levels/steppe_road/steppe_road.tscn"
	chapter.set_flag(ShopService.FLAG, {level.scene_file_path: [[0, "soda", 1.0], [0, "tape", 1.0]]})
	service._hand_out_left = 1.0
	service._level = level
	service._build(level)
	var thing: WorldItem = level.get_node(^"ShopPocket/Pocket0") as WorldItem
	var at: Vector3 = thing.global_position
	await wait_physics_frames(20)
	assert_almost_eq(thing.global_position, at, Vector3.ONE * 0.001)
	service._hand_out()
	await wait_physics_frames(20)
	assert_lt(thing.global_position.y, at.y - 0.1, "nobody took it: then it falls")
	ChapterDirector.current = before
