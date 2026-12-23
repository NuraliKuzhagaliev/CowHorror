extends GutTest
## Chapter 4 start to finish on the real level, the checkpoints and a restore, the walkable trail, a hunt that takes the team back.

var _h: N4Harness


func before_each() -> void:
	_h = add_child_autofree(N4Harness.new())


func after_each() -> void:
	_h.finish()


func test_the_whole_chapter_to_the_signal_ending_solo() -> void:
	await _h.start()
	await N4Bot.play_to_signal(_h)
	assert_eq(_h.chapters.ending, Chapters.ENDING_SIGNAL)
	assert_true(_h.chapters.flag(&"military_convinced"))
	assert_eq(_h.chapters.ending_summary(100, 1)["survivors"], 1)


func test_the_whole_chapter_to_the_signal_ending_with_four_players() -> void:
	await _h.start(4)
	await N4Bot.play_to_signal(_h)
	assert_eq(_h.chapters.ending, Chapters.ENDING_SIGNAL)
	assert_eq((_h.chapters.flag(&"dead_chars", []) as Array).size(), 0, "nobody died on the way")


## No chapter has permanent death since the script of 2026-12-22; the mechanism and its ending stay in working order.
func test_with_permanent_death_a_wiped_team_gets_the_static_ending() -> void:
	await _h.start(2)
	_h.deaths.permanent = true
	await N4Bot.play_to_static(_h)
	assert_eq(_h.chapters.ending, Chapters.ENDING_STATIC)
	assert_eq(_h.chapters.ending_summary(100, 1)["survivors"], 0)


func test_the_cabin_and_clearing_checkpoints_are_written() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.WORKER)
	assert_eq(_h.checkpoints.last.get("checkpoint_id", ""), "cp4_1")
	assert_true(_h.checkpoints.last["world"].has("Story"), "the story is saved with the checkpoint")
	await _h.play_to(N4Story.Phase.POWER_ON)
	await _h.teleport_all(Vector3(0.0, 0.5, -250.0))
	await _h.seconds(1.5)
	assert_eq(_h.checkpoints.last.get("checkpoint_id", ""), "cp4_2")
	assert_eq(int(_h.checkpoints.last["world"]["Story"]["phase"]), int(N4Story.Phase.POWER_ON))


func test_with_permanent_death_a_dead_player_stays_dead_after_a_restore() -> void:
	await _h.start(2)
	_h.deaths.permanent = true
	await _h.play_to(N4Story.Phase.POWER_ON)
	await _h.teleport_all(Vector3(0.0, 0.5, -250.0))
	await _h.seconds(1.5)
	var save: Dictionary = _h.checkpoints.last
	assert_eq(save["checkpoint_id"], "cp4_2")
	_h.deaths.kill(_h.players[1].get_multiplayer_authority())
	await _h.seconds(0.2)
	assert_true(_h.players[1].is_dead)
	assert_true((_h.checkpoints.last["flags"]["story"]["dead_chars"] as Array).has(PlayerRegistry.CHARACTERS[_h.players[1].character]), "written at the death")
	# The restore as Main does it, minus the peer RPC that has no peer offline: the story, the flags, the dead list.
	var written: Dictionary = _h.checkpoints.last
	_h.chapters.restore(written["flags"] as Dictionary, int(written["seed"]))
	_h.story.set_state(written["world"]["Story"] as Dictionary)
	_h.deaths.apply_saved_dead()
	await _h.seconds(0.5)
	assert_true(_h.players[1].is_dead, "the dead stay dead")
	assert_false(_h.players[0].is_dead)
	assert_eq(_h.story.phase, N4Story.Phase.POWER_ON)


func test_the_trail_is_walkable_from_the_head_to_the_clearing() -> void:
	await _h.start()
	await _h.seconds(0.3)
	var space: PhysicsDirectSpaceState3D = _h.level.get_world_3d().direct_space_state
	var points: PackedVector2Array = N4Rules.trail_points(2.0)
	for index: int in range(1, points.size()):
		for height: float in [0.3, 1.0, 1.7]:
			var from: Vector3 = Vector3(points[index - 1].x, height, points[index - 1].y)
			var to: Vector3 = Vector3(points[index].x, height, points[index].y)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
			assert_true(hit.is_empty(), "nothing blocks the trail at %s h %.1f" % [from, height])


func test_the_cow_hunts_in_the_dark_and_the_death_takes_the_team_back() -> void:
	await _h.start()
	await _h.play_to(N4Story.Phase.PANELS)
	_h.level.zorka.set_physics_process(true)
	await _h.teleport_all(Vector3(0.0, 0.5, -215.0))
	# Six metres from the player, facing him (yaw PI looks along +Z), in the dark. She pauses on her round there: the next
	# point of it is a random one, and going off to it she would turn away before her sight meter fills.
	_h.level.zorka.set_state({"pos": [0.0, 0.0, -221.0], "yaw": PI, "state": "PATROL"})
	_h.level.zorka._patrol_until = _h.level.zorka._clock + 10.0
	var dead: bool = await _h.until(func() -> bool: return _h.players[0].is_dead, 10.0)
	assert_true(dead, "the cow caught the player standing in the dark (state %s at %s sees %s dark %s diff %s mon %s)" % [_h.level.zorka.state, _h.level.zorka.global_position, _h.level.zorka.sees(_h.players[0].get_multiplayer_authority()), _h.level.zorka.sight_dark, _h.level.zorka.difficulty, MonsterDirector.current.may_hunt(_h.level.zorka)])
	assert_true(_h.deaths.is_going_back())
	assert_eq(_h.chapters.ending, &"", "a death ends no chapter")
