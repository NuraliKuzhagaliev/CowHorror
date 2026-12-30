extends GutTest
## MA-20 and MA-21: the car and bike numbers of MOVEMENT_CONTROLS 10, rams, crashes, exit speed,
## noises, saving a vehicle, and the optional pursuit hook (CarPursuit).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _noise: NoiseSystem
var _radii: Array[float] = []


func before_each() -> void:
	_radii.clear()
	_noise = add_child_autofree(NoiseSystem.new())
	_noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void: _radii.append(radius))


func _vehicle(kind: Vehicle.Kind, node_name: String = "TestVehicle") -> Vehicle:
	var ride: Vehicle = Vehicle.create(kind)
	ride.name = node_name
	return add_child_autofree(ride)


func _player(peer: int) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	return add_child_autofree(player)


func _cow() -> Zorka:
	var cow: Zorka = Zorka.new()
	add_child_autofree(cow)
	return cow


# ---- numbers ----

func test_the_car_tops_out_at_70_kmh_and_the_bike_keeps_the_arcade_14() -> void:
	assert_almost_eq(_vehicle(Vehicle.Kind.CAR).max_speed * 3.6, 70.0, 0.01)
	assert_eq(_vehicle(Vehicle.Kind.BIKE).max_speed, 14.0, "the developer's decision: the arcade bike stays at 14 m/s")


func test_a_car_is_held_to_40_kmh_on_soft_ground_a_bike_is_not() -> void:
	var cap: float = Vehicle.surface_speed_cap(Vehicle.Kind.CAR, &"grass", Vehicle.CAR_ROAD_SPEED)
	assert_almost_eq(cap * 3.6, 40.0, 0.01)
	assert_eq(Vehicle.surface_speed_cap(Vehicle.Kind.CAR, &"hay", 30.0), Vehicle.CAR_OFFROAD_SPEED)
	assert_eq(Vehicle.surface_speed_cap(Vehicle.Kind.CAR, &"road", Vehicle.CAR_ROAD_SPEED), Vehicle.CAR_ROAD_SPEED)
	assert_eq(Vehicle.surface_speed_cap(Vehicle.Kind.CAR, &"concrete", Vehicle.CAR_ROAD_SPEED), Vehicle.CAR_ROAD_SPEED)
	assert_eq(Vehicle.surface_speed_cap(Vehicle.Kind.BIKE, &"grass", 14.0), 8.0, "M9: a bike is slower on grass (8 m/s)")
	assert_eq(Vehicle.surface_speed_cap(Vehicle.Kind.BIKE, &"road", 14.0), 14.0)
	assert_eq(Vehicle.surface_speed_cap(Vehicle.Kind.CAR, &"grass", 8.0), 8.0, "never raises a slower top speed")


func test_speed_above_the_cap_fades_to_it_without_a_snap() -> void:
	var cap: float = Vehicle.CAR_OFFROAD_SPEED
	var after: float = Vehicle.cap_speed(19.0, cap, 0.1)
	assert_lt(after, 19.0)
	assert_gt(after, cap)
	assert_eq(Vehicle.cap_speed(5.0, cap, 0.1), 5.0, "below the cap nothing changes")
	assert_eq(Vehicle.cap_speed(-19.0, cap, 10.0), -cap, "reversing is capped as well")


func test_a_car_on_grass_slows_down_through_the_probe() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	car.surface_probe = func(_at: Vector3) -> StringName: return &"grass"
	car._update_surface(1.0)
	assert_eq(car.surface, &"grass")
	car.speed = 19.0
	car.speed = Vehicle.cap_speed(car.speed, Vehicle.surface_speed_cap(car.kind, car.surface, car.max_speed), 5.0)
	assert_almost_eq(car.speed, Vehicle.CAR_OFFROAD_SPEED, 0.01)


# ---- crashes and rams ----

func test_a_hard_crash_costs_ten_percent_once_per_second() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	car._crash_damage()
	assert_eq(car.health, 90.0)
	car._crash_damage()
	assert_eq(car.health, 90.0, "the same impact is not counted twice")
	car._crash_clock = 0.0
	car._crash_damage()
	assert_eq(car.health, 80.0)


