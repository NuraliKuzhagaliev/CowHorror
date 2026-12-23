extends GutTest
## Whoever is sent somewhere is looked after until they are there (the owner's note of 2026-12-23), and what used to
## keep them from arriving: a late pose of the old place, a save put into the wrong level.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func _player_at(at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = at
	add_child_autofree(player)
	player.set_physics_process(false)
	return player


func test_somebody_who_is_not_there_is_sent_again() -> void:
	var arrivals: Arrivals = add_child_autofree(Arrivals.new())
	var player: Player = _player_at(Vector3.ZERO)
	var there: Vector3 = Vector3(400.0, 0.0, 0.0)
	Arrivals.send(player, there)
	assert_almost_eq(player.global_position.x, 400.0, 0.1)
	# Something puts them back on the old map.
	player.global_position = Vector3.ZERO
	await wait_seconds(Arrivals.LOOKS[0] + 0.3)
	assert_almost_eq(player.global_position.x, 400.0, 1.0)
	assert_eq(arrivals.repeats, 1)


func test_whoever_is_there_or_walks_on_is_left_alone() -> void:
	var arrivals: Arrivals = add_child_autofree(Arrivals.new())
	var player: Player = _player_at(Vector3.ZERO)
	Arrivals.send(player, Vector3(400.0, 0.0, 0.0))
	player.global_position = Vector3(412.0, 0.0, 0.0)
	await wait_seconds(Arrivals.LOOKS.back() + 0.3)
	assert_eq(arrivals.repeats, 0)
	assert_almost_eq(player.global_position.x, 412.0, 0.1)
	player.global_position = Vector3.ZERO
	await wait_seconds(0.5)
	assert_eq(arrivals.repeats, 0, "and afterwards nobody is held any more")


## A guest whose game hangs is sent again and again; the others are not measured by that clock (the review of 2026-12-23).
func test_one_who_hangs_does_not_hold_the_others_to_the_old_place() -> void:
	var arrivals: Arrivals = add_child_autofree(Arrivals.new())
	var player: Player = _player_at(Vector3.ZERO)
	Arrivals.send(player, Vector3(400.0, 0.0, 0.0))
	for half: int in 9:
		arrivals.expect(2, Vector3(400.0, 0.0, 0.0))
		player.global_position.x += 3.0
		await wait_seconds(0.5)
	assert_false(arrivals._sent.has(1), "they have been seen there and are free")
	player.global_position.x = 460.0
	arrivals.expect(2, Vector3(400.0, 0.0, 0.0))
	await wait_seconds(Arrivals.LOOKS[0] + 0.3)
	assert_almost_eq(player.global_position.x, 460.0, 0.1, "nobody pulls them back")
	assert_eq(arrivals.repeats, 0)


func test_one_who_never_goes_is_let_be() -> void:
	var arrivals: Arrivals = add_child_autofree(Arrivals.new())
	var player: Player = _player_at(Vector3.ZERO)
	Arrivals.send(player, Vector3(400.0, 0.0, 0.0))
	for turn: int in Arrivals.MOST_TRIES + 3:
		player.global_position = Vector3.ZERO
		if arrivals._sent.has(1):
			arrivals._clock[1] = Arrivals.LOOKS[0]
			arrivals._physics_process(0.0)
	assert_eq(arrivals.repeats, Arrivals.MOST_TRIES)
	assert_false(arrivals._sent.has(1))
	Arrivals.send(player, Vector3(400.0, 0.0, 0.0))
	assert_eq(int(arrivals._tries.get(1, 0)), 0, "the next place is a new matter")


func test_somebody_without_a_body_is_reported() -> void:
	var arrivals: Arrivals = add_child_autofree(Arrivals.new())
	watch_signals(arrivals)
	arrivals.expect(1, Vector3.ZERO)
	await wait_seconds(Arrivals.LOOKS[0] + 0.3)
	assert_signal_emitted_with_parameters(arrivals, "body_missing", [1])


func test_the_dead_are_not_moved() -> void:
	var player: Player = _player_at(Vector3.ZERO)
	player.is_dead = true
	assert_true(Arrivals.is_there(player, Vector3(500.0, 0.0, 0.0), 1.0))
	player.is_dead = false
	assert_false(Arrivals.is_there(player, Vector3(500.0, 0.0, 0.0), 1.0))


func test_a_save_waits_for_its_own_level() -> void:
	var main: Node = (load("res://core/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await wait_physics_frames(3)
	main.set(&"_restore_pending", {"checkpoint_id": "cp1_1"})
	main.set(&"_pending_level", 12)
	main.call(&"_spawn_everyone")
	assert_eq((main.get(&"_restore_pending") as Dictionary).get("checkpoint_id"), "cp1_1", "not put into the level that is only passing")
	main.set(&"_restore_pending", {})
	main.set(&"_pending_level", -1)
	remove_child(main)
	main.free()
