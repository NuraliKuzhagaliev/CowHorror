extends Ch3TestBase
## A scripted solo playthrough of chapter 3 through the real code paths (no mocks of the chapter's own
## rules): the road and the phone gate, the encounter, the whole bike chase on the rubber band, the
## crash into the canal, the lesson under the bridge, the field, the yard, the fence, the run, the doors
## and the end of the chapter. Long: the clock runs faster (see Ch3TestBase).


# ---- the road ---------------------------------------------------------------------------------------

func test_the_team_is_seated_on_its_bikes_and_the_start_is_a_checkpoint() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	assert_eq(_bike().occupants, [1] as Array[int])
	assert_eq(_player.vehicle, _bike())
	assert_eq(_checkpoints.last.get("checkpoint_id"), "cp3_0")
	assert_eq(_level.chase.stage, Ch3Rules.Stage.ROAD)


func test_without_the_phone_nobody_gets_past_the_fog_wall() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	await _ride(PackedVector3Array([Vector3(0.0, 0.0, -430.0), Vector3(0.0, 0.0, -445.0)]), 0.0, 14.0, 6.5)
	for tick: int in 90:
		_bike().speed = 6.5
		await get_tree().physics_frame
	assert_gt(_bike().global_position.z, Ch3Layout.GATE_Z, "the wall holds the bike")
	assert_eq(_level.chase.stage, Ch3Rules.Stage.ROAD, "nothing starts")
	assert_true(_messages.has("C3_MSG_PHONE_BUZZ"), "the players are told what to do")
	assert_eq(_level.zorka.mode, Ch3Zorka.Mode.HOLD, "she keeps standing")


func test_picking_up_the_phone_counts_e3_and_opens_the_road() -> void:
	await _start(1)
	await _give_phone()
	assert_true(_chapters.has_evidence(&"E3"))
	assert_eq(_level.chase.phone_gate.collision_layer, 0)


# ---- the encounter, the chase, the crash ------------------------------------------------------------

func test_the_encounter_has_a_bell_a_bellow_and_then_the_chase_starts() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	await _give_phone()
	_bike().global_position = Vector3(0.0, 0.05, -451.0)
	await _sim_seconds(0.2)
	assert_eq(_level.chase.stage, Ch3Rules.Stage.ENCOUNTER)
	assert_eq(_level.zorka.state, Zorka.State.PATROL, "still standing, bell silent")
	await _sim_seconds(1.6)
	assert_eq(_level.zorka.state, Zorka.State.WINDUP, "the bellow telegraph")
	assert_true(_level.zorka.sound_log.has("bellow"))
	assert_gte(_level.zorka.sound_log.count("bell"), 3, "far bell rings 3 times")
	await _sim_seconds(1.8)
	assert_eq(_level.chase.stage, Ch3Rules.Stage.CHASE)
	assert_eq(_level.zorka.mode, Ch3Zorka.Mode.RUBBER)
	assert_eq(_level.zorka.state, Zorka.State.CHASE)


