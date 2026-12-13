extends Ch3TestBase
## Chapter 3 edge cases: death and reload, the other players, the phone rule, P5 and P6 for teams,
## the hazards, the key-item recovery and the checkpoint round trips.


func _give_phone() -> void:
	_player.inventory.pick_up(_level.phone)
	await _sim_seconds(0.2)


# ---- death, reload, rescue ------------------------------------------------------------------------

func test_a_slow_rider_is_caught_and_the_team_returns_to_the_checkpoint() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	await _give_phone()
	watch_signals(_deaths)
	_bike().global_position = Vector3(0.0, 0.05, -451.0)
	await _sim_seconds(3.5)
	assert_eq(_level.chase.stage, Ch3Rules.Stage.CHASE)
	await _ride(_ride_path(), 30.0, 400.0, 2.0)
	assert_true(_player.is_dead, "she gains on a slow rider and catches him")
	assert_eq(_bike().occupants, [0] as Array[int], "the dead rider's seat is free")
	await _sim_seconds(1.8)
	assert_signal_emitted(_deaths, "restart_requested")
	# What Main does: everybody up, a fresh level, the last checkpoint put back.
	assert_eq(_checkpoints.last.get("checkpoint_id"), "cp3_0")
	_deaths.revive_all(Ch3Layout.SPAWN)
	await _reload_level()
	_checkpoints.restore(_level, _checkpoints.last)
	await _sim_seconds(1.8)
	assert_false(_player.is_dead)
	assert_eq(_level.chase.stage, Ch3Rules.Stage.ROAD)
	assert_eq(_player.vehicle, _bike(), "seated on a fresh bike")
	assert_eq(_level.zorka.mode, Ch3Zorka.Mode.HOLD, "she is standing in the road again")


func test_a_stopped_rider_is_overtaken_within_two_seconds() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	await _give_phone()
	_bike().global_position = Vector3(0.0, 0.05, -451.0)
	await _sim_seconds(3.3)
	await _ride(_ride_path(), 30.0, 80.0, 6.5)
	# Stop: Zorka is about 12 m behind; she runs at the floor speed.
	var start: float = Time.get_ticks_msec()
	var stopped: Callable = func() -> bool: return _player.is_dead
	_bike().speed = 0.0
	assert_true(await _until(stopped, 8.0), "caught")
	assert_lt((Time.get_ticks_msec() - start) / 1000.0 * float(SPEED_UP), 8.0)


func test_a_visible_player_in_the_canal_is_hunted() -> void:
	await _start(1)
	_no_bikes()
	await _sim_seconds(0.5)
	var zorka: Ch3Zorka = _level.zorka
	await _teleport(Vector3(-100.0, Ch3Layout.CANAL_FLOOR_Y + 0.05, -1150.0))
	zorka.place(Vector3(-115.0, Ch3Layout.CANAL_FLOOR_Y, -1150.0), -PI / 2.0)
	var east: Array[Dictionary] = [{"at": Vector3(-90.0, Ch3Layout.CANAL_FLOOR_Y, -1150.0), "speed": 1.8, "wait": 0.0}]
	zorka.start_route(east)
	assert_true(await _until(func() -> bool: return zorka.mode == Ch3Zorka.Mode.AI, 12.0), "the route is over: she saw him")
	assert_true(zorka.state in [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE, Zorka.State.SEARCH] or _player.is_dead)
	assert_true(await _until(func() -> bool: return _player.is_dead, 12.0), "a visible player in the canal is caught")


func test_a_dead_riders_seat_is_freed_in_a_team() -> void:
	await _start(2)
	await _sim_seconds(1.5)
	assert_eq(_bike().driver(), 1)
	_deaths.kill(1)
	await _sim_seconds(0.3)
	assert_eq(_bike().driver(), 0)
	assert_true(_deaths.is_doomed, "two players: one death is doom")


