extends GutTest
## The shop of the petrol station in the level (the script of 2026-12-22): nobody at the till, the toilet locked, things
## taken onto the bill, nothing unpaid leaves; whoever makes for the door with the tape is caught; it is paid, and the
## way is free.

var _level: Node3D
var _story: RiversideStory
var _shop: AzsShop
var _player: Player


func before_all() -> void:
	_level = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	_story = _level.get(&"story") as RiversideStory
	_shop = _level.get(&"shop") as AzsShop
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	_player.position = _model(1577.5, -102.0)
	add_child(_player)
	await wait_physics_frames(4)


func after_all() -> void:
	_player.free()
	_level.free()


func _model(x: float, z: float) -> Vector3:
	return RiversideKit.to_world(Vector3(x, 9.3, z))


func _stand(x: float, z: float) -> void:
	_player.global_position = _model(x, z)
	_player.velocity = Vector3.ZERO


func _until(done: Callable, seconds: float) -> bool:
	for tick: int in int(seconds * 60.0):
		if done.call():
			return true
		await wait_physics_frames(1)
	return done.call()


func test_1_nobody_is_there_and_the_notes_can_be_read() -> void:
	assert_false(_story.cashier.figure.visible, "nobody at the till")
	assert_true((_level.get_node(RiversideStory.DOOR_PATH) as Door).is_locked, "the toilet is locked")
	assert_false(_shop.is_till_open)
	for note_name: String in ["NoteCashier", "NoteMissing"]:
		var note: NoteSheet = _shop.get_node(NodePath(note_name)) as NoteSheet
		assert_not_null(note, note_name)
		assert_ne(tr(note.text_key), note.text_key)
	for good: int in ShopGoods.ALL:
		var at: Vector3 = _shop.shelves[good].global_position
		assert_true(_shop.is_inside(at), "%d lies in the shop" % good)


func test_2_the_glass_door_opens_by_itself_and_shuts() -> void:
	var door: Door = _story.shop_door
	_stand(1576.7, -98.9)
	assert_true(await _until(func() -> bool: return door.is_open, 1.0), "open for whoever comes")
	_stand(1577.5, -103.0)
	assert_true(await _until(func() -> bool: return not door.is_open, 1.5), "shut behind them")


func test_3_what_is_not_paid_stays_in_the_shop() -> void:
	_shop.take(_player, ShopGoods.Good.CHOCOLATE)
	await wait_physics_frames(2)
	assert_eq(_shop.ledger.bill(), 100)
	assert_not_null(ItemCatalog.carried(_player, &"chocolate"))
	_stand(1577.0, -94.5)
	assert_true(await _until(func() -> bool: return _shop.ledger.bill() == 0, 1.5))
	assert_null(ItemCatalog.carried(_player, &"chocolate"), "out of the hands, back on its shelf")
	assert_eq(_shop.ledger.on_shelf(ShopGoods.ALL.find(ShopGoods.Good.CHOCOLATE)), ShopGoods.STOCK[ShopGoods.Good.CHOCOLATE])