func test_the_whole_chase_the_crash_the_lesson_and_the_end_of_the_chapter() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	assert_eq(_player.vehicle, _bike())
	await _give_phone()
	# Ride the real track at the road speed: she must stay behind, never teleport, never kill.
	var path: PackedVector3Array = _ride_path()
	var chase_path: PackedVector3Array = Ch3Layout.chase_path()
	var gaps: Array[float] = []
	var previous: Array[Vector3] = [Vector3.ZERO]
	var jumps: Array[float] = []
	var sample: Callable = func() -> void:
		var zorka: Ch3Zorka = _level.zorka
		if _level.chase.stage != Ch3Rules.Stage.CHASE:
			return
		gaps.append(Ch3Layout.progress(chase_path, _bike().global_position) - Ch3Layout.progress(chase_path, zorka.global_position))
		if previous[0] != Vector3.ZERO:
			jumps.append(previous[0].distance_to(zorka.global_position))
		previous[0] = zorka.global_position
	await _ride(path, 0.0, Ch3Layout.length_of(path), 6.5, sample)
	assert_false(_player.is_dead, "a rider at road speed is never caught")
	assert_gt(gaps.size(), 5000, "the chase lasts about two minutes")
	var settled: Array[float] = gaps.slice(1800)
	assert_gt(settled.min(), 6.0, "she stays behind")
	assert_lt(settled.max(), 25.0, "and does not fall away")
	assert_lt(jumps.max(), 0.4, "she never teleports (a tick moves her less than 0.4 m)")
	assert_eq(_level.zorka.state, Zorka.State.CHASE, "the Director's 40 s peak rule did not end it")
	# The crash.
	assert_true(await _until(func() -> bool: return _level.chase.stage == Ch3Rules.Stage.CANAL, 5.0))
	assert_true(_bike().is_wrecked)
	assert_eq(_bike().occupants, [0] as Array[int], "forced dismount")
	assert_false(_player.is_dead, "nobody dies of the crash")
	assert_lt(_player.global_position.y, -2.0, "in the canal")
	assert_true(await _until(func() -> bool: return _checkpoints.last.get("checkpoint_id") == "cp3_1", 3.0), "CP3.1")
	assert_true(_messages.has("MSG_CHECKPOINT"))
	# The lesson: hide under the bridge; the bell comes and goes silent next to the spot.
	assert_true(await _until(func() -> bool: return _level.zorka.mode == Ch3Zorka.Mode.ROUTE, 20.0), "she walks the route")
	var spot: HideSpot = _level.get_node("BridgeSpot") as HideSpot
	spot._on_interacted(_player)
	await _sim_seconds(1.2)
	assert_true(_player.hiding.is_hidden())
	var listened: Array[bool] = [false]
	var watch: Callable = func() -> bool:
		var zorka: Ch3Zorka = _level.zorka
		if zorka.mode == Ch3Zorka.Mode.ROUTE and not zorka.bell_ringing and zorka.global_position.distance_to(spot.global_position) < 12.0 and zorka.global_position.y < -2.0:
			listened[0] = true
		return zorka.mode == Ch3Zorka.Mode.AI or _player.is_dead
	assert_true(await _until(watch, 160.0), "the route ends")
	assert_true(listened[0], "the bell was silent next to the hide spot")
	assert_false(_player.is_dead, "hidden and quiet: she walks on")
	assert_eq(_level.chase.stage, Ch3Rules.Stage.FIELD, "route finished: field stage")
	spot._apply_leave.rpc(1)
	await _sim_seconds(1.0)
	await _field_and_yard()


