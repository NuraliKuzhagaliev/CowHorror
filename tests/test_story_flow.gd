extends GutTest
## The whole run through the real Main scene, solo: new story -> chapter 1 level -> ... -> chapter 5 ->
## an ending -> back to a fresh menu. Levels are whatever sits in Main.LEVELS (stubs or the real maps).

const MAIN: PackedScene = preload("res://core/main.tscn")

const TEST_PROFILE: String = "user://test_story_profile.cfg"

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


func after_each() -> void:
	DirAccess.remove_absolute(TEST_PROFILE)


func _level_script_path() -> String:
	var level: Node = _main.get_node_or_null(^"Screen/SubViewport/Level")
	return level.get_script().resource_path if level != null and level.get_script() != null else ""


func test_a_new_story_starts_in_chapter_one_level() -> void:
	_main.call(&"_start_story")
	await wait_physics_frames(4)
	assert_eq(_director.chapter, 1)
	assert_string_contains(_level_script_path(), "ch1_steppe")


func test_completing_chapters_walks_through_the_levels_in_order() -> void:
	_main.call(&"_start_story")
	await wait_physics_frames(4)
	# The phone (E3) and the badge (E7) are what lets chapters 3 and 4 end.
	_director.collect_evidence(&"E3")
	_director.collect_evidence(&"E7")
	var expected: Array[String] = ["ch2_police", "ch3_hunt", "farm"]
	for name_part: String in expected:
		_director.complete_chapter()
		await wait_physics_frames(4)
		assert_string_contains(_level_script_path(), name_part)
	# 4 to 5 stays in the farm.
	var before: Node = _main.get_node_or_null(^"Screen/SubViewport/Level")
	_director.complete_chapter()
	await wait_physics_frames(4)
	assert_eq(_director.chapter, 5)
	assert_same(_main.get_node_or_null(^"Screen/SubViewport/Level"), before, "chapter 5 reuses the farm level")


func test_the_last_chapter_ends_with_an_ending_by_the_rules() -> void:
	_main.call(&"_start_story")
	await wait_physics_frames(2)
	_director.collect_evidence(&"E3")
	_director.collect_evidence(&"E7")
	for i: int in 4:
		_director.complete_chapter()
		await wait_physics_frames(3)
	_director.set_flag(&"barn_burned")
	_director.complete_chapter()
	await wait_physics_frames(2)
	assert_eq(_director.ending, Chapters.ENDING_B)


func test_players_stand_at_the_level_spawn() -> void:
	_main.call(&"_start_story")
	await wait_physics_frames(6)
	var level: Node = _main.get_node_or_null(^"Screen/SubViewport/Level")
	var player: Player = get_tree().get_nodes_in_group(&"players")[0] as Player
	var wanted: Vector3 = level.get(&"spawn_point") as Vector3
	assert_lt(player.global_position.distance_to(wanted), 3.0)


func test_a_checkpoint_keeps_chapter_and_evidence() -> void:
	_main.call(&"_start_story")
	await wait_physics_frames(2)
	_director.complete_chapter()
	await wait_physics_frames(3)
	_director.collect_evidence(&"E1")
	var service: CheckpointService = CheckpointService.current
	var level: Node = _main.get_node_or_null(^"Screen/SubViewport/Level")
	var save: Dictionary = service.snapshot(level, "cp2_test", Vector3.ZERO, 5)
	assert_eq(int(save["chapter"]), 2)
	assert_eq(save["flags"]["evidence"], ["E1"])


func test_the_live_switch_to_chapter_five_on_the_real_farm() -> void:
	_main.call(&"_start_story")
	await wait_physics_frames(2)
	_director.collect_evidence(&"E3")
	_director.collect_evidence(&"E7")
	for i: int in 3:
		_director.complete_chapter()
		await wait_physics_frames(4)
	_director.complete_chapter()
	await wait_physics_frames(6)
	var farm: Node = _main.get_node_or_null(^"Screen/SubViewport/Level")
	var controller: Node = farm.get_node_or_null(^"Ch5")
	assert_not_null(controller, "FarmEscape.attach ran on the real farm")
	assert_eq(int(controller.get(&"stage")), Ch5Rules.Stage.CHARGE, "chapter 5 is on")
	assert_not_null(Ch5World.monsters_of(get_tree())["cow"], "the real cow is found")
	var pistols: int = 0
	for child: Node in farm.get_children():
		if String(child.name).begins_with("Kit_flare_pistol"):
			pistols += 1
	assert_eq(pistols, 1, "one start kit, not two")


func test_a_burned_barn_changes_the_epilogue_line_of_ending_c() -> void:
	var screen: EndingScreen = EndingScreen.show_on(_main, &"C", {"burned": true})
	await wait_process_frames(2)
	assert_string_contains(screen._label.text, tr("END_C_1"))
	screen._next_card = 1
	screen._show_next()
	assert_eq(screen._label.text, tr("C5_END_C_2_BURNED"))