func test_a_crash_report_from_somebody_who_is_not_the_driver_is_ignored() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	car._on_interacted(_player(5))
	car._report_crash(30.0)
	assert_eq(car.health, 100.0, "only the driver's peer is believed (this call has sender 0)")


func test_each_ram_costs_a_quarter_and_four_rams_are_a_crash() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	watch_signals(car)
	for count: int in 3:
		assert_true(car.take_ram())
		assert_eq(car.health, 100.0 - 25.0 * (count + 1))
		assert_false(car.is_wrecked)
	assert_true(car.take_ram())
	assert_true(car.is_wrecked, "the fourth ram is a crash")
	assert_eq(car.health, 0.0)
	assert_eq(car.rams, Vehicle.RAMS_TO_CRASH)
	assert_signal_emit_count(car, "rammed", 4)
	assert_false(car.take_ram(), "a wreck is not rammed again")


func test_a_ram_after_a_crash_still_ends_at_four() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	car._crash_damage()
	for _ram: int in 4:
		car.take_ram()
	assert_true(car.is_wrecked)


func test_a_ram_by_an_immune_monster_costs_nothing() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var cow: Zorka = _cow()
	cow.on_stunned(5.0)
	assert_eq(cow.state, Zorka.State.STUNNED)
	assert_false(car.take_ram(cow), "stunned: she cannot ram")
	assert_eq(car.health, 100.0)
	assert_eq(car.rams, 0)


func test_driving_into_a_stunned_monster_does_not_dent_the_car() -> void:
	var bike: Vehicle = _vehicle(Vehicle.Kind.BIKE)
	var cow: Zorka = _cow()
	cow.global_position = Vector3(0.0, 0.0, 1.5)
	cow.on_stunned(5.0)
	bike.speed = 10.0
	bike._ram_monsters(0.1)
	assert_eq(bike.health, bike.max_health, "she shrugs it off, the bike pays nothing")


func _farmer() -> Farmer:
	var farmer: Farmer = Farmer.new()
	add_child_autofree(farmer)
	return farmer


## A ram on a monster that cannot be stunned must neither hurt the car nor start the 3 s cooldown.
func _assert_ram_is_free(car: Vehicle, monster: Zorka, message: String) -> void:
	monster.global_position = car.global_position + Vector3(0.0, 0.0, 1.5)
	car.speed = 12.0
	car._ram_monsters(0.1)
	assert_eq(car.health, car.max_health, message)
	assert_eq(car._ram_clock, 0.0, "%s: no cooldown" % message)


func test_a_ram_on_the_real_cow_states_that_shrug_it_off_costs_nothing() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var cow: Zorka = _cow()
	cow.on_stunned(5.0)
	_assert_ram_is_free(car, cow, "stunned cow")
	cow._enter(Zorka.State.FLEE, 5.0)
	_assert_ram_is_free(car, cow, "fleeing cow")
	# After a flee ends she is flag-immune for a while (set by the real FLEE exit).
	cow._enter(Zorka.State.FLEE, 0.0)
	cow._physics_process(0.1)
	assert_eq(cow.state, Zorka.State.PATROL)
	_assert_ram_is_free(car, cow, "flare-immune cow")


func test_a_ram_on_the_farmer_in_stun_hurry_and_immunity_costs_nothing_but_a_free_farmer_does() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var farmer: Farmer = _farmer()
	farmer.global_position = Vector3(0.0, 0.0, 1.5)
	car.speed = 12.0
	car._ram_monsters(0.1)
	assert_eq(farmer.state, Zorka.State.STUNNED, "a free farmer is stunned by the car")
	assert_eq(car.health, car.max_health - Vehicle.RAM_DAMAGE, "and it costs a ram")
	assert_gt(car._ram_clock, 0.0)
	car._ram_clock = 0.0
	car.health = car.max_health
	_assert_ram_is_free(car, farmer, "stunned farmer")
	# Let the stun run out: he hurries, immune to flares for the hurry and the 30 s after.
	for _step: int in 8:
		farmer._physics_process(0.5)
	assert_ne(farmer.state, Zorka.State.STUNNED, "the stun is over, he hurries")
	_assert_ram_is_free(car, farmer, "hurrying farmer")
	for _step: int in 22:
		farmer._physics_process(0.5)
	_assert_ram_is_free(car, farmer, "farmer in the 30 s after the hurry")
	for _step: int in 80:
		farmer._physics_process(0.5)
	farmer.global_position = car.global_position + Vector3(0.0, 0.0, 1.5)
	car.speed = 12.0
	car._ram_monsters(0.1)
	assert_eq(car.health, car.max_health - Vehicle.RAM_DAMAGE, "the immunity is over: a ram counts again")


