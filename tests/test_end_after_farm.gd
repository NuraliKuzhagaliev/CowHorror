extends GutTest
## The released game ends after the farm with "To be continued" (the owner's word of 2026-12-28); the drafts of chapters 3
## and 4 are played in developer mode only.


func test_only_a_developer_goes_on_to_the_drafts() -> void:
	assert_eq(Chapters.last(false), 2)
	assert_eq(Chapters.last(true), Chapters.count())
	assert_eq(String(Chapters.info(Chapters.LAST_FINISHED)["title"]), "N2_TITLE")


func test_the_pause_has_its_card_and_is_no_ending_of_the_story() -> void:
	assert_eq(Chapters.ENDING_CARDS[Chapters.PAUSE], ["END_TO_BE_CONTINUED"])
	assert_false(Chapters.is_known_ending(Chapters.PAUSE))
	assert_true(Achievements.for_ending(Chapters.PAUSE).is_empty())


func test_its_summary_counts_no_endings() -> void:
	var words: Callable = func(key: String) -> String: return key
	var summary: Dictionary = {"seconds": 3700, "deaths": 2, "team": 3, "survivors": 3, "endings": 0}
	assert_true(EndingScreen.summary_text(summary, words).contains("END_STAT_ENDINGS"))
	summary["is_pause"] = true
	var text: String = EndingScreen.summary_text(summary, words)
	assert_false(text.contains("END_STAT_ENDINGS"))
	assert_true(text.ends_with("END_STAT_SURVIVORS: 3 / 3"))


## Its button needs the mouse, and a free mouse is what the pause menu waits for: it stays away as long as the card is up.
func test_no_pause_menu_opens_under_the_last_card() -> void:
	var before: Input.MouseMode = Input.mouse_mode
	var ui: Control = add_child_autofree(Control.new()) as Control
	var pause: PauseMenu = PauseMenu.new()
	ui.add_child(pause)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wait_process_frames(2)
	assert_true(pause.visible, "a free mouse in the game")
	var card: EndingScreen = EndingScreen.show_on(ui, Chapters.PAUSE, {})
	await wait_process_frames(2)
	assert_false(pause.visible)
	card.queue_free()
	await wait_process_frames(2)
	assert_true(pause.visible)
	Input.mouse_mode = before


func test_the_list_of_chapters_ends_there_too() -> void:
	var menu: MainMenu = add_child_autofree(MainMenu.new()) as MainMenu
	menu.call(&"_toggle_chapters")
	assert_lte((menu.get(&"_chapter_list") as Node).get_child_count(), Chapters.last())
	assert_eq(menu.chapters_offered(4, false), 2, "reached in an older version")
	assert_eq(menu.chapters_offered(4, true), 4)
	assert_eq(menu.chapters_offered(1, false), 1)
