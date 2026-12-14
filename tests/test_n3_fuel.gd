extends N3TestBase
## The two fuel routes of the village (M13.4, M13.5) on the real vehicle package: the full canister alone, or hose +
## empty canister + siphon. Holds are real (`Interactable.set_holding`, measured by the host).

const HOLD_MARGIN: float = 0.6


func _filler() -> RepairPoint:
	return _uaz().get_node(^"FillerPad") as RepairPoint


func _siphon() -> SiphonPoint:
	return _level.get_node(^"MoskvichFiller") as SiphonPoint


## The player stands at the point and holds E for `seconds` (plus a margin) of game time.
func _hold(point: RepairPoint, seconds: float) -> void:
	await _teleport(point.global_position + Vector3(0.0, -0.3, 1.2))
	point.interactable().set_holding(_player, true)
	await _sim_seconds(seconds + HOLD_MARGIN)
	point.interactable().set_holding(_player, false)


func _crank() -> void:
	_uaz()._begin_crank()
	await _sim_seconds(VehicleRules.CRANK_SECONDS + 0.4)


func test_the_uaz_needs_its_ignition_and_starts_with_an_empty_tank() -> void:
	await _start(1)
	assert_true(_uaz().ignition_required, "the UAZ is built with the engine states")
	assert_almost_eq(_uaz().fuel.litres, 0.0, 0.001)
	assert_eq(_uaz().engine, Vehicle.EngineState.OFF)


func test_no_petrol_no_start_and_six_litres_run() -> void:
	await _start(1)
	await _crank()
	assert_eq(_uaz().engine, Vehicle.EngineState.OFF, "a dry tank does not start")
	_uaz().fuel.add(N3Rules.FUEL_NEEDED)
	await _crank()
	assert_eq(_uaz().engine, Vehicle.EngineState.RUNNING)


func test_the_full_canister_alone_reaches_the_needed_litres() -> void:
	await _start(1)
	var can: WorldItem = _give("FuelCanister")
	assert_almost_eq(FuelCan.litres_of(can), 10.0, 0.001)
	await _hold(_filler(), VehicleRules.pour_seconds(10.0))
	assert_almost_eq(_uaz().fuel.litres, 10.0, 0.001)
	assert_true(N3Rules.fuel_ready(_uaz().fuel.litres))
	assert_almost_eq(FuelCan.litres_of(can), 0.0, 0.001, "the can is empty, the same item")


func test_a_pour_is_refused_with_empty_hands_and_nothing_is_poured() -> void:
	await _start(1)
	await _hold(_filler(), 0.5)
	assert_true(_messages.has("FUEL_MSG_NEED_CAN"))
	assert_almost_eq(_uaz().fuel.litres, 0.0, 0.001)


func test_a_pour_into_a_full_tank_leaves_the_petrol_in_the_can() -> void:
	await _start(1)
	_uaz().fuel.litres = _uaz().fuel.capacity
	var can: WorldItem = _give("FuelCanister")
	await _hold(_filler(), 0.5)
	assert_true(_messages.has("FUEL_MSG_TANK_FULL"))
	assert_almost_eq(FuelCan.litres_of(can), 10.0, 0.001)


func test_the_canister_stands_in_the_shed_the_seed_picked() -> void:
	await _start(1, 12)
	var shed: Vector3 = N3Rules.CANISTER_SHEDS[N3Rules.canister_shed(12)]
	var can: WorldItem = _item("FuelCanister")
	assert_lt(Vector2(can.global_position.x - shed.x, can.global_position.z - shed.z).length(), 3.0)


func test_the_canister_follows_a_different_seed() -> void:
	var other: int = 0
	while N3Rules.canister_shed(other) == N3Rules.canister_shed(12):
		other += 1
	await _start(1, other)
	var shed: Vector3 = N3Rules.CANISTER_SHEDS[N3Rules.canister_shed(other)]
	var can: WorldItem = _item("FuelCanister")
	assert_lt(Vector2(can.global_position.x - shed.x, can.global_position.z - shed.z).length(), 3.0)


func test_the_siphon_route_needs_the_hose_and_the_empty_canister() -> void:
	await _start(1)
	assert_false(_siphon().check(_player), "nothing in the hands")
	_give("Hose")
	assert_false(_siphon().check(_player), "the hose alone is not enough")
	_give("CanisterEmpty")
	assert_true(_siphon().check(_player))


func test_the_siphon_gives_six_litres_once_and_the_empty_canister_is_used_up() -> void:
	await _start(1)
	assert_null(_level.get_node_or_null(^"SiphonedCanister"), "nothing to take before the siphon runs")
	_give("Hose")
	var empty: WorldItem = _give("CanisterEmpty")
	_siphon().seconds = 0.4
	await _hold(_siphon(), 0.4)
	assert_true(_siphon().is_dry)
	assert_eq(empty.state, WorldItem.State.CONSUMED)
	var made: WorldItem = _level.get_node_or_null(^"SiphonedCanister") as WorldItem
	assert_not_null(made, "the 6 L canister stands by the Moskvich now")
	assert_almost_eq(FuelCan.litres_of(made), N3Rules.SIPHON_LITRES, 0.001)
	assert_false(_siphon().check(_player), "the Moskvich is dry the second time")
	_player.inventory.pick_up(made)
	await _hold(_filler(), VehicleRules.pour_seconds(6.0))
	assert_almost_eq(_uaz().fuel.litres, 6.0, 0.001)
	assert_true(N3Rules.fuel_ready(_uaz().fuel.litres), "6 L is exactly enough")


func test_the_siphon_state_is_saved_and_restored() -> void:
	await _start(1)
	_siphon().is_dry = true
	var saved: Dictionary = _siphon().get_state()
	assert_true(saved["dry"])
	_siphon().is_dry = false
	_siphon().set_state(saved)
	await _sim_seconds(0.2)
	assert_true(_siphon().is_dry)


func test_the_tank_litres_come_back_with_the_vehicle_state() -> void:
	await _start(1)
	_uaz().fuel.litres = 7.5
	var saved: Dictionary = _uaz().get_state()
	_uaz().fuel.litres = 0.0
	_uaz().set_state(saved)
	assert_almost_eq(_uaz().fuel.litres, 7.5, 0.001)