func test_driving_into_a_free_monster_costs_a_ram() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var cow: Zorka = _cow()
	cow.global_position = Vector3(0.0, 0.0, 1.5)
	car.speed = 12.0
	car._ram_monsters(0.1)
	assert_eq(cow.state, Zorka.State.STUNNED)
	assert_eq(car.health, 100.0 - Vehicle.RAM_DAMAGE)


# ---- exit, noise, signals ----

func test_a_car_can_only_be_left_below_5_kmh() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var player: Player = _player(1)
	car._on_interacted(player)
	assert_eq(car.driver(), 1)
	car.speed = 8.0
	car._on_interacted(player)
	assert_eq(car.driver(), 1, "at speed E does nothing")
	car.speed = Vehicle.EXIT_MAX_SPEED + 0.1
	car._try_exit(1)
	assert_eq(car.driver(), 1)
	car.speed = Vehicle.EXIT_MAX_SPEED - 0.1
	car._on_interacted(player)
	assert_eq(car.driver(), 1, "E on the vehicle never gets a rider off (a late repeat of the boarding press)")
	car._try_exit(1)
	assert_eq(car.driver(), 0, "slow enough: out")


func test_a_bike_can_be_left_at_any_speed_and_the_dead_always_fall_out() -> void:
	var bike: Vehicle = _vehicle(Vehicle.Kind.BIKE)
	var player: Player = _player(1)
	bike._on_interacted(player)
	bike.speed = 10.0
	assert_true(bike.can_exit())
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR, "Car2")
	var other: Player = _player(2)
	car._on_interacted(other)
	car.speed = 15.0
	car.release_rider(2)
	assert_eq(car.driver(), 0, "a dead or gone rider is released at any speed")


func test_a_bike_has_no_engine_noise_and_a_car_is_heard_at_20_m() -> void:
	var bike: Vehicle = _vehicle(Vehicle.Kind.BIKE)
	var rider: Player = _player(1)
	bike._on_interacted(rider)
	bike.speed = 10.0
	bike._make_engine_noise(1.0)
	assert_eq(_radii.size(), 0, "only the bell makes noise on a bike")
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR, "Car3")
	var driver: Player = _player(2)
	car._on_interacted(driver)
	car.speed = 3.0
	car._make_engine_noise(1.0)
	assert_eq(_radii, [20.0] as Array[float], "20 m for a running car, whatever the speed")


func test_an_undriven_car_makes_no_noise() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	car.speed = 5.0
	car._make_engine_noise(1.0)
	assert_eq(_radii.size(), 0)


func test_the_horn_is_60_m_the_bell_25_m_and_only_for_the_driver() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var driver: Player = _player(1)
	car._on_interacted(driver)
	car._sound_signal(2, BikeBell.Voice.CALM)
	assert_eq(_radii.size(), 0, "somebody else cannot honk")
	car._sound_signal(1, BikeBell.Voice.CALM)
	assert_eq(_radii, [60.0] as Array[float])
	car._sound_signal(1, BikeBell.Voice.CALM)
	assert_eq(_radii.size(), 1, "one honk per second")
	var bike: Vehicle = _vehicle(Vehicle.Kind.BIKE, "Bike2")
	var rider: Player = _player(3)
	bike._on_interacted(rider)
	bike._sound_signal(3, BikeBell.Voice.CALM)
	assert_eq(_radii[1], 25.0)


# ---- stateful (MA-21) ----

func test_a_named_vehicle_is_stateful_an_unnamed_one_is_not() -> void:
	assert_true(_vehicle(Vehicle.Kind.CAR, "PoliceVehicle").is_in_group(&"stateful"))
	var anonymous: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(anonymous)
	assert_false(str(anonymous.name).begins_with("@") and anonymous.is_in_group(&"stateful"))


