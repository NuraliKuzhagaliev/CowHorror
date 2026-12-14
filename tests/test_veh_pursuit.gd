extends VehTestBase
## CarPursuit changes (M10.9-M10.10, M12): keep_position, the shot, the asphalt cap and the give-up gap, the chase fuel floor.

const DT: float = 1.0 / 60.0


func _setup(surface: StringName, monster_at: Vector3 = Vector3(0, 0, 40), keep: bool = false) -> Array:
	var car: Vehicle = make_car(5.0, false)
	car.surface = surface
	var cow: Node3D = add_child_autofree(Node3D.new())
	cow.global_position = monster_at
	var pursuit: CarPursuit = add_child_autofree(CarPursuit.new())
	pursuit.begin(car, cow, keep)
	return [car, cow, pursuit]


## The car drives straight ahead (-Z) at `speed` for `seconds`; the pursuit is stepped by hand.
func _drive(car: Vehicle, pursuit: CarPursuit, speed: float, seconds: float) -> void:
	car.speed = speed
	for tick: int in int(seconds / DT):
		car.global_position.z -= speed * DT
		pursuit.step(DT)
		if not pursuit.running:
			return


func test_keep_position_does_not_teleport_the_cow() -> void:
	var made: Array = _setup(&"grass", Vector3(3.0, 0.0, 22.0), true)
	var cow: Node3D = made[1] as Node3D
	var pursuit: CarPursuit = made[2] as CarPursuit
	assert_true(pursuit.running)
	assert_almost_eq(cow.global_position.x, 3.0, 0.001, "begin itself leaves her where she is")
	assert_almost_eq(cow.global_position.z, 22.0, 0.001)
	pursuit.step(DT)
	assert_lt(cow.global_position.distance_to(Vector3(3.0, 0.0, 22.0)), 1.0, "no jump on the first tick")
	assert_almost_eq(pursuit.model.gap(pursuit.odometer), 22.14, 0.5, "the gap is the real distance")


func test_the_default_start_still_puts_her_30_m_behind() -> void:
	var made: Array = _setup(&"grass", Vector3(50, 0, -50))
	var cow: Node3D = made[1] as Node3D
	assert_almost_eq(cow.global_position.z, 30.0, 0.5)


func test_keep_position_never_starts_inside_the_ram_gap() -> void:
	var made: Array = _setup(&"grass", Vector3(0.0, 0.0, 1.0), true)
	var pursuit: CarPursuit = made[2] as CarPursuit
	assert_gt(pursuit.model.gap(pursuit.odometer), float(Ch5Rules.CHASE["ram_gap"]))


func test_on_asphalt_she_tops_out_at_15_and_gives_up_at_60_m() -> void:
	var made: Array = _setup(&"road")
	var car: Vehicle = made[0] as Vehicle
	var pursuit: CarPursuit = made[2] as CarPursuit
	watch_signals(pursuit)
	_drive(car, pursuit, 19.4, 40.0)
	assert_signal_emitted(pursuit, "gave_up")
	assert_false(pursuit.running)
	assert_gte(car.global_position.distance_to((made[1] as Node3D).global_position), 55.0)


func test_off_the_road_she_keeps_up_and_never_gives_up() -> void:
	var made: Array = _setup(&"grass")
	var car: Vehicle = made[0] as Vehicle
	var pursuit: CarPursuit = made[2] as CarPursuit
	watch_signals(pursuit)
	_drive(car, pursuit, 11.1, 60.0)
	assert_signal_not_emitted(pursuit, "gave_up")
	assert_true(pursuit.running)
	assert_lt(pursuit.model.gap(pursuit.odometer), 30.0)


func test_a_mixed_strip_gives_up_only_on_the_road() -> void:
	var made: Array = _setup(&"grass")
	var car: Vehicle = made[0] as Vehicle
	var pursuit: CarPursuit = made[2] as CarPursuit
	watch_signals(pursuit)
	_drive(car, pursuit, 11.1, 30.0)
	assert_true(pursuit.running, "still after 30 s on the grass")
	car.surface = &"road"
	_drive(car, pursuit, 19.4, 40.0)
	assert_signal_emitted(pursuit, "gave_up")


func test_a_shot_throws_her_back_15_m_and_a_second_one_inside_4_s_does_nothing() -> void:
	var made: Array = _setup(&"grass")
	var car: Vehicle = made[0] as Vehicle
	var pursuit: CarPursuit = made[2] as CarPursuit
	_drive(car, pursuit, 11.1, 3.0)
	var before: float = pursuit.model.gap(pursuit.odometer)
	assert_true(pursuit.shot_hit())
	assert_false(pursuit.shot_hit(), "immune")
	_drive(car, pursuit, 11.1, 1.0)
	assert_gt(pursuit.model.gap(pursuit.odometer), before + 10.0)
	_drive(car, pursuit, 11.1, 4.0)
	assert_true(pursuit.shot_hit(), "4 s later it counts")


func test_the_pursuit_keeps_the_last_drops_in_the_tank_and_lets_go_afterwards() -> void:
	var made: Array = _setup(&"grass")
	var car: Vehicle = made[0] as Vehicle
	var pursuit: CarPursuit = made[2] as CarPursuit
	assert_almost_eq(car.fuel.floor_litres, 0.05, 0.0001)
	pursuit.stop()
	assert_eq(car.fuel.floor_litres, 0.0)


func test_a_wreck_stops_the_pursuit_and_frees_the_fuel() -> void:
	var made: Array = _setup(&"grass")
	var car: Vehicle = made[0] as Vehicle
	var pursuit: CarPursuit = made[2] as CarPursuit
	car.hurt(1000.0)
	pursuit.step(DT)
	assert_false(pursuit.running)
	assert_eq(car.fuel.floor_litres, 0.0)
