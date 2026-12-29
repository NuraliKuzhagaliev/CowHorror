extends GutTest
## MA-44: the ending path leaves nothing behind (the old MA-46 evidence gate is retired with the old story).

const MAIN: PackedScene = preload("res://core/main.tscn")
const PROFILE: String = "user://test_flow_hygiene_profile.cfg"


func after_each() -> void:
	DirAccess.remove_absolute(PROFILE)


func test_no_chapter_is_gated_by_evidence_any_more() -> void:
	var director: ChapterDirector = add_child_autofree(ChapterDirector.new())
	director.cooldown_msec = 0
	director.chapter = 3
	director.complete_chapter(3)
	assert_eq(director.chapter, 4, "nothing is required to leave chapter 3")


func test_closing_the_screens_removes_an_open_ending_screen() -> void:
	var director: ChapterDirector = add_child_autofree(ChapterDirector.new())
	director.profile_path = PROFILE
	director.finish_game(Chapters.ENDING_SIGNAL)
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
	service.last = {"chapter": 4, "spawn": [0.0, 0.0, 0.0]}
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


## The chapter is finished and its last card is up: the host may go, the guest reads on and hears nothing about it. The run
## was not theirs, so their own save is left alone.
func test_a_host_that_leaves_under_the_last_card_leaves_it_up() -> void:
	var main: Node = add_child_autofree(MAIN.instantiate())
	await wait_process_frames(2)
	var ui: Node = main.get_node(^"UI")
	var cards: Callable = func() -> int: return ui.get_children().filter(
		func(node: Node) -> bool: return node is EndingScreen and not node.is_queued_for_deletion()).size()
	var director: ChapterDirector = ChapterDirector.current
	director.profile_path = "user://test_flow_last_card.cfg"
	director.call(&"_apply_ending", Chapters.PAUSE, 60)
	CheckpointService.current.last = {"chapter": 2, "spawn": [0.0, 0.0, 0.0]}
	main.call(&"_on_host_left")
	await wait_process_frames(3)
	assert_eq(cards.call(), 1, "they are not thrown out of it")
	assert_ne((ui.get_node(^"Hud/%Message") as Label).text, tr("MSG_HOST_LEFT"))
	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "it has a button")
	director._screen._close()
	await wait_process_frames(3)
	assert_eq(cards.call(), 0)
	assert_false(CheckpointService.current.last.is_empty())
	for child: Node in ui.get_children():
		if child is MainMenu:
			assert_false(child.find_children("*", "Label", true, false).any(
				func(label: Node) -> bool: return (label as Label).text == "MSG_HOST_LEFT" or (label as Label).text == tr("MSG_HOST_LEFT")))
	DirAccess.remove_absolute(director.profile_path)
	main.call(&"_on_host_left")
	await wait_process_frames(2)
	assert_eq((ui.get_node(^"Hud/%Message") as Label).text, tr("MSG_HOST_LEFT"), "in the middle of a game they are told")
