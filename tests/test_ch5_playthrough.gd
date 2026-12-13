extends GutTest
## Chapter 5 on a stand-in farm: the real code paths from the first battery to the endings,
## driven the way the player's input drives them (interact-level calls, advanced time).

const FARM: PackedScene = preload("res://game/ch5/ch5_test_farm.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const BATTERY_DATA: ItemData = preload("res://game/items/data/car_battery.tres")

var _director: ChapterDirector
var _deaths: DeathDirector
var _service: CheckpointService
var _noise: NoiseSystem
var _farm: Node3D
var _ch5: Ch5Controller
var _player: Player
var _noises: Array[float] = []


func before_each() -> void:
	SeedService.seed_value = 777
	_noises.clear()
	_noise = add_child_autofree(NoiseSystem.new())
	_noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void: _noises.append(radius))
	_deaths = add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_service = add_child_autofree(CheckpointService.new())
	_director = add_child_autofree(ChapterDirector.new())
	_director.chapter = 4
	_farm = add_child_autofree(FARM.instantiate())
	_ch5 = _farm.get_node("Ch5") as Ch5Controller
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.5, 0.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _start_chapter_five() -> void:
	if _director.chapter == 5:
		return
	_director.collect_evidence(&"E7")
	_director.complete_chapter()
	await wait_physics_frames(2)


func _item(item_name: String) -> WorldItem:
	return _ch5.get_node(item_name) as WorldItem


func _carry(item_name: String) -> void:
	_player.inventory.pick_up(_item(item_name))
	await wait_physics_frames(1)


## Advances the host logic of the parts by `seconds` in one-second ticks.
func _advance(seconds: int, step: float = 1.0) -> void:
	for tick: int in seconds:
		_ch5._physics_process(step)
		_ch5.charger._physics_process(step)
		_ch5.ashes._physics_process(step)
		_ch5.gate._physics_process(step)
		_ch5.car._physics_process(step)


func _charge_battery() -> void:
	await _carry("Battery")
	_ch5.charger._on_socket(_player)
	_advance(80)


func _make_car_run() -> void:
	await _start_chapter_five()
	await _charge_battery()
	_ch5.charger._on_socket(_player)
	await wait_physics_frames(1)
	await _carry("Battery")
	_ch5.car._on_hood(_player)
	_ch5.car._on_key(_player)
	_ch5.car._on_key(_player)
	await wait_physics_frames(2)


func test_dormant_in_chapter_four_and_alive_in_five() -> void:
	assert_eq(_ch5.stage, Ch5Rules.Stage.INACTIVE)
	assert_null(_ch5.get_node_or_null("Battery"))
	await _start_chapter_five()
	assert_eq(_ch5.stage, Ch5Rules.Stage.CHARGE)
	for item_name: String in ["Battery", "TrunkFlare_0", "TrunkFlare_1", "Matches", "Canister"]:
		assert_not_null(_ch5.get_node_or_null(item_name), item_name)
	assert_not_null(_farm.get_node_or_null("Kit_flare_pistol_0"), "the start kit lies at the spawn")
	assert_null(_ch5.get_node_or_null("Kit_flare_pistol_0"), "and is not placed a second time")
	assert_lt(_player.global_position.distance_to(FarmLayout.SPAWN_CH5), 3.0, "the team was moved to the spawn")
	for id: String in ["cp5_0", "cp5_1", "cp5_2"]:
		assert_not_null(_ch5.get_node_or_null(id), id)


func test_the_charger_charges_75_seconds_with_a_hum_and_can_be_paused() -> void:
	await _start_chapter_five()
	_ch5.charger._on_socket(_player)
	assert_false(_ch5.charger.battery_in, "no battery in hand: refused")
	await _carry("Battery")
	_ch5.charger._on_socket(_player)
	assert_true(_ch5.charger.battery_in)
	assert_eq(_ch5.charger.required, 75.0)
	_advance(10)
	assert_almost_eq(_ch5.charger.charge, 10.0, 0.01)
	assert_gte(_noises.count(25.0), 9, "the hum is a 25 m noise every second")
	_ch5.charger._on_switch(_player)
	_advance(10)
	assert_almost_eq(_ch5.charger.charge, 10.0, 0.01, "switched off: the charge waits")
	_ch5.charger._on_switch(_player)
	_advance(70)
	assert_true(_ch5.charger.charged)
	assert_eq(_ch5.stage, Ch5Rules.Stage.INSTALL)


