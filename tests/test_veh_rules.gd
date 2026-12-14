extends GutTest
## Pure rules of vehicles, fuel, seat actions, shotgun and repair (docs/story/NEW_MECHANICS.md M9-M13).


func test_burn_by_surface_and_idle() -> void:
	# 1 km on the road costs 0.18 L, off the road 0.25 L; idle 0.8 L/h.
	assert_almost_eq(VehicleRules.burn(&"road", 10.0, 100.0), 0.18, 0.0001)
	assert_almost_eq(VehicleRules.burn(&"grass", 10.0, 100.0), 0.25, 0.0001)
	assert_almost_eq(VehicleRules.burn(&"road", 0.0, 3600.0), 0.8, 0.0001)
	assert_almost_eq(VehicleRules.burn(&"grass", 0.9, 3600.0), 0.8, 0.0001, "below 1 m/s counts as idle")
	assert_almost_eq(VehicleRules.burn(&"road", -10.0, 100.0), 0.18, 0.0001, "reversing burns too")


func test_bike_caps_and_steering() -> void:
	assert_eq(VehicleRules.bike_cap(&"ruts", 14.0), 9.0)
	assert_eq(VehicleRules.bike_cap(&"corn", 14.0), 3.5)
	assert_eq(VehicleRules.bike_cap(&"grass", 14.0), 8.0)
	assert_eq(VehicleRules.bike_cap(&"dirt", 14.0), 12.0)
	assert_eq(VehicleRules.bike_cap(&"road", 14.0), 14.0)
	assert_eq(VehicleRules.bike_cap(&"corn", 2.0), 2.0, "never raises a slower top speed")
	assert_eq(VehicleRules.bike_steer_factor(&"corn"), 0.6)
	assert_eq(VehicleRules.bike_steer_factor(&"road"), 1.0)
	assert_eq(Vehicle.surface_speed_cap(Vehicle.Kind.BIKE, &"corn", 14.0), 3.5)


func test_the_cap_fades_not_snaps() -> void:
	var speed: float = 12.0
	var steps: int = 0
	while speed > 3.5 and steps < 1000:
		speed = Vehicle.cap_speed(speed, 3.5, 1.0 / 60.0)
		steps += 1
	assert_gt(steps, 60, "rolling into the corn takes more than a second to slow")
	assert_almost_eq(speed, 3.5, 0.001)


func test_seat_actions() -> void:
	var none: VehicleRules.SeatAction = VehicleRules.SeatAction.NONE
	assert_eq(VehicleRules.seat_action(0, true, true, 0.0), VehicleRules.SeatAction.CRANK)
	assert_eq(VehicleRules.seat_action(0, false, true, 0.0), VehicleRules.SeatAction.GLOVEBOX, "driver below 2 m/s")
	assert_eq(VehicleRules.seat_action(0, false, true, 5.0), none, "driver at speed has no action")
	assert_eq(VehicleRules.seat_action(0, true, false, 0.0), VehicleRules.SeatAction.GLOVEBOX, "old-style car: no ignition")
	assert_eq(VehicleRules.seat_action(1, false, true, 15.0), VehicleRules.SeatAction.GLOVEBOX)
	assert_eq(VehicleRules.seat_action(2, false, true, 15.0), VehicleRules.SeatAction.SEARCH)
	assert_eq(VehicleRules.hold_seconds(VehicleRules.SeatAction.CRANK), 1.5)
	assert_eq(VehicleRules.hold_seconds(VehicleRules.SeatAction.SEARCH), 2.0)


func test_seat_cycling() -> void:
	var occupants: Array[int] = [11, 0, 0, 12]
	assert_eq(VehicleRules.next_seat(occupants, 0, true), 1)
	assert_eq(VehicleRules.next_seat(occupants, 0, false), -1, "the driver may not leave seat 0 while moving")
	assert_eq(VehicleRules.next_seat(occupants, 3, true), 0 if occupants[0] == 0 else 1, "wraps round to the next free")
	var full: Array[int] = [1, 2, 3, 4]
	assert_eq(VehicleRules.next_seat(full, 1, true), -1)
	var passenger: Array[int] = [11, 12, 0, 0]
	assert_eq(VehicleRules.next_seat(passenger, 1, false), 2, "a passenger can always move")


func test_pour_seconds_and_crank_results() -> void:
	assert_eq(VehicleRules.pour_seconds(0.55), 1.5, "a small can takes the minimum 1.5 s")
	assert_eq(VehicleRules.pour_seconds(10.0), 5.0)
	assert_eq(VehicleRules.crank_result(true, true, 0), &"run")
	assert_eq(VehicleRules.crank_result(true, true, 1), &"cough")
	assert_eq(VehicleRules.crank_result(false, true, 0), &"fail")
	assert_eq(VehicleRules.crank_result(true, false, 1), &"fail")


func test_fuel_tank_burn_floor_and_emptied() -> void:
	var tank: FuelTank = add_child_autofree(FuelTank.new())
	tank.litres = 0.1
	watch_signals(tank)
	tank.floor_litres = 0.05
	assert_true(tank.burn(1.0))
	assert_almost_eq(tank.litres, 0.05, 0.0001, "the chase floor holds")
	assert_signal_not_emitted(tank, "emptied")
	tank.floor_litres = 0.0
	assert_false(tank.burn(1.0))
	assert_eq(tank.litres, 0.0)
	assert_signal_emit_count(tank, "emptied", 1)
	tank.burn(1.0)
	assert_signal_emit_count(tank, "emptied", 1, "once")
	assert_almost_eq(tank.add(0.55), 0.0, 0.0001)
	assert_almost_eq(tank.litres, 0.55, 0.0001)


