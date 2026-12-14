extends VehTestBase
## The engine of a car with an ignition (M10), fuel burn and the stall (M13), real physics bodies on a real floor.


func _start(car: Vehicle) -> void:
	car._request_seat_hold(true)
	run_for(car, 1.6)
	run_for(car, 1.4)


func test_a_cold_car_does_not_drive_until_it_is_cranked() -> void:
	strip(&"road", 100.0, ROAD_LENGTH)
	var car: Vehicle = make_car(10.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	assert_eq(car.engine, Vehicle.EngineState.OFF)
	Input.action_press(&"move_forward")
	run_for(car, 2.0)
	assert_eq(car.speed, 0.0, "no throttle without a running engine")
	assert_almost_eq(car.global_position.z, 0.0, 0.05)
	Input.action_release(&"move_forward")
	_start(car)
	assert_eq(car.engine, Vehicle.EngineState.RUNNING)
	Input.action_press(&"move_forward")
	run_for(car, 2.0)
	assert_gt(car.speed, 5.0)
	assert_lt(car.global_position.z, -5.0)


func test_a_short_tap_gets_off_and_the_hold_needs_the_full_1_5_seconds() -> void:
	var car: Vehicle = make_car(10.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	car._request_seat_hold(true)
	run_for(car, 1.3)
	assert_eq(car.engine, Vehicle.EngineState.OFF, "1.3 s is not enough")
	car._request_seat_hold(false)
	run_for(car, 2.0)
	assert_eq(car.engine, Vehicle.EngineState.OFF, "released: the hold starts over")
	car._request_seat_hold(true)
	run_for(car, 1.6)
	assert_eq(car.engine, Vehicle.EngineState.CRANKING)
	run_for(car, 1.3)
	assert_eq(car.engine, Vehicle.EngineState.RUNNING)


func test_the_first_crank_after_a_repair_coughs_and_the_second_runs() -> void:
	var car: Vehicle = make_car(10.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	car.note_repaired()
	_start(car)
	assert_eq(car.engine, Vehicle.EngineState.OFF, "it coughed")
	assert_eq(car.coughs_left, 0)
	_start(car)
	assert_eq(car.engine, Vehicle.EngineState.RUNNING)


func test_no_fuel_and_a_failing_condition_stop_the_start() -> void:
	var car: Vehicle = make_car(0.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	_start(car)
	assert_eq(car.engine, Vehicle.EngineState.OFF, "empty tank")
	car.fuel.litres = 1.0
	var parts: Array[bool] = [false]
	car.can_start = func() -> bool: return parts[0]
	_start(car)
	assert_eq(car.engine, Vehicle.EngineState.OFF, "a part is missing")
	parts[0] = true
	_start(car)
	assert_eq(car.engine, Vehicle.EngineState.RUNNING)


func test_a_running_engine_is_heard_and_a_cold_one_is_not() -> void:
	var car: Vehicle = make_car(5.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	var heard: Array[int] = [0]
	var noise: NoiseSystem = add_child_autofree(NoiseSystem.new())
	noise.noise_made.connect(func(_at: Vector3, _radius: float, _kind: int, _source: int) -> void: heard[0] += 1)
	run_for(car, 1.0)
	assert_eq(heard[0], 0, "OFF: no noise")
	_start(car)
	var before: int = heard[0]
	run_for(car, 2.0)
	assert_gt(heard[0], before, "RUNNING: 20 m noise every 0.5 s")


func test_road_burn_matches_the_computed_distance_and_the_car_stalls_after_a_sputter() -> void:
	strip(&"road", 100.0, ROAD_LENGTH)
	var car: Vehicle = make_car(0.55)
	var player: Player = make_player()
	await wait_physics_frames(3)
	seat_driver(car, player)
	_start(car)
	assert_eq(car.engine, Vehicle.EngineState.RUNNING)
	var start_z: float = car.global_position.z
	var seen: Array[float] = []
	car.fuel.emptied.connect(func() -> void: seen.append(start_z - car.global_position.z))
	Input.action_press(&"move_forward")
	var guard: int = 0
	while car.engine == Vehicle.EngineState.RUNNING and guard < 60 * 400:
		step(car)
		guard += 1
	var expected: float = 0.55 / VehicleRules.BURN_ROAD_PER_KM * 1000.0
	assert_eq(seen.size(), 1, "the tank ran dry once")
	assert_between(seen[0], expected * 0.95, expected * 1.05, "ran dry within 5 %% of %.0f m (was %.0f m)" % [expected, seen[0]])
	assert_eq(car.engine, Vehicle.EngineState.STALLED)
	assert_gt(car.speed, -0.01)
	Input.action_release(&"move_forward")
	run_for(car, 6.0)
	assert_almost_eq(car.speed, 0.0, 0.2)
	car.fuel.add(1.0)
	_start(car)
	assert_eq(car.engine, Vehicle.EngineState.RUNNING, "restarts after refuelling")


func test_off_road_burns_more_per_metre() -> void:
	strip(&"grass", 100.0, ROAD_LENGTH)
	var car: Vehicle = make_car(1.0)
	var player: Player = make_player()
	await wait_physics_frames(3)
	seat_driver(car, player)
	_start(car)
	Input.action_press(&"move_forward")
	var start_z: float = car.global_position.z
	for tick: int in 60 * 40:
		step(car)
	var metres: float = start_z - car.global_position.z
	var used: float = 1.0 - car.fuel.litres
	assert_gt(metres, 400.0)
	# 0.25 L/km off the road, cruising at 11 m/s; the first accelerating seconds follow the same per-metre rate.
	assert_between(used / (metres / 1000.0), 0.24, 0.27)


func test_the_chase_floor_keeps_the_last_drops() -> void:
	var car: Vehicle = make_car(0.2)
	car.fuel.floor_litres = 0.05
	assert_true(car.fuel.burn(5.0))
	assert_almost_eq(car.fuel.litres, 0.05, 0.0001)


func test_headlights_are_a_state_with_two_cones_and_a_lit_box() -> void:
	var car: Vehicle = make_car(1.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	var lamps: Array[SpotLight3D] = []
	for node: Node in car.get_children():
		if node is SpotLight3D:
			lamps.append(node as SpotLight3D)
	assert_eq(lamps.size(), 2)
	assert_almost_eq(lamps[0].spot_range, 35.0, 0.01)
	assert_almost_eq(lamps[0].spot_angle, 20.0, 0.01, "a 40 degree cone is a 20 degree half angle")
	assert_false(car.lights_on)
	assert_false(lamps[0].visible)
	var ahead: Vector3 = car.global_position + Vector3(0, 1, -2)
	assert_false(LitArea.any_contains(get_tree(), ahead), "dark")
	car.set_headlights(true)
	assert_true(car.lights_on)
	assert_true(lamps[0].visible and lamps[1].visible)
	assert_true(LitArea.any_contains(get_tree(), car.global_position + Vector3.UP), "occupants count as lit for monster eyes")
	car.set_headlights(false)
	assert_false(lamps[1].visible)


func test_a_wreck_has_no_engine_and_no_lights() -> void:
	var car: Vehicle = make_car(5.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	_start(car)
	car.set_headlights(true)
	car.hurt(1000.0)
	assert_true(car.is_wrecked)
	assert_eq(car.engine, Vehicle.EngineState.OFF)
	assert_false(car.lights_on)


func test_a_restore_puts_the_engine_off_and_brings_back_the_fuel() -> void:
	var car: Vehicle = make_car(7.5)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	_start(car)
	var state: Dictionary = car.get_state()
	assert_almost_eq(float((state["fuel"] as Dictionary)["litres"]), 7.5, 0.01)
	car.fuel.litres = 1.0
	car.set_state(state)
	assert_eq(car.engine, Vehicle.EngineState.OFF)
	assert_almost_eq(car.fuel.litres, 7.5, 0.01)
	assert_eq(car.occupants, [0, 0, 0, 0] as Array[int])
