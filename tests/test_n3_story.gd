extends N3TestBase
## The beat machine of chapter 3 through the real level: arrive, search, refuel, drive, post, verdict, walk-out, attack, end.


func _tv() -> TapeScreen:
	return _level.get_node(^"PoliceTV") as TapeScreen


func _post_zone_spot() -> Vector3:
	return N3Post.at(0.0, 2.0, 0.3)


## Fills the tank the quick way (the fuel tests cover the routes) and plays on until the story reaches `phase`.
func _to_refuel() -> void:
	_uaz().fuel.litres = 10.0
	_tick_story(1.0)


func _to_drive() -> void:
	_to_refuel()
	_uaz().occupants[0] = _player.get_multiplayer_authority()
	_tick_story(0.5)


func _to_post() -> void:
	_to_drive()
	await _teleport(_post_zone_spot())
	_tick_story(0.5)


func _clip(category: int, quality: int) -> String:
	return _tape.add_scripted_clip(category, quality, [] as Array[Image])


func _show(uids: Array[String]) -> void:
	_tv().shown.emit(uids)


func _to_walk_out(believe: bool) -> void:
	await _to_post()
	if believe:
		var uid: String = _clip(Filmable.Category.ZORKA_ATTACK, 88)
		_show([uid] as Array[String])
	else:
		_tick_story(N3Rules.NO_SHOW_VERDICT + 1.0)
	_tick_story(N3Story.VERDICT_SECONDS + 0.5)


func _near_niva() -> void:
	await _teleport(_level.niva.global_position + Vector3(-5.0, 0.0, 4.0))


# ---- the start ----------------------------------------------------------------------------------

func test_the_chapter_starts_at_the_car_with_a_checkpoint_and_the_fuel_objective() -> void:
	await _start(1)
	await _sim_seconds(0.5)
	assert_eq(_story().phase, N3Rules.Phase.ARRIVE)
	assert_eq(_checkpoints.last.get("checkpoint_id"), "cp3_0")
	_tick_story(0.2)
	assert_eq(Notebook.current.objective_key, "N3_OBJ_FUEL")


func test_the_cow_is_out_of_sight_for_45_seconds_then_the_bell_rings_in_the_village() -> void:
	await _start(1)
	_tick_story(1.0)
	assert_eq(_level.zorka.state, Zorka.State.BACKSTAGE, "away for the first 45 s")
	assert_true(_story().narrator.heard.has("N3_GRP_001_S"), "the first line is said")
	_tick_story(N3Rules.ARRIVE_SECONDS)
	assert_eq(_story().phase, N3Rules.Phase.VILLAGE)
	assert_true(_story().narrator.heard.has("N3_GRP_002_S"), "That bell... she's here")


func test_searching_starts_when_a_fuel_item_is_picked_up() -> void:
	await _start(1)
	_tick_story(N3Rules.ARRIVE_SECONDS + 1.0)
	assert_eq(_story().phase, N3Rules.Phase.VILLAGE)
	_give("Hose")
	_tick_story(0.5)
	assert_eq(_story().phase, N3Rules.Phase.SEARCH)


func test_the_hint_ladder_speaks_writes_and_nudges() -> void:
	await _start(1)
	_tick_story(N3Rules.ARRIVE_SECONDS + 1.0)
	watch_signals(DialogueDirector.current)
	_tick_story(N3Rules.HINT_DELAYS[0] + 1.0)
	assert_signal_emitted(DialogueDirector.current, "line_played", "rung 1 is a spoken line")
	assert_false(Notebook.current.has_note("N3_HINT_FUEL_2"))
	_tick_story(N3Rules.HINT_DELAYS[1] - N3Rules.HINT_DELAYS[0])
	assert_true(Notebook.current.has_note("N3_HINT_FUEL_2"), "rung 2 is a notebook page about the Moskvich")
	_tick_story(N3Rules.HINT_DELAYS[2] - N3Rules.HINT_DELAYS[1])
	assert_eq(_story()._rung, 3)


# ---- refuel, drive, the post ------------------------------------------------------------------------

func test_six_litres_save_a_checkpoint_at_the_car_and_point_to_the_post() -> void:
	await _start(1)
	_uaz().fuel.litres = 5.9
	_tick_story(1.0)
	assert_eq(_story().phase, N3Rules.Phase.ARRIVE, "5.9 L is not enough")
	_uaz().fuel.litres = 6.0
	_tick_story(0.5)
	assert_eq(_story().phase, N3Rules.Phase.REFUEL)
	assert_eq(_checkpoints.last.get("checkpoint_id"), "cp3_1")
	assert_eq(Notebook.current.objective_key, "N3_OBJ_POST")
	var spawn: Vector3 = CheckpointService.spawn_of(_checkpoints.last)
	assert_lt(spawn.distance_to(_uaz().global_position), 4.5, "the checkpoint is beside the car")


func test_starting_the_engine_makes_noise_and_sets_the_drive_phase() -> void:
	await _start(1)
	await _to_drive()
	assert_eq(_story().phase, N3Rules.Phase.DRIVE)
	var heard: bool = false
	for noise: Dictionary in _noises:
		if noise["kind"] == NoiseSystem.Kind.ENGINE and float(noise["radius"]) >= 20.0:
			heard = true
	assert_true(heard, "a crank is heard 20 m around")


