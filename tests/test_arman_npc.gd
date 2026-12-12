extends GutTest
## The NPC model is present and animated like the players.


func test_arman_plays_the_shared_animations() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	for animation: StringName in [&"idle", &"walk", &"run", &"jump"]:
		assert_true(arman.play(animation), "has %s" % animation)
	assert_false(arman.play(&"dance"))


func test_arman_falls_when_killed() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	watch_signals(arman)
	arman.die()
	arman.die()
	assert_true(arman.is_dead)
	await wait_seconds(ArmanNpc.FALL_SECONDS + 0.3)
	assert_signal_emit_count(arman, "died", 1)
	assert_almost_eq(arman._model.rotation.x, -PI / 2.0, 0.05)