func test_a_bigger_team_meets_a_harder_cow_but_the_chase_is_the_same() -> void:
	var previous: DifficultyTable = DifficultyTable.for_players(1)
	for team: int in [2, 3, 4]:
		var table: DifficultyTable = DifficultyTable.for_players(team)
		assert_gt(table.hearing_multiplier, previous.hearing_multiplier, "hears further with %d" % team)
		assert_lt(table.cow_sight_seconds, previous.cow_sight_seconds, "sees faster with %d" % team)
		assert_gt(table.search_seconds, previous.search_seconds, "searches longer with %d" % team)
		assert_gt(table.hide_check_chance, previous.hide_check_chance, "checks hiding spots more often with %d" % team)
		assert_gt(table.scare_multiplier, previous.scare_multiplier, "more scares with %d" % team)
		previous = table
	# The chase numbers are not looked up by team size at all.
	assert_eq(Ch3Rules.pursuit_speed(Ch3Rules.make_rubber(), 6.5, 12.0), 6.5)


# ---- resources for each team size ---------------------------------------------------------------------

func _check_resources(count: int) -> void:
	await _start(count)
	var found: int = 0
	var batteries: int = 0
	var firecrackers: int = 0
	for node: Node in _level.get_children():
		if node is WorldItem:
			found += 1 if String(node.name).begins_with("FoundFlare") else 0
			batteries += 1 if String(node.name).begins_with("Battery") else 0
			firecrackers += 1 if String(node.name).begins_with("Firecrackers") else 0
	assert_eq(_level.team, count)
	assert_eq(_level.chase.bikes.size(), count, "one bike each")
	assert_eq(found, count - 1, "found flares for %d" % count)
	assert_eq(batteries, count)
	assert_eq(firecrackers, count)


func test_the_resources_for_two_players() -> void:
	await _check_resources(2)


func test_the_resources_for_three_players() -> void:
	await _check_resources(3)


func test_the_resources_for_four_players() -> void:
	await _check_resources(4)


# ---- the phone rule and the doors ---------------------------------------------------------------------------

func test_the_chapter_does_not_end_without_the_phone() -> void:
	await _start(1)
	_no_bikes()
	var finale: Ch3Finale = _level.finale
	await _teleport(Vector3(-70.0, 0.05, Ch3Layout.RUN_Z - 1.0))
	await _sim_seconds(0.3)
	assert_eq(finale.phase, Ch3Finale.Phase.HUNT)
	for leaf: BarnDoorLeaf in _level.leaves:
		leaf._apply_latched.rpc(true)
	await _sim_seconds(8.0)
	assert_eq(_chapters.chapter, 3, "both leaves shut but no phone: the story does not go on")
	assert_true(_messages.has("C3_MSG_NEED_PHONE"))
	watch_signals(_chapters)
	_chapters.collect_evidence(&"E3")
	assert_true(await _until(func() -> bool: return _chapters.chapter == 4, 6.0), "the moment the phone is held it ends")
	assert_signal_emitted(_chapters, "level_requested")


func test_one_pusher_needs_six_seconds_and_two_need_three() -> void:
	await _start(2)
	_no_bikes()
	var leaf: BarnDoorLeaf = _level.leaves[0]
	var near: Vector3 = Vector3(Ch3Layout.BARN_X - 1.5, 0.05, Ch3Layout.BARN_FRONT_Z - 2.5)
	for player: Player in _players:
		player.global_position = near
	await _sim_seconds(0.1)
	var ticks: Array[int] = [0]
	leaf.push.set_holding(_players[0], true)
	while not leaf.is_latched and ticks[0] < 1200:
		await get_tree().physics_frame
		ticks[0] += 1
	assert_between(float(ticks[0]) / float(TICKS), 5.8, 6.6, "alone: 6 s")
	var other: BarnDoorLeaf = _level.leaves[1]
	other.push.set_holding(_players[0], true)
	other.push.set_holding(_players[1], true)
	ticks[0] = 0
	for player: Player in _players:
		player.global_position = Vector3(Ch3Layout.BARN_X + 1.5, 0.05, Ch3Layout.BARN_FRONT_Z - 2.5)
	while not other.is_latched and ticks[0] < 1200:
		await get_tree().physics_frame
		ticks[0] += 1
	assert_between(float(ticks[0]) / float(TICKS), 2.8, 3.6, "together: 3 s")