func test_state_round_trip_keeps_place_health_and_wreck() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	car.global_position = Vector3(10.0, 0.5, -20.0)
	car.rotation.y = 1.2
	car.hurt(30.0)
	var saved: Dictionary = car.get_state()
	assert_eq(JSON.parse_string(JSON.stringify(saved)).size(), saved.size(), "survives the JSON save file")
	var fresh: Vehicle = _vehicle(Vehicle.Kind.CAR, "Fresh")
	fresh.set_state(JSON.parse_string(JSON.stringify(saved)) as Dictionary)
	assert_almost_eq(fresh.global_position.x, 10.0, 0.01)
	assert_almost_eq(fresh.global_position.z, -20.0, 0.01)
	assert_almost_eq(fresh.rotation.y, 1.2, 0.01)
	assert_eq(fresh.health, 70.0)
	assert_false(fresh.is_wrecked)


## A loaded checkpoint leaves nobody in the dark: the lamp of a bike is as it was saved, and lit in a save without a word of it.
func test_a_restore_keeps_the_lamp_of_a_bike() -> void:
	var bike: Vehicle = _vehicle(Vehicle.Kind.BIKE, "Bike")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(bike.get_state())) as Dictionary
	bike.lamp.set_lit(false)
	var dark: Dictionary = JSON.parse_string(JSON.stringify(bike.get_state())) as Dictionary
	bike.set_state(saved)
	assert_true(bike.lamp.is_lit)
	bike.set_state(dark)
	assert_false(bike.lamp.is_lit)
	saved.erase("lamp")
	bike.set_state(saved)
	assert_true(bike.lamp.is_lit)
	saved["lamp"] = "no"
	bike.set_state(saved)
	assert_true(bike.lamp.is_lit)


func test_a_restore_puts_nobody_in_the_seats_and_stops_the_vehicle() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var player: Player = _player(1)
	car._on_interacted(player)
	car.speed = 4.0
	car.set_state({"at": [1.0, 0.0, 2.0], "yaw": 0.0, "health": 100.0, "wrecked": false})
	assert_eq(car.driver(), 0)
	assert_eq(car.speed, 0.0)
	assert_null(player.vehicle)


func test_a_saved_wreck_is_a_wreck_and_a_restore_never_repairs_one() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	car.set_state({"at": [0.0, 0.0, 0.0], "yaw": 0.0, "health": 0.0, "wrecked": true})
	assert_true(car.is_wrecked)
	assert_eq(car.health, 0.0)
	car.global_position = Vector3(7.0, 0.0, 7.0)
	car.set_state({"at": [50.0, 0.0, 50.0], "yaw": 0.0, "health": 100.0, "wrecked": false})
	assert_true(car.is_wrecked, "a wreck stays down")
	assert_eq(car.health, 0.0)
	assert_almost_eq(car.global_position.x, 7.0, 0.01, "and stays where it fell")


func test_a_damaged_save_cannot_crash_a_restore() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	car.set_state({"at": "far", "yaw": "x", "health": [], "wrecked": 3})
	car.set_state({"at": [1.0, INF, 0.0]})
	car.set_state({})
	assert_eq(car.health, 100.0)


func test_the_checkpoint_service_saves_and_restores_a_vehicle() -> void:
	SeedService.seed_value = 7
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	add_child_autofree(Notebook.new())
	var level: Node3D = add_child_autofree(Node3D.new())
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	car.name = "Car"
	level.add_child(car)
	car.global_position = Vector3(30.0, 0.0, 40.0)
	car.hurt(40.0)
	var snapshot: Dictionary = service.snapshot(level, "cp5_2", Vector3.ZERO, 0)
	assert_true((snapshot["world"] as Dictionary).has("Car"))
	car.global_position = Vector3.ZERO
	car.hurt(40.0)
	var round_trip: Dictionary = JSON.parse_string(JSON.stringify(snapshot)) as Dictionary
	service.restore(level, round_trip)
	assert_almost_eq(car.global_position.x, 30.0, 0.01)
	assert_eq(car.health, 20.0, "never healed above what is left: 100-40-40, the save said 60 so the lower value stays")


# ---- the pursuit hook ----

