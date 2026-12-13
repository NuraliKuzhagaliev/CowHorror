extends GutTest
## The pure rules of chapter 5: hold-out time, charging, fire, gate timer, chase maths, the track,
## endings, and the strings. Numbers come from docs/chapters/ch5_mechanics.md.

const DT: float = 0.1


func test_holdout_is_75_for_one_or_two_players_and_90_for_three_or_four() -> void:
	assert_eq(Ch5Rules.holdout_seconds(1), 75.0)
	assert_eq(Ch5Rules.holdout_seconds(2), 75.0)
	assert_eq(Ch5Rules.holdout_seconds(3), 90.0)
	assert_eq(Ch5Rules.holdout_seconds(4), 90.0)


func test_waves_come_every_20_seconds_and_alternate_the_monsters() -> void:
	assert_eq(Ch5Rules.wave_times(75.0), [5.0, 25.0, 45.0, 65.0] as Array[float])
	assert_eq(Ch5Rules.wave_times(90.0), [5.0, 25.0, 45.0, 65.0, 85.0] as Array[float])
	assert_true(Ch5Rules.wave_is_cow(0))
	assert_false(Ch5Rules.wave_is_cow(1))


func test_the_charge_only_grows_while_running_and_stops_at_the_end() -> void:
	assert_eq(Ch5Rules.charge_step(10.0, 75.0, 1.0, false), 10.0)
	assert_eq(Ch5Rules.charge_step(10.0, 75.0, 1.0, true), 11.0)
	assert_eq(Ch5Rules.charge_step(74.5, 75.0, 1.0, true), 75.0)


func test_a_charge_run_of_75_seconds_finishes_in_75_seconds() -> void:
	var charge: float = 0.0
	var ticks: int = 0
	while charge < 75.0:
		charge = Ch5Rules.charge_step(charge, 75.0, DT, true)
		ticks += 1
	assert_almost_eq(float(ticks) * DT, 75.0, 0.2)


func test_lighting_needs_all_three_spots() -> void:
	assert_eq(Ch5Rules.light_result([false, false, false] as Array[bool]), Ch5Rules.Light.NOTHING)
	assert_eq(Ch5Rules.light_result([true, false, false] as Array[bool]), Ch5Rules.Light.FLICKER)
	assert_eq(Ch5Rules.light_result([true, true, false] as Array[bool]), Ch5Rules.Light.FLICKER)
	assert_eq(Ch5Rules.light_result([true, true, true] as Array[bool]), Ch5Rules.Light.BURN)


func test_six_seconds_in_the_fire_kill_and_the_exposure_drains_outside() -> void:
	var exposure: float = 0.0
	for tick: int in 59:
		exposure = Ch5Rules.burn_exposure(exposure, true, DT)
	assert_false(Ch5Rules.burn_is_lethal(exposure))
	exposure = Ch5Rules.burn_exposure(exposure, true, DT * 2.0)
	assert_true(Ch5Rules.burn_is_lethal(exposure))
	assert_eq(Ch5Rules.burn_exposure(2.0, false, 5.0), 0.0)


func test_the_gate_button_rules() -> void:
	var closed: Ch5Rules.GateState = Ch5Rules.GateState.CLOSED
	assert_eq(Ch5Rules.gate_press(false, closed, 0.0), Ch5Rules.Press.REFUSED)
	assert_eq(Ch5Rules.gate_press(true, closed, 0.0), Ch5Rules.Press.OPENED)
	assert_eq(Ch5Rules.gate_press(true, Ch5Rules.GateState.OPEN, 15.0), Ch5Rules.Press.IGNORED)
	assert_eq(Ch5Rules.gate_press(true, Ch5Rules.GateState.OPEN, 8.0), Ch5Rules.Press.EXTENDED)
	assert_eq(Ch5Rules.gate_press(true, Ch5Rules.GateState.OPENING, 1.0), Ch5Rules.Press.IGNORED)


func _run_gate(blocked_until: float, total: float) -> Array[float]:
	## Returns [time fully open, time closed].
	var state: Ch5Rules.GateState = Ch5Rules.GateState.OPENING
	var left: float = Ch5Rules.GATE_MOVE_SECONDS
	var clock: float = 0.0
	var opened_at: float = -1.0
	var closed_at: float = -1.0
	while clock < total and closed_at < 0.0:
		var result: Dictionary = Ch5Rules.gate_tick(state, left, DT, clock < blocked_until, false)
		state = result["state"] as Ch5Rules.GateState
		left = float(result["left"])
		clock += DT
		if state == Ch5Rules.GateState.OPEN and opened_at < 0.0:
			opened_at = clock
		if state == Ch5Rules.GateState.CLOSED:
			closed_at = clock
	return [opened_at, closed_at]


func test_the_gate_stays_open_20_seconds_then_closes() -> void:
	var times: Array[float] = _run_gate(0.0, 60.0)
	assert_almost_eq(times[0], 1.5, 0.2)
	assert_almost_eq(times[1] - times[0], 20.0 + 1.5, 0.4)


