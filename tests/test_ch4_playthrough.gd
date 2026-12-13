extends GutTest
## A scripted playthrough of chapter 4 on the real level (parts 4A to 4D): a player is teleported next
## to things and uses them the way input does (Interactable.interact, the lock's check, items taken),
## time passes, and the test asserts each checkpoint, each wrong input, the end of the chapter and the
## save/restore round trips at CP4.2 and CP4.5. The tests run in order and share one level.

const LEVEL: PackedScene = preload("res://levels/farm/farm.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

## A checkpoint service that records instead of writing the developer's save file.
class RecordingService:
	extends CheckpointService
	var reached_ids: Array[String] = []
	var saves: Dictionary = {}

	func reach(level: Node, checkpoint_id: String, spawn: Vector3, level_index: int) -> void:
		if last.get("checkpoint_id", "") == checkpoint_id:
			return
		last = snapshot(level, checkpoint_id, spawn, level_index)
		saves[checkpoint_id] = last.duplicate(true)
		reached_ids.append(checkpoint_id)
		reached.emit(checkpoint_id)

var _level: Node3D
var _player: Player
var _service: RecordingService
var _director: ChapterDirector
var _holders: Array[Node] = []


func before_all() -> void:
	SeedService.seed_value = 4242
	for node: Node in [NoiseSystem.new(), DeathDirector.new(), Notebook.new(), RecordingService.new(), ChapterDirector.new()]:
		add_child(node)
		_holders.append(node)
	_service = _holders[3] as RecordingService
	_director = _holders[4] as ChapterDirector
	_director.chapter = 4
	_level = LEVEL.instantiate()
	add_child(_level)
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = FarmLayout.SPAWN_CH4
	add_child(_player)
	# Zorka is kept quiet so the scripted steps are not interrupted; her rules have their own tests.
	_level.monsters.zorka.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(5)


func after_all() -> void:
	_level.free()
	_player.free()
	for node: Node in _holders:
		node.free()


func _at(spot: Vector3) -> void:
	_player.global_position = spot
	_player.velocity = Vector3.ZERO
	await wait_physics_frames(2)


func _take(node_name: String) -> WorldItem:
	var item: WorldItem = _level.get_node(node_name) as WorldItem
	_player.inventory.pick_up(item)
	await wait_physics_frames(2)
	return item


func _use(target: Node) -> void:
	(target.get_node("Interactable") as Interactable).interact(_player)
	await wait_physics_frames(1)


func _facts() -> Ch4Progress:
	return _level.progress


func _lock_try(lock: CodeLock, code: String) -> void:
	lock._check.rpc_id(1, code)
	await wait_physics_frames(2)


func test_01_the_chapter_starts_with_checkpoint_zero() -> void:
	await _at(FarmLayout.SPAWN_CH4)
	await wait_seconds(1.0)
	assert_true(_service.reached_ids.has("cp4_0"))
	assert_eq(_service.saves["cp4_0"]["level_index"], Chapters.level_index(4))
	assert_true(SaveData.is_valid(_service.saves["cp4_0"], 8), "a checkpoint snapshot is a valid save")
	await _use(_level.get_node("FuseNote"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_FUSES", "the note on the cabinet sets the first objective")


func test_02_the_milk_tank_code_rejects_wrong_input_and_takes_the_tags() -> void:
	await _at(Vector3(11.5, 0.05, -25.0))
	var lock: CodeLock = _level.barn.tank_lock
	var right: String = ""
	for cow: int in Ch4Rules.chosen_cows(4242):
		right += str(_level.barn.cows[cow].ear_tag)
	var wrong: String = "999" if right != "999" else "111"
	await _lock_try(lock, wrong)
	assert_false(lock.is_solved, "a wrong code is rejected")
	assert_true((_level.get_node("NicheDoor") as Door).is_locked)
	await _lock_try(lock, right)
	assert_true(lock.is_solved)
	assert_false((_level.get_node("NicheDoor") as Door).is_locked)


func test_03_fuse_a_saves_checkpoint_one_and_turns_the_herd() -> void:
	await _at(Vector3(17.5, 0.05, -9.0))
	await wait_seconds(1.0)
	assert_false(_service.reached_ids.has("cp4_2"), "the hatch checkpoint waits for both fuses")
	await _at(Vector3(10.5, 0.05, -25.5))
	await wait_seconds(1.0)
	assert_false(_service.reached_ids.has("cp4_1"), "CP4.1 waits for the fuse")
	await _take("FuseA")
	await wait_seconds(1.0)
	assert_true(_facts().has(&"fuse_a"))
	assert_true(_service.reached_ids.has("cp4_1"))
	assert_gt(_level.scares._herd_left, 0.0, "the herd turns its heads")


func test_04_the_hayloft_fuse_by_ladder() -> void:
	var ramp: StaticBody3D = _level.barn.ramp
	assert_eq(ramp.collision_layer, 0, "no ramp without the ladder")
	await _take("Ladder")
	_level.barn.ladder_spot._on_interacted(_player)
	await wait_physics_frames(2)
	assert_eq(ramp.collision_layer, 1)
	await _take("FuseB")
	assert_true(_facts().has(&"fuse_b"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_HATCH")


func test_05_the_hatch_saves_checkpoint_two() -> void:
	await _at(Vector3(17.5, 0.05, -9.0))
	await wait_seconds(1.0)
	assert_true(_service.reached_ids.has("cp4_2"))
	assert_true(_facts().has(&"hatch"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_HOUSE")
	assert_true(SaveData.is_valid(_service.saves["cp4_2"], 8))


func test_06_the_window_needs_the_crate_and_checkpoint_three_is_inside() -> void:
	var step: StaticBody3D = _level.house.crate_step
	assert_eq(step.collision_layer, 0)
	_player.inventory.drop_all()
	await wait_physics_frames(2)
	await _take("Crate")
	_level.house.crate_spot._on_interacted(_player)
	await wait_physics_frames(2)
	assert_eq(step.collision_layer, 1, "the crate stands under the sill")
	await _at(Vector3(34.0, 0.05, -50.5))
	await wait_seconds(1.0)
	assert_true(_service.reached_ids.has("cp4_3"))
	assert_true(_facts().has(&"inside"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_KEY")


func test_07_the_desk_date_lock_and_its_closet() -> void:
	await _at(Vector3(43.0, 0.05, -50.5))
	var lock: DateLock = _level.house.desk_lock
	var right: String = Ch4Rules.date_code(4242)
	await _lock_try(lock, "0000" if right != "0000" else "1111")
	assert_false(lock.is_solved)
	assert_true(_level.house.closet_door.is_locked)
	await _lock_try(lock, right)
	assert_true(lock.is_solved)
	assert_false(_level.house.closet_door.is_locked)
	_level.power.shed_lock._on_interacted(_player)
	assert_false(_level.power.shed_lock.is_open, "without the key the shed stays locked")


func test_08_the_key_wakes_the_farmer_and_checkpoint_four_is_behind_the_house() -> void:
	assert_false(_level.monsters.farmer.is_active)
	await _take("ShedKey")
	assert_true(_facts().has(&"reveal"))
	await _at(Vector3(34.0, 0.05, -57.5))
	await wait_seconds(5.0)
	var farmer: FarmFarmer = _level.monsters.farmer
	assert_true(farmer.is_active, "the farmer climbed out")
	assert_true(farmer.visible)
	assert_false(_level.house.cellar_door.is_locked, "the chain snapped")
	assert_true(_level.house.cellar_door.is_open)
	assert_true(_service.reached_ids.has("cp4_4"))
	assert_true(_facts().has(&"escaped"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_GEN")
	farmer.process_mode = Node.PROCESS_MODE_DISABLED


func test_09_the_shed_key_opens_the_generator_shed() -> void:
	_level.power.shed_lock._on_interacted(_player)
	await wait_physics_frames(2)
	assert_true(_level.power.shed_lock.is_open)
	assert_false(_level.power.shed_door.is_locked)


func test_10_the_generator_needs_fuel_plug_choke_and_three_pulls() -> void:
	var generator: FarmGenerator = _level.power.generator
	_player.inventory.drop_all()
	await wait_physics_frames(2)
	await _at(Vector3(-47.5, 0.05, -2.5))
	generator._on_cord(_player)
	assert_eq(generator.stage, Generator.Stage.EMPTY, "no fuel, no start")
	await _take("Canister")
	generator._on_fuel(_player)
	await wait_physics_frames(2)
	assert_eq(generator.stage, Generator.Stage.FUELED)
	generator._on_cord(_player)
	assert_eq(generator.pulls, 0, "no plug: nothing sparks")
	# The spark plug comes out of the tractor after a noisy six second hold.
	await _at(Vector3(-49.0, 0.05, -26.0))
	var source: SparkPlugSource = _level.power.plug_source
	assert_eq((_level.get_node("SparkPlug") as WorldItem).state, WorldItem.State.CONSUMED, "hidden in the engine")
	watch_signals(NoiseSystem.current)
	(source.get_node("Interactable") as Interactable).set_holding(_player, true)
	await wait_seconds(0.6)
	assert_gt((source.get_node("Interactable") as Interactable).progress, 0.0, "the ring fills")
	assert_signal_emitted(NoiseSystem.current, "noise_made")
	(source.get_node("Interactable") as Interactable).set_holding(_player, false)
	source._on_interacted(_player)
	await wait_physics_frames(2)
	await _take("SparkPlug")
	await _at(Vector3(-47.5, 0.05, -2.5))
	generator._on_plug(_player)
	assert_true(generator.plug_installed)
	generator._on_cord(_player)
	assert_eq(generator.pulls, 0, "the cord without the choke only coughs")
	await _take("Wrench")
	generator._on_wedge(_player)
	assert_true(generator.wedged, "solo: the choke is wedged with the wrench")
	generator._on_cord(_player)
	generator._on_cord(_player)
	assert_eq(generator.pulls, 2)
	assert_ne(generator.stage, Generator.Stage.RUNNING, "two pulls only sputter")
	generator._on_cord(_player)
	await wait_physics_frames(2)
	assert_true(generator.is_running())
	assert_true(_facts().has(&"gen"))
	assert_eq(Notebook.current.objective_key, "C4_OBJ_FUSEBOX")


func test_11_checkpoint_five_is_in_the_shed_and_saves_the_running_engine() -> void:
	await _at(Vector3(-44.5, 0.05, -2.5))
	await wait_seconds(1.0)
	assert_true(_service.reached_ids.has("cp4_5"))
	assert_true(SaveData.is_valid(_service.saves["cp4_5"], 8))


func test_12_the_fuse_cabinet_refuses_a_wrong_colour_and_power_wakes_the_farm() -> void:
	_player.inventory.drop_all()
	await wait_physics_frames(2)
	await _at(Vector3(9.5, 0.05, -3.5))
	var barn: FarmBarn = _level.barn
	var order: Array[StringName] = Ch4Rules.label_order(4242)
	var names: Dictionary = {&"red": "FuseA", &"blue": "FuseB", &"yellow": "FuseC"}
	var wrong_colour: StringName = order[1]
	await _take(names[wrong_colour])
	barn.sockets[0]._on_interacted(_player)
	assert_eq(barn.sockets[0].placed, 0, "the wrong fuse is refused")
	assert_not_null(_player.inventory.find_item(FarmBarn.fuse_for(wrong_colour)), "and it is not used up")
	for i: int in 3:
		var colour: StringName = order[i]
		if colour != wrong_colour:
			await _take(names[colour])
		barn.sockets[i]._on_interacted(_player)
		await wait_physics_frames(2)
	assert_true(_facts().has(&"power"), "generator running and three matching fuses")
	assert_true(barn.lamps[0].visible)
	assert_true(_level.yard.floodlights[0].visible)
	assert_true(_level.house.lamps[0].visible)
	assert_true(_level.cellar.lamps[0].visible)
	assert_true(barn._grinding, "the grinder starts by itself")
	assert_eq(Notebook.current.objective_key, "C4_OBJ_KEYS")


func test_13_both_monsters_are_released_after_the_siren() -> void:
	await _at(Vector3(9.5, 0.05, -3.5))
	await wait_seconds(6.5)
	assert_eq(_level.monsters.zorka.zones, Ch4Rules.ZORKA_ZONES_AWAKE)
	assert_eq(_level.monsters.farmer.zones, Ch4Rules.FARMER_ZONES_AWAKE)
	assert_false(_level.monsters.farmer.leashed)
	assert_true(_service.reached_ids.has("cp4_6"))


func test_14_the_cellar_hoist_gives_the_keys_and_the_badge() -> void:
	await _at(Vector3(28.0, -3.95, -43.5))
	await wait_seconds(1.0)
	assert_true(_service.reached_ids.has("cp4_7"))
	var hoist: Hoist = _level.cellar.hoist
	hoist.set_powered(false)
	hoist._on_interacted(_player)
	assert_false(hoist.is_done, "a dead lever does nothing")
	hoist.set_powered(true)
	await _at(Vector3(34.5, -3.95, -52.0))
	watch_signals(NoiseSystem.current)
	var lever: Interactable = hoist.get_node("Interactable") as Interactable
	lever.set_holding(_player, true)
	await wait_seconds(1.0)
	assert_gt(lever.progress, 0.05, "the ring fills while held")
	assert_signal_emitted(NoiseSystem.current, "noise_made", "holding the lever is loud")
	lever.set_holding(_player, false)
	hoist._on_interacted(_player)
	await wait_seconds(3.3)
	assert_true(hoist.is_done)
	assert_almost_eq(_level.cellar.body.position.y, hoist.low_y, 0.05, "the body is down")
	assert_eq(_level.cellar.keys.state, WorldItem.State.IN_WORLD)
	await _take("CarKeys")
	await _take("PoliceBadge")
	assert_true(_facts().has(&"keys"))
	assert_true(_facts().has(&"badge"))
	assert_true(_director.has_evidence(&"E7"), "the badge is the required evidence")
	assert_eq(Notebook.current.objective_key, "C4_OBJ_YARD")


func test_15_the_chapter_ends_in_the_yard_and_hands_over_to_chapter_five() -> void:
	assert_eq(_director.chapter, 4)
	await _at(Vector3(28.0, -3.95, -43.5))
	await wait_seconds(0.5)
	assert_eq(_director.chapter, 4, "not while a player is still downstairs")
	await _at(Vector3(34.0, 0.05, -22.0))
	await wait_seconds(0.6)
	assert_true(_level.scares.finished)
	assert_eq(_director.chapter, 5, "complete_chapter() flipped to chapter 5")
	assert_true(_facts().has(&"done"))


func test_16_restoring_checkpoint_five_brings_back_the_running_engine_but_not_the_power() -> void:
	_service.restore(_level, _service.saves["cp4_5"])
	await wait_seconds(0.5)
	assert_true(_level.power.generator.is_running())
	assert_true(_facts().has(&"gen"))
	assert_false(_facts().has(&"power"))
	assert_false(_level.barn.lamps[0].visible, "the lights are off again")
	assert_false(_level.barn._grinding)
	assert_false(_level.cellar.hoist.is_done)
	assert_eq((_level.barn.sockets[0] as ColourSocket).placed, 0)
	assert_eq(Notebook.current.objective_key, "C4_OBJ_FUSEBOX")
	assert_true(_level.monsters.farmer.is_active, "he is awake in the house at this checkpoint")


func test_17_restoring_checkpoint_two_puts_the_house_part_back() -> void:
	_service.restore(_level, _service.saves["cp4_2"])
	await wait_seconds(0.5)
	assert_true(_facts().has(&"hatch"), "A")
	assert_false(_facts().has(&"reveal"), "B")
	assert_false(_facts().has(&"gen"), "C")
	assert_eq(_level.power.generator.stage, Generator.Stage.EMPTY, "D")
	assert_false(_level.power.generator.plug_installed, "E")
	assert_false(_level.monsters.farmer.is_active, "the farmer is not in the world before the reveal")
	assert_true(_level.barn.tank_lock.is_solved, "the milk tank lock stays solved")
	assert_eq((_level.get_node("SparkPlug") as WorldItem).state, WorldItem.State.CONSUMED, "the plug is back in the tractor")
	assert_eq(Notebook.current.objective_key, "C4_OBJ_HOUSE")