func test_the_trail_gives_the_point_and_heading_behind_the_car() -> void:
	var trail: Array[Vector4] = [Vector4(0, 0, 0, 0), Vector4(0, 0, -10, 10), Vector4(10, 0, -10, 20)]
	var start: Transform3D = CarPursuit.point_on_trail(trail, 5.0)
	assert_almost_eq(start.origin.z, -5.0, 0.01)
	var bend: Transform3D = CarPursuit.point_on_trail(trail, 15.0)
	assert_almost_eq(bend.origin.x, 5.0, 0.01)
	assert_almost_eq((-bend.basis.z).x, 1.0, 0.01, "heading follows the leg")
	var before_start: Transform3D = CarPursuit.point_on_trail(trail, -4.0)
	assert_almost_eq(before_start.origin.z, 4.0, 0.01, "before the first crumb the trail goes straight back")


func _pursuit(car: Vehicle, pursuer: Node3D) -> CarPursuit:
	var pursuit: CarPursuit = add_child_autofree(CarPursuit.new())
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	pursuit.begin(car, pursuer)
	return pursuit


## Drives the car straight ahead (-Z) at `speed` for `seconds`.
func _drive(pursuit: CarPursuit, car: Vehicle, speed: float, seconds: float) -> Array[int]:
	var rams: Array[int] = []
	pursuit.rammed.connect(func(count: int) -> void: rams.append(count))
	var dt: float = 0.05
	for _tick: int in int(seconds / dt):
		car.speed = speed
		car.global_position += Vector3(0.0, 0.0, -speed * dt)
		pursuit.step(dt)
	return rams


func test_the_pursuer_starts_30_m_behind_and_settles_between_10_and_25_m() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var pursuer: Node3D = add_child_autofree(Node3D.new())
	var pursuit: CarPursuit = _pursuit(car, pursuer)
	assert_almost_eq(pursuer.global_position.z, 30.0, 0.5, "behind = +Z when the car faces -Z")
	# Off the road her top speed is the chase's 21 m/s; on asphalt it is 15 (M10.10, tests/test_veh_pursuit.gd).
	car.surface = &"grass"
	_drive(pursuit, car, 15.0, 20.0)
	var gap: float = pursuit.model.gap(pursuit.odometer)
	assert_between(gap, 10.0, 25.0)
	assert_between(pursuer.global_position.distance_to(car.global_position), 9.0, 26.0)


func test_a_slow_car_is_rammed_each_ram_costs_a_quarter_and_four_wreck_it() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var pursuer: Node3D = add_child_autofree(Node3D.new())
	var pursuit: CarPursuit = _pursuit(car, pursuer)
	watch_signals(pursuit)
	var rams: Array[int] = _drive(pursuit, car, 3.0, 60.0)
	assert_gte(rams.size(), 1, "a crawling car is caught")
	assert_eq(car.health, 100.0 - 25.0 * rams.size() if rams.size() < 4 else 0.0)
	if rams.size() >= 4:
		assert_true(car.is_wrecked)
		assert_signal_emitted(pursuit, "crashed")


func test_a_flare_makes_her_fall_back_40_m() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var pursuer: Node3D = add_child_autofree(Node3D.new())
	var pursuit: CarPursuit = _pursuit(car, pursuer)
	_drive(pursuit, car, 15.0, 15.0)
	var before: float = pursuit.model.gap(pursuit.odometer)
	assert_true(pursuit.flare_hit())
	_drive(pursuit, car, 15.0, 3.0)
	assert_gt(pursuit.model.gap(pursuit.odometer), before + 30.0)
	assert_false(pursuit.flare_hit(), "flare-immune for a while")


func test_a_real_zorka_stunned_by_a_flare_falls_back_by_herself() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var cow: Zorka = _cow()
	var pursuit: CarPursuit = _pursuit(car, cow)
	_drive(pursuit, car, 15.0, 15.0)
	var before: float = pursuit.model.gap(pursuit.odometer)
	cow.on_stunned(5.0)
	_drive(pursuit, car, 15.0, 3.0)
	assert_gt(pursuit.model.gap(pursuit.odometer), before + 30.0)


func test_a_stunned_pursuer_that_reaches_the_car_does_not_cost_a_ram() -> void:
	var car: Vehicle = _vehicle(Vehicle.Kind.CAR)
	var cow: Zorka = _cow()
	var pursuit: CarPursuit = _pursuit(car, cow)
	cow.on_stunned(100.0)
	pursuit._on_ram()
	assert_eq(car.health, 100.0)
	assert_eq(car.rams, 0)
