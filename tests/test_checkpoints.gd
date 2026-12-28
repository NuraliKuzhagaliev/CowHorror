extends GutTest
## Saving, loading and putting the world back.

const SANDBOX: PackedScene = preload("res://levels/sandbox/sandbox.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TEST_PATH: String = "user://saves/test_save.json"

var _service: CheckpointService
var _level: Node
var _player: Player


func before_each() -> void:
	SeedService.seed_value = 12345
	_service = add_child_autofree(CheckpointService.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(SANDBOX.instantiate())
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 9.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func after_each() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	DirAccess.remove_absolute(TEST_PATH + ".tmp")


func _snapshot() -> Dictionary:
	return _service.snapshot(_level, "cp1_1", Vector3(-9.0, 0.0, 9.0), 0)


func test_a_snapshot_is_a_valid_save() -> void:
	assert_true(SaveData.is_valid(_snapshot()))


func test_a_save_survives_the_file() -> void:
	var snapshot: Dictionary = _snapshot()
	assert_true(SaveData.write(snapshot, TEST_PATH))
	assert_false(FileAccess.file_exists(TEST_PATH + ".tmp"), "the temporary file is renamed away")
	var result: Dictionary = SaveData.load_save(TEST_PATH)
	assert_true(result["ok"])
	assert_eq(int(result["save"]["seed"]), 12345)
	assert_eq(result["save"]["checkpoint_id"], "cp1_1")
	assert_eq((result["save"]["world"] as Dictionary).size(), (snapshot["world"] as Dictionary).size())


func test_a_missing_or_broken_save_is_refused_not_crashed_on() -> void:
	assert_eq(SaveData.load_save(TEST_PATH)["error"], SaveData.NO_SAVE)
	DirAccess.make_dir_recursive_absolute("user://saves")
	var file: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("{ this is not json")
	file.close()
	assert_eq(SaveData.load_save(TEST_PATH)["error"], SaveData.DAMAGED)
	file = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string('{"save_version": %d, "seed": "oops"}' % SaveData.VERSION)
	file.close()
	assert_eq(SaveData.load_save(TEST_PATH)["error"], SaveData.DAMAGED)


func test_a_save_of_another_version_is_refused() -> void:
	var snapshot: Dictionary = _snapshot()
	snapshot["save_version"] = 99
	assert_false(SaveData.is_valid(snapshot))


func test_the_world_goes_back_to_the_checkpoint() -> void:
	var door: Door = _level.get_node("Door") as Door
	var lock: CodeLock = _level.get_node("CodeLock1") as CodeLock
	var bottle: WorldItem = _level.get_node("Bottle1") as WorldItem
	var start: Vector3 = bottle.global_position
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_snapshot())) as Dictionary
	# Play on: open the door, solve the lock, pick up and break things.
	door._apply_state.rpc(true, door._target_angle + 1.0, 0.0)
	lock._apply_solved.rpc()
	_player.inventory.pick_up(bottle)
	assert_true(door.is_open)
	assert_true(lock.is_solved)
	_service.restore(_level, saved)
	await wait_physics_frames(3)
	assert_false(door.is_open)
	assert_false(lock.is_solved)
	assert_true((_level.get_node("LockedDoor") as Door).is_locked)
	assert_eq(bottle.state, WorldItem.State.IN_WORLD)
	assert_lt(bottle.global_position.distance_to(start), 0.5)
	assert_eq(_player.inventory.model.held(), "")


func test_carried_items_come_back_to_their_character() -> void:
	var stone: WorldItem = _level.get_node("Stone1") as WorldItem
	_player.inventory.pick_up(stone)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_snapshot())) as Dictionary
	_player.inventory._request_drop.rpc_id(1)
	await wait_seconds(CharacterAnimator.PUT_DOWN_SECONDS + 0.1)
	assert_eq(stone.state, WorldItem.State.IN_WORLD)
	_service.restore(_level, saved)
	await wait_physics_frames(3)
	assert_eq(stone.state, WorldItem.State.HELD)
	assert_eq(_player.inventory.held_item(), stone)


func test_the_seed_comes_back_with_the_save() -> void:
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_snapshot())) as Dictionary
	SeedService.seed_value = 999
	_service.restore(_level, saved)
	assert_eq(SeedService.seed_value, 12345)


func test_a_checkpoint_is_saved_once() -> void:
	watch_signals(_service)
	var area: Checkpoint = _level.get_node("Checkpoint1") as Checkpoint
	_service.reach(_level, area.checkpoint_id, area.global_position, 0)
	_service.reach(_level, area.checkpoint_id, area.global_position, 0)
	assert_signal_emit_count(_service, "reached", 1)
	assert_eq(_service.last["checkpoint_id"], "cp1_1")
	SaveData.remove()


func test_neither_tests_nor_bots_write_the_players_save() -> void:
	assert_true(SaveData.is_test_run(["-s", "addons/gut/gut_cmdln.gd"]))
	assert_true(SaveData.is_test_run(["--path", ".", "res://tools/qa/qa_bot.tscn"]))
	assert_false(SaveData.is_test_run([]))
	assert_false(SaveData.is_test_run(["--host"]))
	assert_eq(SaveData.resolve(SaveData.PATH), SaveData.TEST_PATH)


func test_a_hostile_save_is_refused() -> void:
	var good: Dictionary = _snapshot()
	var bad: Dictionary = good.duplicate(true)
	bad["level_index"] = 99
	assert_false(SaveData.is_valid(bad, 2))
	bad = good.duplicate(true)
	bad["level_index"] = -1
	assert_false(SaveData.is_valid(bad, 2))
	bad = good.duplicate(true)
	bad["inventories"] = {"timur": 5}
	assert_false(SaveData.is_valid(bad, 2))
	bad = good.duplicate(true)
	bad["spawn"] = [INF, 0.0, 0.0]
	assert_false(SaveData.is_valid(bad, 2))
	bad = good.duplicate(true)
	bad["notebook"] = {"objective": "", "entries": [{"title": "x"}]}
	assert_false(SaveData.is_valid(bad, 2))
	assert_true(SaveData.is_valid(good, 2))


func test_a_save_cannot_reach_outside_the_level() -> void:
	assert_null(CheckpointService._inside(_level, "../Player"))
	assert_null(CheckpointService._inside(_level, "/root"))
	assert_not_null(CheckpointService._inside(_level, "Door"))


func test_odd_world_states_do_not_crash() -> void:
	var saved: Dictionary = _snapshot()
	saved["world"] = {"Door": {}, "Bottle1": {"pos": "oops"}, "CodeLock1": {"solved": "x"}}
	_service.restore(_level, saved)
	await wait_physics_frames(2)
	assert_not_null(_level)


func test_a_late_visit_to_an_earlier_point_does_not_send_the_team_back() -> void:
	assert_true(CheckpointService.is_step_back("cp3_2", "cp3_1"))
	assert_true(CheckpointService.is_step_back("cp4_3", "cp4_0"), "the first point never replaces a later one")
	assert_false(CheckpointService.is_step_back("cp2_5", "cp2_3"), "chapter 2 is a hub")
	assert_true(CheckpointService.is_step_back("cp4_3", "cp4_2"), "the forest is linear")
	assert_false(CheckpointService.is_step_back("cp3_1", "cp3_2"))
	assert_false(CheckpointService.is_step_back("", "cp1_0"))
	assert_false(CheckpointService.is_step_back("cp3_2", "cp4_0"), "another chapter")
