extends "res://tests/legacy/story_bot_steps.gd"
## The story bot: one automated run of the whole game through the real Main scene (see story_bot_steps.gd).


func test_the_bot_plays_the_whole_story_to_ending_c() -> void:
	await _boot_main()
	await _play_new_story()
	await _wait_for_level("ch1_steppe")
	_assert_chapter_entered(1, "ch1_steppe")
	await _play_chapter_1()
	assert_true(await _wait_for_level("ch2_police"), "chapter 1 ended by itself and Main loaded the police post")
	_assert_chapter_entered(2, "ch2_police")
	await _play_chapter_2()
	assert_true(await _wait_for_level("ch3_hunt"), "chapter 2 ended by itself and Main loaded the hunt")
	_assert_chapter_entered(3, "ch3_hunt")
	await _play_chapter_3()
	assert_true(await _wait_for_level("farm"), "chapter 3 ended by itself and Main loaded the farm")
	_assert_chapter_entered(4, "farm")
	var farm: Node3D = _level()
	await _play_chapter_4()
	await wait_physics_frames(6)
	assert_same(_level(), farm, "chapters 4 and 5 share the farm: a live switch, no new level")
	for id: StringName in Chapters.EVIDENCE:
		assert_true(_director.has_evidence(id), "evidence %s was collected on the way" % id)
	_assert_chapter_five_is_on()
	await _play_chapter_5(true)
	await _assert_ending(Chapters.ENDING_C, true)


## Regression: chapters 1 and 2 end with the rider on the bike; the level is swapped under the seat.
func test_a_rider_whose_vehicle_leaves_the_tree_stands_up_without_errors() -> void:
	await _boot_main()
	await _play_new_story()
	await _wait_for_level("ch1_steppe")
	var bike: Vehicle = _level().get_node("Bike0") as Vehicle
	var player: Player = _player()
	bike._on_interacted(player)
	await wait_physics_frames(3)
	assert_eq(player.vehicle, bike, "the player is on the bike")
	# What LevelLoader.show_level does to the old level: out of the tree now, freed at the end of the frame.
	bike.get_parent().remove_child(bike)
	await wait_physics_frames(3)
	assert_null(player.vehicle, "the seat is gone, the rider stands")
	assert_false(player.input_locked)
	assert_eq(get_errors().size(), 0, "no seat_transform error on a vehicle outside the tree")
	bike.free()


## A short run from the chapter list: chapter 5 with no evidence and an unburned barn ends with A.
func test_the_bot_reaches_ending_a_without_evidence_or_fire() -> void:
	await _boot_main()
	seed(RNG_SEED)
	_main.call(&"_start_chapter", 5)
	assert_true(await _wait_for_level("farm"))
	await wait_physics_frames(6)
	_hook_player_messages()
	_assert_chapter_five_is_on()
	await _play_chapter_5(false)
	await _assert_ending(Chapters.ENDING_A, false)


## The same escape with the barn burned and the evidence missing: ending B.
func test_the_bot_reaches_ending_b_with_a_burned_barn() -> void:
	await _boot_main()
	seed(RNG_SEED)
	_main.call(&"_start_chapter", 5)
	assert_true(await _wait_for_level("farm"))
	await wait_physics_frames(6)
	_hook_player_messages()
	_assert_chapter_five_is_on()
	await _play_chapter_5(true)
	await _assert_ending(Chapters.ENDING_B, true)
