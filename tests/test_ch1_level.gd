extends GutTest
## Chapter 1 played through the real code paths: the ride, the fire, Arman's disappearance, the search,
## the phone on the kurgan, the silhouette, the night ride, and ChapterDirector.complete_chapter().

const LEVEL: PackedScene = preload("res://levels/ch1_steppe/ch1_steppe.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.25

var _level: Node3D
var _story: Ch1Story
var _arman: ScriptedMover
var _fire: CampFire
var _player: Player
var _book: Notebook
var _director: ChapterDirector
var _messages: Array[String] = []
var _requested: Array[int] = []


func before_each() -> void:
	SeedService.seed_value = 4242
	_messages.clear()
	_requested.clear()
	add_child_autofree(NoiseSystem.new())
	_book = add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	_director = add_child_autofree(ChapterDirector.new())
	_director.level_requested.connect(func(index: int) -> void: _requested.append(index))
	_level = add_child_autofree(LEVEL.instantiate())
	_story = _level.get("story") as Ch1Story
	_arman = _level.get_node("Arman") as ScriptedMover
	_fire = _level.get_node("Fire") as CampFire
	_player = _add_player("1", 0)
	await wait_physics_frames(2)


func _add_player(peer_name: String, character: int) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = peer_name
	player.character = character
	player.position = Vector3(float(peer_name.to_int() - 1), 0.5, 0.0)
	add_child_autofree(player)
	player.message_requested.connect(func(key: String) -> void: _messages.append(key))
	return player


## Runs the story clock (and Arman's) for this many seconds.
func _run(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		_arman.advance(STEP)
		_story.tick(STEP)
		left -= STEP


## Lets a player ride behind Arman until a phase is reached.
func _ride_until(target: Ch1Story.Phase, limit: float = 400.0) -> void:
	var spent: float = 0.0
	while _story.phase < target and spent < limit:
		_arman.advance(STEP)
		_story.tick(STEP)
		_player.global_position = _arman.global_position + Vector3(0.0, 0.5, 6.0)
		spent += STEP


func _take(node_name: String) -> void:
	_player.inventory.pick_up(_level.get_node(node_name) as WorldItem)
	await wait_physics_frames(1)


func _heard() -> Array[String]:
	return (_level.get("narrator") as StoryNarrator).heard


func _walk_to_camp_and_light_the_fire() -> void:
	await _ride_until(Ch1Story.Phase.FIREWOOD)
	_player.global_position = Ch1Rules.FIRE_PIT + Vector3(2.0, 0.5, 0.0)
	var spots: Array[int] = Ch1Rules.branch_spots(4242)
	for index: int in spots.size():
		await _take("Branch%d" % index)
		_fire._on_interacted(_player)
	await _take("Matches")
	_fire._on_interacted(_player)


# ---- the level ----------------------------------------------------------------------------

func test_the_level_has_what_the_story_needs() -> void:
	assert_eq(_level.get("spawn_point"), RiversideKit.SPAWN + Vector3(0.0, 0.4, 0.0))
	assert_not_null(_level.get_node("Riverside"), "the riverside stretch opens the chapter")
	for index: int in 4:
		assert_not_null(_level.get_node("Bike%d" % index) as Vehicle)
	assert_not_null(_level.get_node("Checkpoint0") as Checkpoint)
	assert_eq((_level.get_node("Checkpoint0") as Checkpoint).checkpoint_id, "cp1_0")
	assert_eq((_level.get_node("Checkpoint0") as Checkpoint).level_index, Chapters.level_index(1))
	assert_eq(((_level.get_node("Whistle") as WorldItem).data).evidence_id, &"E1")
	assert_eq(_story.phase, Ch1Story.Phase.RIDE)


func test_three_branches_lie_on_the_seeds_spots() -> void:
	var spots: Array[int] = Ch1Rules.branch_spots(4242)
	for index: int in 3:
		var branch: WorldItem = _level.get_node("Branch%d" % index) as WorldItem
		assert_lt(branch.global_position.distance_to(Ch1Rules.BRANCH_SPOTS[spots[index]]), 0.6)
	SeedService.seed_value = 31337
	await wait_process_frames(2)
	var other: Array[int] = Ch1Rules.branch_spots(31337)
	for index: int in 3:
		var branch: WorldItem = _level.get_node("Branch%d" % index) as WorldItem
		assert_lt(branch.global_position.distance_to(Ch1Rules.BRANCH_SPOTS[other[index]]), 0.6, "a new seed moves untouched branches")


# ---- the ride -----------------------------------------------------------------------------

func test_arman_leads_the_ride_and_speaks_the_solo_lines() -> void:
	await _ride_until(Ch1Story.Phase.ARRIVE)
	assert_eq(_story.phase, Ch1Story.Phase.FIREWOOD, "he reaches the camp and the player is there at once")
	assert_has(_heard(), "C1_ARM_001_S")
	assert_has(_heard(), "C1_ARM_002")
	assert_has(_heard(), "C1_ARM_004")
	assert_has(_heard(), "C1_ARM_005_S")
	assert_does_not_have(_heard(), "C1_ARM_003_G", "the Danil joke needs Danil")
	assert_has(_messages, "C1_HINT_RIDE_E")


func test_a_group_hears_group_lines_and_danil_gets_his_joke() -> void:
	var second: Player = _add_player("2", 2)
	await wait_physics_frames(1)
	assert_not_null(second)
	await _ride_until(Ch1Story.Phase.ARRIVE)
	second.global_position = _player.global_position
	assert_has(_heard(), "C1_ARM_001_G")
	assert_has(_heard(), "C1_ARM_003_G")
	assert_does_not_have(_heard(), "C1_ARM_001_S")


func test_arman_slows_for_a_player_who_lags_but_keeps_moving() -> void:
	var slow: Player = _add_player("2", 1)
	await wait_physics_frames(1)
	assert_not_null(slow)
	for i: int in 120:
		_arman.advance(STEP)
		_story.tick(STEP)
		_player.global_position = _arman.global_position + Vector3(0.0, 0.5, 6.0)
		slow.global_position = _level.spawn_point
	assert_eq(_arman.speed, Ch1Rules.ARMAN_FLOOR_SPEED, "he is at the floor speed with a player 100 m back")
	assert_gt(_arman.distance, 100.0, "but he has not stopped")
	assert_lt(_arman.distance, Ch1Rules.ARMAN_SPEED * 30.0)


func test_a_leaving_player_does_not_stop_the_story_and_nobody_left_freezes_it() -> void:
	var guest: Player = _add_player("2", 1)
	await wait_physics_frames(1)
	guest.queue_free()
	await wait_physics_frames(2)
	await _ride_until(Ch1Story.Phase.ARRIVE)
	assert_gte(_story.phase, Ch1Story.Phase.ARRIVE)
	_player.queue_free()
	await wait_physics_frames(2)
	var before: float = _story.phase_time
	_story.tick(5.0)
	assert_eq(_story.phase_time, before, "with nobody there the clock stands still")


# ---- P1 -----------------------------------------------------------------------------------

func test_the_fire_rejects_wrong_input() -> void:
	_fire._on_interacted(_player)
	assert_eq(_fire.branches, 0)
	assert_has(_messages, "C1_MSG_NEED_BRANCH")
	await _take("Matches")
	_fire._on_interacted(_player)
	assert_eq(_fire.branches, 0)
	assert_eq((_level.get_node("Matches") as WorldItem).state, WorldItem.State.HELD, "matches are not wasted on an empty pit")
	for index: int in 3:
		await _take("Branch%d" % index)
	_fire._on_interacted(_player)
	_fire._on_interacted(_player)
	assert_eq(_fire.branches, 2)
	assert_false(_fire.is_lit)
	_fire._on_interacted(_player)
	assert_eq(_fire.branches, 3)
	_fire._on_interacted(_player)
	assert_true(_fire.is_lit, "three branches and matches light it")
	assert_eq((_level.get_node("Matches") as WorldItem).state, WorldItem.State.CONSUMED)


func test_the_fire_needs_matches_after_three_branches() -> void:
	for index: int in 3:
		await _take("Branch%d" % index)
		_fire._on_interacted(_player)
	_fire._on_interacted(_player)
	assert_false(_fire.is_lit)
	assert_has(_messages, "C1_MSG_NEED_MATCHES")


# ---- the whole chapter --------------------------------------------------------------------

func test_the_whole_chapter_can_be_played_and_completes() -> void:
	await _walk_to_camp_and_light_the_fire()
	assert_true(_fire.is_lit)
	assert_has(_heard(), "C1_ARM_010_S")
	assert_has(_heard(), "C1_ARM_011")
	assert_has(_heard(), "C1_ARM_012")
	assert_has(_heard(), "C1_ARM_013")
	_run(0.25)
	assert_eq(_story.phase, Ch1Story.Phase.CALM)
	_run(Ch1Rules.CALM_SECONDS)
	assert_eq(_story.phase, Ch1Story.Phase.WATCH)
	_player.global_position = Ch1Rules.CAMP + Vector3(0.0, 0.5, 4.0)
	_run(75.0)
	assert_eq(_story.phase, Ch1Story.Phase.WAIT_SEARCH)
	assert_eq(_story.meteors, 8)
	assert_has(_heard(), "C1_ARM_015")
	assert_has(_heard(), "C1_ARM_016")
	assert_has(_heard(), "C1_ARM_017")
	assert_false((_level.get_node("Arman/Body") as Node3D).visible, "Arman is gone")
	assert_true((_level.get_node("PropFlashlight/Light") as Light3D).visible, "his flashlight lies on in the grass")
	_run(Ch1Rules.SEARCH_WAIT + 1.0)
	assert_eq(_story.phase, Ch1Story.Phase.SEARCH)
	assert_eq(_book.objective_key, "C1_OBJ_FIND")
	assert_has(_heard(), "C1_GRP_020_S")
	(_level.get_node("PropSneakers") as StoryProp)._on_interacted(_player)
	_run(4.0)
	assert_eq(_story.phase, Ch1Story.Phase.SEARCH, "one find is not enough")
	assert_has(_heard(), "C1_021_TIM")
	assert_has(_heard(), "C1_SOLO_022")
	(_level.get_node("PropFlashlight") as StoryProp)._on_interacted(_player)
	_run(0.5)
	assert_eq(_story.phase, Ch1Story.Phase.CALL)
	# No network away from the kurgan; the call fails on its top.
	_story._on_phone(_player)
	assert_has(_messages, "C1_MSG_NO_NETWORK")
	assert_eq(_story.call_state, 0)
	_player.global_position = Ch1Rules.KURGAN + Vector3(1.0, Ch1Rules.KURGAN_HEIGHT + 0.5, 0.0)
	_story._on_phone(_player)
	assert_eq(_story.call_state, 1)
	_run(4.0)
	assert_has(_messages, "C1_MSG_ONE_BAR")
	assert_has(_messages, "C1_MSG_CALL_FAILED")
	assert_eq(_story.phase, Ch1Story.Phase.SILHOUETTE)
	_run(3.5)
	assert_true((_level.get_node("RidgeCow") as Node3D).visible, "the cow stands on the ridge")
	_run(4.0)
	assert_false((_level.get_node("RidgeCow") as Node3D).visible, "and is gone")
	_run(4.0)
	assert_eq(_story.phase, Ch1Story.Phase.RIDE_OUT)
	assert_has(_heard(), "C1_SOLO_031")
	# Riding out: the bell follows the rider, and arriving ends the chapter.
	var bike: Vehicle = _level.get_node("Bike0") as Vehicle
	bike._on_interacted(_player)
	_player.global_position = Vector3(Ch1Rules.HALFWAY_X + 5.0, 0.5, -1440.0)
	_run(0.5)
	assert_true(_story.bell_chased)
	bike._on_interacted(_player)
	_player.global_position = Vector3(Ch1Rules.END_ZONE_X + 8.0, 0.5, -1440.0)
	watch_signals(_story)
	_run(0.5)
	assert_signal_emitted(_story, "chapter_completed")
	assert_eq(_story.phase, Ch1Story.Phase.DONE)
	assert_eq(_director.chapter, 2)
	assert_eq(_requested, [Chapters.level_index(2)] as Array[int])


func test_walking_to_the_trees_skips_the_wait() -> void:
	await _walk_to_camp_and_light_the_fire()
	_run(Ch1Rules.CALM_SECONDS + 15.0)
	assert_eq(_story.phase, Ch1Story.Phase.WATCH)
	_player.global_position = Vector3(-10.0, 0.5, Ch1Rules.TREE_LINE_Z - 5.0)
	_run(0.5)
	assert_has(_heard(), "C1_ARM_016", "his lines come as you walk up to the trees")
	_run(14.0)
	assert_eq(_story.phase, Ch1Story.Phase.SEARCH, "the 45 s wait ends at once with a player in the tree line")


func test_the_search_ends_by_itself_and_the_call_can_be_skipped() -> void:
	await _walk_to_camp_and_light_the_fire()
	_story._enter(Ch1Story.Phase.SEARCH)
	_run(Ch1Rules.SEARCH_LIMIT + 1.0)
	assert_eq(_story.phase, Ch1Story.Phase.CALL, "nobody found the props, the story goes on")
	_run(Ch1Rules.HIGHER_GROUND_HINT + 1.0)
	assert_has(_messages, "C1_HINT_HIGHER")
	_run(Ch1Rules.CALL_FALLBACK)
	assert_eq(_story.phase, Ch1Story.Phase.RIDE_OUT, "nobody found the kurgan, the story goes on")


func test_a_flashlight_on_the_silhouette_sends_it_away() -> void:
	_story._enter(Ch1Story.Phase.SILHOUETTE)
	_player.global_position = Ch1Rules.KURGAN + Vector3(0.0, Ch1Rules.KURGAN_HEIGHT + 0.5, 0.0)
	_run(3.5)
	var cow: Node3D = _level.get_node("RidgeCow") as Node3D
	assert_true(cow.visible)
	var torch: Flashlight = _player.get_node("%Flashlight") as Flashlight
	torch.is_on = true
	_player.look_at(Vector3(Ch1Rules.RIDGE_COW.x, _player.global_position.y, Ch1Rules.RIDGE_COW.z))
	_player.set_pitch(0.0)
	await wait_process_frames(2)
	await wait_physics_frames(2)
	_run(0.25)
	assert_false(cow.visible, "lit, the silhouette is gone before its 4 seconds are over")


func test_the_end_zone_says_not_yet_before_the_ride_out() -> void:
	_story._enter(Ch1Story.Phase.CALL)
	_player.global_position = Vector3(Ch1Rules.END_ZONE_X + 8.0, 0.5, -1440.0)
	_run(0.5)
	assert_eq(_story.phase, Ch1Story.Phase.CALL)
	assert_false(_director.chapter == 2)


func test_the_last_arrival_is_waited_for_but_not_for_ever() -> void:
	var guest: Player = _add_player("2", 1)
	await wait_physics_frames(1)
	_story._enter(Ch1Story.Phase.RIDE_OUT)
	_player.global_position = Vector3(Ch1Rules.END_ZONE_X + 8.0, 0.5, -1440.0)
	guest.global_position = Vector3(500.0, 0.5, -1440.0)
	_run(Ch1Rules.END_COUNTDOWN - 1.0)
	assert_eq(_story.phase, Ch1Story.Phase.RIDE_OUT)
	_run(2.0)
	assert_eq(_story.phase, Ch1Story.Phase.DONE)


# ---- keeping it playable ------------------------------------------------------------------

func test_an_item_that_falls_out_of_the_world_comes_home() -> void:
	var branch: WorldItem = _level.get_node("Branch0") as WorldItem
	var home: Vector3 = branch.global_position
	branch.global_position = Vector3(0.0, -50.0, 0.0)
	_run(1.5)
	await wait_physics_frames(2)
	assert_lt(branch.global_position.distance_to(home), 1.0)


func test_a_wrecked_bike_is_repaired() -> void:
	var bike: Vehicle = _level.get_node("Bike1") as Vehicle
	bike.hurt(1000.0)
	assert_true(bike.is_wrecked)
	_run(Ch1Rules.BIKE_REPAIR_SECONDS + 2.0)
	assert_false(bike.is_wrecked)
	assert_eq(bike.health, bike.max_health)


# ---- saving -------------------------------------------------------------------------------

func test_the_chapter_survives_a_checkpoint_round_trip() -> void:
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	await _walk_to_camp_and_light_the_fire()
	_run(0.5)
	assert_eq(_story.phase, Ch1Story.Phase.CALM)
	(_level.get_node("PropSneakers") as StoryProp)._apply_found.rpc()
	var snapshot: Dictionary = service.snapshot(_level, "cp1_0", Vector3(0.0, 0.0, 0.0), Chapters.level_index(1))
	assert_true(SaveData.is_valid(snapshot, 8))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(snapshot)) as Dictionary
	_fire._apply_unlit.rpc()
	_fire._apply_branches.rpc(0)
	(_level.get_node("PropSneakers") as StoryProp)._apply_set.rpc(false)
	_story._enter(Ch1Story.Phase.RIDE, true)
	service.restore(_level, saved)
	await wait_physics_frames(2)
	assert_true(_fire.is_lit)
	assert_eq(_fire.branches, 3)
	assert_true((_level.get_node("PropSneakers") as StoryProp).found)
	assert_eq(_story.phase, Ch1Story.Phase.CALM)
	assert_false((_level.get_node("ParkedBike") as Node3D).visible == false, "Arman's bike stays where he left it")