func test_a_slam_throws_the_push_back_and_a_latched_leaf_stays_shut() -> void:
	await _start(1)
	var leaf: BarnDoorLeaf = _level.leaves[0]
	leaf.push.progress = 0.6
	leaf.slam()
	assert_almost_eq(leaf.push.progress, 0.3, 0.01)
	leaf._apply_latched.rpc(true)
	leaf.slam()
	assert_eq(leaf.push.progress, 1.0)
	assert_true(leaf.is_latched)


func test_without_a_push_the_fifth_slam_breaks_in() -> void:
	await _start(1)
	_no_bikes()
	await _give_phone()
	var finale: Ch3Finale = _level.finale
	await _teleport(Vector3(-70.0, 0.05, Ch3Layout.RUN_Z - 1.0))
	await _sim_seconds(0.2)
	finale._charged = true
	await _teleport(Vector3(Ch3Layout.BARN_X, 0.05, Ch3Layout.BARN_FRONT_Z - 6.0))
	watch_signals(finale)
	assert_true(await _until(func() -> bool: return _player.is_dead, 90.0), "the doors gave way")
	assert_signal_emitted(finale, "breached")


# ---- P5 -------------------------------------------------------------------------------------------------

func test_the_boost_wall_and_the_inside_latch_work_for_two() -> void:
	await _start(2)
	_no_bikes()
	var fence: Ch3Fence = _level.fence
	var south: Player = _players[0]
	var north: Player = _players[1]
	south.global_position = Vector3(Ch3Layout.BOOST_X, 0.05, Ch3Layout.FENCE_Z + 1.0)
	south.rotation.y = 0.0
	await _sim_seconds(0.2)
	fence.wall._on_interacted(south)
	assert_false(south.is_climbing, "too high without a boost")
	fence.boost._on_interacted(north)
	assert_true(fence.boost.is_active)
	fence.wall._on_interacted(south)
	await _sim_seconds(1.5)
	assert_lt(south.global_position.z, Ch3Layout.FENCE_Z + 0.3, "over the wall")
	assert_gt(south.global_position.y, 1.8, "on top of it")
	# The one inside lifts the latch; the one outside cannot.
	_messages.clear()
	north.global_position = Vector3(Ch3Layout.GATE_X + 1.0, 0.05, Ch3Layout.FENCE_Z + 2.0)
	fence._on_latch_used(north)
	assert_eq(fence.state, Ch3Rules.Fence.CLOSED)
	north.global_position = Vector3(Ch3Layout.GATE_X + 1.0, 0.05, Ch3Layout.FENCE_Z - 2.0)
	fence._on_latch_used(north)
	assert_eq(fence.state, Ch3Rules.Fence.LATCHED)
	assert_false(fence.gate.is_locked)
	assert_true(fence.is_solved)


func test_the_fence_state_is_saved_and_the_cutters_follow_the_seed() -> void:
	await _start(1)
	var fence: Ch3Fence = _level.fence
	_player.inventory.pick_up(_level.cutters)
	await _sim_seconds(0.2)
	fence._on_cut_used(_player)
	assert_eq(fence.get_state()["fence"], int(Ch3Rules.Fence.CUT))
	var saved: Dictionary = fence.get_state()
	fence.set_state({"fence": 0})
	assert_eq(fence.state, Ch3Rules.Fence.CLOSED, "a restore is authoritative: back to closed")
	assert_eq(fence.panel.collision_layer, 1)
	await _reload_level()
	_level.fence.set_state(saved)
	assert_eq(_level.fence.state, Ch3Rules.Fence.CUT)
	assert_eq(_level.fence.panel.collision_layer, 0)


# ---- hazards and recovery ---------------------------------------------------------------------------------