func test_the_charge_stays_in_the_battery_when_it_is_taken_out() -> void:
	await _start_chapter_five()
	await _carry("Battery")
	_ch5.charger._on_socket(_player)
	_advance(20)
	_ch5.charger._on_socket(_player)
	assert_false(_ch5.charger.battery_in)
	assert_almost_eq(_ch5.charger.charge, 20.0, 0.01)
	_advance(10)
	assert_almost_eq(_ch5.charger.charge, 20.0, 0.01, "nothing charges without the battery")
	assert_eq(_item("Battery").state, WorldItem.State.IN_WORLD)


func test_three_or_more_players_need_90_seconds() -> void:
	await _start_chapter_five()
	for peer: int in [12, 13]:
		var other: Player = PLAYER.instantiate()
		other.name = str(peer)
		add_child_autofree(other)
	await wait_physics_frames(2)
	await _carry("Battery")
	_ch5.charger._on_socket(_player)
	assert_eq(_ch5.charger.required, 90.0)


func test_waves_send_the_cow_then_the_farmer_and_the_director_rests() -> void:
	var cow: Zorka = Zorka.new()
	cow.position = Vector3(-30.0, 0.0, -10.0)
	_farm.add_child(cow)
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(30.0, 0.0, -10.0)
	_farm.add_child(farmer)
	var monsters: MonsterDirector = add_child_autofree(MonsterDirector.new())
	await _start_chapter_five()
	await _carry("Battery")
	_ch5.charger._on_socket(_player)
	_advance(6)
	assert_eq(monsters.process_mode, Node.PROCESS_MODE_DISABLED, "the peak rule is off while it charges")
	assert_eq(cow.state, Zorka.State.ALERT, "wave 1 at 5 s sends her")
	assert_eq(farmer.state, Zorka.State.PATROL)
	_advance(20)
	assert_ne(farmer.state, Zorka.State.PATROL, "wave 2 at 25 s sends him")
	_ch5.charger._on_switch(_player)
	_advance(1)
	assert_eq(monsters.process_mode, Node.PROCESS_MODE_INHERIT)


func test_a_battery_that_is_lost_returns_to_the_car_after_30_seconds() -> void:
	await _start_chapter_five()
	var battery: WorldItem = _item("Battery")
	var home: Vector3 = battery.global_position
	battery.release(Vector3(0.0, -10.0, 0.0), Vector3.ZERO)
	_advance(31)
	assert_lt(battery.global_position.distance_to(home), 1.0)


func test_the_car_wants_a_charged_battery_and_coughs_before_it_starts() -> void:
	await _start_chapter_five()
	await _carry("Battery")
	_ch5.car._on_hood(_player)
	assert_false(_ch5.car.installed, "the battery is still dead")
	await _make_car_run()
	assert_true(_ch5.car.installed)
	assert_true(_ch5.car.engine_on)
	assert_eq(_ch5.car.attempts, 2)
	assert_eq(_ch5.stage, Ch5Rules.Stage.READY)
	assert_not_null(_ch5.car.vehicle, "the real car is there")
	assert_eq(_service.last.get("checkpoint_id"), "cp5_1")
	assert_true(_noises.has(Ch5Rules.START_COUGH_RADIUS), "the first turn coughs loudly")


func test_the_first_key_turn_fails_and_the_second_works() -> void:
	await _start_chapter_five()
	await _charge_battery()
	_ch5.charger._on_socket(_player)
	await _carry("Battery")
	_ch5.car._on_key(_player)
	assert_eq(_ch5.car.attempts, 0, "no key turn before the battery is in")
	_ch5.car._on_hood(_player)
	_ch5.car._on_key(_player)
	assert_false(_ch5.car.engine_on)
	_ch5.car._on_key(_player)
	assert_true(_ch5.car.engine_on)


# ---- Ashes -------------------------------------------------------------------------------

func _pour_all() -> void:
	await _carry("Canister")
	for index: int in 3:
		_ch5.ashes._on_pour(_player, index)


func test_two_spots_do_not_catch_and_three_burn_the_barn() -> void:
	await _start_chapter_five()
	await _carry("Matches")
	await _carry("Canister")
	_ch5.ashes._on_pour(_player, 0)
	_ch5.ashes._on_pour(_player, 1)
	_ch5.ashes._on_light(_player, false, 0)
	assert_eq(_ch5.ashes.burn, Ch5Rules.Burn.NONE, "two of three: it does not catch")
	assert_false(_director.flag(&"barn_burned"))
	_ch5.ashes._on_pour(_player, 2)
	assert_eq(_ch5.ashes.fuel_left, 0)
	_ch5.ashes._on_light(_player, false, 2)
	assert_eq(_ch5.ashes.burn, Ch5Rules.Burn.FIRE)
	assert_true(_director.flag(&"barn_burned"))


