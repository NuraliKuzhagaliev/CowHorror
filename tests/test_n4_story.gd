extends GutTest
## The beat machine of chapter 4 on the real level: CCTV, the worker, the radio, the power cut, the transmission, the panels
## (by the contract signals of WP-D, played by the harness's PanelSim), the tower light, the military call and both endings.

var _h: N4Harness


func before_each() -> void:
	_h = add_child_autofree(N4Harness.new())


func after_each() -> void:
	_h.finish()


func _heard(key: String) -> bool:
	return _h.story.narrator.heard.has(key) or _h.story.narrator.heard.has(key + "_S") or _h.story.narrator.heard.has(key + "_G")


func test_trail_then_arrive_within_30_m_of_the_tower() -> void:
	await _h.start()
	assert_eq(_h.story.phase, N4Story.Phase.TRAIL)
	assert_eq(_h.book.objective_key, "N4_OBJ_TRAIL")
	await _h.teleport_all(Vector3(0.0, 0.5, -100.0))
	await _h.seconds(0.3)
	assert_eq(_h.story.phase, N4Story.Phase.TRAIL, "100 m from the tower is still the trail")
	await _h.teleport_all(Vector3(0.0, 0.5, -235.0))
	await _h.until(func() -> bool: return _h.story.phase == N4Story.Phase.ARRIVE, 2.0)
	assert_eq(_h.story.phase, N4Story.Phase.ARRIVE)
	assert_eq(_h.book.objective_key, "N4_OBJ_TOWER")


func test_cctv_timeline_silhouette_then_stepanych_at_the_door() -> void:
	await _h.start()
	await _h.teleport_all(Vector3(0.0, 0.5, -235.0))
	await _h.until(func() -> bool: return _h.story.phase == N4Story.Phase.ARRIVE, 2.0)
	await _h.teleport_all(Vector3(-1.0, 0.5, -262.0))
	await _h.until(func() -> bool: return _h.story.phase == N4Story.Phase.CCTV, 2.0)
	assert_true((_h.level.get_node(^"Checkpoint1") as GatedCheckpoint).armed, "cp4_1 is armed at CCTV")
	assert_false(_h.station.silhouette.visible)
	assert_false(_h.level.worker.visible, "nobody here at first")
	await _h.seconds(N4Rules.CCTV_SILHOUETTE + 0.5)
	assert_true(_h.station.silhouette.visible, "a black silhouette fills the monitor")
	await _h.seconds(N4Rules.CCTV_DOOR - N4Rules.CCTV_SILHOUETTE + 0.3)
	assert_false(_h.station.silhouette.visible)
	assert_true(_h.level.worker.visible, "the door opens: Stepanych")
	assert_true(_h.station.door.is_open)
	await _h.seconds(1.0)
	assert_true(_heard("N4_STE_001"))
	await _h.until(func() -> bool: return _h.story.phase == N4Story.Phase.WORKER, 6.0)
	assert_eq(_h.story.phase, N4Story.Phase.WORKER)
	assert_eq(_h.book.objective_key, "N4_OBJ_RADIO")
	await _h.seconds(N4Rules.WORKER_TEA)
	assert_true(_heard("N4_GRP_002"))
	assert_true(_heard("N4_STE_003"))
	assert_true(_heard("N4_STE_004"))


func test_stepanych_tries_the_radio_himself_after_60_s() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.WORKER)
	await _h.seconds(N4Rules.RADIO_NUDGE_SECONDS + 1.0)
	assert_eq(_h.story.phase, N4Story.Phase.RADIO_TRY)
	assert_true(_heard("N4_STE_005"))


func test_a_player_using_the_radio_gets_static_and_the_power_goes_20_s_later() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.WORKER)
	_h.station.radio_used.emit(_h.players[0])
	assert_eq(_h.story.phase, N4Story.Phase.RADIO_TRY)
	await _h.seconds(N4Rules.POWER_CUT_DELAY - 2.0)
	assert_eq(_h.station.power.state, TowerPower.State.ON)
	await _h.seconds(3.0)
	assert_eq(_h.station.power.state, TowerPower.State.CUT)
	for lamp: OmniLight3D in _h.station.cabin_lamps:
		assert_false(lamp.visible, "every lamp is dark")
	for flood: SpotLight3D in _h.station.floods:
		assert_false(flood.visible)
	assert_false(_h.station.zone.active, "the cow may enter the clearing")
	assert_true(_heard("N4_STE_010"))
	assert_true(_h.level.worker.is_moving, "he walks out along spoke A")
	assert_eq(_h.book.objective_key, "N4_OBJ_WAIT")