func test_entering_the_post_sends_the_cow_backstage_and_saves_cp3_2() -> void:
	await _start(1)
	await _to_post()
	assert_eq(_story().phase, N3Rules.Phase.POST)
	assert_eq(_checkpoints.last.get("checkpoint_id"), "cp3_2")
	assert_eq(Notebook.current.objective_key, "N3_OBJ_SHOW")
	assert_true(_director.scripted, "the Director leaves her alone")
	_level.zorka.set_physics_process(true)
	await _sim_seconds(0.2)
	_level.zorka.set_physics_process(false)
	assert_eq(_level.zorka.state, Zorka.State.BACKSTAGE, "held out of sight")


func test_the_talk_plays_in_order_and_asks_to_see_the_tape() -> void:
	await _start(1)
	await _to_post()
	_tick_story(26.0)
	var heard: Array[String] = _story().narrator.heard
	for key: String in ["N3_BEK_001", "N3_GRP_010_S", "N3_BEK_003", "N3_SAD_004", "N3_BEK_005"]:
		assert_true(heard.has(key), key)
	assert_lt(heard.find("N3_BEK_001"), heard.find("N3_BEK_005"))


func test_nothing_shown_in_150_seconds_is_sceptical_whatever_the_score() -> void:
	await _start(1)
	await _to_post()
	_clip(Filmable.Category.ZORKA_ATTACK, 100)
	_tick_story(N3Rules.NO_SHOW_HINT + 1.0)
	assert_true(_story().narrator.heard.has("N3_BEK_006"), "Well? Nothing to show?")
	assert_eq(_story().phase, N3Rules.Phase.POST)
	_tick_story(N3Rules.NO_SHOW_VERDICT - N3Rules.NO_SHOW_HINT)
	assert_eq(_story().verdict, N3Rules.Verdict.SCEPTICAL)
	assert_eq(_story().phase, N3Rules.Phase.VERDICT)
	assert_false(_chapters.flag(&"police_believed", true))


func test_a_showing_of_220_is_believed_and_the_gifts_appear_on_the_desk() -> void:
	await _start(1)
	await _to_post()
	var shell: WorldItem = _item("RewardShell0")
	assert_true(shell.dormant, "nothing on the desk before the verdict")
	var uid: String = _clip(Filmable.Category.ZORKA_ATTACK, 88)
	assert_eq(_tape.score([uid] as Array[String]), 220)
	_show([uid] as Array[String])
	assert_eq(_story().verdict, N3Rules.Verdict.BELIEVE)
	assert_true(_story().narrator.heard.has("N3_BEK_010"))
	for item_name: StringName in N3Post.REWARD_NAMES:
		assert_false(_item(String(item_name)).dormant, String(item_name))
	assert_true(_chapters.flag(&"police_believed", false))
	assert_eq(_chapters.flag(&"flares", 0), 2)


func test_a_showing_of_219_or_less_is_sceptical_and_gives_nothing() -> void:
	await _start(1)
	await _to_post()
	var uid: String = _clip(Filmable.Category.ZORKA_ATTACK, 87)
	assert_lt(_tape.score([uid] as Array[String]), 220)
	_show([uid] as Array[String])
	assert_eq(_story().verdict, N3Rules.Verdict.SCEPTICAL)
	assert_true(_story().narrator.heard.has("N3_BEK_020"))
	assert_true(_item("RewardPistol").dormant, "no flare pistol for the sceptical")
	assert_true(_item("RewardShell3").dormant)
	assert_false(_chapters.flag(&"police_believed", true))
	assert_eq(_chapters.flag(&"flares", -1), 0)


func test_the_arman_tape_alone_never_convinces() -> void:
	await _start(1)
	await _to_post()
	var uid: String = _clip(Filmable.Category.ARMAN_TAPE, 35)
	_show([uid] as Array[String])
	assert_eq(_story().verdict, N3Rules.Verdict.SCEPTICAL)


func test_a_second_showing_after_the_verdict_changes_nothing() -> void:
	await _start(1)
	await _to_post()
	_show([_clip(Filmable.Category.ZORKA_ATTACK, 50)] as Array[String])
	assert_eq(_story().verdict, N3Rules.Verdict.SCEPTICAL)
	_show([_clip(Filmable.Category.ZORKA_ATTACK, 100)] as Array[String])
	assert_eq(_story().verdict, N3Rules.Verdict.SCEPTICAL, "the verdict stands")


func test_both_verdicts_lead_to_the_walk_out_and_the_checkpoint_cp3_3() -> void:
	for believe: bool in [true, false]:
		await _start(1)
		await _to_walk_out(believe)
		assert_eq(_story().phase, N3Rules.Phase.WALK_OUT, "believe %s" % believe)
		assert_eq(_checkpoints.last.get("checkpoint_id"), "cp3_3")
		assert_eq(Notebook.current.objective_key, "N3_OBJ_FOLLOW")
		assert_true(_story().narrator.heard.has("N3_BEK_030"))
		_level.queue_free()
		await get_tree().physics_frame
		# The next round builds a whole new world; this one's players and directors go too.
		for node: Node in get_children():
			if node is Player or node is NoiseSystem or node is DeathDirector or node is Notebook or node is DialogueDirector or node is MonsterDirector or node is CheckpointService or node is ChapterDirector or node is TapeLog:
				node.free()
		_players.clear()
		await get_tree().physics_frame


func test_the_officers_walk_to_the_niva_at_walking_pace() -> void:
	await _start(1)
	await _to_walk_out(false)
	var bekov: N3Officer = _level.get_node(^"Bekov") as N3Officer
	var start: Vector3 = bekov.global_position
	for step: int in 20:
		bekov.advance(0.1)
	var moved: float = bekov.global_position.distance_to(start)
	assert_between(moved, 2.0, 3.6, "about 1.4 m/s for 2 s")