func test_lighting_needs_matches_or_a_flare() -> void:
	await _start_chapter_five()
	await _pour_all()
	_ch5.ashes._on_light(_player, false, 0)
	assert_eq(_ch5.ashes.burn, Ch5Rules.Burn.NONE, "no matches in the pockets")
	_ch5.ashes.spots[1].on_stunned(5.0)
	assert_eq(_ch5.ashes.burn, Ch5Rules.Burn.FIRE, "a flare that hits the spot lights it")


func test_the_fire_kills_whoever_stays_inside_and_burns_out() -> void:
	await _start_chapter_five()
	await _carry("Matches")
	await _pour_all()
	_player.global_position = Vector3(0.0, 0.2, -14.0)
	_ch5.ashes._on_light(_player, false, 0)
	_advance(7)
	assert_false(_player.is_dead, "flames fill the barn after 8 s")
	_advance(9)
	assert_true(_player.is_dead, "6 s inside the flames")
	_advance(50)
	assert_eq(_ch5.ashes.burn, Ch5Rules.Burn.DONE)


func test_the_farmer_walks_into_the_fire_and_is_gone() -> void:
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(30.0, 0.0, 20.0)
	_farm.add_child(farmer)
	await _start_chapter_five()
	await _carry("Matches")
	await _pour_all()
	_ch5.ashes._on_light(_player, false, 0)
	_advance(4)
	assert_eq(farmer.process_mode, Node.PROCESS_MODE_DISABLED, "scripted: not hunting")
	_advance(40)
	assert_true(_ch5.ashes.farmer_gone)
	assert_false(farmer.visible)
	assert_false(farmer.is_hunting())


func test_items_in_the_barn_are_saved_from_the_fire() -> void:
	await _start_chapter_five()
	await _carry("Matches")
	await _pour_all()
	var spare: WorldItem = _item("Bottle_0")
	spare.release(Vector3(5.0, 0.5, -10.0), Vector3.ZERO)
	_ch5.ashes._on_light(_player, false, 0)
	assert_gt(spare.global_position.z, 0.0, "moved to the pile at the south doorway")


func test_a_reload_during_the_fire_comes_back_as_embers() -> void:
	await _start_chapter_five()
	await _carry("Matches")
	await _pour_all()
	_ch5.ashes._on_light(_player, false, 0)
	var saved: Dictionary = _ch5.ashes.get_state()
	_ch5.ashes.set_state(saved)
	assert_eq(_ch5.ashes.burn, Ch5Rules.Burn.DONE)
	assert_true(_ch5.ashes.farmer_gone)


# ---- the gate ----------------------------------------------------------------------------

func test_the_gate_is_refused_before_the_car_runs_then_opens_for_20_seconds() -> void:
	await _start_chapter_five()
	_ch5.gate._on_button(_player)
	assert_eq(_ch5.gate.state, Ch5Rules.GateState.CLOSED, "car not ready")
	await _make_car_run()
	_player.global_position = Vector3(30.0, 0.5, 30.0)
	var shell: Node3D = _farm.get_node("Gate")
	var base_y: float = shell.position.y
	_ch5.gate._on_button(_player)
	assert_eq(_ch5.gate.state, Ch5Rules.GateState.OPENING)
	_advance(2)
	assert_eq(_ch5.gate.state, Ch5Rules.GateState.OPEN)
	_ch5.gate._process(0.0)
	assert_almost_eq(shell.position.y, base_y + Ch5Rules.GATE_LIFT, 0.05)
	_advance(10)
	_ch5.gate._on_button(_player)
	assert_almost_eq(_ch5.gate.left, 20.0, 0.01, "re-pressed in the last half: the timer restarts")
	_advance(22)
	assert_eq(_ch5.gate.state, Ch5Rules.GateState.CLOSED)


# ---- the chase and the endings -----------------------------------------------------------

func _drive_to(s: float, speed: float) -> void:
	var vehicle: Vehicle = _ch5.car.vehicle
	vehicle.global_position = Ch5Track.at(s) + Vector3.UP * 0.2
	vehicle.speed = speed