func test_4_the_cashier_catches_the_one_with_the_tape() -> void:
	_stand(1577.5, -103.0)
	_story.friend.dismount(Transform3D(Basis.IDENTITY, _model(1565.5, -97.3)))
	_story.friend.place(_model(1578.6, -104.4), 0.0)
	_story._shop_step = 3
	_story._enter(RiversideStory.Phase.SHOPPING)
	_stand(1576.7, -99.3)
	await wait_physics_frames(10)
	assert_eq(_story.phase, RiversideStory.Phase.SHOPPING, "without the tape nobody comes")
	_stand(1577.5, -103.0)
	_shop.take(_player, ShopGoods.Good.TAPE)
	_shop.take(_player, ShopGoods.Good.WATER)
	await wait_physics_frames(10)
	assert_eq(_story.phase, RiversideStory.Phase.SHOPPING, "not near the door yet")
	_stand(1576.7, -99.3)
	assert_true(await _until(func() -> bool: return _story.phase == RiversideStory.Phase.CAUGHT, 0.5))
	assert_true(_story.shop_door.is_locked)
	await wait_seconds(CashierScare.run_seconds() + 0.3)
	var figure: Node3D = _story.cashier.figure
	assert_true(figure.visible)
	assert_lt(figure.global_position.distance_to(RiversideKit.to_world(CashierScare.RUN[4])), 0.2, "he stands in the way")
	assert_true(_story.scare._is_black)
	var apart: Vector3 = _player.global_position - figure.global_position
	assert_between(Vector2(apart.x, apart.z).length(), 0.7, 2.5, "nobody stands inside him, nobody was thrown away")
	assert_false(_story.shop_door.is_open, "the door has fallen shut")
	assert_true(await _until(func() -> bool: return _story.phase == RiversideStory.Phase.TALK, 6.0))
	assert_false(_story.scare._is_black, "his own look again")
	assert_true(await _until(func() -> bool: return _story.phase == RiversideStory.Phase.PAYING, 25.0))
	assert_true(_story.cashier.is_at_counter)
	for key: String in ["S4_HEY", "S4_SORRY", "S4_COUNTER"]:
		assert_has(_story.narrator.heard, key)


func test_5_the_bill_is_paid_and_the_way_is_free() -> void:
	_shop.request_pay()
	assert_eq(_shop.ledger.bill(), 200, "not from the other end of the hall")
	var spot: Vector3 = AzsShop.COUNTER_SPOT
	_stand(spot.x, spot.z)
	assert_true(await _until(func() -> bool: return is_instance_valid(_shop.menu), 1.0), "the till's menu opens")
	_shop.request_put_back(ShopGoods.ALL.find(ShopGoods.Good.TAPE))
	assert_eq(_shop.ledger.bill(), 200, "the tape stays")
	_shop.request_pay()
	assert_eq(_shop.ledger.purse, ShopGoods.START_PURSE - 200)
	assert_eq(_story.phase, RiversideStory.Phase.PAID)
	assert_false(_story.shop_door.is_locked)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(_shop.menu), "nothing left to pay")
	assert_true(await _until(func() -> bool: return _story.phase == RiversideStory.Phase.TO_DOOR, 20.0), "Arman goes to the toilet")
	_stand(1577.0, -94.5)
	await wait_seconds(0.8)
	assert_not_null(ItemCatalog.carried(_player, ItemCatalog.TAPE), "paid for: it goes out with them")


## The dog's own bowl: food in it, the dog comes and eats, and the chapter remembers it.
func test_6_the_dog_is_fed_at_its_bowl() -> void:
	var dog: StrayDog = _level.get(&"dog") as StrayDog
	assert_true(dog._bowl_at.is_finite())
	assert_false(dog._food.visible, "the bowl is empty")
	assert_eq(dog.get_state()["fed"], false)
	_stand(1577.5, -103.0)
	_shop.take(_player, ShopGoods.Good.DOG_FOOD)
	await wait_physics_frames(2)
	_player.inventory.ask_take_out(ItemCatalog.carried(_player, &"dog_food"))
	await wait_physics_frames(2)
	assert_true(StrayDog.is_food(_player.inventory.held_item()), "the food is in the hand")
	assert_true(dog._has_food(_player))
	dog._bowl_feed.completed.emit(_player)
	assert_eq(dog.state, StrayDog.State.EATING)
	assert_true(dog._food.visible, "there is food in the bowl")
	await wait_physics_frames(3)
	assert_true(await _until(func() -> bool: return dog._speed == 0.0, 4.0))
	assert_lt(dog.global_position.distance_to(dog._bowl_at), 0.8, "it eats out of the bowl")
	await wait_seconds(0.6)
	var to_bowl: Vector3 = dog._bowl_at - dog.global_position
	assert_gt(dog.global_basis.z.normalized().dot(Vector3(to_bowl.x, 0.0, to_bowl.z).normalized()), 0.9, "with its head to it")
	assert_eq(dog.get_state()["fed"], true)
	assert_true(await _until(func() -> bool: return dog.state == StrayDog.State.FOLLOWING, 12.0), "and follows them")
