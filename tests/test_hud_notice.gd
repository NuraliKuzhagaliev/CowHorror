extends GutTest
## The card at the top of the HUD ("objective updated", hints) and the clock that gives a stuck team a hint.

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")

var _stored: String = ""


func before_each() -> void:
	_stored = Settings.language
	Settings.choose_language("en")


func after_each() -> void:
	Settings.language = _stored


func _card() -> HudNotice:
	return add_child_autofree(HudNotice.new()) as HudNotice


func test_a_new_objective_shows_a_card_that_goes_away() -> void:
	var card: HudNotice = _card()
	card.watch_objective("F2_OBJ_TRUCK")
	card.advance(0.1, true, false)
	assert_true(card.is_showing())
	assert_eq(card.current["text"], "F2_OBJ_TRUCK")
	assert_eq((card.get_child(1).get_child(0) as Label).text, tr("HUD_OBJ_UPDATED") % ControlBindings.label_of(&"notebook"))
	assert_eq((card.get_child(1).get_child(1) as Label).text, tr("F2_OBJ_TRUCK"))
	card.advance(HudNotice.OBJECTIVE_SECONDS, true, false)
	assert_false(card.is_showing())
	card.advance(HudNotice.FADE, true, false)
	assert_false(card.visible, "faded out")


func test_a_nail_writes_the_objective_and_a_hint_is_whispered() -> void:
	var card: HudNotice = _card()
	DreadSounds.played.clear()
	card.watch_objective("F2_OBJ_TRUCK")
	card.advance(1.0, false, false)
	assert_eq(DreadSounds.played.size(), 0, "nothing is heard of a card that waits")
	card.advance(0.02, true, false)
	var text: Label = card.get_child(1).get_child(1) as Label
	assert_lt(text.visible_ratio, 0.5, "being written")
	card.advance(HudNotice.WRITTEN_IN, true, false)
	assert_eq(text.visible_ratio, 1.0)
	assert_eq(DreadSounds.played, [&"goal"] as Array[StringName], "once")
	card.push(HudNotice.Kind.HINT, "F2_HINT_KEY_BACK")
	card.advance(HudNotice.OBJECTIVE_SECONDS, true, false)
	card.advance(HudNotice.FADE, true, false)
	card.advance(0.02, true, false)
	assert_eq(DreadSounds.played, [&"goal", &"hint"] as Array[StringName])


func test_a_card_that_is_put_away_falls_silent() -> void:
	var card: HudNotice = _card()
	var speaking: Callable = func() -> int:
		return card.get_children().filter(func(node: Node) -> bool: return node is AudioStreamPlayer and not node.is_queued_for_deletion()).size()
	card.push(HudNotice.Kind.HINT, "F2_HINT_KEY_BACK")
	card.advance(0.1, true, false)
	assert_eq(speaking.call(), 1)
	card.clear()
	assert_eq(speaking.call(), 0)
	# One that has ended by itself a while ago is nothing to cut.
	await wait_process_frames(2)
	DreadSounds.cut(card._voice)
	card.push(HudNotice.Kind.HINT, "F2_HINT_MAIN_GATE")
	card.advance(0.1, true, false)
	card.clear()
	assert_eq(speaking.call(), 0)


func test_where_only_speech_is_left_the_cards_wait() -> void:
	var hud: Hud = add_child_autofree(HUD.instantiate()) as Hud
	var notice: HudNotice = hud.get_node(^"%Notice") as HudNotice
	assert_true(hud._is_seen(notice))
	hud.only_speech(true)
	assert_false(hud._is_seen(notice))
	hud.only_speech(false)
	assert_true(hud._is_seen(notice))


func test_every_sound_of_the_dark_cards_has_its_files() -> void:
	for sound: StringName in DreadSounds.TAKES:
		for take: int in range(1, DreadSounds.TAKES[sound] + 1):
			assert_true(ResourceLoader.exists(DreadSounds.FOLDER % ("%s_%d" % [sound, take])), sound)
	assert_true(ResourceLoader.exists(DreadSounds.FOLDER % DreadSounds.UNDER))


func test_the_same_objective_is_not_shown_again_and_again() -> void:
	var card: HudNotice = _card()
	card.watch_objective("F2_OBJ_TRUCK")
	card.watch_objective("F2_OBJ_TRUCK")
	assert_eq(card.waiting.size(), 1, "no change, no card")
	card.advance(HudNotice.OBJECTIVE_SECONDS + 0.1, true, false)
	card.advance(1.0, true, false)
	# A checkpoint takes the team back a moment later: the same words are not shown again so soon.
	card.watch_objective("N2_OBJ_START")
	card.watch_objective("F2_OBJ_TRUCK")
	assert_false(card.push(HudNotice.Kind.OBJECTIVE, "F2_OBJ_TRUCK"))
	assert_true(card.push(HudNotice.Kind.HINT, "F2_HINT_TARP"))
	assert_false(card.push(HudNotice.Kind.HINT, "F2_HINT_TARP"), "a hint waits once")