func _board() -> Vehicle:
	var vehicle: Vehicle = _ch5.car.vehicle
	vehicle._on_interacted(_player)
	return vehicle


func _start_the_chase() -> void:
	await _make_car_run()
	_board()
	_drive_to(10.0, 12.0)
	_ch5._physics_process(0.1)


func test_crossing_the_line_with_everyone_aboard_starts_the_chase_at_cp5_2() -> void:
	await _make_car_run()
	var vehicle: Vehicle = _board()
	assert_eq(vehicle.driver(), 1)
	_drive_to(10.0, 10.0)
	_ch5._physics_process(0.1)
	assert_eq(_ch5.stage, Ch5Rules.Stage.CHASE)
	assert_eq(_service.last.get("checkpoint_id"), "cp5_2")
	assert_true(_ch5.gate.locked_open)
	assert_true(_ch5.chase.running)
	_ch5.chase._physics_process(2.5)
	assert_not_null(_ch5.chase.cow, "she appears behind the car")


func test_someone_left_behind_holds_the_chase_back() -> void:
	await _make_car_run()
	var other: Player = PLAYER.instantiate()
	other.name = "12"
	add_child_autofree(other)
	await wait_physics_frames(2)
	_board()
	_drive_to(10.0, 10.0)
	_ch5._physics_process(0.1)
	assert_eq(_ch5.stage, Ch5Rules.Stage.READY, "the second player is not in the car")


func test_four_rams_wreck_the_car_and_the_team_is_caught() -> void:
	await _make_car_run()
	var vehicle: Vehicle = _board()
	_drive_to(10.0, 10.0)
	_ch5._physics_process(0.1)
	var chase: Ch5Chase = _ch5.chase
	chase._physics_process(2.5)
	var steps: int = 0
	while not vehicle.is_wrecked and steps < 400:
		vehicle.speed = 0.0
		chase._physics_process(0.1)
		steps += 1
	assert_eq(chase.model.rams, 4)
	assert_true(vehicle.is_wrecked)
	chase._physics_process(0.1)
	assert_true(_player.is_dead, "the crash is death: the team reloads from CP5.2")


func test_a_flare_hit_makes_her_fall_back() -> void:
	await _start_the_chase()
	_ch5.chase._physics_process(2.5)
	var before: float = _ch5.chase.model.gap(_ch5.chase.s_car)
	_ch5.chase.cow.on_stunned(5.0)
	assert_gt(_ch5.chase.model.retreat_left, 39.0)
	assert_gt(before, 0.0)


func test_a_dead_cow_costs_ten_percent() -> void:
	await _start_the_chase()
	var vehicle: Vehicle = _ch5.car.vehicle
	var before: float = vehicle.health
	_ch5.chase._on_obstacle_hit(vehicle, Ch5Obstacle.Kind.COW)
	assert_eq(vehicle.health, before - 10.0)


func _reach_the_bridge() -> void:
	await _start_the_chase()
	_drive_to(Ch5Track.s_at_final_z(float(Ch5Rules.FINALE["trigger_z"])) + 3.0, 14.0)
	_ch5.chase._physics_process(0.1)
	assert_eq(_ch5.stage, Ch5Rules.Stage.FINALE)


## Plays the finale to its end: the car keeps driving north-to-south at 8 m/s.
func _play_finale() -> void:
	var vehicle: Vehicle = _ch5.car.vehicle
	var guard: int = 0
	while _director.ending == &"" and guard < 400:
		vehicle.global_position.z += 0.8
		_ch5.finale._physics_process(0.1)
		guard += 1
	await wait_physics_frames(1)


func test_the_bridge_ends_with_ending_a_by_default() -> void:
	await _reach_the_bridge()
	await _play_finale()
	assert_true(_ch5.finale.impacted)
	assert_eq(_director.ending, Chapters.ENDING_A)


func test_a_burned_barn_gives_ending_b() -> void:
	_director.set_flag(&"barn_burned", true)
	await _reach_the_bridge()
	await _play_finale()
	assert_eq(_director.ending, Chapters.ENDING_B)


func test_all_the_evidence_gives_ending_c_even_with_a_burned_barn() -> void:
	for id: StringName in Chapters.EVIDENCE:
		_director.collect_evidence(id)
	_director.set_flag(&"barn_burned", true)
	await _reach_the_bridge()
	await _play_finale()
	assert_eq(_director.ending, Chapters.ENDING_C)