## The second half: field rules, the yard, P5, the run and the doors.
func _field_and_yard() -> void:
	var zorka: Ch3Zorka = _level.zorka
	# Crouching in the sunflowers hides from her eyes, not from her ears.
	await _teleport(Vector3(-70.0, 0.05, -1250.0))
	zorka.place(Vector3(-70.0, 0.0, -1240.0), 0.0)
	zorka.release_to_ai()
	Input.action_press(&"crouch")
	await _sim_seconds(0.5)
	assert_false(zorka._has_line_of_sight(_player), "crouched in the plants")
	await _sim_seconds(3.0)
	assert_lt(zorka.sight_meter, 0.05, "she does not see a crouching player")
	assert_ne(zorka.state, Zorka.State.CHASE)
	NoiseSystem.report(_player.global_position, 14.0, NoiseSystem.Kind.FOOTSTEP, 1)
	# Heard: she reacts at once, and by 0.2 s of fast game time she may already be on the way or searching. (On a busy
	# computer her thinking comes a tick or two later.)
	var heard: Array[Zorka.State] = [Zorka.State.ALERT, Zorka.State.INVESTIGATE, Zorka.State.SEARCH, Zorka.State.CHECK_SPOT]
	assert_true(await _until(func() -> bool: return zorka.state in heard, 1.0), "but she hears a sprint (%s)" % zorka.state)
	Input.action_release(&"crouch")
	zorka.place(Vector3(-70.0, 0.0, -1200.0), 0.0)
	zorka.release_to_ai()
	await _teleport(Vector3(-70.0, 0.05, -1212.0))
	await _sim_seconds(0.5)
	assert_true(zorka._has_line_of_sight(_player), "standing up in the open: seen")
	# The yard.
	zorka.place(Vector3(-160.0, 0.0, -1200.0), 0.0)
	zorka.go_backstage(100.0)
	await _teleport(Ch3Layout.YARD_ENTRANCE + Vector3(0.0, 0.05, 0.0))
	assert_true(await _until(func() -> bool: return _checkpoints.last.get("checkpoint_id") == "cp3_2", 3.0), "CP3.2")
	assert_eq(Notebook.current.objective_key, "C3_OBJ_YARD")
	await _teleport(Ch3Layout.HORN_AT + Vector3(0.0, 0.05, 4.0))
	_noises.clear()
	var horn: TractorHorn = _level.get_node("TractorHorn") as TractorHorn
	horn._on_used(_player)
	assert_eq(_noises.size(), 1)
	assert_eq(_noises[0]["radius"], 60.0)
	horn._on_used(_player)
	assert_eq(_noises.size(), 1, "the second honk is refused")
	assert_true(_messages.has("C3_MSG_HORN_COOLDOWN"))
	_player.inventory.pick_up(_level.get_node("Wristwatch"))
	await _sim_seconds(0.2)
	assert_true(_chapters.has_evidence(&"E4"))
	# P5: wrong order first.
	var fence: Ch3Fence = _level.fence
	fence._on_latch_used(_player)
	assert_eq(fence.state, Ch3Rules.Fence.CLOSED, "the latch is on the farm's side")
	fence._on_cut_used(_player)
	assert_eq(fence.state, Ch3Rules.Fence.CLOSED, "no cutters")
	assert_true(_messages.has("C3_MSG_NEED_CUTTERS"))
	_player.inventory.pick_up(_level.cutters)
	await _sim_seconds(0.2)
	fence._on_cut_used(_player)
	assert_eq(fence.state, Ch3Rules.Fence.CUT)
	assert_eq(fence.panel.collision_layer, 0)
	# The run: the first player over the line wakes her; she charges from the dark.
	await _teleport(Vector3(Ch3Layout.CUT_X, 0.05, Ch3Layout.RUN_Z - 1.0))
	var finale: Ch3Finale = _level.finale
	assert_true(await _until(func() -> bool: return finale.phase == Ch3Finale.Phase.HUNT, 2.0))
	assert_eq(_level.chase.stage, Ch3Rules.Stage.FINALE)
	assert_eq(Notebook.current.objective_key, "C3_OBJ_BARN")
	assert_true(zorka.knows_target)
	assert_eq(zorka.state, Zorka.State.CHASE)
	finale._charged = true
	assert_true(await _until(func() -> bool: return finale.phase == Ch3Finale.Phase.SLAMMING, 40.0), "she walks to the doors")
	# Push the doors alone: 6 s each, with slams in between.
	var left: BarnDoorLeaf = _level.leaves[0]
	var right: BarnDoorLeaf = _level.leaves[1]
	await _teleport(Vector3(Ch3Layout.BARN_X - 1.5, 0.05, Ch3Layout.BARN_FRONT_Z - 2.5))
	left.push.set_holding(_player, true)
	assert_true(await _until(func() -> bool: return left.is_latched, 20.0), "left leaf shut")
	left.push.set_holding(_player, false)
	await _teleport(Vector3(Ch3Layout.BARN_X + 1.5, 0.05, Ch3Layout.BARN_FRONT_Z - 2.5))
	right.push.set_holding(_player, true)
	assert_true(await _until(func() -> bool: return right.is_latched, 20.0), "right leaf shut")
	assert_lt(finale.slams, Ch3Rules.BREACH_SLAM, "before the breach")
	watch_signals(_chapters)
	assert_true(await _until(func() -> bool: return _chapters.chapter == 4, 20.0), "the chapter ends")
	assert_signal_emitted_with_parameters(_chapters, "level_requested", [Chapters.level_index(4)])
	assert_false(_player.is_dead)
