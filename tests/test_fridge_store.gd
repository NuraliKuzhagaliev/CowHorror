extends GutTest
## The fridge of the farmer's kitchen (FridgeStore): how much is in it for how many, that each thing stands on a shelf and in nothing else, that a
## player gets each of them with the use button, its light and hum and the wire they hang on, late guests and a saved game.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## The ray of the use button (Interactor).
const REACH: float = 2.2
const INSIDE: AABB = AABB(Vector3(0.02, 0.1, -0.63), Vector3(0.66, 1.4, 0.65))

var _level: Node3D
var _store: FridgeStore
var _player: Player


func before_all() -> void:
	ScareDirector.forget_the_evening()
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_store = _level.fridge
	_player = PLAYER.instantiate() as Player
	add_child(_player)
	_player.global_position = Vector3(60.0, 0.1, -20.0)
	_player.set_physics_process(false)
	await wait_physics_frames(3)
	_level.story.set_physics_process(false)
	_level.scares.set_physics_process(false)
	_level.furniture.set_open(_door(), true)
	await wait_seconds(1.0)


func after_all() -> void:
	_player.free()
	_level.free()
	ScareDirector.forget_the_evening()


func _door() -> Openables.Part:
	return _level.furniture.parts_of(FridgeStore.FURNITURE)[0]


func _there() -> Array:
	return _store.items.values().filter(func(item: WorldItem) -> bool: return not item.dormant)


func test_1_one_player_finds_six_things_and_each_further_one_brings_more() -> void:
	assert_eq(_there().size(), 6)
	_store._fill([_player] as Array[Player])
	assert_eq(_there().size(), 6)
	for players: int in [2, 3, 4]:
		var team: Array[Player] = []
		team.resize(players)
		team.fill(_player)
		_store._fill(team)
		await wait_physics_frames(3)
		assert_eq(_there().size(), 4 + 2 * players, "%d players" % players)
	_store._fill([_player] as Array[Player])
	assert_eq(_there().size(), 12, "nothing vanishes when somebody leaves")


func test_2_each_stands_on_its_shelf_and_in_nothing_else() -> void:
	var boxes: Dictionary[String, AABB] = {}
	for called: String in _store.items:
		var item: WorldItem = _store.items[called]
		assert_true(item.visible, called)
		var half: Vector3 = item.data.size / 2.0
		boxes[called] = (_store.global_transform.affine_inverse() * item.global_transform) * AABB(-half, half * 2.0)
		assert_true(INSIDE.encloses(boxes[called]), "%s stands in the fridge: %s" % [called, boxes[called]])
		var foot: float = boxes[called].position.y
		assert_true([FridgeStore.TOP, FridgeStore.MIDDLE, FridgeStore.BOTTOM].any(func(shelf: float) -> bool: return absf(shelf - foot) < 0.006), "%s on a shelf: %f" % [called, foot])
	for one: String in boxes:
		for other: String in boxes:
			assert_true(one >= other or not boxes[one].grow(-0.001).intersects(boxes[other]), "%s in %s" % [one, other])


func test_3_a_player_takes_each_of_them_once_and_only_while_it_is_open() -> void:
	var interactor: Interactor = _player.get_node(^"%Interactor") as Interactor
	assert_almost_eq(-interactor.target_position.z, REACH, 0.01)
	for called: String in _store.items:
		var item: WorldItem = _store.items[called]
		var feet: Vector3 = _store.to_global(Vector3(0.5, 0.0, 0.95))
		_player.global_position = Vector3(feet.x, 0.65, feet.z)
		_player.get_node(^"%Camera").look_at(item.global_position)
		await wait_physics_frames(2)
		interactor.look_at(item.global_position)
		interactor.force_raycast_update()
		assert_eq(interactor.get_collider(), item, "%s is before the hand" % called)
		item._on_interacted(_player)
		assert_eq(item.state, WorldItem.State.HELD, called)
		item._on_interacted(_player)
		assert_true(_player.inventory.carries(item), called)
		item.use_up()
		await wait_physics_frames(2)
		assert_eq(item.state, WorldItem.State.CONSUMED)


func test_4_its_light_and_hum_hang_on_the_wire_of_the_kitchen() -> void:
	assert_true(_store._lamps[0].visible)
	assert_true(_store._hum.playing)
	_level.furniture.set_open(_door(), false)
	await wait_seconds(1.0)
	assert_false(_store._lamps[0].visible, "shut")
	_level.furniture.set_open(_door(), true)
	await wait_seconds(1.0)
	(_level.dusk as FarmDusk)._put_out(FridgeStore.WIRE, false)
	await wait_seconds(FridgeStore.LOOK_EVERY + 0.2)
	assert_false(_store.is_powered)
	assert_false(_store._lamps[1].visible, "no current")
	(_level.dusk as FarmDusk)._light_up(FridgeStore.WIRE)
	await wait_seconds(FridgeStore.LOOK_EVERY + 0.2)
	assert_true(_store.is_powered)


func test_5_a_saved_game_and_bad_numbers() -> void:
	_store._apply_filled(1)
	_store.set_state({"filled_for": 3})
	assert_eq(_store.filled_for, 3)
	_store.set_state({"filled_for": 2})
	assert_eq(_store.filled_for, 3, "what was given since stays")
	_store.set_state({"filled_for": NAN})
	_store.set_state({})
	assert_eq(_store.filled_for, 3)
	_store.set_state({"filled_for": 99})
	assert_eq(_store.filled_for, 4)
	assert_eq(_store.get_state(), {"filled_for": 4})
