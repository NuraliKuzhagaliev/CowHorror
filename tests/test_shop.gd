extends GutTest
## The petrol-station shop (the owner's list of 2026-12-21): everybody has their own money, the till checks the sum
## and the stock, a player takes no more than they paid for, the book survives a save, and sweets calm.


func test_every_character_starts_with_a_different_sum() -> void:
	var sums: Array[int] = []
	for character: int in PlayerRegistry.CHARACTERS.size():
		var money: int = ShopGoods.money_at_start(character)
		assert_gt(money, 0)
		assert_false(sums.has(money), "two characters with %d" % money)
		sums.append(money)


func test_the_shop_sells_four_goods_and_each_loads() -> void:
	assert_eq(ShopGoods.ALL.size(), 4)
	for good: int in ShopGoods.ALL:
		var data: ItemData = ShopGoods.data(good)
		assert_not_null(data)
		assert_not_null(data.model)
		assert_eq(ShopGoods.good_of(data), good)
		assert_gt(ShopGoods.PRICES[good as ShopGoods.Good], 0)
	assert_eq(ShopGoods.good_of(load("res://game/items/data/bottle.tres") as ItemData), -1)


func test_sweets_calm_and_the_battery_charges_the_light() -> void:
	for good: int in [ShopGoods.Good.SODA, ShopGoods.Good.CHOCOLATE, ShopGoods.Good.ENERGY]:
		var data: ItemData = ShopGoods.data(good)
		assert_eq(data.tool, ItemData.Tool.EAT)
		assert_gt(data.calm, 0.0)
	assert_gt(ShopGoods.data(ShopGoods.Good.CHOCOLATE).calm, ShopGoods.data(ShopGoods.Good.ENERGY).calm)
	assert_eq(ShopGoods.data(ShopGoods.Good.BATTERY).tool, ItemData.Tool.BATTERY)


func test_paying_takes_the_money() -> void:
	var book: ShopLedger = ShopLedger.new()
	var start: int = book.money_of(0)
	assert_eq(book.buy(0, PackedInt32Array([1, 1, 0, 0])), "")
	assert_eq(book.money_of(0), start - ShopGoods.PRICES[ShopGoods.Good.SODA] - ShopGoods.PRICES[ShopGoods.Good.CHOCOLATE])
	assert_eq(book.owed(0, ShopGoods.Good.SODA), 1)


func test_too_dear_or_empty_basket_is_refused_and_changes_nothing() -> void:
	var book: ShopLedger = ShopLedger.new()
	var poorest: int = 2
	var money: int = book.money_of(poorest)
	var too_many: int = money / ShopGoods.PRICES[ShopGoods.Good.ENERGY] + 1
	assert_eq(book.buy(poorest, PackedInt32Array([0, 0, too_many, 0])), ShopLedger.ERR_MONEY)
	assert_eq(book.money_of(poorest), money)
	assert_eq(book.buy(poorest, PackedInt32Array([0, 0, 0, 0])), ShopLedger.ERR_EMPTY)
	assert_eq(book.buy(poorest, PackedInt32Array([-5, 0, 0, 0])), ShopLedger.ERR_EMPTY, "no negative counts")
	assert_eq(book.money_of(poorest), money)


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
	assert_eq(again.money_of(1), book.money_of(1))
	assert_eq(again.owed(1, ShopGoods.Good.CHOCOLATE), 1)
	assert_eq(again.owed(1, ShopGoods.Good.BATTERY), 1)
	assert_eq(again.money_of(0), ShopGoods.money_at_start(0), "a character who bought nothing keeps the starting sum")


func test_a_broken_save_does_not_break_the_book() -> void:
	var book: ShopLedger = ShopLedger.new()
	book.set_state({"x": 5, "2": {"money": -40, "paid": "lots"}, "-1": {}})
	assert_eq(book.money_of(2), 0)
	assert_eq(book.owed(2, 0), 0)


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
