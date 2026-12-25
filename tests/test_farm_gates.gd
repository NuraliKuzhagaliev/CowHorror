extends GutTest
## The two gates of the farm (docs/story/SCRIPT_2026-12-22.md): the garage gives way at the third run of the truck, the
## main gate at the second.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player


func before_each() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = FarmPickup.AT + Vector3(0.0, 0.3, 2.2)
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)


func after_each() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"move_back")
	Input.action_release(&"interact")


## With the keys of the driver alone: forward into the gate, back for a new run.
func test_a_driver_breaks_out_of_the_garage_in_three_runs() -> void:
	_level.pickup._apply_uncovered()
	for step: FarmsteadRules.Step in FarmsteadRules.Step.values():
		_level.pickup._apply_step(step)
	var truck: PickupTruck = _level.pickup.vehicle
	var gate: GarageGate = _level.garage_gate
	truck.occupants[0] = 1
	_player.vehicle = truck
	_player.seat = 0
	truck.set_engine(Vehicle.EngineState.RUNNING)
	for run: int in GarageGate.HITS:
		assert_eq(gate.hits, run)
		Input.action_press(&"move_forward")
		await wait_until(func() -> bool: return gate.hits > run, 6.0)
		Input.action_release(&"move_forward")
		assert_eq(gate.hits, run + 1, "run %d, the truck at %s" % [run + 1, truck.global_position])
		if run < GarageGate.HITS - 1:
			assert_true(gate.visible and gate.collision_layer == 1 and not gate.is_broken)
			Input.action_press(&"move_back")
			await wait_seconds(1.0)
			Input.action_release(&"move_back")
	assert_true(gate.is_broken)
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return truck.global_position.x > 106.0, 6.0)
	assert_gt(truck.global_position.x, 106.0, "out in the yard")
	assert_gt(truck.health, 50.0)


func test_the_dents_and_the_chain_follow_the_count_and_the_save() -> void:
	var gate: GarageGate = _level.garage_gate
	var leaf: MeshInstance3D = gate._leaves[0]
	assert_not_null(leaf.mesh)
	for side: MeshInstance3D in gate._leaves:
		assert_string_contains((side.get_active_material(0) as ShaderMaterial).shader.code, "cull_disabled", "a sheet is seen from both sides")
	assert_false(gate.try_break(0.5), "a nudge is no hit")
	assert_eq(gate.hits, 0)
	gate.try_break(3.0)
	gate.try_break(3.0)
	assert_eq(gate.hits, 1, "one run, one hit")
	assert_null(leaf.mesh)
	assert_true((leaf.get_node(^"gate_leaf_L_s1") as Node3D).visible)
	var saved: Dictionary = gate.get_state()
	gate._apply_hits(3, true)
	assert_true(gate._torn.visible and not gate._chain.visible)
	gate.set_state(saved)
	assert_eq(gate.hits, 1)
	assert_eq(gate.collision_layer, 1)
	assert_true(gate._chain.visible)
	gate.set_state({"hits": 0})
	assert_not_null(leaf.mesh)
	assert_string_contains((leaf.get_active_material(0) as ShaderMaterial).shader.code, "cull_disabled", "still so after going back to a checkpoint")


## The main gate has no lock: the truck bends it with the first run and tears the chain with the second.
func test_the_truck_rams_the_main_gate_open_in_two_runs() -> void:
	_level.pickup._apply_uncovered()
	for step: FarmsteadRules.Step in FarmsteadRules.Step.values():
		_level.pickup._apply_step(step)
	_level.garage_gate._apply_hits(GarageGate.HITS, false)
	var truck: PickupTruck = _level.pickup.vehicle
	var gate: YardGate = _level.gate
	truck.global_position = Vector3(128.0, 0.3, -70.0)
	truck.reset_physics_interpolation()
	truck.occupants[0] = 1
	_player.vehicle = truck
	_player.seat = 0
	truck.set_engine(Vehicle.EngineState.RUNNING)
	for run: int in YardGate.HITS:
		Input.action_press(&"move_forward")
		await wait_until(func() -> bool: return gate.hits > run, 8.0)
		Input.action_release(&"move_forward")
		assert_eq(gate.hits, run + 1, "run %d, the truck at %s" % [run + 1, truck.global_position])
		if run == 0:
			assert_false(gate.is_broken)
			assert_true((gate._leaves[0].get_node(^"main_gate_leaf_L_s1") as Node3D).visible, "bent")
			assert_true(gate._chain.visible)
			Input.action_press(&"move_back")
			await wait_seconds(1.5)
			Input.action_release(&"move_back")
	assert_true(gate.is_broken and gate._torn.visible and not gate._chain.visible)
	await wait_seconds(RammedGate.OPEN_SECONDS + 0.1)
	for leaf: MeshInstance3D in gate._leaves:
		assert_gt(leaf.global_basis.x.x, 0.9, "off the farm, out of the way of the truck")
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return truck.global_position.x > 148.0, 8.0)
	assert_gt(truck.global_position.x, 148.0, "out")


func test_nobody_opens_the_main_gate_by_hand() -> void:
	assert_eq(_level.gate.find_children("*", "RepairPoint", true, false).size(), 0)
	assert_null(_level.farm.find_child("prop_gate_padlock", true, false))


## The ring is for the ignition only: put back after the basement it is used up like the first time.
func test_the_ring_is_used_up_in_the_ignition() -> void:
	var key: WorldItem = _level.parts["pickup_keys"]
	key._on_interacted(_player)
	_level.pickup._apply_uncovered()
	_level.story._enter(FarmsteadStory.Phase.KEY)
	_level.story._physics_process(0.016)
	_level.pickup.complete_step(_player, FarmsteadRules.Step.KEYS)
	assert_true(_level.pickup.done.has(FarmsteadRules.Step.KEYS))
	assert_null(_player.inventory.find_item(key.data))
