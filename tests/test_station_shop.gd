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


func test_1_nobody_is_there_and_the_boxes_are_full() -> void:
	assert_false(_story.cashier.figure.visible, "nobody at the till")
	assert_true((_level.get_node(RiversideStory.DOOR_PATH) as Door).is_locked, "the toilet is locked")
	assert_false(_shop.is_till_open)
	for good: int in ShopGoods.ALL:
		assert_eq(_shop.shelves[good].stock(), ShopGoods.STOCK[good as ShopGoods.Good], "as many of %d as lie in its box" % good)
		var at: Vector3 = _shop.shelves[good].global_position
		assert_true(_shop.is_inside(at), "%d lies in the shop" % good)


func test_1b_a_box_empties_piece_by_piece() -> void:
	var box: ShopShelf = _shop.shelves[ShopGoods.Good.KURT]
	_shop.take(_player, ShopGoods.Good.KURT)
	await wait_physics_frames(2)
	assert_not_null(ItemCatalog.carried(_player, ItemCatalog.KURT))
	assert_false(box.piece(0).visible, "one is gone from the box")
	assert_true(box.piece(1).visible)
	_shop._put_back(ShopGoods.ALL.find(ShopGoods.Good.KURT), 0)
	_shop._publish()
	assert_true(box.piece(0).visible, "put back")


## The purse is that of the players in the world; the watch looks a few times a second.
func test_1c_the_purse_follows_the_team_until_it_is_paid() -> void:
	await wait_seconds(AzsShop.WATCH_EVERY + 0.1)
	assert_eq(_shop.ledger.purse, 500)
	var mate: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	mate.name = "2"
	add_child(mate)
	await wait_seconds(AzsShop.WATCH_EVERY + 0.1)
	assert_eq(_shop.ledger.purse, 700)
	mate.free()
	await wait_seconds(AzsShop.WATCH_EVERY + 0.1)
	assert_eq(_shop.ledger.purse, 500)


## The notice hangs outside on the glass door and is read aloud once by whoever stands before it; the cashier's note lies on
## his counter.
func test_1d_the_notice_hangs_on_the_door_and_the_note_lies_on_the_counter() -> void:
	_story._enter(RiversideStory.Phase.SHOPPING)
	var notice: Node3D = _story.notes.notice
	var out: Vector3 = notice.global_basis.z
	assert_almost_eq(out.y, 0.0, 0.01)
	var inside: Vector3 = RiversideKit.to_world(Vector3(1576.7, 9.2, -99.9))
	assert_lt(out.dot(inside - notice.global_position), 0.0, "it is turned to the yard")
	assert_true((_story.shop_door.get_node(^"Panel") as Node).is_ancestor_of(notice), "it goes with the door")
	_player.global_position = inside + Vector3.UP * 0.1
	_player.rotation.y = PathWalker.yaw_of(notice.global_position - _player.global_position)
	await wait_physics_frames(3)
	assert_does_not_have(_story.narrator.heard, "S3_FLYER", "not from behind it")
	var before: Vector3 = notice.global_position + out * 2.0
	_player.global_position = Vector3(before.x, RiversideKit.to_world(Vector3(1576.7, 9.3, -95.6)).y, before.z)
	_player.rotation.y = PathWalker.yaw_of(notice.global_position - _player.global_position)
	assert_true(await _until(func() -> bool: return _story.narrator.heard.has("S3_FLYER"), 15.0))
	assert_eq(_story.narrator.heard.count("S3_FLYER"), 1)
	var note: Node3D = _level.find_child("CashierNote", true, false) as Node3D
	assert_gt(note.global_basis.z.normalized().y, 0.99, "it lies flat, its writing up")
	watch_signals(_player)
	(note.get_node(^"Paper/Interactable") as Interactable).interact(_player)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["ITEM_TEXT_NOTE_CASHIER"])
	_story._enter(RiversideStory.Phase.GATHER)


