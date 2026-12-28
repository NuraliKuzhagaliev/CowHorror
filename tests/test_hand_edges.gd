extends GutTest
## What goes wrong with hands at the edges: two of one thing, a hand that opens too late, a key pressed in the middle of
## something else (found in the review of stage 1, docs/UPGRADE_PLAN.md).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _player: Player
var _stage: Node3D


func before_each() -> void:
	_stage = add_child_autofree(Node3D.new()) as Node3D
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	_stage.add_child(ground)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = 1
	_player.position.y = 0.05
	_stage.add_child(_player)
	await wait_physics_frames(5)


func after_each() -> void:
	Input.action_release(Flashlight.ACTION)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _item(id: String, at: Vector3 = Vector3(0.1, 1.1, -0.7)) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = load("res://game/items/data/%s.tres" % id) as ItemData
	item.name = "%s%d" % [id.to_pascal_case(), _stage.get_child_count()]
	item.position = at
	_stage.add_child(item)
	item.freeze = true
	return item


func _hand_model() -> Node3D:
	return _player.animator.light_model(_player.flashlight.kind())


## The most of this flashlight that was seen at once in this time: the thing itself and the model in the hand.
func _most_seen(torch: WorldItem, seconds: float) -> int:
	var most: Array[int] = [0]
	var skeleton: Skeleton3D = _player.animator.pose_modifier().get_skeleton()
	var kind: StringName = ItemCatalog.id_of(torch.data)
	var count: Callable = func() -> void:
		var model: Node3D = _player.animator.light_model(kind)
		most[0] = maxi(most[0], int(torch.visible) + int(model != null and model.visible))
	skeleton.skeleton_updated.connect(count)
	await wait_seconds(seconds)
	skeleton.skeleton_updated.disconnect(count)
	return most[0]