func test_the_dark_radio_pc_and_monitor_are_dead() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.PANELS)
	_h.messages.clear()
	_h.station.radio_used.emit(_h.players[0])
	_h.station.monitor_used.emit(_h.players[0])
	await _h.seconds(0.1)
	assert_eq(_h.messages.filter(func(m: String) -> bool: return m.begins_with("N4_")), ["N4_MSG_DEAD", "N4_MSG_DEAD"])
	assert_eq(_h.station.pc.process_mode, Node.PROCESS_MODE_DISABLED)


func test_transmission_after_50_s_brings_the_body_and_the_cow() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.WORKER)
	_h.station.radio_used.emit(_h.players[0])
	await _h.until(func() -> bool: return _h.story.phase == N4Story.Phase.WAIT, 40.0)
	assert_false(_h.story.zorka_active)
	await _h.seconds(N4Rules.WAIT_SECONDS - 5.0)
	assert_eq(_h.story.phase, N4Story.Phase.WAIT, "50 s after the cut, not before")
	await _h.until(func() -> bool: return _h.story.phase == N4Story.Phase.PANELS, 10.0)
	assert_eq(_h.story.phase, N4Story.Phase.PANELS)
	assert_eq(_h.story.transmitted[0], [2, "N4_STE_RADIO"], "the dock handset left on channel 2 plays his last words")
	assert_true(_h.level.body.visible)
	assert_false(_h.level.worker.visible)
	assert_true(_h.story.zorka_active)
	assert_true(_h.level.zorka.visible)
	assert_eq(_h.book.objective_key, "N4_OBJ_PANELS")


func test_walking_far_from_the_tower_ends_the_wait_at_once() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.WORKER)
	_h.station.radio_used.emit(_h.players[0])
	await _h.until(func() -> bool: return _h.story.phase == N4Story.Phase.WAIT, 40.0)
	await _h.teleport_all(N4Rules.TOWER + Vector3(0.0, 0.5, 45.0))
	await _h.seconds(0.3)
	assert_eq(_h.story.phase, N4Story.Phase.PANELS)


func test_the_body_is_found_within_8_m_and_the_diagram_turns_the_objective() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.PANELS)
	await _h.teleport_all(_h.level.body.global_position + Vector3(0.0, 0.5, 7.0))
	await _h.seconds(0.3)
	assert_true(_h.story.body_found)
	assert_true(_heard("N4_GRP_020"))
	_h.book.read_note(_h.players[0], "N4_NOTE_LINE_TITLE", "N4_DOC_LINE", {})
	await _h.seconds(0.2)
	assert_eq(_h.book.objective_key, "N4_OBJ_SYNC")


func test_three_throws_inside_two_seconds_restore_the_power_for_good() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.PANELS)
	_h.throw(0)
	await _h.seconds(0.9)
	_h.throw(1)
	await _h.seconds(0.9)
	_h.throw(2)
	await _h.seconds(0.3)
	assert_eq(_h.story.phase, N4Story.Phase.POWER_ON)
	assert_eq(_h.station.power.state, TowerPower.State.RESTORED)
	assert_true(_h.station.zone.active, "POWER_ON makes the zone active")
	for flood: SpotLight3D in _h.station.floods:
		assert_true(flood.visible)
	assert_true(_h.station.pool.is_lit())
	assert_true(LightFearZone.blocks(get_tree(), N4Rules.TOWER + Vector3(20.0, 0.0, 0.0)))
	assert_false(LightFearZone.blocks(get_tree(), N4Rules.TOWER + Vector3(30.0, 0.0, 0.0)))
	assert_eq(LightFearZone.project(get_tree(), N4Rules.TOWER + Vector3(10.0, 0.0, 0.0)).x, N4Rules.TOWER.x + 28.0, "goals are moved to 28 m")
	assert_true(_heard("N4_BARK_POWER"))
	assert_eq(_h.book.objective_key, "N4_OBJ_RETURN")
	assert_true((_h.level.get_node(^"Checkpoint2") as GatedCheckpoint).armed, "cp4_2 is armed")
	_h.station.power.cut()
	assert_eq(_h.station.power.state, TowerPower.State.RESTORED, "it never fails again")