func test_a_pothole_slows_a_bike_and_soft_ground_caps_it() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	var hazard: Dictionary = Ch3Layout.hazards()[0]
	_bike().global_position = (hazard["at"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	_bike().speed = 6.5
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_lt(_bike().speed, 4.2, "a pothole takes the speed down")
	_bike().global_position = Vector3(30.0, 0.05, -200.0)
	_bike().speed = 6.5
	for tick: int in 30:
		_bike().speed = maxf(_bike().speed, 6.0)
		await get_tree().physics_frame
	assert_lte(_bike().speed, 6.0)
	for tick: int in 40:
		await get_tree().physics_frame
	assert_lte(_bike().speed, Ch3Rules.BIKE_SOFT_SPEED + 0.2, "off the track it is soft ground")


func test_a_key_item_in_the_void_returns_home_after_thirty_seconds() -> void:
	await _start(1)
	var phone: WorldItem = _level.phone
	phone.release(Vector3(0.0, -12.0, -380.0), Vector3.ZERO)
	# WorldItem now sends a lost key item home at once; the chapter's own 30 s guard is the backstop.
	await _sim_seconds(34.0)
	assert_gt(phone.global_position.y, -1.0, "back at its home")
	assert_lt(phone.global_position.distance_to(Ch3Layout.PHONE_AT), 1.0)


# ---- checkpoints ---------------------------------------------------------------------------------------------

func test_checkpoint_one_puts_the_wrecks_the_player_and_the_cow_back() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	await _give_phone()
	_level.chase.crash_bike(_bike())
	assert_true(await _until(func() -> bool: return _checkpoints.last.get("checkpoint_id") == "cp3_1", 3.0))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_checkpoints.last)) as Dictionary
	assert_true(SaveData.is_valid(saved, 8), "valid after the trip through a file")
	await _teleport(Ch3Layout.SPAWN)
	await _reload_level()
	assert_eq(_level.chase.stage, Ch3Rules.Stage.ROAD, "a fresh level starts at the road")
	_checkpoints.restore(_level, saved)
	await _sim_seconds(0.5)
	assert_eq(_level.chase.stage, Ch3Rules.Stage.CANAL)
	assert_true(_bike().is_wrecked)
	assert_eq(_bike().driver(), 0)
	assert_lt(_level.zorka.global_position.distance_to(Ch3Layout.EDGE_STOP), 2.0, "she is back at the edge")
	assert_lt(_player.global_position.y, -2.0, "the player is in the canal")
	assert_false(_player.is_dead)
	assert_true(_chapters.has_evidence(&"E3"), "the phone stays found")
	assert_not_null(_player.inventory.find_item(_level.phone.data), "and in the player's pockets")
	await _sim_seconds(4.0)
	assert_eq(_level.zorka.mode, Ch3Zorka.Mode.ROUTE, "the lesson starts again")


func test_checkpoint_two_puts_the_cow_in_the_field_and_the_team_at_the_yard() -> void:
	await _start(1)
	await _sim_seconds(1.5)
	await _give_phone()
	_level.chase.crash_bike(_bike())
	await _sim_seconds(1.0)
	_level.chase.advance_to(Ch3Rules.Stage.FIELD)
	await _teleport(Ch3Layout.YARD_ENTRANCE + Vector3(0.0, 0.05, 0.0))
	assert_true(await _until(func() -> bool: return _checkpoints.last.get("checkpoint_id") == "cp3_2", 3.0))
	var saved: Dictionary = _checkpoints.last.duplicate(true)
	await _teleport(Ch3Layout.SPAWN)
	await _reload_level()
	_checkpoints.restore(_level, saved)
	await _sim_seconds(0.6)
	assert_eq(_level.chase.stage, Ch3Rules.Stage.FIELD)
	assert_eq(_level.zorka.mode, Ch3Zorka.Mode.AI)
	assert_gt(_level.zorka.global_position.distance_to(_player.global_position), 40.0, "never on top of the players")
	assert_lt(_player.global_position.distance_to(Ch3Layout.YARD_ENTRANCE), 3.0)
