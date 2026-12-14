extends VehTestBase
## Gates, bike surface caps, seats, trunk, glovebox, hood, the filler (docs/story/NEW_MECHANICS.md M9, M10, M13).

const BOTTLE: ItemData = preload("res://game/items/data/bottle.tres")
const SMALL_CAN: ItemData = preload("res://game/items/data/petrol_can_small.tres")
const BIG_CAN: ItemData = preload("res://game/items/data/canister.tres")


func _gate_at(z: float) -> VehicleBreakable:
	var gate: VehicleBreakable = VehicleBreakable.new()
	gate.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(8.0, 2.0, 0.4)
	shape.shape = box
	gate.add_child(shape)
	gate.position = Vector3(0.0, 1.0, z)
	add_child_autofree(gate)
	return gate


func _ram_gate(initial_speed: float) -> Array:
	strip(&"road", 20.0, 200.0)
	var gate: VehicleBreakable = _gate_at(-3.5)
	var car: Vehicle = make_car(5.0, false)
	var player: Player = make_player()
	await wait_physics_frames(3)
	seat_driver(car, player)
	car.speed = initial_speed
	for tick: int in 40:
		step(car)
	return [car, gate]


func test_a_gate_survives_a_4_m_s_bump_and_stops_the_car() -> void:
	var made: Array = await _ram_gate(4.0)
	var car: Vehicle = made[0] as Vehicle
	var gate: VehicleBreakable = made[1] as VehicleBreakable
	assert_false(gate.is_broken)
	assert_eq(car.health, car.max_health, "a bump costs nothing")
	assert_lt(car.global_position.z, 0.1)
	assert_gt(car.global_position.z, -2.0, "stopped in front of it")


func test_a_gate_breaks_at_6_m_s_costs_ten_and_the_car_drives_through() -> void:
	var made: Array = await _ram_gate(6.0)
	var car: Vehicle = made[0] as Vehicle
	var gate: VehicleBreakable = made[1] as VehicleBreakable
	assert_true(gate.is_broken)
	assert_eq(gate.collision_layer, 0)
	assert_almost_eq(car.health, car.max_health - 10.0, 0.01)
	assert_lt(car.global_position.z, -2.0, "through the gate: blocked, the centre would stop near -1.3")
	assert_true(gate.get_state()["broken"])


func test_a_broken_gate_stays_broken_after_a_reload_state() -> void:
	var gate: VehicleBreakable = _gate_at(-50.0)
	gate.set_state({"broken": true})
	assert_true(gate.is_broken)
	gate.set_state({"broken": false})
	assert_false(gate.is_broken, "restoring an earlier checkpoint mends it")


func _ride_bike(surface: StringName, seconds: float, at_x: float = 0.0) -> Vehicle:
	strip(surface, 50.0, 2000.0, 40.0, at_x)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(bike)
	bike.global_position = Vector3(at_x, 0.05, 0.0)
	var player: Player = make_player()
	await wait_physics_frames(3)
	seat_driver(bike, player)
	Input.action_press(&"move_forward")
	run_for(bike, seconds)
	return bike


func test_a_bike_in_the_corn_crawls_at_3_5_and_fades_into_it() -> void:
	var bike: Vehicle = await _ride_bike(&"corn", 8.0)
	assert_eq(bike.surface, &"corn")
	assert_between(bike.speed, 3.3, 3.6)


func test_a_bike_on_ruts_9_grass_8_dirt_12_road_14() -> void:
	var column: float = 0.0
	for pair: Array in [[&"ruts", 9.0], [&"grass", 8.0], [&"dirt", 12.0], [&"road", 14.0]]:
		column += 100.0
		var bike: Vehicle = await _ride_bike(pair[0] as StringName, 10.0, column)
		assert_almost_eq(bike.speed, float(pair[1]), 0.25, "surface %s" % pair[0])
		bike.queue_free()
		release_inputs()


func test_corn_steers_at_60_percent() -> void:
	var corn: Vehicle = await _ride_bike(&"corn", 2.5)
	corn.rotation.y = 0.0
	Input.action_press(&"move_right")
	var before: float = corn.rotation.y
	run_for(corn, 1.0)
	var corn_turn: float = absf(corn.rotation.y - before)
	Input.action_release(&"move_right")
	assert_gt(corn_turn, 0.0)
	var expected: float = absf(Vehicle.yaw_change(1.0, corn.speed, corn.max_speed, corn.steer_rate, 1.0)) * 0.6
	assert_almost_eq(corn_turn, expected, expected * 0.15)


func test_a_bike_rustles_in_the_corn_above_2_m_s() -> void:
	var noise: NoiseSystem = add_child_autofree(NoiseSystem.new())
	var radii: Array[float] = []
	noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _src: int) -> void: radii.append(radius))
	var bike: Vehicle = await _ride_bike(&"corn", 4.0)
	assert_true(bike.speed > 2.0)
	assert_true(radii.has(10.0), "10 m rustle")


func test_seat_cycling_moves_to_the_next_free_seat_and_a_moving_driver_stays() -> void:
	var car: Vehicle = make_car(1.0, false)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	car._request_cycle()
	assert_eq(car.occupants, [0, 1, 0, 0] as Array[int], "the driver moved to the front passenger seat")
	car._request_cycle()
	assert_eq(car.occupants, [0, 0, 1, 0] as Array[int])
	car._request_cycle()
	car._request_cycle()
	assert_eq(car.occupants, [1, 0, 0, 0] as Array[int], "back to the wheel")
	car.speed = 5.0
	car._request_cycle()
	assert_eq(car.occupants, [1, 0, 0, 0] as Array[int], "not while moving")


