extends GutTest
## The UAZ repair on the real level: items are consumed only when a step succeeds, parts survive a restore.

const LEVEL: PackedScene = preload("res://levels/n2_farm/n2_farm.tscn")

var _level: Node3D
var _repair: N2Repair


func before_each() -> void:
	SeedService.seed_value = 4242
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	await wait_physics_frames(2)
	_repair = _level.repair


func _player() -> Player:
	var player: Player = add_child_autofree(preload("res://game/player/player.tscn").instantiate())
	await wait_physics_frames(1)
	return player


func test_a_wheel_step_out_of_order_changes_nothing() -> void:
	var player: Player = await _player()
	assert_false(_repair.complete_step(N2Rules.Step.PULL_BLOCK, player))
	assert_false(_repair.done.get(N2Rules.Step.PULL_BLOCK, false))


func test_the_battery_needs_the_hood_and_the_item() -> void:
	var player: Player = await _player()
	assert_false(_repair.complete_step(N2Rules.Step.BATTERY, player), "hood is shut")
	_repair.vehicle.hood_open = true
	assert_false(_repair.complete_step(N2Rules.Step.BATTERY, player), "no battery in the hands")
	assert_false(_repair.done.get(N2Rules.Step.BATTERY, false))


func test_the_points_are_real_repair_points_with_the_right_needs() -> void:
	var nuts: RepairPoint = _repair.points[N2Rules.Step.NUTS]
	assert_true(nuts.assisted)
	assert_eq(nuts.seconds, 6.0)
	assert_eq(RepairPoint.seconds_for(nuts.seconds, nuts.assisted, 2), 3.0)
	assert_eq(_repair.points[N2Rules.Step.WHEEL_ON].needs_in_hands, N2Items.data("uaz_wheel"))
	assert_eq(_repair.points[N2Rules.Step.JACK_UP].needs_in_slots, N2Items.data("jack"))


func test_a_point_refuses_out_of_order_and_says_why() -> void:
	var player: Player = await _player()
	var block: RepairPoint = _repair.points[N2Rules.Step.PULL_BLOCK]
	assert_false(block.may_start.call(player))
	assert_true((_repair.points[N2Rules.Step.JACK_UP] as RepairPoint).may_start.call(player))


func test_restore_keeps_installed_parts() -> void:
	_repair._apply_step(N2Rules.Step.PETROL)
	_repair._apply_step(N2Rules.Step.ROTOR)
	var saved: Dictionary = _repair.get_state()
	_repair._apply_all([])
	assert_eq(_repair.done.size(), 0)
	_repair.set_state(saved)
	assert_true(_repair.done.get(N2Rules.Step.PETROL, false))
	assert_true(_repair.done.get(N2Rules.Step.ROTOR, false))


func test_the_petrol_part_is_done_when_the_tank_gets_petrol() -> void:
	_repair.vehicle.fuel.add(N2Rules.PETROL_LITRES)
	assert_true(_repair.done.get(N2Rules.Step.PETROL, false))


func test_the_car_cannot_start_until_everything_is_in() -> void:
	assert_false(_repair.can_start())
	for step: int in 8:
		_repair._apply_step(step)
	_repair.vehicle.fuel.litres = N2Rules.PETROL_LITRES
	assert_true(_repair.can_start())


func _crank() -> void:
	_repair.vehicle._begin_crank()
	await wait_seconds(VehicleRules.CRANK_SECONDS + 0.3)


func test_engine_coughs_first_then_runs_then_stalls_when_dry() -> void:
	for step: int in 8:
		_repair._apply_step(step)
	_repair.vehicle.fuel.litres = N2Rules.PETROL_LITRES
	await _crank()
	assert_false(_repair.running, "the first crank after the repair coughs")
	await _crank()
	assert_true(_repair.running)
	_repair.stall()
	await wait_seconds(VehicleRules.SPUTTER_SECONDS + 0.5)
	assert_false(_repair.running)
	assert_eq(_repair.vehicle.engine, Vehicle.EngineState.STALLED)


func test_the_cab_holds_the_shotgun_and_four_shells() -> void:
	assert_not_null(_repair.shotgun)
	assert_eq(_repair.shells.size(), 4)
	assert_true(_repair.shotgun.dormant)
	assert_eq(ShotgunState.of(_repair.shotgun).loaded, 2)