func test_six_of_seven_pieces_are_not_enough() -> void:
	for id: StringName in Chapters.EVIDENCE:
		if id != &"E2":
			_director.collect_evidence(id)
	await _reach_the_bridge()
	await _play_finale()
	assert_eq(_director.ending, Chapters.ENDING_A)


func test_the_finale_works_with_a_dead_player_in_the_team() -> void:
	await _make_car_run()
	var other: Player = PLAYER.instantiate()
	other.name = "12"
	add_child_autofree(other)
	await wait_physics_frames(2)
	other.set_dead(true)
	_board()
	_drive_to(10.0, 10.0)
	_ch5._physics_process(0.1)
	assert_eq(_ch5.stage, Ch5Rules.Stage.CHASE, "the dead do not hold the chase back")
	_drive_to(Ch5Track.s_at_final_z(float(Ch5Rules.FINALE["trigger_z"])) + 3.0, 14.0)
	_ch5.chase._physics_process(0.1)
	await _play_finale()
	assert_ne(_director.ending, &"")


# ---- saves -------------------------------------------------------------------------------

func test_progress_survives_a_checkpoint_round_trip() -> void:
	await _start_chapter_five()
	await _carry("Battery")
	_ch5.charger._on_socket(_player)
	_advance(40)
	await _carry("Canister")
	_ch5.ashes._on_pour(_player, 0)
	var snapshot: Dictionary = _service.snapshot(_farm, "cp5_0", FarmLayout.SPAWN_CH5, Chapters.level_index(5))
	assert_true(SaveData.is_valid(snapshot, Chapters.level_index(5) + 1))
	_ch5.charger._apply.rpc(false, false, 0.0, 0.0, false)
	_ch5.ashes.poured = [false, false, false]
	_service.restore(_farm, snapshot)
	await wait_physics_frames(2)
	assert_almost_eq(_ch5.charger.charge, 40.0, 1.0)
	assert_true(_ch5.charger.battery_in)
	assert_eq(_ch5.stage, Ch5Rules.Stage.CHARGE)
	assert_true(_ch5.ashes.poured[0])
	assert_eq(_ch5.ashes.fuel_left, 2)


func test_a_chase_save_rebuilds_the_car_and_restarts_the_chase() -> void:
	await _make_car_run()
	_board()
	_drive_to(10.0, 10.0)
	_ch5._physics_process(0.1)
	var snapshot: Dictionary = _service.last.duplicate(true)
	assert_eq(snapshot["checkpoint_id"], "cp5_2")
	_ch5.chase.stop()
	_ch5._restore_chase = false
	_service.restore(_farm, snapshot)
	await wait_physics_frames(2)
	assert_true(_ch5._restore_chase)
	for tick: int in 40:
		_ch5._physics_process(0.1)
	assert_true(_ch5.chase.running, "the chase restarts after the reload")
	assert_eq(_ch5.car.vehicle.driver(), 1, "everybody alive is seated again")


func test_a_chase_reload_puts_the_car_back_at_the_chase_start_with_full_health() -> void:
	await _make_car_run()
	_board()
	_drive_to(10.0, 10.0)
	_ch5._physics_process(0.1)
	var snapshot: Dictionary = _service.last.duplicate(true)
	var saved_paths: Array = (snapshot["world"] as Dictionary).keys().filter(func(path: String) -> bool: return path.ends_with("PoliceVehicle"))
	assert_eq(saved_paths.size(), 1, "the real car is part of the checkpoint")
	var car: Vehicle = _ch5.car.vehicle
	var start_at: Vector3 = car.global_position
	car.take_ram()
	car.hurt(30.0)
	_drive_to(400.0, 15.0)
	_ch5.chase.stop()
	_service.restore(_farm, snapshot)
	await wait_physics_frames(2)
	assert_lt(car.global_position.distance_to(start_at), 1.0, "back at the line, not where the chase left it")
	assert_eq(car.health, car.max_health, "a reload never hands the team a dented car")
	assert_eq(car.rams, 0)
	assert_eq(car.speed, 0.0)


func test_loading_into_chapter_five_does_not_teleport_the_team() -> void:
	_director.chapter = 5
	var second: Node3D = add_child_autofree(FARM.instantiate())
	_player.global_position = Vector3(20.0, 0.5, 20.0)
	await wait_physics_frames(3)
	assert_eq((second.get_node("Ch5") as Ch5Controller).stage, Ch5Rules.Stage.CHARGE)
	assert_lt(_player.global_position.distance_to(Vector3(20.0, 0.5, 20.0)), 2.0)
