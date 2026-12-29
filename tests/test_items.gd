extends GutTest
## Inventory rules, and picking up, dropping and throwing on the host.

const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_player = PLAYER.instantiate()
	_player.name = "1"
	add_child_autofree(_player)


func _item(data_name: String) -> WorldItem:
	var item: WorldItem = ITEM.instantiate()
	item.data = load("res://game/items/data/%s.tres" % data_name) as ItemData
	item.position = Vector3(0.0, 0.2, -1.0)
	add_child_autofree(item)
	return item


func test_one_hand_then_the_backpack_and_no_more() -> void:
	var model: InventoryModel = InventoryModel.new()
	assert_true(model.add("a", false))
	assert_eq(model.hand, "a", "the first thing goes into the free hand")
	for index: int in InventoryModel.CAPACITY:
		assert_true(model.add("p%d" % index, false))
	assert_eq(model.room_used(), InventoryModel.CAPACITY)
	assert_false(model.add("too_much", false))
	assert_true(model.add("camcorder", false, true), "the camcorder takes no room: it hangs on its strap")
	assert_eq(model.strap, "camcorder")
	assert_eq(model.held(), "a", "and it does not go into the hand")
	assert_false(model.add("another", false, true), "one strap, one camera")
	model.remove("p0")
	assert_true(model.add("e", false))


func test_things_change_places_between_the_hand_and_the_backpack() -> void:
	var model: InventoryModel = InventoryModel.new()
	model.add("a", false)
	model.add("b", false)
	assert_true(model.take_out("b"))
	assert_eq(model.hand, "b")
	assert_eq(model.backpack, PackedStringArray(["a"]), "what the hand held takes the place")
	assert_true(model.put_away())
	assert_eq(model.hand, "")
	assert_false(model.put_away(), "nothing in the hand")
	assert_false(model.take_out("nothing"))
	assert_eq(model.slots, PackedStringArray(["a", "b"]))


func test_the_camera_on_its_strap_comes_out_over_the_hand_and_goes_back() -> void:
	var model: InventoryModel = InventoryModel.new()
	assert_false(model.raise_strap(true), "nothing on the strap")
	model.add("a", false)
	model.add("camcorder", false, true)
	model.add("b", false)
	assert_true(model.raise_strap(true))
	assert_eq(model.held(), "camcorder")
	assert_eq(model.hand, "a", "the hand keeps its thing under it")
	assert_true(model.take_out("b"), "something else into the hand")
	assert_eq(model.held(), "b", "and the camera is back on its strap")
	model.raise_strap(true)
	assert_true(model.add("canister", true))
	assert_eq(model.held(), "canister", "a heavy thing takes both hands")
	assert_false(model.raise_strap(true))
	assert_eq(model.slots, PackedStringArray(["b", "a", "camcorder"]))
	model.remove("camcorder")
	assert_eq(model.strap, "")


func test_a_heavy_item_takes_both_hands() -> void:
	var model: InventoryModel = InventoryModel.new()
	model.add("a", false)
	assert_true(model.add("canister", true))
	assert_eq(model.held(), "canister")
	assert_false(model.add("b", false))
	model.add("c", false)
	assert_false(model.take_out("c"), "nothing comes out while both hands are busy")
	assert_false(model.put_away())
	model.remove("canister")
	assert_eq(model.held(), "a", "the hand has its thing back")


func test_picking_up_and_dropping() -> void:
	var item: WorldItem = _item("stone")
	await wait_physics_frames(2)
	_player.inventory.pick_up(item)
	assert_eq(item.state, WorldItem.State.HELD)
	assert_eq(_player.inventory.held_item(), item)
	_player.inventory._request_drop.rpc_id(1)
	assert_eq(item.state, WorldItem.State.HELD, "the hand goes down with it first")
	await wait_seconds(CharacterAnimator.PUT_DOWN_SECONDS + 0.1)
	assert_eq(item.state, WorldItem.State.IN_WORLD)
	assert_null(_player.inventory.held_item())