func test_of_objectives_in_a_row_only_the_last_waits() -> void:
	var card: HudNotice = _card()
	card.push(HudNotice.Kind.HINT, "F2_HINT_JACK_DOWN")
	card.watch_objective("N2_OBJ_HIDE")
	card.watch_objective("F2_OBJ_TRUCK")
	card.watch_objective("N2_OBJ_START")
	assert_eq(card.waiting.map(func(entry: Dictionary) -> String: return entry["text"]), ["F2_HINT_JACK_DOWN", "N2_OBJ_START"])


func test_cards_wait_while_the_player_cannot_read_them() -> void:
	var card: HudNotice = _card()
	card.watch_objective("F2_OBJ_TRUCK")
	card.advance(30.0, false, false)
	assert_false(card.is_showing(), "a scene is on")
	assert_eq(card.waiting.size(), 1)
	card.advance(0.1, true, false)
	assert_true(card.is_showing())
	card.advance(30.0, false, false)
	assert_true(card.is_showing(), "its time does not run while it cannot be read")


func test_an_open_notebook_takes_the_objective_card_but_not_a_hint() -> void:
	var card: HudNotice = _card()
	card.watch_objective("F2_OBJ_TRUCK")
	card.push(HudNotice.Kind.HINT, "F2_HINT_JACK_DOWN")
	card.advance(0.1, true, true)
	assert_false(card.visible, "nothing under the open notebook")
	card.advance(0.1, true, false)
	assert_eq(card.current.get("text", ""), "F2_HINT_JACK_DOWN")
	assert_eq(card.current["kind"], HudNotice.Kind.HINT)
	card.advance(HudNotice.HINT_SECONDS - 1.0, true, false)
	assert_true(card.is_showing(), "a hint stays longer than an objective")


## The notebook lies over the same place: its text and the card's ran through each other.
func test_a_hint_makes_room_for_the_notebook_and_comes_back_for_the_rest_of_its_time() -> void:
	var card: HudNotice = _card()
	card.push(HudNotice.Kind.HINT, "F2_HINT_JACK_DOWN")
	card.advance(HudNotice.FADE, true, false)
	card.advance(3.0, true, false)
	assert_true(card.visible)
	card.advance(0.01, true, true)
	assert_false(card.visible, "in the very frame the book opens")
	card.advance(60.0, true, true)
	assert_false(card.visible)
	assert_true(card.is_showing(), "it has not been read yet")
	card.advance(HudNotice.FADE, true, false)
	assert_true(card.visible, "the book is shut")
	card.advance(HudNotice.HINT_SECONDS - 3.0 - HudNotice.FADE - 0.1, true, false)
	assert_true(card.is_showing(), "all the time it had left")
	card.advance(0.5, true, false)
	assert_false(card.is_showing(), "and no more than that")


func test_the_hud_shows_the_notebook_objective_and_the_host_hints() -> void:
	var book: Notebook = add_child_autofree(Notebook.new())
	var hud: Hud = add_child_autofree(HUD.instantiate())
	var card: HudNotice = hud.get_node(^"%Notice") as HudNotice
	book.set_objective("F2_OBJ_TRUCK")
	await wait_process_frames(2)
	assert_eq(card.waiting.size(), 1)
	book.give_hint("F2_HINT_JACK_DOWN")
	await wait_process_frames(2)
	assert_eq(card.waiting.map(func(entry: Dictionary) -> String: return entry["text"]), ["F2_OBJ_TRUCK", "F2_HINT_JACK_DOWN"])
	card.advance(0.1, true, false)
	Settings.choose_language("ru")
	assert_eq((card.get_child(1).get_child(1) as Label).text, "Почините пикап фермера")
	assert_string_contains((card.get_child(1).get_child(0) as Label).text, "Задание обновлено")


func test_the_card_is_clear_of_the_subtitles() -> void:
	var hud: Hud = add_child_autofree(HUD.instantiate())
	await wait_process_frames(1)
	var card: HudNotice = hud.get_node(^"%Notice") as HudNotice
	card.push(HudNotice.Kind.HINT, "F2_HINT_JACK_DOWN")
	card.advance(0.1, true, false)
	await wait_process_frames(2)
	var subtitle: Control = hud.get_node(^"%Subtitle") as Control
	var message: Control = hud.get_node(^"%Message") as Control
	assert_lt(card.get_global_rect().end.y, message.get_global_rect().position.y)
	assert_lt(card.get_global_rect().end.y, subtitle.get_global_rect().position.y)


