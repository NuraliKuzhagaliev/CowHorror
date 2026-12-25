extends GutTest
## What must never go wrong at the station: a tape on the floor stays there, nobody is locked out with an unpaid bill,
## a tape whose carrier is gone comes back to the living, and a save that is being put back is not written over.

var _level: Node3D
var _story: RiversideStory
var _shop: AzsShop
var _player: Player


func before_each() -> void:
	_level = add_child_autofree((load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate()) as Node3D
	_story = _level.get(&"story") as RiversideStory
	_shop = _level.get(&"shop") as AzsShop
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	_player.position = _model(1577.5, -102.0)
	add_child_autofree(_player)
	_story.intro.end()
	await wait_physics_frames(4)


func _model(x: float, z: float) -> Vector3:
	return RiversideKit.to_world(Vector3(x, 9.3, z))


func _tape() -> WorldItem:
	return ItemCatalog.carried(_player, ItemCatalog.TAPE)


func _until(done: Callable, seconds: float) -> bool:
	for tick: int in int(seconds * 60.0):
		if done.call():
			return true
		await wait_physics_frames(1)
	return done.call()


func test_a_dropped_tape_stays_where_it_fell() -> void:
	_shop.take(_player, ShopGoods.Good.TAPE)
	var tape: WorldItem = _tape()
	tape.release(_player.global_position + Vector3.UP * 0.5, Vector3.ZERO)
	await wait_physics_frames(60)
	assert_lt(tape.global_position.distance_to(_player.global_position), 2.0, "it lies at their feet")
	assert_eq(_shop.ledger.bill(), 100, "and is still on the bill")


func test_nobody_stays_locked_out() -> void:
	_story.shop_door.lock(true)
	_story._on_cashier_at_counter()
	_player.global_position = _model(1577.0, -94.5)
	assert_true(await _until(func() -> bool: return _story.phase == RiversideStory.Phase.PAID, RiversideStory.OUTSIDE_LIMIT + 2.0))
	assert_false(_story.shop_door.is_locked)
	assert_eq(_shop.ledger.purse, ShopGoods.purse_for(1) - 100)
	assert_not_null(_tape(), "he has brought them the tape")
	assert_eq(_story.narrator.heard.back(), "FR_I_PAY", "his line stays on the screen")
	assert_true(await _until(func() -> bool: return _story.narrator.heard.back() == "S4_ROAD", RiversideStory.READ_SECONDS + 1.0),
		"and the cashier answers after it")


func test_who_ran_out_with_the_tape_is_brought_back() -> void:
	_story.friend.place(_model(1578.6, -104.4), 0.0)
	_story._shop_step = 3
	_story._enter(RiversideStory.Phase.SHOPPING)
	_shop.take(_player, ShopGoods.Good.TAPE)
	_player.global_position = _model(1576.7, -99.3)
	assert_true(await _until(func() -> bool: return _story.phase == RiversideStory.Phase.CAUGHT, 0.5))
	_player.global_position = _model(1577.0, -95.6)
	await wait_seconds(CashierScare.run_seconds() + 0.4)
	assert_true(_shop.is_inside(_player.global_position), "back in the shop")
	assert_not_null(_tape())
	assert_eq(_shop.ledger.bill(), 100)


func test_the_tape_of_a_lost_carrier_comes_to_the_living() -> void:
	_shop.take(_player, ShopGoods.Good.TAPE)
	var tape: WorldItem = _tape()
	var team: Array[Player] = [_player]
	_shop.ledger.pay()
	assert_false(_shop.hand_over_tape(team), "they have it")
	tape.release(RiversideKit.to_world(Vector3(1500.0, 1.0, 0.0)), Vector3.ZERO)
	for good: ShopGoods.Good in [ShopGoods.Good.WATER, ShopGoods.Good.CHOCOLATE, ShopGoods.Good.ENERGY, ShopGoods.Good.WATER,
			ShopGoods.Good.CHOCOLATE, ShopGoods.Good.ENERGY, ShopGoods.Good.WATER]:
		_shop.take(_player, good)
	assert_true(_shop.hand_over_tape(team))
	assert_eq(_tape(), tape, "even with a full backpack")


func test_a_fuse_does_not_burn_on_the_shelf() -> void:
	var cracker: WorldItem = Graybox.item(_shop, "Cracker", load("res://game/items/data/firecrackers.tres") as ItemData, Vector3.ZERO)
	var fuse: int = cracker._fuse_id
	cracker.set_dormant(true)
	assert_ne(cracker._fuse_id, fuse)


func test_going_on_at_the_bridge_does_not_save() -> void:
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	watch_signals(service)
	_story.set_state({"phase": float(RiversideStory.Phase.CROSSING)})
	await wait_physics_frames(3)
	assert_eq(_story.phase, RiversideStory.Phase.CROSSING)
	assert_signal_not_emitted(service, "reached")