## Whoever walks up to it, with somebody else in the middle of a talk: it is the paper that E reads, from near and from as
## far as the hand reaches; it is read aloud after the line that is being said. Beside it the door is a door.
func test_1e_the_notice_is_read_aloud() -> void:
	_story.narrator.heard.erase("S3_FLYER")
	# As in the game: the scene under the bridge is long over and nobody is held.
	_story.intro.end()
	await wait_physics_frames(2)
	_story._is_notice_next = false
	_story._door_waits = RiversideStory.NOTICE_WAITS
	_story._enter(RiversideStory.Phase.SHOPPING)
	_stand(1576.7, -90.0)
	var door: Door = _story.shop_door
	assert_true(await _until(func() -> bool: return not door.is_open and absf(door.rotation.y - door._closed_angle) < 0.01, 4.0))
	var notice: Node3D = _story.notes.notice
	var out: Vector3 = (notice.global_basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var ray: Interactor = _player.get_node(^"%Interactor") as Interactor
	_story.set_physics_process(false)
	for far: float in [2.0, 1.8, 1.65]:
		await _face(notice.global_position, out, far)
		assert_eq(ray.focus.prompt_key if ray.focus != null else "", "PROMPT_READ", "at %.2f m" % far)
	await _face(notice.global_position + Vector3.DOWN * 0.7, out, 1.65)
	assert_eq(ray.focus.get_parent().get_parent() if ray.focus != null else null, door, "below it is the door")
	_story.set_physics_process(true)
	_story.talk.play([["ARM", "S4_SMART"], ["ARM", "S4_NOBODY"]], _player.global_position)
	await _face(notice.global_position, out, 1.2)
	assert_true(await _until(func() -> bool: return _story.narrator.heard.has("S3_FLYER"), 5.0))
	_story.talk.stop()
	_story._enter(RiversideStory.Phase.GATHER)


## Whoever just holds W does not run against the glass, whatever the others are saying meanwhile: the door hangs back for
## a blink, and they are in.
func test_1f_the_door_lets_in_whoever_holds_w() -> void:
	var door: Door = _story.shop_door
	for others_talk: bool in [false, true]:
		_story.narrator.heard.erase("S3_FLYER")
		_story._is_notice_next = false
		_story._door_waits = RiversideStory.NOTICE_WAITS
		_story._enter(RiversideStory.Phase.SHOPPING)
		_stand(1576.7, -90.0)
		assert_true(await _until(func() -> bool: return not door.is_open and absf(door.rotation.y - door._closed_angle) < 0.01, 4.0))
		var notice: Node3D = _story.notes.notice
		await _face(notice.global_position, (notice.global_basis.z * Vector3(1.0, 0.0, 1.0)).normalized(), 3.2)
		_story._door_waits = RiversideStory.NOTICE_WAITS
		if others_talk:
			_story.talk.play([["ARM", "S4_SMART"], ["ARM", "S4_NOBODY"], ["ARM", "S4_SMART"]], _player.global_position)
		var glass: ShopDoor = _story.notes.door
		var out: Vector3 = (notice.global_basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
		var past_it: Callable = func() -> bool: return (_player.global_position - glass._middle).dot(out) < -0.8
		var shut_for: int = 0
		var began: int = Engine.get_physics_frames()
		var last: int = began
		Input.action_press(&"move_forward")
		while last - began < 600 and not past_it.call():
			await wait_physics_frames(1)
			var passed: int = Engine.get_physics_frames() - last
			last += passed
			if not door.is_open and glass._is_within(_player.global_position, ShopDoor.OPENS_AT):
				shut_for += passed
		Input.action_release(&"move_forward")
		gut.p("shut for %.2f s, inside after %.2f s" % [shut_for / 60.0, (last - began) / 60.0])
		assert_true(past_it.call(), "they are in")
		assert_lt(shut_for / 60.0, 0.4, "with others talking: %s" % others_talk)
		_story.talk.stop()
	_story._enter(RiversideStory.Phase.GATHER)


func _face(what: Vector3, out: Vector3, far: float) -> void:
	_player.global_position = Vector3(what.x + out.x * far, RiversideKit.to_world(Vector3(1576.7, 9.22, -95.6)).y, what.z + out.z * far)
	_player.velocity = Vector3.ZERO
	_player.rotation.y = PathWalker.yaw_of(-out)
	await wait_physics_frames(15)
	var way: Vector3 = what - _player.view_transform().origin
	_player.rotation.y = PathWalker.yaw_of(way)
	_player.set_pitch(atan2(way.y, Vector2(way.x, way.z).length()))
	await wait_physics_frames(3)


func test_2_the_glass_door_opens_by_itself_and_shuts() -> void:
	var door: Door = _story.shop_door
	_stand(1576.7, -98.9)
	assert_true(await _until(func() -> bool: return door.is_open, 1.0), "open for whoever comes")
	_stand(1577.5, -103.0)
	assert_true(await _until(func() -> bool: return not door.is_open, 1.5), "shut behind them")


## The till shows numbers, not whose thing it is: "minus" gives back one of one's own, and a friend's only when there is no other.
func test_2b_minus_takes_ones_own_first() -> void:
	var friend: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	friend.name = "7"
	friend.position = _model(1579.0, -102.0)
	add_child(friend)
	await wait_physics_frames(3)
	var good: ShopGoods.Good = ShopGoods.Good.KURT
	var slot: int = ShopGoods.ALL.find(good)
	_shop.take(friend, good)
	await wait_physics_frames(2)
	_shop.take(_player, good)
	await wait_physics_frames(2)
	var order: Array[int] = _shop._own_first(slot, _player)
	assert_eq(_shop._carrier_of(slot, order[0]), _player, "one's own, though a friend's has the lower number")
	assert_eq(_shop._carrier_of(slot, order[-1]), friend)
	assert_eq(_shop._carrier_of(slot, _shop._own_first(slot, friend)[0]), friend)
	var was_open: bool = _shop.is_till_open
	_shop.is_till_open = true
	_player.global_position = _shop.to_global(AzsShop.COUNTER_SPOT)
	_shop.request_put_back(slot)
	assert_null(_carried(_player, good), "his own is back on the shelf")
	assert_not_null(_carried(friend, good), "the friend keeps theirs")
	_shop.request_put_back(slot)
	assert_null(_carried(friend, good), "with none of his own it is the friend's")
	_shop.is_till_open = was_open
	_shop._publish()
	_stand(1577.5, -102.0)
	friend.free()
	await wait_physics_frames(2)


## The unpaid piece of this good that somebody has on them, by the host's book.
func _carried(player: Player, good: ShopGoods.Good) -> WorldItem:
	var slot: int = ShopGoods.ALL.find(good)
	for index: int in (_shop._pools[good] as Array).size():
		if _shop.ledger.where(slot, index) == ShopLedger.Where.UNPAID and _shop._carrier_of(slot, index) == player:
			return _shop._pools[good][index] as WorldItem
	return null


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
	var scare: CashierScare = _story.scare
	assert_true(await _until(func() -> bool: return scare.state == CashierScare.State.BEHIND, CashierScare.STANDS + 0.5))
	assert_false(scare.power.is_on, "the lamps are out")
	assert_true(await _until(func() -> bool: return scare.state == CashierScare.State.STANDING, CashierScare.longest()))
	assert_true(scare.power.is_on, "and burn again")
	var figure: Node3D = _story.cashier.figure
	assert_true(figure.visible)
	assert_eq(scare.victim_id, _player.get_multiplayer_authority())
	var apart: Vector3 = _player.global_position - figure.global_position
	assert_between(Vector2(apart.x, apart.z).length(), 0.7, 2.5, "nobody stands inside him, nobody was thrown away")
	assert_false(_story.shop_door.is_open, "the door has fallen shut")
	assert_true(await _until(func() -> bool: return _story.phase == RiversideStory.Phase.TALK, 6.0))
	assert_eq(scare._cashier.face.open, 0.0, "his mouth is shut")
	assert_true(await _until(func() -> bool: return _story.phase == RiversideStory.Phase.PAYING, 25.0))
	assert_true(_story.cashier.is_at_counter)
	for key: String in ["S4_HEY", "S4_SORRY", "S4_COUNTER"]:
		assert_has(_story.narrator.heard, key)
	assert_has(_story.narrator.heard, CashierScare.DOES_NOT_ADD_UP, "he has counted them")


func test_5_the_bill_is_paid_and_the_way_is_free() -> void:
	_shop.request_pay()
	assert_eq(_shop.ledger.bill(), 200, "not from the other end of the hall")
	var spot: Vector3 = AzsShop.COUNTER_SPOT
	_shop.request_lay()
	assert_eq(_shop.laid.size(), 0, "nor is anything laid down from there")
	_stand(spot.x, spot.z)
	var top: Interactable = _shop.get_node(^"CounterTop/Interactable") as Interactable
	var eyes: Vector3 = _model(spot.x, spot.z) + Vector3.UP * 1.6
	var way: Vector3 = _shop.to_global(CounterShow.FIRST) - eyes
	_player.rotation.y = atan2(-way.x, -way.z)
	_player.set_pitch(atan2(way.y, Vector2(way.x, way.z).length()))
	await wait_physics_frames(4)
	assert_eq((_player.get_node(^"%Interactor") as Interactor).focus, top, "the counter is under their eyes")
	assert_eq(top.prompt_key, AzsShop.PROMPT_LAY)
	top.interact(_player)
	assert_eq(_shop.laid.size(), 1, "one thing for each press")
	top.interact(_player)
	assert_eq(_shop.laid.size(), 1, "not two at once")
	await wait_seconds(AzsShop.LAY_EVERY + 0.05)
	assert_false(is_instance_valid(_shop.menu), "no menu while something is missing")
	top.interact(_player)
	assert_eq(_shop.laid.size(), 2)
	assert_true(_story.narrator.heard.any(func(key: String) -> bool: return key.begins_with("SHOP_GRUMBLE_")), "he has a word for it")
	assert_true(await _until(func() -> bool: return is_instance_valid(_shop.menu), 1.0), "the till's menu opens when all of it lies there")
	_shop.menu.free()
	_stand(1577.0, -103.0)
	assert_true(await _until(func() -> bool: return _shop.laid.is_empty(), 1.0), "whoever goes away takes their things along")
	_stand(spot.x, spot.z)
	await wait_physics_frames(3)
	for time: int in 2:
		top.interact(_player)
		await wait_seconds(AzsShop.LAY_EVERY + 0.05)
	assert_true(await _until(func() -> bool: return is_instance_valid(_shop.menu), 1.0), "and may come again")
	var on_the_bill: int = 0
	for count: int in _shop.ledger.unpaid():
		on_the_bill += count
	var laid: Array = _shop.counter.get(&"_laid")
	assert_true(await _until(func() -> bool: return laid.size() == on_the_bill, 3.0), "what they owe lies on the counter")
	_shop.request_put_back(ShopGoods.ALL.find(ShopGoods.Good.TAPE))
	assert_eq(_shop.ledger.bill(), 200, "the tape stays")
	_shop.request_pay()
	assert_eq(_shop.ledger.purse, ShopGoods.purse_for(1) - 200)
	assert_eq(_story.phase, RiversideStory.Phase.PAID)
	assert_false(_story.shop_door.is_locked)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(_shop.menu), "nothing left to pay")
	assert_eq(laid.size(), on_the_bill, "he rings it up piece by piece")
	assert_true(await _until(func() -> bool: return laid.is_empty(), CounterShow.seconds_for(on_the_bill) + 1.0), "and they have it back")
	assert_lt(CounterShow.seconds_for(24), 5.0, "a long bill holds nobody up")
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