func _give(player: Player, parent: Node, item_name: String, data: ItemData) -> WorldItem:
	var item: WorldItem = Graybox.item(parent, item_name, data, Vector3(0.0, 0.5, 3.0))
	autofree(item)
	item.take(player)
	return item


func test_the_trunk_stores_the_held_item_and_gives_back_the_last_one() -> void:
	var car: Vehicle = make_car(1.0, false)
	var player: Player = make_player()
	await wait_physics_frames(2)
	var first: WorldItem = _give(player, car.get_parent(), "Bottle1", BOTTLE)
	assert_eq(car.storage.use(player, Vector3(0, 1, 6)), "")
	assert_true(first.dormant)
	assert_eq(car.storage.stored.size(), 1)
	assert_eq(player.inventory.held_item(), null, "the hands are empty")
	var second: WorldItem = _give(player, car.get_parent(), "Bottle2", BOTTLE)
	car.storage.use(player, Vector3(0, 1, 6))
	assert_eq(car.storage.stored.size(), 2)
	assert_eq(car.storage.use(player, Vector3(0, 1, 6)), "")
	assert_eq(car.storage.stored.size(), 1, "empty-handed takes the last")
	assert_false(second.dormant)
	assert_eq(car.storage.stored[0], String(first.get_path()))


func test_the_trunk_holds_six_and_says_so() -> void:
	var car: Vehicle = make_car(1.0, false)
	var player: Player = make_player()
	await wait_physics_frames(2)
	for index: int in 6:
		_give(player, car.get_parent(), "Item%d" % index, BOTTLE)
		assert_eq(car.storage.use(player, Vector3.ZERO), "")
	_give(player, car.get_parent(), "Item7", BOTTLE)
	assert_eq(car.storage.use(player, Vector3.ZERO), "VEH_MSG_TRUNK_FULL")
	assert_true(car.storage.is_full())
	# A heavy canister goes in too once there is room.
	assert_eq(car.storage.stored.size(), 6)


func test_a_heavy_canister_keeps_its_litres_in_the_trunk() -> void:
	var car: Vehicle = make_car(1.0, false)
	var player: Player = make_player()
	await wait_physics_frames(2)
	var can: WorldItem = _give(player, car.get_parent(), "Can", BIG_CAN)
	FuelCan.attach(can, 10.0)
	assert_eq(player.inventory.held_item(), can)
	car.storage.use(player, Vector3.ZERO)
	assert_true(can.dormant)
	car.storage.use(player, Vector3(0, 1, 6))
	assert_almost_eq(FuelCan.litres_of(can), 10.0, 0.001)
	var state: Dictionary = car.storage.get_state()
	car.storage.set_state({"stored": ["/nope", 5]})
	assert_eq(car.storage.stored.size(), 0, "junk paths are ignored")
	assert_has(state, "stored")


func test_glovebox_and_rear_search_give_their_items_once() -> void:
	var car: Vehicle = make_car(1.0, false)
	var player: Player = make_player()
	await wait_physics_frames(2)
	var shells: WorldItem = autofree(Graybox.item(car.get_parent(), "GloveShell", load("res://game/items/data/shell.tres") as ItemData, Vector3.ZERO))
	var gun: WorldItem = autofree(ShotgunState.place(car.get_parent(), "CabinGun", Vector3.ZERO, 2))
	car.stash_in_glovebox(shells)
	car.stash_in_cabin(gun)
	assert_true(shells.dormant and gun.dormant)
	car.open_glovebox(player)
	assert_false(shells.dormant)
	assert_true(car.glovebox_opened)
	assert_true(gun.dormant, "the seat is searched separately")
	car.search_cabin(player)
	assert_false(gun.dormant)
	assert_eq(ShotgunState.of(gun).loaded, 2)
	assert_true(shells.global_position.distance_to(car.global_position) < 5.0, "dropped beside the car")
	var saved: Dictionary = car.get_state()
	assert_true(saved["glovebox"] and saved["cabin"])


func test_the_hood_toggles_and_is_saved() -> void:
	var car: Vehicle = make_car(1.0, false)
	var player: Player = make_player()
	await wait_physics_frames(2)
	assert_false(car.hood_open)
	car._on_hood_pad(player)
	assert_true(car.hood_open)
	assert_true(car.get_state()["hood"])
	car._on_hood_pad(player)
	assert_false(car.hood_open)


func test_pouring_fills_what_fits_and_keeps_the_rest_in_the_can() -> void:
	var car: Vehicle = make_car(0.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	var small: WorldItem = _give(player, car.get_parent(), "Small", SMALL_CAN)
	FuelCan.attach(small, 0.55)
	assert_true(car._may_pour(player))
	assert_eq(car._filler.seconds, 1.5)
	car._on_pour_done(player)
	assert_almost_eq(car.fuel.litres, 0.55, 0.001)
	assert_almost_eq(FuelCan.litres_of(small), 0.0, 0.001)
	assert_false(car._may_pour(player), "an empty can does not pour")
	small.release(Vector3(0, 1, 5), Vector3.ZERO)
	var big: WorldItem = _give(player, car.get_parent(), "Big", BIG_CAN)
	FuelCan.attach(big, 10.0)
	car.fuel.litres = 55.0
	assert_true(car._may_pour(player))
	assert_eq(car._filler.seconds, 5.0, "10 L pour for 5 s")
	car._on_pour_done(player)
	assert_almost_eq(car.fuel.litres, 60.0, 0.001)
	assert_almost_eq(FuelCan.litres_of(big), 5.0, 0.001, "what did not fit stays in the can")
	assert_false(car._may_pour(player), "a full tank")
