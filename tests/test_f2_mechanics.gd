extends GutTest
## MECHANICS_AUDIT MA-35, MA-43, MA-45 and the minor items of MECHANICS_REVIEW_2 (m-04, m-05, m-06, m-09, m-10):
## the saved seed is in place before the level is built, a failed team gets up at the saved spawn, a scene
## gives back the right input lock, the finale ends the scene everywhere, a late joiner does not block a skip,
## a finished chapter's save file goes away.

const MAIN: PackedScene = preload("res://core/main.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## The retired story's chapter 1 level (Main.LEVELS index 4): this test needs its branch puzzle.
const OLD_CH1_LEVEL: int = 4
const PROFILE: String = "user://test_f2_profile.cfg"
const SAVE: String = "user://test_f2_save.json"

var _main: Node
var _director: ChapterDirector


func _start_main() -> void:
	_main = MAIN.instantiate()
	_main.set("play_scenes", false)
	add_child_autofree(_main)
	await get_tree().process_frame
	_director = ChapterDirector.current
	_director.profile_path = PROFILE
	_director.save_path = SAVE
	_director.cooldown_msec = 0


func after_each() -> void:
	DirAccess.remove_absolute(PROFILE)
	DirAccess.remove_absolute(SAVE)
	SeedService.seed_value = 1


func _save_of_chapter_one(seed_value: int) -> Dictionary:
	return {
		"save_version": SaveData.VERSION, "chapter": 1, "level_index": OLD_CH1_LEVEL, "checkpoint_id": "cp1_0",
		"seed": seed_value, "spawn": [4.0, 0.0, -9.0], "world": {}, "director": {}, "inventories": {},
		"notebook": {"objective": "", "entries": []},
		"flags": {"chapter": 1, "evidence": [], "story": {}, "deaths": 0}, "play_time_s": 12,
	}


# ---- MA-43 -----------------------------------------------------------------------------

func test_the_saved_seed_is_in_place_before_the_level_that_reads_it_is_built() -> void:
	var stale: int = 1
	var saved: int = 7
	assert_ne(Ch1Rules.branch_spots(stale), Ch1Rules.branch_spots(saved), "the two seeds must give different puzzles")
	await _start_main()
	SeedService.seed_value = stale
	_main.call(&"_enter_saved_game", _save_of_chapter_one(saved))
	# No waiting: the level exists now, and it was built from the saved seed.
	assert_eq(SeedService.seed_value, saved)
	var level: Node = _main.get_node(^"Screen/SubViewport/Level")
	var expected: Array[int] = Ch1Rules.branch_spots(saved)
	for index: int in expected.size():
		var branch: Node3D = level.get_node("Branch%d" % index) as Node3D
		assert_not_null(branch)
		assert_almost_eq(branch.global_position.x, Ch1Rules.BRANCH_SPOTS[expected[index]].x, 0.01)
		assert_almost_eq(branch.global_position.z, Ch1Rules.BRANCH_SPOTS[expected[index]].z, 0.01)


func test_a_restore_goes_out_once_and_carries_the_saved_seed() -> void:
	await _start_main()
	SeedService.seed_value = 1
	watch_signals(_director)
	_main.call(&"_enter_saved_game", _save_of_chapter_one(7))
	await wait_seconds(0.9)
	assert_signal_emit_count(_director, "flags_changed", 1, "the story state is restored once, not twice")
	assert_eq(SeedService.seed_value, 7)


func test_the_chapter_director_passes_the_given_seed_not_the_stale_one() -> void:
	var director: ChapterDirector = add_child_autofree(ChapterDirector.new())
	SeedService.seed_value = 1
	director.restore({"chapter": 2, "evidence": [], "story": {}, "deaths": 0}, 55)
	assert_eq(SeedService.seed_value, 55)
	assert_eq(director.chapter, 2)


func test_a_save_without_a_usable_seed_keeps_the_current_one() -> void:
	SeedService.seed_value = 9
	assert_eq(CheckpointService.saved_seed({}), 9)
	assert_eq(CheckpointService.saved_seed({"seed": "x"}), 9)
	assert_eq(CheckpointService.saved_seed({"seed": 4}), 4)


# ---- MA-45 -----------------------------------------------------------------------------

func test_a_failed_team_gets_up_at_the_checkpoint_spawn_not_at_the_old_level_spawn() -> void:
	await _start_main()
	var service: CheckpointService = CheckpointService.current
	service.last = {"spawn": [12.0, 1.0, -30.0]}
	assert_eq(_main.call(&"_restart_spawn"), Vector3(12.0, 1.0, -30.0))
	service.last = {}
	assert_eq(_main.call(&"_restart_spawn"), _main.call(&"_level_spawn"), "no checkpoint: the level's own start")


func test_respawn_stands_a_rider_up_and_the_restore_empties_the_seats() -> void:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	add_child_autofree(car)
	await wait_physics_frames(2)
	player.board(car, 0)
	car.occupants[0] = 1
	assert_true(player.input_locked)
	player.respawn.rpc_id(1, Vector3(0.0, 0.5, 5.0))
	assert_null(player.vehicle, "respawn clears the vehicle")
	assert_false(player.input_locked)
	car.set_state(car.get_state())
	assert_eq(car.driver(), 0, "the restore empties the seat the rider left")
	assert_false(player.is_riding())


# ---- m-04 / m-06 / m-05 -------------------------------------------------------------------

func _scene_world() -> Array:
	var level: Node3D = add_child_autofree(Node3D.new())
	var torch: Node3D = Node3D.new()
	torch.name = "PropFlashlight"
	level.add_child(torch)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	level.add_child(player)
	await wait_physics_frames(2)
	return [level, player]


func test_a_rider_who_gets_off_during_a_scene_is_not_locked_for_good() -> void:
	var world: Array = await _scene_world()
	var player: Player = world[1] as Player
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	add_child_autofree(car)
	player.board(car, 0)
	var cutscenes: CutscenePlayer = CutscenePlayer.ensure(world[0])
	cutscenes.start_local(&"ch1_arman_taken")
	player.leave_vehicle(Vector3(2.0, 0.0, 2.0))
	cutscenes.cancel()
	assert_null(player.vehicle)
	assert_false(player.input_locked, "he walked away from the car: he can move at the end")


func test_a_rider_who_stays_in_the_seat_stays_locked_after_a_scene() -> void:
	var world: Array = await _scene_world()
	var player: Player = world[1] as Player
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	add_child_autofree(car)
	player.board(car, 0)
	var cutscenes: CutscenePlayer = CutscenePlayer.ensure(world[0])
	cutscenes.start_local(&"ch1_arman_taken")
	cutscenes.cancel()
	assert_true(player.input_locked, "the seat's own lock is still there")


func test_the_skip_rule_counts_only_the_peers_that_were_told_to_start() -> void:
	var connected: Array[int] = [1, 2, 3]
	assert_eq(CutscenePlayer.skip_peers(connected, [1, 2] as Array[int]), [1, 2] as Array[int], "3 joined mid-scene")
	assert_eq(CutscenePlayer.skip_peers(connected, [] as Array[int]), connected, "a local scene waits for everyone")
	assert_eq(CutscenePlayer.skip_peers([1] as Array[int], [1, 2] as Array[int]), [1] as Array[int], "2 left")
	var holders: Dictionary = {1: true, 2: true}
	assert_true(CutscenePlayer.all_hold(holders, CutscenePlayer.skip_peers(connected, [1, 2] as Array[int])))
	assert_false(CutscenePlayer.all_hold(holders, connected))


func test_play_remembers_who_started_the_scene_and_the_end_forgets_it() -> void:
	var world: Array = await _scene_world()
	var cutscenes: CutscenePlayer = CutscenePlayer.ensure(world[0])
	assert_true(cutscenes.play(&"ch1_arman_taken"))
	assert_eq(cutscenes._participants, [1] as Array[int])
	cutscenes.cancel()
	assert_true(cutscenes._participants.is_empty())


func test_the_finale_ends_a_running_scene_when_it_finishes() -> void:
	var finale: Ch5Finale = add_child_autofree(Ch5Finale.new())
	var torch: Node3D = Node3D.new()
	torch.name = "PropFlashlight"
	finale.add_child(torch)
	await wait_physics_frames(2)
	var cutscenes: CutscenePlayer = CutscenePlayer.ensure(finale)
	cutscenes.start_local(&"ch1_arman_taken")
	assert_true(cutscenes.is_running)
	finale._finish()
	assert_false(cutscenes.is_running, "the scene is gone on every peer that receives the call")


# ---- m-10 ------------------------------------------------------------------------------

func test_completing_a_chapter_removes_the_save_file_of_that_chapter() -> void:
	await _start_main()
	assert_true(SaveData.write(_save_of_chapter_one(3), SAVE))
	assert_true(SaveData.exists(SAVE))
	_director.complete_chapter()
	assert_false(SaveData.exists(SAVE), "Continue must not load the finished chapter")


func test_a_test_never_removes_the_real_save_file() -> void:
	var director: ChapterDirector = add_child_autofree(ChapterDirector.new())
	director.profile_path = PROFILE
	assert_eq(director.save_path, SaveData.PATH)
	var existed: bool = SaveData.exists()
	director.complete_chapter()
	assert_eq(SaveData.exists(), existed)


## What a player holds behind the menu must not take the place of what the save has in the pockets; a row of a thing that is
## no more (the lighter of older saves) stays a row and becomes nothing.
func test_a_restore_keeps_the_saved_pockets() -> void:
	await _start_main()
	await wait_seconds(0.5)
	var save: Dictionary = _save_of_chapter_one(7)
	var path: String = (_main.get(&"LEVELS") as Array)[OLD_CH1_LEVEL]
	var pockets: Dictionary = {path: [[0, String(ItemCatalog.BAR), 1.0], [0, "lighter", 0.4]]}
	(save["flags"] as Dictionary)["story"] = {String(ShopService.FLAG): pockets}
	_main.call(&"_enter_saved_game", save)
	await wait_seconds(0.9)
	assert_eq(_director.flag(ShopService.FLAG, {}), pockets)