func test_the_gate_waits_for_whoever_stands_under_it() -> void:
	var times: Array[float] = _run_gate(30.0, 80.0)
	assert_gt(times[1], 30.0)


func test_a_locked_gate_never_closes() -> void:
	var state: Ch5Rules.GateState = Ch5Rules.GateState.OPEN
	var left: float = 1.0
	for tick: int in 400:
		var result: Dictionary = Ch5Rules.gate_tick(state, left, DT, false, true)
		state = result["state"] as Ch5Rules.GateState
		left = float(result["left"])
	assert_eq(state, Ch5Rules.GateState.OPEN)


func test_the_gate_opens_in_proportion() -> void:
	assert_eq(Ch5Rules.gate_openness(Ch5Rules.GateState.CLOSED, 0.0), 0.0)
	assert_eq(Ch5Rules.gate_openness(Ch5Rules.GateState.OPEN, 5.0), 1.0)
	assert_almost_eq(Ch5Rules.gate_openness(Ch5Rules.GateState.OPENING, 0.75), 0.5, 0.01)


func test_the_chase_waits_for_everybody() -> void:
	assert_true(Ch5Rules.chase_may_start(63.0, true, 3, 3))
	assert_false(Ch5Rules.chase_may_start(63.0, true, 3, 2), "somebody is left behind")
	assert_false(Ch5Rules.chase_may_start(40.0, true, 1, 1), "still north of the line")
	assert_false(Ch5Rules.chase_may_start(63.0, false, 1, 1), "nobody drives")


func test_four_rams_wreck_the_car() -> void:
	var health: float = 100.0
	for ram: int in 3:
		health = Ch5Rules.health_after(health, Ch5Rules.ram_damage(100.0, 1))
	assert_eq(health, 25.0)
	assert_eq(Ch5Rules.health_after(health, Ch5Rules.ram_damage(100.0, 1)), 0.0)


# ---- the chase maths ------------------------------------------------------------------------

func _chase(car_speed: float, seconds: float, model: Ch5ChaseModel, start_s: float = 500.0) -> Dictionary:
	var s_car: float = start_s
	var ram_times: Array[float] = []
	var gaps: Array[float] = []
	var clock: float = 0.0
	while clock < seconds:
		s_car += car_speed * DT
		for event: StringName in model.step(DT, s_car, car_speed):
			if event == &"ram":
				ram_times.append(clock)
		gaps.append(model.gap(s_car))
		clock += DT
	return {"rams": ram_times, "gaps": gaps, "s_car": s_car}


func test_flat_out_she_stays_10_to_25_metres_behind_and_never_rams() -> void:
	var model: Ch5ChaseModel = Ch5ChaseModel.new()
	model.start(500.0)
	var result: Dictionary = _chase(17.0, 180.0, model)
	assert_eq((result["rams"] as Array).size(), 0)
	var gaps: Array = result["gaps"]
	for index: int in range(150, gaps.size()):
		assert_between(float(gaps[index]), 6.5, 26.0, "gap %d" % index)


func test_a_stopped_car_is_rammed_four_times_quickly() -> void:
	var model: Ch5ChaseModel = Ch5ChaseModel.new()
	model.start(500.0)
	var result: Dictionary = _chase(0.0, 20.0, model)
	var rams: Array = result["rams"]
	assert_gte(rams.size(), 4)
	assert_lt(float(rams[3]), 15.0, "four rams within 15 s of standing still")


func test_a_slow_car_is_caught_a_fast_one_is_not() -> void:
	var slow: Ch5ChaseModel = Ch5ChaseModel.new()
	slow.start(500.0)
	assert_gt((_chase(9.0, 90.0, slow)["rams"] as Array).size(), 0)
	var fast: Ch5ChaseModel = Ch5ChaseModel.new()
	fast.start(500.0)
	assert_eq((_chase(16.0, 90.0, fast)["rams"] as Array).size(), 0)


func test_a_flare_throws_her_back_40_metres_then_she_returns() -> void:
	var model: Ch5ChaseModel = Ch5ChaseModel.new()
	model.start(500.0)
	_chase(17.0, 15.0, model)
	var before: float = model.gap(500.0 + 17.0 * 15.0)
	assert_true(model.flare_hit())
	assert_false(model.flare_hit(), "flare-immune for a while")
	var s_car: float = 500.0 + 17.0 * 15.0
	for tick: int in 20:
		s_car += 17.0 * DT
		model.step(DT, s_car, 17.0)
	assert_gt(model.gap(s_car), before + 35.0)
	for tick: int in 150:
		s_car += 17.0 * DT
		model.step(DT, s_car, 17.0)
	assert_lt(model.gap(s_car), 25.0, "she has caught up again")


