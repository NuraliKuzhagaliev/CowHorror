extends GutTest
## The two gates of the farm (docs/story/SCRIPT_2026-12-22.md): the garage gives way at the third run of the truck, the
## gate of the yard opens to the farmer's key.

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


func test_the_padlock_wants_the_key_and_its_time() -> void:
	var gate: YardGate = _level.gate
	assert_false(gate.lock_point.check(_player), "no key")
	var key: WorldItem = _level.parts["pickup_keys"]
	key._on_interacted(_player)
	assert_not_null(_player.inventory.find_item(key.data))
	assert_false(gate.lock_point.check(_player), "too early")
	_level.story._enter(FarmsteadStory.Phase.START)
	assert_true(gate.lock_point.check(_player))
	_player.global_position = gate.lock_point.global_position + Vector3(-1.6, -0.9, 0.0)
	_player.rotation.y = -PI / 2.0
	_player.reset_physics_interpolation()
	_player.set_pitch(-0.35)
	await wait_physics_frames(6)
	Input.action_press(&"interact")
	await wait_seconds(YardGate.HOLD_SECONDS * 0.6)
	assert_false(gate.is_open, "it takes its time")
	await wait_until(func() -> bool: return gate.is_open, 4.0)
	Input.action_release(&"interact")
	assert_true(gate.is_open)
	assert_eq(gate.collision_layer, 0)
	gate.set_state({"open": false})
	assert_eq(gate.collision_layer, 1)


## Whoever puts the ring back into the lock of the truck after the basement keeps it: it opens the yard too.
func test_the_ring_is_not_used_up_when_it_starts_the_truck() -> void:
	var key: WorldItem = _level.parts["pickup_keys"]
	key._on_interacted(_player)
	_level.pickup._apply_uncovered()
	_level.story._enter(FarmsteadStory.Phase.KEY)
	_level.story._physics_process(0.016)
	_level.pickup.complete_step(_player, FarmsteadRules.Step.KEYS)
	assert_true(_level.pickup.done.has(FarmsteadRules.Step.KEYS))
	assert_not_null(_player.inventory.find_item(key.data))
