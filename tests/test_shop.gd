extends GutTest
## The petrol-station shop (the owner's list of 2026-12-21): one purse for the team, the till checks the sum
## and the stock, a player takes no more than they paid for, the book survives a save, and sweets calm.


func test_the_team_starts_with_one_purse() -> void:
	var book: ShopLedger = ShopLedger.new()
	assert_eq(book.purse, 1200)
	assert_eq(book.buy(0, _basket({ShopGoods.Good.TAPE: 1})), "")
	assert_eq(book.buy(3, _basket({ShopGoods.Good.WATER: 1})), "")
	assert_eq(book.purse, 1000, "two characters paid from the same purse")


## The story needs the tape: the last money cannot go on anything else until one is bought.
func test_the_till_keeps_enough_for_the_tape() -> void:
	var book: ShopLedger = ShopLedger.new()
	book.purse = 250
	assert_eq(book.buy(0, _basket({ShopGoods.Good.FLASHLIGHT: 1})), ShopLedger.ERR_TAPE)
	assert_eq(book.purse, 250)
	assert_eq(book.buy(0, _basket({ShopGoods.Good.TAPE: 1})), "")
	assert_eq(book.buy(1, _basket({ShopGoods.Good.WATER: 1})), "", "with the tape bought the rest may go")
	assert_eq(book.purse, 50)


func _basket(wanted: Dictionary) -> PackedInt32Array:
	var counts: PackedInt32Array = PackedInt32Array()
	for good: int in ShopGoods.ALL:
		counts.append(int(wanted.get(good, 0)))
	return counts


func test_the_shop_sells_eleven_goods_and_each_loads() -> void:
	assert_eq(ShopGoods.ALL.size(), 11)
	assert_eq(ShopGoods.Good.size(), ShopGoods.ALL.size())
	for good: int in ShopGoods.ALL:
		var data: ItemData = ShopGoods.data(good)
		assert_not_null(data)
		assert_not_null(data.model)
		assert_eq(ShopGoods.good_of(data), good)
		assert_gt(ShopGoods.PRICES[good as ShopGoods.Good], 0)
		assert_gt(ShopGoods.STOCK[good as ShopGoods.Good], 0)
		assert_true(AzsShop.SHELVES.has(good), "a shelf for %d" % good)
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
	assert_lt(ShopGoods.START_PURSE, everything)
	var basics: PackedInt32Array = _basket({ShopGoods.Good.TAPE: 1, ShopGoods.Good.FLASHLIGHT: 2, ShopGoods.Good.DOG_FOOD: 1, ShopGoods.Good.WATER: 2})
	assert_eq(ShopLedger.new().buy(0, basics), "")


func test_paying_takes_the_money() -> void:
	var book: ShopLedger = ShopLedger.new()
	var start: int = book.purse
	assert_eq(book.buy(0, PackedInt32Array([1, 1, 0, 0])), "")
	assert_eq(book.purse, start - ShopGoods.PRICES[ShopGoods.Good.SODA] - ShopGoods.PRICES[ShopGoods.Good.CHOCOLATE])
	assert_eq(book.owed(0, ShopGoods.Good.SODA), 1)


func test_too_dear_or_empty_basket_is_refused_and_changes_nothing() -> void:
	var book: ShopLedger = ShopLedger.new()
	var full: PackedInt32Array = _basket({ShopGoods.Good.FLASHLIGHT: 4, ShopGoods.Good.FLARE: 2})
	assert_eq(book.buy(2, full), ShopLedger.ERR_MONEY)
	assert_eq(book.buy(2, PackedInt32Array([0, 0, 0, 0])), ShopLedger.ERR_EMPTY)
	assert_eq(book.buy(2, PackedInt32Array([-5, 0, 0, 0])), ShopLedger.ERR_EMPTY, "no negative counts")
	assert_eq(book.purse, ShopGoods.START_PURSE)


func test_nobody_buys_more_than_the_shop_has() -> void:
	var book: ShopLedger = ShopLedger.new()
	var stock: int = ShopGoods.STOCK[ShopGoods.Good.ENERGY]
	assert_eq(book.buy(3, PackedInt32Array([0, 0, stock - 1, 0])), "")
	assert_eq(book.buy(1, PackedInt32Array([0, 0, 2, 0])), ShopLedger.ERR_STOCK)
	assert_eq(book.buy(1, PackedInt32Array([0, 0, 1, 0])), "")
	assert_eq(book.for_sale(ShopGoods.Good.ENERGY), 0)


func test_take_no_more_than_paid_less_is_fine() -> void:
	var book: ShopLedger = ShopLedger.new()
	assert_false(book.take(0, ShopGoods.Good.CHOCOLATE), "nothing paid, nothing taken")
	assert_eq(book.buy(0, PackedInt32Array([0, 2, 0, 0])), "")
	assert_true(book.take(0, ShopGoods.Good.CHOCOLATE))
	assert_eq(book.owed(0, ShopGoods.Good.CHOCOLATE), 1, "taking less than paid is fine")
	assert_true(book.take(0, ShopGoods.Good.CHOCOLATE))
	assert_false(book.take(0, ShopGoods.Good.CHOCOLATE), "never more than paid")
	assert_false(book.take(1, ShopGoods.Good.CHOCOLATE), "one character's purchase is not another's")
	assert_false(book.take(0, ShopGoods.Good.SODA), "paid for chocolate, not for soda")
	assert_eq(book.on_shelf(ShopGoods.Good.CHOCOLATE), ShopGoods.STOCK[ShopGoods.Good.CHOCOLATE] - 2)


func test_a_bad_index_is_refused() -> void:
	var book: ShopLedger = ShopLedger.new()
	assert_false(book.take(0, -1))
	assert_false(book.take(0, 99))


func test_the_book_survives_a_save_through_json() -> void:
	var book: ShopLedger = ShopLedger.new()
	book.buy(1, PackedInt32Array([1, 2, 0, 1]))
	book.take(1, ShopGoods.Good.CHOCOLATE)
	var text: String = JSON.stringify(book.get_state())
	var again: ShopLedger = ShopLedger.new()
	again.set_state(JSON.parse_string(text) as Dictionary)
	assert_eq(again.purse, book.purse)
	assert_eq(again.owed(1, ShopGoods.Good.CHOCOLATE), 1)
	assert_eq(again.owed(1, ShopGoods.Good.BATTERY), 1)


func test_a_broken_save_does_not_break_the_book() -> void:
	var book: ShopLedger = ShopLedger.new()
	book.set_state({"purse": -40, "x": 5, "2": {"paid": "lots"}, "-1": {}})
	assert_eq(book.purse, 0)
	assert_eq(book.owed(2, 0), 0)
	book.set_state({"purse": "rich"})
	assert_eq(book.purse, ShopGoods.START_PURSE)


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
