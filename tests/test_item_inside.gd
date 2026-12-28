extends GutTest
## What is inside things (ItemInside, Liquid): the steps shake it and the hunters hear that, the own hand's jingle is
## nobody else's business, and the water in the bottle goes down by a third with every gulp.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _player: Player
var _heard: Array[float] = []


func before_each() -> void:
	_heard.clear()
	var noise: NoiseSystem = add_child_autofree(NoiseSystem.new()) as NoiseSystem
	noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: NoiseSystem.Kind, _source: int) -> void: _heard.append(radius))
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new()) as StaticBody3D
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 20.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position.y = 0.02
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _item(kind: String) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = load("res://game/items/data/%s.tres" % kind) as ItemData
	add_child_autofree(item)
	item.global_position = Vector3(3.0, 0.3, 3.0)
	return item


func test_keys_ring_at_a_step_louder_at_a_run_never_crouched_and_not_in_the_backpack() -> void:
	var keys: WorldItem = _item("pickup_keys")
	_player.inventory.pick_up(keys)
	await wait_seconds(0.5)
	_heard.clear()
	for step: int in 10:
		ItemInside.jolt(_player, FootstepEmitter.Gait.WALK)
	assert_eq(_heard.size(), 10)
	assert_true(_heard.all(func(radius: float) -> bool: return radius == 7.0), "he hears a walker with keys")
	ItemInside.jolt(_player, FootstepEmitter.Gait.SPRINT)
	assert_eq(_heard.back(), 12.0)
	_heard.clear()
	ItemInside.jolt(_player, FootstepEmitter.Gait.CROUCH)
	assert_eq(_heard.size(), 0, "crouched they are quiet")
	_player.inventory.ask_put_away()
	await wait_seconds(0.5)
	ItemInside.jolt(_player, FootstepEmitter.Gait.SPRINT)
	assert_eq(_heard.size(), 0, "in the backpack they are silent")


func test_only_keys_and_petrol_give_a_walker_away() -> void:
	var loud: Array[StringName] = [&"pickup_keys", &"car_keys", &"pickup_fuel", &"canister"]
	for kind: StringName in ItemInside.KINDS:
		assert_not_null(ItemCatalog.data(kind), String(kind))
		var walk: float = ItemInside.KINDS[kind]["walk"]
		assert_gt(float(ItemInside.KINDS[kind]["run"]), walk)
		assert_eq(walk >= 6.0, loud.has(kind), String(kind))
		var sound: String = ItemInside.KINDS[kind]["sound"]
		assert_true(sound.begins_with("lib:") or WorldSfx.has(sound), sound)


func test_the_own_hand_shakes_it_and_no_hunter_hears_that() -> void:
	var water: WorldItem = _item("water")
	_player.inventory.pick_up(water)
	await wait_seconds(0.6)
	_heard.clear()
	for turn: int in 12:
		_player.turn_view(0.35 if turn % 4 < 2 else -0.35, 0.0)
		await wait_physics_frames(2)
	assert_eq(_heard.size(), 0)


func test_the_pendulum_is_heard_when_it_swings_round_settles_and_is_the_same_at_any_frame_rate() -> void:
	var first: Array[float] = []
	for rate: int in [30, 60, 144]:
		var inside: ItemInside = ItemInside.new()
		var sounds: Array[float] = []
		var far: float = 0.0
		for frame: int in rate * 3:
			var strength: float = inside.step(Vector3(2.0, 0.0, 0.0) if frame == 1 else Vector3.ZERO, 1.0 / rate)
			far = maxf(far, inside.swing.length())
			if strength > 0.0:
				sounds.append(strength)
		assert_gt(sounds.size(), 1, "it swings back and forth")
		assert_lt(sounds.size(), 8)
		assert_lt(inside.swing.length(), 0.01, "and settles")
		first.append(far)
	assert_almost_eq(first[0], first[1], first[1] * 0.1)
	assert_almost_eq(first[2], first[1], first[1] * 0.1)
	var calm: ItemInside = ItemInside.new()
	assert_eq(calm.step(Vector3(0.2, 0.0, 0.0), 1.0 / 60.0) + calm.step(Vector3.ZERO, 0.5), 0.0, "a breath does not ring")


func test_every_gulp_takes_a_third_and_a_broken_off_drink_costs_nothing() -> void:
	assert_eq(ItemInside.left_after(0, 3), 1.0)
	assert_almost_eq(ItemInside.left_after(1, 3), 0.667, 0.001)
	assert_almost_eq(ItemInside.left_after(2, 3), 0.333, 0.001)
	assert_eq(ItemInside.left_after(3, 3), 0.0)
	var water: WorldItem = _item("water")
	_player.inventory.pick_up(water)
	await wait_seconds(0.6)
	var liquid: Liquid = ItemInside.liquid_in(water)
	assert_not_null(liquid)
	_player.animator.gesture(&"drink")
	await wait_seconds(0.95)
	assert_almost_eq(liquid.wanted, 0.333, 0.01, "two gulps")
	_player.animator.gesture(&"stop")
	assert_eq(liquid.wanted, 1.0)


func test_the_water_stays_level_in_a_tipped_bottle() -> void:
	var water: WorldItem = _item("water")
	water.freeze = true
	await wait_physics_frames(2)
	var liquid: Liquid = ItemInside.liquid_in(water)
	water.global_basis = Basis(Vector3.RIGHT, 1.1)
	liquid.lean = Vector3.ZERO
	var up: Vector4 = liquid.surface()
	assert_almost_eq((liquid.global_basis * Vector3(up.x, up.y, up.z)).y, 1.0, 0.001)
	assert_between(up.w, 0.0, liquid.height / 2.0)
	liquid.level = 0.0
	assert_lt(liquid.surface().w, -0.5, "an empty one shows nothing")