func test_the_end_of_a_session_forgets_every_card() -> void:
	var hud: Hud = add_child_autofree(HUD.instantiate())
	await wait_process_frames(1)
	var card: HudNotice = hud.get_node(^"%Notice") as HudNotice
	card.watch_objective("F2_OBJ_TRUCK")
	card.advance(0.1, true, false)
	hud.show_notice("F2_HINT_GATE")
	hud.show_notice("N2_OBJ_START", false)
	assert_eq(card.waiting.size(), 2)
	hud.unbind()
	assert_false(card.is_showing())
	assert_eq(card.waiting.size(), 0, "no hint of the last game in the next")
	card.watch_objective("F2_OBJ_TRUCK")
	assert_eq(card.waiting.size(), 1, "a new game at once shows its first objective again")


func test_a_hint_names_the_key_it_is_bound_to() -> void:
	var card: HudNotice = _card()
	card.push(HudNotice.Kind.HINT, "F2_HINT_CRANK")
	card.advance(0.1, true, false)
	var text: String = (card.get_child(1).get_child(1) as Label).text
	assert_string_contains(text, "[%s]" % ControlBindings.label_of(&"interact"))
	assert_false(text.contains("{"))


func test_a_hint_comes_after_ten_minutes_on_one_step() -> void:
	var clock: StepHints = StepHints.new()
	assert_eq(StepHints.WAIT, 600.0)
	assert_false(clock.advance(StepHints.WAIT - 1.0, "jack"))
	assert_true(clock.advance(1.0, "jack"))
	assert_false(clock.advance(StepHints.AGAIN - 1.0, "jack"), "not again at once")
	assert_true(clock.advance(1.0, "jack"))
	assert_false(clock.advance(StepHints.WAIT - 1.0, "next"), "a new step starts the clock again")
	assert_false(clock.advance(StepHints.WAIT, ""), "nothing to hint at")
	assert_false(clock.advance(StepHints.WAIT - 1.0, "next"))
	assert_true(clock.advance(1.0, "next"))
	clock.reset()
	assert_false(clock.advance(StepHints.WAIT - 1.0, "next"))


func test_what_the_stuck_team_and_the_driver_are_told() -> void:
	var step: Dictionary = FarmsteadRules.Step
	assert_eq(FarmsteadRules.stuck_hint({}, true), "F2_HINT_TARP")
	assert_eq(FarmsteadRules.stuck_hint({step.JACK_UP: true}, false), "FEEL_HINT_NUTS")
	assert_eq(FarmsteadRules.stuck_hint({step.JACK_UP: true, step.NUTS: true}, false), "F2_HINT_WHEEL_ON")
	assert_eq(FarmsteadRules.stuck_hint({step.JACK_UP: true, step.NUTS: true, step.WHEEL_ON: true}, false), "F2_HINT_JACK_DOWN")
	assert_eq(FarmsteadRules.stuck_hint({}, false), "F2_HINT_FIND_FUEL")
	var all_in: Dictionary = {}
	for value: int in step.values():
		all_in[value] = true
	assert_eq(FarmsteadRules.stuck_hint(all_in, false), "F2_HINT_CRANK")
	all_in.erase(step.JACK_DOWN)
	assert_eq(FarmsteadRules.wont_start(all_in), "F2_WONT_JACK")
	all_in.erase(step.WHEEL_ON)
	assert_eq(FarmsteadRules.wont_start(all_in), "F2_WONT_WHEEL")
	for locale: String in ["en", "ru"]:
		Settings.choose_language(locale)
		for key: String in ["HUD_OBJ_UPDATED", "HUD_HINT", "F2_HINT_TARP", "FEEL_HINT_NUTS", "F2_HINT_WHEEL_ON", "F2_HINT_JACK_DOWN", "F2_HINT_FIND_WHEEL",
				"F2_HINT_FIND_BATTERY", "F2_HINT_FIND_BELT", "F2_HINT_FIND_KEYS", "F2_HINT_CRANK", "F2_HINT_GATE", "F2_WONT_JACK", "F2_WONT_WHEEL",
				"F2_WONT_BATTERY", "F2_WONT_BELT", "F2_WONT_KEYS"]:
			assert_ne(tr(key), key, "%s %s" % [locale, key])


## Whoever lay dead through the chase does not read "turn right" at the farm.
func test_the_next_chapter_forgets_the_hints_nobody_read_but_not_an_objective() -> void:
	var card: HudNotice = _card()
	card.push(HudNotice.Kind.HINT, "FR_HINT_TURN_RIGHT")
	card.push(HudNotice.Kind.OBJECTIVE, "N2_OBJ_START")
	card.advance(90.0, false, false)
	assert_eq(card.waiting.size(), 2, "both wait for as long as it takes")
	card.forget_hints()
	card.advance(0.1, true, false)
	assert_eq(str(card.current["text"]), "N2_OBJ_START")
	assert_true(card.waiting.is_empty())
	var shown: HudNotice = _card()
	shown.push(HudNotice.Kind.HINT, "FR_HINT_TURN_RIGHT")
	shown.advance(0.1, true, false)
	shown.forget_hints()
	assert_false(shown.is_showing(), "nor the rest of one he was reading when he died")
