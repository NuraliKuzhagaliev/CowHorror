extends N3TestBase
## The attack at the post, the run into the forest, the end of the chapter and a restore at cp3_3.


func _tv() -> TapeScreen:
	return _level.get_node(^"PoliceTV") as TapeScreen


func _officer(node_name: String) -> N3Officer:
	return _level.get_node(NodePath(node_name)) as N3Officer


## Plays the real story up to the walk-out (believe = a 220 clip shown, else 150 s of silence).
func _to_walk_out(believe: bool) -> void:
	_uaz().fuel.litres = 10.0
	_tick_story(1.0)
	_uaz().occupants[0] = _player.get_multiplayer_authority()
	_tick_story(0.5)
	await _teleport(N3Post.at(0.0, 2.0, 0.3))
	_tick_story(0.5)
	if believe:
		_tv().shown.emit([_tape.add_scripted_clip(Filmable.Category.ZORKA_ATTACK, 88, [] as Array[Image])] as Array[String])
	else:
		_tick_story(N3Rules.NO_SHOW_VERDICT + 1.0)
	_tick_story(N3Story.VERDICT_SECONDS + 0.5)


func _start_attack(uaz_near: bool = true) -> void:
	if uaz_near:
		_uaz().global_position = N3Rules.POST_CENTRE + Vector3(-20.0, 0.1, 18.0)
	for player: Player in _players:
		player.global_position = _level.niva.global_position + Vector3(-5.0, 0.0, 4.0)
		player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	_tick_story(0.2)


func test_the_attack_kills_both_officers_wrecks_both_cars_and_hurts_no_player_before_t27() -> void:
	await _start(2)
	await _to_walk_out(true)
	await _start_attack()
	assert_eq(_story().phase, N3Rules.Phase.ATTACK)
	assert_eq(Notebook.current.objective_key, "N3_OBJ_RUN")
	var hurt: bool = false
	var elapsed: float = 0.0
	while elapsed < N3Rules.ATTACK_SAFE_UNTIL - 0.5:
		_story().tick(0.1)
		elapsed += 0.1
		for player: Player in _players:
			hurt = hurt or player.is_dead
	assert_false(hurt, "nobody dies before t27")
	assert_false(_deaths.is_doomed)
	assert_true(_officer("Sadykov").is_alive == false, "Sadykov is gored at t8")
	assert_false(_officer("Bekov").is_alive, "Bekov is gored at t13")
	assert_true(_level.niva.is_wrecked, "the Niva is wrecked")
	assert_true(_uaz().is_wrecked, "the UAZ within 60 m is wrecked")
	assert_eq(_story().phase, N3Rules.Phase.ATTACK, "still the safe stretch")
	_story().tick(1.0)
	assert_eq(_story().phase, N3Rules.Phase.RUN)


func test_the_timeline_order_is_run_charge_wreck_shots_gore() -> void:
	await _start(1)
	await _to_walk_out(false)
	await _start_attack()
	var order: Array[String] = []
	_level.attack.officer_killed.connect(func(officer: N3Officer) -> void: order.append(officer.name))
	for step: int in 280:
		_story().tick(0.1)
	assert_eq(order, ["Sadykov", "Bekov"], "Sadykov first, then Bekov")
	var shots: int = 0
	for noise: Dictionary in _noises:
		if noise["kind"] == NoiseSystem.Kind.ENGINE and is_equal_approx(float(noise["radius"]), N3Rules.PISTOL_NOISE):
			shots += 1
	assert_eq(shots, 5, "Sadykov fires three times (t5), Bekov twice (t11)")


func test_the_cow_is_driven_by_the_scripted_charge_and_given_back_at_t27() -> void:
	await _start(1)
	await _to_walk_out(false)
	await _start_attack()
	assert_false(_level.zorka.is_scripted(), "no order before the first charge at t3")
	for step: int in 35:
		_story().tick(0.1)
	assert_true(_level.zorka.is_scripted(), "the charge at t3 is a scripted move of work package D")
	for step: int in 250:
		_story().tick(0.1)
	assert_false(_level.zorka.is_scripted(), "release_script at t27")


func test_the_real_cow_physics_runs_her_towards_the_cars_and_nobody_dies() -> void:
	await _start(1)
	await _to_walk_out(false)
	_level.zorka.set_physics_process(true)
	await _start_attack()
	var start_at: Vector3 = _level.zorka.global_position
	var step: float = 1.0 / float(TICKS)
	for tick: int in int(3.2 * float(TICKS)):
		_story().tick(step)
		await get_tree().physics_frame
	var after_windup: Vector3 = _level.zorka.global_position
	for tick: int in int(1.2 * float(TICKS)):
		_story().tick(step)
		await get_tree().physics_frame
	assert_gt(_level.zorka.global_position.distance_to(after_windup), 4.0, "she runs after the 0.8 s bellow")
	assert_lt(_level.zorka.global_position.distance_to(_uaz().global_position), start_at.distance_to(_uaz().global_position), "towards the UAZ")
	assert_false(_player.is_dead)