func test_a_throw_2_1_s_late_trips_and_a_retry_after_the_reset_works() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.PANELS)
	_h.throw(0)
	_h.throw(1)
	await _h.seconds(2.1)
	_h.throw(2)
	assert_eq(_h.trips, 1)
	assert_eq(_h.story.phase, N4Story.Phase.PANELS, "a trip is not the end")
	assert_eq(_h.station.power.state, TowerPower.State.CUT)
	for panel: FusePanel in _h.level.forest.panels:
		assert_false(panel.is_on)
	await _h.seconds(LineSync.RESET_SECONDS + 0.5)
	for index: int in 3:
		_h.throw(index)
	await _h.seconds(0.2)
	assert_eq(_h.story.phase, N4Story.Phase.POWER_ON)


func test_the_sync_hints_come_at_180_360_and_600_s() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.PANELS)
	await _h.seconds(N4Rules.SYNC_HINT_SECONDS[0] + 1.0)
	assert_true(_heard("N4_HINT_SYNC_1"))
	assert_false(_h.book.has_note("N4_HINT_SYNC_2"))
	await _h.seconds(N4Rules.SYNC_HINT_SECONDS[1] - N4Rules.SYNC_HINT_SECONDS[0])
	assert_true(_h.book.has_note("N4_HINT_SYNC_2"))
	await _h.seconds(N4Rules.SYNC_HINT_SECONDS[2] - N4Rules.SYNC_HINT_SECONDS[1])
	assert_true(_h.book.has_note("N4_HINT_SYNC_3"))
	assert_has(_h.story.transmitted, [2, "N4_HINT_COUNTDOWN"])


func test_the_coffee_gives_stamina_once_per_character() -> void:
	await _h.start()
	_h.messages.clear()
	_h.station.coffee_used.emit(_h.players[0])
	_h.station.coffee_used.emit(_h.players[0])
	await _h.seconds(0.2)
	assert_eq(_h.messages.count("N4_MSG_COFFEE"), 1)


func test_the_military_call_then_a_convincing_upload_ends_with_signal() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.MILITARY)
	assert_eq(_h.story.phase, N4Story.Phase.MILITARY)
	await _h.seconds(15.0)
	assert_eq(_h.story.rings, [N4Rules.EDGE_RING], "the cow walks the light's edge from the call on")
	assert_true(_heard("N4_KOR_001"))
	assert_true(_heard("N4_GRP_030"))
	assert_true(_heard("N4_KOR_002"))
	assert_eq(_h.book.objective_key, "N4_OBJ_UPLOAD")
	assert_true(_h.station.upload_open)
	assert_eq(_h.station.pc.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_eq(await _h.upload([[Filmable.Category.ZORKA, 80]] as Array[Array]), "")
	assert_true(await _h.finish_upload())
	assert_true(_heard("N4_KOR_010"))
	assert_true(_h.chapters.flag(&"military_convinced"))
	await _h.until(func() -> bool: return _h.chapters.ending != &"", 10.0)
	assert_eq(_h.chapters.ending, Chapters.ENDING_SIGNAL)
	assert_eq(_h.story.phase, N4Story.Phase.DONE)


func test_a_weak_upload_asks_for_a_clear_shot_and_the_zoom_hint_follows() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.MILITARY)
	await _h.seconds(N4Rules.CCTV_WHIRR + 5.0)
	assert_eq(await _h.upload([[Filmable.Category.ARMAN_TAPE, 35]] as Array[Array]), "")
	assert_true(await _h.finish_upload())
	assert_true(_heard("N4_KOR_020"))
	assert_eq(_h.story.phase, N4Story.Phase.FILM_MORE)
	assert_eq(_h.book.objective_key, "N4_OBJ_FILM")
	assert_eq(_h.chapters.ending, &"")
	await _h.seconds(N4Rules.ZOOM_HINT_SECONDS + 1.0)
	assert_true(_heard("N4_HINT_ZOOM"))
	assert_eq(await _h.upload([[Filmable.Category.ZORKA, 80]] as Array[Array]), "")
	assert_true(await _h.finish_upload())
	await _h.until(func() -> bool: return _h.chapters.ending != &"", 10.0)
	assert_eq(_h.chapters.ending, Chapters.ENDING_SIGNAL)


func test_solo_death_in_the_forest_is_permanent_and_wipes_to_static() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.WORKER)
	_h.deaths.kill(_h.players[0].get_multiplayer_authority())
	await _h.seconds(0.2)
	assert_eq(_h.story.phase, N4Story.Phase.WIPE)
	assert_false(_h.deaths.is_doomed, "no doom in the forest")
	await _h.until(func() -> bool: return _h.chapters.ending != &"", 10.0)
	assert_eq(_h.chapters.ending, Chapters.ENDING_STATIC)
	assert_false(_h.chapters.flag(&"military_convinced", false))