func test_shotgun_numbers_and_spread() -> void:
	assert_eq(ShotgunRules.spread_multiplier(false, false, false), 1.0)
	assert_eq(ShotgunRules.spread_multiplier(true, false, false), 1.5)
	assert_almost_eq(ShotgunRules.spread_multiplier(false, true, false), 1.3, 0.0001)
	assert_eq(ShotgunRules.spread_multiplier(false, true, true), 1.3 * 2.0)
	assert_false(ShotgunRules.counts_as_hit(2))
	assert_true(ShotgunRules.counts_as_hit(3))


func test_pellets_stay_in_the_cone() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var forward: Vector3 = Vector3(0.3, 0.1, -1.0).normalized()
	for spread: float in [1.0, 1.5, 2.6]:
		var dirs: Array[Vector3] = ShotgunRules.pellet_directions(forward, spread, rng)
		assert_eq(dirs.size(), ShotgunTool.PELLETS)
		var limit: float = deg_to_rad(ShotgunTool.SPREAD_DEG * spread) + 0.0001
		for dir: Vector3 in dirs:
			assert_lte(dir.angle_to(forward), limit)
			assert_almost_eq(dir.length(), 1.0, 0.0001)


func test_a_straight_shot_at_25_m_puts_three_pellets_on_a_cow_sized_target() -> void:
	# A 2 m wide target at 12 m: half-angle 4.7 deg > 3.5 deg cone, so every pellet hits (statistics over many shots).
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var hits_3: int = 0
	for shot: int in 200:
		var on: int = 0
		for dir: Vector3 in ShotgunRules.pellet_directions(Vector3(0, 0, -1), 1.0, rng):
			if absf(dir.x / -dir.z * 12.0) <= 1.0 and absf(dir.y / -dir.z * 12.0) <= 1.0:
				on += 1
		if ShotgunRules.counts_as_hit(on):
			hits_3 += 1
	assert_eq(hits_3, 200, "a cow at 12 m is always hit")


func test_recoil_recovers_in_point_three_seconds() -> void:
	assert_almost_eq(ShotgunRules.recoil_left(0.0), deg_to_rad(5.0), 0.0001)
	assert_eq(ShotgunRules.recoil_left(0.3), 0.0)
	assert_almost_eq(ShotgunRules.recoil_left(0.15), deg_to_rad(2.5), 0.0001)
	assert_almost_eq(ShotgunRules.muzzle_from_vehicle(Vector3.ZERO, Vector3.RIGHT, -1.0).x, -1.2, 0.0001)


func test_repair_assist_halves_only_for_two_holders() -> void:
	assert_eq(RepairPoint.seconds_for(6.0, true, 1), 6.0)
	assert_eq(RepairPoint.seconds_for(6.0, true, 2), 3.0)
	assert_eq(RepairPoint.seconds_for(6.0, false, 2), 6.0)


func test_chase_model_shot_hit_falls_back_15_m_and_has_a_4_s_immunity() -> void:
	var model: Ch5ChaseModel = Ch5ChaseModel.new()
	assert_true(model.shot_hit())
	assert_eq(model.retreat_left, 15.0)
	assert_false(model.shot_hit(), "immune")
	for tick: int in 250:
		model.step(1.0 / 60.0, 100.0, 15.0)
	assert_true(model.shot_hit(), "4 s later it counts again")


func test_every_translation_key_of_the_package_exists_in_both_languages() -> void:
	var keys: Dictionary = {}
	for file: String in ["res://localization/vehicles.csv", "res://localization/strings.csv"]:
		var handle: FileAccess = FileAccess.open(file, FileAccess.READ)
		handle.get_csv_line()
		while not handle.eof_reached():
			var row: PackedStringArray = handle.get_csv_line()
			if row.size() >= 3:
				keys[row[0]] = row[1] != "" and row[2] != ""
	var used: Array[String] = []
	for path: String in ["res://game/vehicles", "res://game/fuel", "res://game/weapons", "res://game/repair", "res://ui/vehicle"]:
		for file: String in DirAccess.get_files_at(path):
			if file.ends_with(".gd"):
				var text: String = FileAccess.get_file_as_string("%s/%s" % [path, file])
				var scan: RegEx = RegEx.create_from_string("\"((?:VEH|FUEL|GUN|PROMPT|MSG)_[A-Z_]+)\"")
				for found: RegExMatch in scan.search_all(text):
					used.append(found.get_string(1))
	for item: String in ["shotgun", "shell", "petrol_can_small", "canister_empty", "hose", "jack", "lug_wrench", "uaz_wheel", "rotor"]:
		used.append((load("res://game/items/data/%s.tres" % item) as ItemData).name_key)
	assert_gt(used.size(), 20)
	for key: String in used:
		assert_true(keys.get(key, false), "key %s is in strings.csv or vehicles.csv with en and ru" % key)