func test_a_heavy_carrier_is_slower() -> void:
	_player.inventory.pick_up(_item("canister"))
	assert_eq(_player.inventory.speed_factor(), Inventory.HEAVY_SPEED_FACTOR)


func test_a_thrown_bottle_smashes_and_is_heard() -> void:
	var item: WorldItem = _item("bottle")
	await wait_physics_frames(2)
	watch_signals(item)
	_player.inventory.pick_up(item)
	_player.inventory._request_throw.rpc_id(1, 1.0, Vector3(0.0, -0.3, -1.0))
	await wait_physics_frames(90)
	assert_eq(item.state, WorldItem.State.CONSUMED)
	assert_signal_emitted_with_parameters(item, "made_noise", [20.0])


func test_a_bottle_put_down_stays_whole() -> void:
	var item: WorldItem = _item("bottle")
	await wait_physics_frames(2)
	watch_signals(item)
	_player.inventory.pick_up(item)
	await wait_physics_frames(2)
	_player.inventory._request_drop.rpc_id(1)
	await wait_physics_frames(90)
	assert_eq(item.state, WorldItem.State.IN_WORLD)
	assert_signal_emitted_with_parameters(item, "made_noise", [WorldItem.LANDING_RADIUS])


func test_a_fuse_cannot_be_thrown() -> void:
	var item: WorldItem = _item("fuse")
	_player.inventory.pick_up(item)
	_player.inventory._request_throw.rpc_id(1, 1.0, Vector3.FORWARD)
	assert_eq(item.state, WorldItem.State.HELD)


func test_throw_speed_grows_with_the_charge() -> void:
	assert_eq(Inventory.throw_speed(0.0), Inventory.SLOW_THROW)
	assert_eq(Inventory.throw_speed(5.0), Inventory.FAST_THROW)


func test_every_item_has_a_model_and_a_name() -> void:
	var count: int = 0
	for file: String in DirAccess.get_files_at("res://game/items/data"):
		var data: ItemData = load("res://game/items/data/" + file.trim_suffix(".remap")) as ItemData
		assert_not_null(data.model, file)
		assert_ne(tr(data.name_key), data.name_key, file)
		count += 1
	assert_eq(count, 61)



func test_a_key_item_that_falls_out_of_the_world_goes_home() -> void:
	var item: WorldItem = (preload("res://game/items/world_item.tscn")).instantiate() as WorldItem
	item.data = load("res://game/items/data/desk_key.tres") as ItemData
	item.position = Vector3(2.0, 1.0, 3.0)
	add_child_autofree(item)
	assert_false(item.is_lost())
	item.global_position = Vector3(2.0, -40.0, 3.0)
	assert_true(item.is_lost())
	item.global_position = Vector3(5000.0, 1.0, 3.0)
	assert_true(item.is_lost())


func test_an_ordinary_item_is_lost_only_in_the_void() -> void:
	var item: WorldItem = (preload("res://game/items/world_item.tscn")).instantiate() as WorldItem
	item.data = load("res://game/items/data/bottle.tres") as ItemData
	add_child_autofree(item)
	item.global_position = Vector3(0.0, -40.0, 0.0)
	assert_false(item.is_lost(), "an ordinary item deep in a pit is not called back (only key items are, 12 m below home)")
	item.global_position = Vector3(5000.0, 1.0, 0.0)
	assert_false(item.is_lost(), "and one thrown far away is not either")
	item.global_position = Vector3(0.0, -90.0, 0.0)
	assert_true(item.is_lost(), "but one that fell out of the world goes home")


func test_a_spare_battery_is_a_battery_tool() -> void:
	var cell: ItemData = load("res://game/items/data/battery.tres") as ItemData
	assert_eq(cell.tool, ItemData.Tool.BATTERY)
	assert_almost_eq(Inventory.BATTERY_REFILL, 0.5, 0.001)