func test_a_uaz_far_from_the_post_is_not_hit() -> void:
	await _start(1)
	await _to_walk_out(false)
	await _start_attack(false)
	for step: int in 100:
		_story().tick(0.1)
	assert_false(_uaz().is_wrecked, "out of her reach")
	assert_true(_level.niva.is_wrecked)


func test_the_filmables_of_the_attack_are_live_only_while_it_runs() -> void:
	await _start(1)
	await _to_walk_out(false)
	var strike: Filmable = _level.zorka.get_node(^"FilmableAttack") as Filmable
	var plain: Filmable = _level.zorka.get_node(^"FilmableCow") as Filmable
	assert_false(strike.active)
	await _start_attack()
	assert_true(strike.active, "ZORKA_ATTACK while the attack runs")
	assert_false(plain.active)
	assert_true(strike.in_action(), "action marked for the 1.3 bonus")
	for step: int in 90:
		_story().tick(0.1)
	var wreck: Filmable = _level.niva.get_node(^"WreckFilmable") as Filmable
	assert_true(wreck.active, "the wreck can be filmed")
	assert_true(_officer("Sadykov").filmable.active, "and so can the body")
	for step: int in 200:
		_story().tick(0.1)
	assert_false(strike.active)
	assert_true(plain.active)


func test_after_t27_the_cow_is_free_and_the_director_is_back() -> void:
	await _start(1)
	await _to_walk_out(false)
	await _start_attack()
	assert_true(_director.scripted)
	for step: int in 280:
		_story().tick(0.1)
	assert_false(_director.scripted)
	assert_eq(_story().phase, N3Rules.Phase.RUN)


func test_the_run_into_the_forest_ends_the_chapter_and_writes_the_kit_flags() -> void:
	await _start(1)
	await _to_walk_out(true)
	await _start_attack()
	for step: int in 280:
		_story().tick(0.1)
	watch_signals(_chapters)
	await _teleport(N3Rules.TRAILHEAD_AT + Vector3(0.0, 0.5, 0.0))
	_story().tick(0.1)
	assert_signal_emitted(_chapters, "level_requested", "everyone is in the trail head zone")
	assert_signal_emitted_with_parameters(_chapters, "level_requested", [Chapters.level_index(4)])
	assert_true(_chapters.flag(&"police_believed", false))
	assert_eq(_chapters.flag(&"shells", -1), 8, "the 4 shells of the police plus the 4 the team brings from the farm (start kit)")
	assert_eq(_chapters.flag(&"flares", -1), 2)


func test_a_sceptical_run_gives_no_police_shells_and_no_flares() -> void:
	await _start(1)
	await _to_walk_out(false)
	await _start_attack()
	for step: int in 280:
		_story().tick(0.1)
	await _teleport(N3Rules.TRAILHEAD_AT + Vector3(0.0, 0.5, 0.0))
	_story().tick(0.1)
	assert_false(_chapters.flag(&"police_believed", true))
	assert_eq(_chapters.flag(&"shells", -1), 4, "only the 4 the team brought from the farm")
	assert_eq(_chapters.flag(&"flares", -1), 0)


func test_the_end_waits_12_seconds_for_a_player_who_stays_behind() -> void:
	await _start(2)
	await _to_walk_out(false)
	await _start_attack()
	for step: int in 280:
		_story().tick(0.1)
	watch_signals(_chapters)
	_players[1].global_position = N3Rules.TRAILHEAD_AT + Vector3(0.0, 0.5, 0.0)
	for step: int in 100:
		_story().tick(0.1)
	assert_signal_not_emitted(_chapters, "level_requested")
	for step: int in 30:
		_story().tick(0.1)
	assert_signal_emitted(_chapters, "level_requested")


func test_a_restore_at_cp3_3_replays_the_walk_out_not_the_talk() -> void:
	await _start(1)
	await _to_walk_out(true)
	var save: Dictionary = _checkpoints.last.duplicate(true)
	assert_eq(save["checkpoint_id"], "cp3_3")
	await _start_attack()
	for step: int in 150:
		_story().tick(0.1)
	assert_false(_officer("Sadykov").is_alive)
	_level.queue_free()
	await get_tree().physics_frame
	var fresh: Node3D = add_child_autofree(LEVEL.instantiate())
	fresh.story.set_physics_process(false)
	fresh.zorka.set_physics_process(false)
	_level = fresh
	await _sim_seconds(0.3)
	_checkpoints.restore(fresh, save, false)
	await _sim_seconds(0.2)
	assert_eq(fresh.story.phase, N3Rules.Phase.WALK_OUT)
	assert_eq(fresh.story.verdict, N3Rules.Verdict.BELIEVE, "the verdict is kept, not repeated")
	assert_true((fresh.get_node(^"Sadykov") as N3Officer).is_alive)
	assert_false((fresh.get_node(^"RewardPistol") as WorldItem).dormant, "the gifts are still on the desk")
	assert_false(fresh.niva.is_wrecked, "a new world: the cars are whole again")
	var before: int = (_story().narrator.heard.filter(func(key: String) -> bool: return key == "N3_BEK_001")).size()
	for step: int in 300:
		fresh.story.tick(0.1)
	assert_eq(fresh.story.narrator.heard.filter(func(key: String) -> bool: return key == "N3_BEK_001").size(), before, "the talk is not replayed")