func test_bangs_and_smashes_startle_her_within_hearing_only() -> void:
	var model: Ch5ChaseModel = Ch5ChaseModel.new()
	model.start(500.0)
	assert_false(model.startled_by(35.0, 50.0), "out of earshot")
	assert_true(model.startled_by(35.0, 20.0))
	assert_eq(model.retreat_left, 12.0)
	assert_false(model.startled_by(20.0, 5.0), "cooldown")
	assert_false(model.startled_by(6.0, 1.0), "a dropped item is not a bang")


func test_a_lunge_warns_then_charges_and_never_closes_on_a_flat_out_car() -> void:
	var model: Ch5ChaseModel = Ch5ChaseModel.new()
	model.start(500.0)
	var seen: Array[StringName] = []
	var s_car: float = 500.0
	var tightest: float = 99.0
	for tick: int in 800:
		s_car += 17.0 * DT
		for event: StringName in model.step(DT, s_car, 17.0):
			seen.append(event)
		if tick > 150:
			tightest = minf(tightest, model.gap(s_car))
	assert_has(seen, &"lunge_warn")
	assert_has(seen, &"lunge")
	assert_gt(tightest, float(Ch5Rules.CHASE["ram_gap"]) + 2.0)


# ---- the track ------------------------------------------------------------------------------

func test_the_track_is_about_three_kilometres_and_ends_over_the_bridge() -> void:
	assert_between(Ch5Track.length(), 2800.0, 3300.0)
	var bridge: Vector3 = Ch5Track.at(Ch5Track.s_at_final_z(640.0))
	assert_almost_eq(bridge.x, 0.0, 0.5)
	assert_almost_eq(bridge.z, 640.0, 1.0)
	assert_almost_eq(Ch5Track.at(0.0).z, 56.0, 0.1)


func test_a_flat_out_run_takes_about_three_minutes() -> void:
	var seconds: float = Ch5Track.s_at_final_z(float(Ch5Rules.FINALE["trigger_z"])) / 17.0
	assert_between(seconds, 150.0, 200.0)


func test_locate_finds_the_place_and_the_side() -> void:
	var s: float = 400.0
	var centre: Vector3 = Ch5Track.at(s)
	var right: Vector3 = Ch5Track.tangent(s).cross(Vector3.UP).normalized()
	var found: Vector3 = Ch5Track.locate(centre + right * 2.0)
	assert_almost_eq(found.x, s, 14.0)
	assert_almost_eq(found.y, 2.0, 0.3)
	assert_almost_eq(Ch5Track.locate(centre - right * 2.0).y, -2.0, 0.3)


func test_the_track_never_leaves_the_world() -> void:
	for point: Vector3 in Ch5Track.points():
		assert_between(point.x, -260.0, 260.0)
		assert_between(point.z, 50.0, 800.0)


# ---- endings --------------------------------------------------------------------------------

func test_the_ending_cases_of_the_finale() -> void:
	var all: Array = Chapters.EVIDENCE.duplicate()
	var six: Array = Chapters.EVIDENCE.duplicate()
	six.erase(&"E4")
	assert_eq(Chapters.ending_for(all, false), Chapters.ENDING_C)
	assert_eq(Chapters.ending_for(all, true), Chapters.ENDING_C, "all evidence beats a burned barn")
	assert_eq(Chapters.ending_for(six, true), Chapters.ENDING_B)
	assert_eq(Chapters.ending_for(six, false), Chapters.ENDING_A)
	assert_eq(Chapters.ending_for([], false), Chapters.ENDING_A)


# ---- strings --------------------------------------------------------------------------------

func _csv_rows(path: String) -> Dictionary:
	var rows: Dictionary = {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() >= 3:
			rows[line[0]] = line
	return rows


func test_every_key_the_chapter_uses_has_english_and_russian() -> void:
	var known: Dictionary = _csv_rows("res://localization/strings.csv")
	known.merge(_csv_rows("res://localization/ch5.csv"))
	known.merge(_csv_rows("res://localization/flow.csv"))
	var pattern: RegEx = RegEx.new()
	pattern.compile("\"((?:C5_|OBJ_C5_|BARK_CAR_|CH5_GRP_|CH5_SOLO_)[A-Z0-9_]+)\"")
	var checked: int = 0
	for path: String in DirAccess.get_files_at("res://game/ch5"):
		if not path.ends_with(".gd"):
			continue
		var text: String = FileAccess.get_file_as_string("res://game/ch5/" + path)
		for found: RegExMatch in pattern.search_all(text):
			var key: String = found.get_string(1)
			assert_true(known.has(key), "%s in %s" % [key, path])
			if known.has(key):
				assert_ne((known[key] as PackedStringArray)[1], "", key)
				assert_ne((known[key] as PackedStringArray)[2], "", key)
				checked += 1
	assert_gt(checked, 15)
	for key: String in Ch5Controller.OBJECTIVES.values():
		assert_true(known.has(key), key)