func _press(is_down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = Flashlight.ACTION
	event.pressed = is_down
	if is_down:
		Input.action_press(Flashlight.ACTION)
		_player.flashlight.call(&"_unhandled_input", event)
	else:
		Input.action_release(Flashlight.ACTION)


func test_a_flashlight_taken_from_a_table_is_never_seen_twice() -> void:
	var torch: WorldItem = _item("flashlight_yellow")
	(_player.get_node(^"Sync") as PlayerSync).gesture(&"take_light", torch.global_position)
	_player.inventory.pick_up(torch)
	assert_eq(await _most_seen(torch, 0.9), 1)
	assert_true(_player.animator.torch_in_hand(), "and it is in the hand in the end")


func test_a_flashlight_put_down_is_never_seen_twice_and_the_hand_opens() -> void:
	var torch: WorldItem = _item("flashlight_army")
	_player.inventory.pick_up(torch)
	await wait_seconds(0.6)
	assert_true(_player.animator.torch_in_hand())
	_player.inventory.put_down()
	assert_eq(await _most_seen(torch, 0.4), 1)
	assert_eq(torch.state, WorldItem.State.IN_WORLD)


func test_a_dead_flashlight_is_gone_from_the_hand_before_the_host_says_so() -> void:
	var torch: WorldItem = _item("flashlight")
	_player.inventory.pick_up(torch)
	await wait_seconds(0.5)
	var light: Flashlight = _player.flashlight
	light.toggle()
	await wait_seconds(0.2)
	light.charge = 0.00001
	await wait_until(func() -> bool: return light.get(&"_throw_clock") as float >= 0.0, 1.0)
	light.call(&"_lose_it")
	assert_false(light.is_out)
	assert_false(light.is_on)
	assert_true(_player.inventory.carries(torch), "the host has not answered yet")
	light.set(&"_throw_clock", -1.0)
	await wait_seconds(0.4)
	assert_eq(_player.animator.light_amount(ItemCatalog.FLASHLIGHT), 0.0, "no second one comes up")


func test_the_phone_taken_out_beside_a_dead_flashlight_stays() -> void:
	var torch: WorldItem = _item("flashlight")
	_player.inventory.pick_up(torch)
	await wait_seconds(0.5)
	_player.flashlight.toggle()
	await wait_seconds(0.2)
	_player.flashlight.charge = 0.00001
	await wait_until(func() -> bool: return _player.flashlight.get(&"_throw_clock") as float >= 0.0, 1.0)
	_player.pocket_light.read(true)
	await wait_seconds(0.1)
	assert_eq(torch.state, WorldItem.State.CONSUMED, "thrown away at once: the hand is wanted")
	await wait_seconds(0.9)
	assert_eq(_player.pocket_light.lift, 1.0)
	var least: float = 1.0
	for _tick: int in 60:
		await wait_physics_frames(1)
		least = minf(least, _player.animator.light_amount(ItemCatalog.PHONE))
	assert_eq(least, 1.0, "the phone never leaves the hand")


func test_a_meal_goes_on_behind_the_phone_and_ends_with_the_thing_before_the_eyes() -> void:
	var bar: WorldItem = _item("chocolate")
	_player.inventory.pick_up(bar)
	await wait_seconds(0.6)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_player.inventory.eat_held()
	_player.pocket_light.read(true)
	var before: float = _player.inventory.get(&"_meal_for") as float
	await wait_seconds(0.3)
	assert_gt(_player.inventory.get(&"_meal_for") as float, before + 0.2, "no meal waits to finish by itself later")
	_player.pocket_light.read(false)
	_player.inspect.open_item(bar)
	await wait_seconds(0.1)
	assert_false(_player.inventory.is_eating())
	assert_eq(bar.state, WorldItem.State.HELD)


func test_death_ends_a_meal() -> void:
	var bar: WorldItem = _item("chocolate")
	_player.inventory.pick_up(bar)
	await wait_seconds(0.6)
	_player.inventory.eat_held()
	_player.is_dead = true
	await wait_physics_frames(3)
	assert_false(_player.inventory.is_eating())


func test_a_dark_flashlight_is_put_away_without_a_flash() -> void:
	_player.inventory.pick_up(_item("flashlight"))
	await wait_seconds(0.5)
	var light: Flashlight = _player.flashlight
	assert_true(light.is_out)
	_press(true)
	var flashed: bool = false
	for _tick: int in 36:
		await wait_physics_frames(1)
		flashed = flashed or light.is_on or light.visible
	_press(false)
	assert_false(flashed)
	assert_false(light.is_out, "held: into the pocket")
	await wait_seconds(0.2)
	assert_false(light.is_on)


func test_a_short_press_lights_a_dark_one_and_puts_a_lit_one_out() -> void:
	_player.inventory.pick_up(_item("flashlight"))
	await wait_seconds(0.5)
	var light: Flashlight = _player.flashlight
	for lit: bool in [true, false, true]:
		_press(true)
		await wait_seconds(0.08)
		_press(false)
		await wait_seconds(0.2)
		assert_eq(light.is_on, lit)
		assert_true(light.is_out)


func test_a_long_press_brings_one_out_of_the_pocket_and_leaves_it_there() -> void:
	_player.inventory.pick_up(_item("flashlight"))
	await wait_seconds(0.4)
	_player.flashlight.stow()
	await wait_seconds(0.3)
	_press(true)
	await wait_seconds(0.7)
	_press(false)
	assert_true(_player.flashlight.is_on)
	assert_true(_player.flashlight.is_out)


func test_the_key_ends_the_looking_over_and_lights_it() -> void:
	var torch: WorldItem = _item("flashlight")
	_player.inventory.pick_up(torch)
	await wait_seconds(0.5)
	_player.inspect.open_item(torch)
	await wait_seconds(0.4)
	assert_true(_player.inspect.is_open())
	_press(true)
	await wait_seconds(0.08)
	_press(false)
	await wait_seconds(0.7)
	assert_false(_player.inspect.is_open())
	assert_true(_player.flashlight.visible, "it shines from the hand")


func test_the_glass_of_a_dark_flashlight_does_not_glow() -> void:
	_player.inventory.pick_up(_item("flashlight"))
	await wait_seconds(0.4)
	_player.flashlight.toggle()
	await wait_seconds(0.6)
	var glow: Callable = func() -> float:
		var glass: MeshInstance3D = _hand_model().find_children("*_lens", "MeshInstance3D", true, false)[0] as MeshInstance3D
		return (glass.get_surface_override_material(0) as StandardMaterial3D).emission_energy_multiplier
	assert_gt(glow.call() as float, 0.5)
	_player.flashlight.toggle()
	await wait_seconds(0.3)
	assert_eq(glow.call() as float, 0.0)


func test_nothing_is_put_down_or_thrown_by_hands_that_push_a_bike() -> void:
	var can: WorldItem = _item("energy_drink")
	_player.inventory.pick_up(can)
	await wait_seconds(0.5)
	var bike: Vehicle = Vehicle.new()
	bike.kind = Vehicle.Kind.BIKE
	bike.name = "Bike"
	bike.position = Vector3(0.9, 0.1, 0.0)
	_stage.add_child(bike)
	await wait_physics_frames(3)
	var push: BikePush = bike.get_node(BikePush.NODE_NAME) as BikePush
	assert_true(push.take(_player))
	await wait_physics_frames(3)
	assert_false(_player.animator.right_hand_free())
	_player.inventory.put_down()
	_player.inventory.use_held(0.6)
	await wait_seconds(0.5)
	assert_eq(can.state, WorldItem.State.HELD)


func test_no_more_than_a_handful_of_small_sounds_at_once() -> void:
	for _index: int in 60:
		ItemSounds.play(_player, "fl_click")
	assert_lte(get_tree().get_node_count_in_group(ItemSounds.GROUP), ItemSounds.MOST)
