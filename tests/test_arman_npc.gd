extends GutTest
## The NPC model is present and animated like the players.


func test_arman_plays_the_shared_animations() -> void:
	var arman: ArmanNpc = add_child_autofree(ArmanNpc.new())
	for animation: StringName in [&"idle", &"walk", &"run", &"jump"]:
		assert_true(arman.play(animation), "has %s" % animation)
	assert_false(arman.play(&"dance"))