func test_three_of_four_dead_means_no_doom_no_wipe_and_the_story_goes_on() -> void:
	await _h.start(4)
	await _h.play_to(N4Story.Phase.PANELS)
	for index: int in 3:
		_h.deaths.kill(_h.players[index].get_multiplayer_authority())
	await _h.seconds(0.3)
	assert_false(_h.deaths.is_doomed)
	assert_eq(_h.story.phase, N4Story.Phase.PANELS)
	assert_eq(_h.deaths.dead_count(), 3)
	assert_eq((_h.chapters.flag(&"dead_chars", []) as Array).size(), 3)
	_h.deaths.on_checkpoint(Vector3(0.0, 0.5, -250.0))
	assert_eq(_h.deaths.dead_count(), 3, "a checkpoint revives nobody")
	_h.deaths.kill(_h.players[3].get_multiplayer_authority())
	await _h.seconds(0.3)
	assert_eq(_h.story.phase, N4Story.Phase.WIPE)
	await _h.until(func() -> bool: return _h.chapters.ending != &"", 10.0)
	assert_eq(_h.chapters.ending, Chapters.ENDING_STATIC)


func test_the_dead_cannot_use_the_radio() -> void:
	await _h.start(2)
	await _h.play_to(N4Story.Phase.WORKER)
	_h.deaths.kill(_h.players[1].get_multiplayer_authority())
	await _h.seconds(0.2)
	_h.station.radio_used.emit(_h.players[1])
	assert_eq(_h.story.phase, N4Story.Phase.WORKER)


func test_a_restore_puts_the_story_back_at_the_agreed_phases() -> void:
	assert_eq(N4Story.restart_phase(N4Story.Phase.TRAIL), N4Story.Phase.TRAIL)
	assert_eq(N4Story.restart_phase(N4Story.Phase.ARRIVE), N4Story.Phase.TRAIL)
	assert_eq(N4Story.restart_phase(N4Story.Phase.CCTV), N4Story.Phase.WORKER)
	assert_eq(N4Story.restart_phase(N4Story.Phase.RADIO_TRY), N4Story.Phase.WORKER)
	assert_eq(N4Story.restart_phase(N4Story.Phase.POWER_CUT), N4Story.Phase.PANELS)
	assert_eq(N4Story.restart_phase(N4Story.Phase.WAIT), N4Story.Phase.PANELS)
	assert_eq(N4Story.restart_phase(N4Story.Phase.PANELS), N4Story.Phase.PANELS)
	assert_eq(N4Story.restart_phase(N4Story.Phase.POWER_ON), N4Story.Phase.POWER_ON)
	assert_eq(N4Story.restart_phase(N4Story.Phase.FILM_MORE), N4Story.Phase.POWER_ON)


func test_restore_at_panels_has_the_power_cut_the_body_placed_and_the_cow_in() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.PANELS)
	var saved: Dictionary = _h.story.get_state()
	var fresh: N4Harness = add_child_autofree(N4Harness.new())
	await fresh.start()
	fresh.story.set_state(saved)
	await fresh.seconds(0.3)
	assert_eq(fresh.story.phase, N4Story.Phase.PANELS)
	assert_eq(fresh.station.power.state, TowerPower.State.CUT)
	assert_true(fresh.level.body.visible)
	assert_false(fresh.level.worker.visible)
	assert_true(fresh.story.zorka_active)
	assert_true(fresh.story.transmission_heard)
	assert_eq(fresh.story.transmitted.size(), 0, "the transmission is not repeated")
	fresh.finish()


func test_restore_at_power_on_has_the_light_back() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.POWER_ON)
	var saved: Dictionary = _h.story.get_state()
	var fresh: N4Harness = add_child_autofree(N4Harness.new())
	await fresh.start()
	fresh.story.set_state(saved)
	await fresh.seconds(0.3)
	assert_eq(fresh.story.phase, N4Story.Phase.POWER_ON)
	assert_eq(fresh.station.power.state, TowerPower.State.RESTORED)
	assert_true(fresh.station.zone.active)
	fresh.finish()


func test_a_bad_save_changes_nothing_dangerous() -> void:
	await _h.start()
	_h.story.set_state({"phase": "banana", "coffee": "x", "zorka_at": 5})
	assert_eq(_h.story.phase, N4Story.Phase.TRAIL)
	_h.story.set_state({"phase": 999, "coffee": [1, "a", 2.0]})
	assert_eq(_h.story.phase, N4Story.Phase.POWER_ON)
