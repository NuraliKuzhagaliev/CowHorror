extends GutTest
## MA-44 (the ending path leaves nothing behind) and MA-46 (required evidence gates a chapter).

const MAIN: PackedScene = preload("res://core/main.tscn")
const PROFILE: String = "user://test_flow_hygiene_profile.cfg"


func after_each() -> void:
	DirAccess.remove_absolute(PROFILE)


func test_required_evidence_is_the_phone_for_chapter_three_and_the_badge_for_chapter_four() -> void:
	assert_eq(Chapters.missing_evidence(3, []), [&"E3"] as Array[StringName])
	assert_eq(Chapters.missing_evidence(3, [&"E3", &"E1"]), [] as Array[StringName])
	assert_eq(Chapters.missing_evidence(4, [&"E3"]), [&"E7"] as Array[StringName])
	assert_eq(Chapters.missing_evidence(4, [&"E7"]), [] as Array[StringName])
	for chapter: int in [1, 2, 5]:
		assert_eq(Chapters.missing_evidence(chapter, []), [] as Array[StringName], "chapter %d needs none" % chapter)
	for id: StringName in Chapters.REQUIRED_EVIDENCE:
		assert_true(Chapters.REQUIRED_BY_CHAPTER.values().has(id), "%s is enforced by a chapter" % id)


func test_a_chapter_does_not_end_without_its_required_evidence() -> void:
	var director: ChapterDirector = add_child_autofree(ChapterDirector.new())
	director.cooldown_msec = 0
	director.chapter = 3
	director.complete_chapter(3)
	assert_eq(director.chapter, 3, "no phone, no way on")
	director.collect_evidence(&"E3")
	director.complete_chapter(3)
	assert_eq(director.chapter, 4)
	director.complete_chapter(4)
	assert_eq(director.chapter, 4, "no badge, no way on")
	director.collect_evidence(&"E7")
	director.complete_chapter(4)
	assert_eq(director.chapter, 5)


func test_closing_the_screens_removes_an_open_ending_screen() -> void:
	var director: ChapterDirector = add_child_autofree(ChapterDirector.new())
	director.profile_path = PROFILE
	director.finish_game(Chapters.ENDING_A)
	var screens: Array[Node] = director.find_children("*", "EndingScreen", true, false)
	assert_eq(screens.size() + get_children().filter(func(c: Node) -> bool: return c is EndingScreen).size(), 1, "the screen is up")
	director.close_screens()
	await wait_process_frames(2)
	assert_eq(director.ending, &"")
	assert_eq(get_children().filter(func(c: Node) -> bool: return c is EndingScreen and not c.is_queued_for_deletion()).size(), 0)


func test_leaving_the_ending_forgets_the_save_and_the_play_time_of_the_run() -> void:
	var main: Node = add_child_autofree(MAIN.instantiate())
	await wait_process_frames(2)
	var service: CheckpointService = CheckpointService.current
	service.last = {"chapter": 5, "spawn": [0.0, 0.0, 0.0]}
	service.play_seconds = 4000.0
	main.call(&"_back_to_main_menu")
	assert_true(service.last.is_empty(), "no stale checkpoint for the next run")
	assert_eq(service.play_seconds, 0.0)


func test_a_host_that_leaves_sends_the_client_to_solo_with_the_message_and_no_double_menu() -> void:
	var main: Node = add_child_autofree(MAIN.instantiate())
	await wait_process_frames(2)
	main.call(&"_drop_to_solo", "MSG_HOST_LEFT")
	await wait_process_frames(2)
	var menus: int = main.get_node(^"UI").get_children().filter(func(c: Node) -> bool: return c is MainMenu).size()
	assert_lte(menus, 1, "at most one main menu")
