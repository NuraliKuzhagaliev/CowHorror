extends GutTest
## The whole run through the real Main scene, solo: New Game -> riverside maps (N1) -> N2 -> N3 -> N4 -> an ending
## -> back to a fresh menu. Every chapter is left through the debug zone of its placeholder level.

const MAIN: PackedScene = preload("res://core/main.tscn")
const TEST_PROFILE: String = "user://test_story_profile.cfg"
## Chapters 1 and 2 are the artist's maps; chapters 3-4 are still placeholder levels.
const LEVELS: Array[String] = ["riverside_road", "farmstead", "n3_village", "n4_forest"]

var _main: Node
var _director: ChapterDirector


func before_each() -> void:
	_main = MAIN.instantiate()
	_main.set("play_scenes", false)
	add_child_autofree(_main)
	await get_tree().process_frame
	_director = ChapterDirector.current
	_director.profile_path = TEST_PROFILE
	_director.cooldown_msec = 0
	SaveData.remove(SaveData.PATH)


func after_each() -> void:
	DirAccess.remove_absolute(TEST_PROFILE)
	SaveData.remove(SaveData.PATH)


func _level() -> Node:
	return _main.get_node_or_null(^"Screen/SubViewport/Level")


func _level_script_path() -> String:
	var level: Node = _level()
	return level.get_script().resource_path if level != null and level.get_script() != null else ""


func _player() -> Player:
	return get_tree().get_nodes_in_group(&"players")[0] as Player


## Waits until the level of this chapter is in place and the story is on this chapter.
func _arrive(chapter: int) -> void:
	await wait_until(func() -> bool: return _director.chapter == chapter and _level_script_path().contains(LEVELS[chapter - 1]) and _level().is_node_ready(), 5.0)
	await wait_physics_frames(6)


## Ends the chapter the way the level lets it: a placeholder level has a debug zone to walk into; a
## built chapter is ended through the director (its own story is tested in its own files).
func _walk_into_the_zone(chapter: int = 0) -> void:
	var zone: Area3D = _level().get_node_or_null("DebugCompleteZone") as Area3D
	if zone != null:
		_player().global_position = zone.global_position - Vector3(0.0, 1.0, 0.0)
	elif chapter == 4:
		_director.finish_game(Chapters.ENDING_SIGNAL)
	else:
		_director.complete_chapter(chapter)
	await wait_physics_frames(6)


func test_a_new_story_starts_on_the_riverside_maps() -> void:
	_main.call(&"_start_story")
	await _arrive(1)
	assert_eq(_director.chapter, 1)
	assert_string_contains(_level_script_path(), "riverside_road")


func test_players_stand_at_the_level_spawn() -> void:
	_main.call(&"_start_story")
	await _arrive(1)
	var wanted: Vector3 = _level().get(&"spawn_point") as Vector3
	# The friend stands some nine metres on and brings them before him (BridgeIntro.ARC).
	assert_lt(_player().global_position.distance_to(wanted), 9.0)


func test_every_placeholder_level_has_what_a_chapter_needs() -> void:
	for index: int in 4:
		_main.call(&"_start_chapter", index + 1)
		await _arrive(index + 1)
		var level: Node = _level()
		assert_true(level.get(&"spawn_point") is Vector3, LEVELS[index])
		if index == 0:
			# The riverside maps keep their progress in their own story, not in a checkpoint marker.
			continue
		assert_not_null(level.get_node_or_null("Checkpoint0"), LEVELS[index])
		assert_eq((level.get_node("Checkpoint0") as Checkpoint).checkpoint_id, "cp%d_0" % (index + 1))


func test_new_game_walks_n1_to_n4_and_ends_with_signal() -> void:
	_main.call(&"_start_story")
	for chapter: int in range(1, 4):
		await _arrive(chapter)
		await _walk_into_the_zone(chapter)
	await _arrive(4)
	assert_eq(_director.ending, &"")
	await _walk_into_the_zone(4)
	assert_eq(_director.ending, Chapters.ENDING_SIGNAL)
	var screens: Array[Node] = _main.get_node(^"UI").get_children().filter(func(c: Node) -> bool: return c is EndingScreen)
	assert_eq(screens.size(), 1, "the ending screen is up")
	assert_eq(Profile.new(TEST_PROFILE).endings_found(), 1)


func test_the_chapters_complete_in_order_by_the_director_too() -> void:
	_main.call(&"_start_story")
	await _arrive(1)
	for chapter: int in range(2, 5):
		_director.complete_chapter()
		await _arrive(chapter)
	_director.complete_chapter()
	await wait_physics_frames(2)
	assert_eq(_director.ending, Chapters.ENDING_STATIC, "no military_convinced flag: STATIC")


func test_the_ending_screen_closes_to_a_fresh_menu() -> void:
	_main.call(&"_start_story")
	await _arrive(1)
	_director.finish_game(Chapters.ENDING_SIGNAL)
	var screen: EndingScreen = _main.get_node(^"UI").get_children().filter(func(c: Node) -> bool: return c is EndingScreen)[0] as EndingScreen
	screen._close()
	await wait_physics_frames(3)
	assert_eq(_director.ending, &"")


func test_a_checkpoint_keeps_chapter_and_flags() -> void:
	_main.call(&"_start_story")
	await _arrive(1)
	_director.complete_chapter()
	await _arrive(2)
	_director.set_flag(&"police_believed", true)
	var service: CheckpointService = CheckpointService.current
	var save: Dictionary = service.snapshot(_level(), "cp2_test", Vector3.ZERO, 9)
	assert_eq(int(save["chapter"]), 2)
	assert_eq(save["save_version"], 2)
	assert_true(save["flags"]["story"]["police_believed"])


func test_a_chapter_picked_from_the_list_starts_there_with_the_default_kit_flags() -> void:
	_main.call(&"_start_chapter", 3)
	await _arrive(3)
	assert_eq(_director.chapter, 3)
	# Everybody has a lighter from the start, and how much gas is left goes along: here all of it.
	for rows: Array in (_director.flag(ShopService.FLAG, {}) as Dictionary).values():
		for row: Array in rows:
			assert_eq(row.slice(1), [String(ItemCatalog.LIGHTER), 1.0])
	assert_eq(_director.flags.keys().filter(func(key: Variant) -> bool: return StringName(key) != ShopService.FLAG), [])
	assert_eq(Chapters.kit_for(3, _director.flags).size(), 2, "camcorder, flashlights")


func test_the_tape_log_lives_in_main_and_the_new_inputs_exist() -> void:
	assert_not_null(TapeLog.current)
	assert_true(TapeLog.current.get_parent() == _main)
	assert_true(ItemTools.has_handler(ItemData.Tool.WALKIE))
