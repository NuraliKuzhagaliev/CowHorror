extends GutTest
## The giant of chapter 2 on the real farm: his size and senses, and the whole way from the catch to the cage.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7
const YARD: Vector3 = Vector3(60.0, 0.1, -60.0)

var _level: Node3D
var _player: Player
var _farmer: FarmsteadFarmer
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = YARD + Vector3(2.0, 0.1, 0.0)
	_farmer = _level.hunters.farmer
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_level.hunters.wake_farmer(YARD)
	await wait_physics_frames(2)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _friend(at: Vector3) -> Player:
	var friend: Player = PLAYER.instantiate()
	friend.name = str(FRIEND)
	friend.set_multiplayer_authority(FRIEND)
	add_child_autofree(friend)
	friend.global_position = at
	return friend


func _is_put_away() -> bool:
	return _level.cages.is_held(1) and not _level.carry.is_on()


func _top() -> float:
	return _farmer.rig().top_height(0.0)


func test_he_is_half_as_tall_again_and_folds_under_a_ceiling() -> void:
	for tick: int in 120:
		_farmer.rig().drive(1.0 / 60.0, 0.0, INF)
		if tick % 10 == 0:
			await wait_physics_frames(1)
	assert_between(_top(), 2.95, GiantRig.TALL + 0.1, "upright")
	_farmer.set_physics_process(false)
	_farmer.set_process(false)
	for tick: int in 120:
		_farmer.rig().drive(1.0 / 60.0, 0.0, 1.9)
		if tick % 10 == 0:
			await wait_physics_frames(1)
	assert_lt(_top(), 1.95, "folded")


func test_he_is_half_as_fast_again_and_three_times_with_somebody() -> void:
	assert_almost_eq(_farmer.walk_speed, Farmer.WALK * 1.5, 0.01)
	assert_almost_eq(_farmer.trot_speed, Farmer.STALK * 1.5, 0.01)
	assert_almost_eq(_farmer.chase_speed, Farmer.HURRY * 1.5, 0.01)
	assert_almost_eq(FarmsteadFarmer.CARRY_SPEED, Farmer.HURRY * 3.0, 0.01)


func test_he_sees_further_than_before() -> void:
	assert_true(_farmer.sees_player(Vector3(0.0, 0.0, -25.0), false, false), "in the dark")
	assert_true(_farmer.sees_player(Vector3(0.0, 0.0, -50.0), true, false), "with a torch on")
	assert_false(_farmer.sees_player(Vector3(0.0, 0.0, 25.0), false, false), "not behind him")
	assert_true(_farmer.sees_player(Vector3(0.0, 0.0, 3.0), false, false), "but he feels somebody at his back")


func test_nothing_makes_him_vanish() -> void:
	_farmer.go_backstage(30.0)
	await wait_physics_frames(5)
	assert_true(_farmer.visible)
	assert_ne(_farmer.state, Zorka.State.BACKSTAGE)
	assert_lt(_farmer.global_position.distance_to(YARD), 3.0)


func test_he_carries_you_to_a_cage_and_bolts_it() -> void:
	var friend: Player = _friend(Vector3(80.0, 0.2, 5.0))
	await wait_physics_frames(2)
	_farmer._catch(_player)
	assert_not_null(_player.carrier, "in his hands")
	assert_eq(_player.collision_layer, 0)
	await wait_until(func() -> bool: return _level.carry.phase == FarmCarry.Phase.RUN, 3.0)
	var fastest: float = 0.0
	var biggest_jump: float = 0.0
	var last: Vector3 = _player.global_position
	var waited: float = 0.0
	while not _is_put_away() and waited < 35.0:
		await wait_physics_frames(1)
		waited += 1.0 / 60.0
		fastest = maxf(fastest, Vector2(_farmer.velocity.x, _farmer.velocity.z).length())
		biggest_jump = maxf(biggest_jump, _player.global_position.distance_to(last))
		last = _player.global_position
	assert_lt(waited, 20.0, "there in a moment")
	assert_gt(fastest, 8.0, "at a run")
	assert_lt(biggest_jump, 0.8, "carried the whole way, never moved by itself")
	var door: Door = _level.farm.get_node(^"BarnCage1") as Door
	assert_true(door.is_locked and not door.is_open)
	assert_false(_level.cages.is_outside(_player.global_position, 0), "in the cage: %s" % _player.global_position)
	assert_null(_player.carrier)
	assert_false(_player.input_locked)
	assert_ne(_player.collision_layer, 0)
	assert_eq(_level.cages._bolts[1].collision_layer, 0, "no way out from inside while a friend is free")
	assert_ne(_level.cages._bolts[0].collision_layer, 0, "the friend can open it")
	friend.is_dead = true
	await wait_seconds(FarmCages.LOOK_EVERY + 0.1)
	assert_ne(_level.cages._bolts[1].collision_layer, 0, "nobody is left: the bolt can be worked loose")


func test_whoever_is_let_out_is_prey_again() -> void:
	# The whole way, from close by: what the carrying took from them has to come back.
	_farmer.global_position = Vector3(13.5, 0.1, -66.0)
	_player.global_position = Vector3(14.5, 0.1, -65.0)
	await wait_physics_frames(2)
	_farmer._catch(_player)
	assert_true(_player.input_locked)
	assert_true((_player.get_node(^"%Flashlight") as Flashlight).locked_off)
	await wait_until(_is_put_away, 20.0)
	assert_true(_farmer._is_left_alone(1))
	_farmer.process_mode = Node.PROCESS_MODE_DISABLED
	_level.cages.open(0)
	await wait_seconds(0.7)
	assert_false(_level.cages.is_held(1))
	assert_false(_farmer._is_left_alone(1), "he hunts them again")
	assert_false(_player.input_locked)
	assert_false(_player.is_dead)
	assert_false((_player.get_node(^"%Flashlight") as Flashlight).locked_off)


func test_the_fourth_time_he_says_one_thing_and_kills() -> void:
	for time: int in FarmCages.CATCHES:
		assert_false(_level.cages.count_catch(1), "time %d" % (time + 1))
	_farmer._catch(_player)
	assert_eq(_level.carry.phase, FarmCarry.Phase.WORDS)
	await wait_seconds(FarmCarry.WORDS_AFTER + 0.3)
	assert_has(_farmer.throat.heard, "words")
	assert_false(_player.is_dead, "he has not finished")
	await wait_seconds(FarmCarry.WORDS_SECONDS - FarmCarry.WORDS_AFTER + 0.2)
	assert_true(_player.is_dead)
	assert_null(_player.carrier)


func test_a_shot_makes_him_drop_whom_he_carries() -> void:
	_farmer._catch(_player)
	await wait_seconds(FarmCarry.GRAB_SECONDS + 0.5)
	_farmer.on_shot(_farmer.global_position + Vector3(0.0, 0.0, 5.0))
	assert_false(_level.carry.is_on())
	assert_null(_player.carrier)
	assert_false(_player.input_locked)
	assert_false(_level.cages.is_held(1))


func test_a_friend_who_leaves_on_his_shoulder_leaves_his_hands_empty() -> void:
	var friend: Player = _friend(YARD + Vector3(0.0, 0.1, 2.0))
	await wait_physics_frames(2)
	_farmer._catch(friend)
	assert_true(_level.carry.holds(FRIEND))
	friend.remove_from_group(&"players")
	_level.carry._on_peer_left(FRIEND)
	assert_false(_level.carry.is_on())
	assert_eq(_farmer.state, Zorka.State.PATROL)


func test_the_whistle_breaks_off_when_he_hears_something() -> void:
	_farmer.throat._tune_in = 0.0
	_player.global_position = Vector3(80.0, 0.2, 5.0)
	_farmer._enter(Zorka.State.PATROL, 0.0)
	await wait_process_frames(3)
	assert_has(_farmer.throat.heard, "whistle")
	_farmer._enter(Zorka.State.ALERT, 1.0)
	await wait_process_frames(2)
	assert_has(_farmer.throat.heard, "silence")


func test_the_last_words_are_there_in_both_languages() -> void:
	for language: String in FarmVoice.WORDS_LANGUAGES:
		assert_true(ResourceLoader.exists(FarmVoice.WORDS_FOLDER % language), language)


func test_a_level_that_goes_while_he_carries_somebody_leaves_them_whole() -> void:
	_farmer._catch(_player)
	await wait_seconds(FarmCarry.GRAB_SECONDS + 0.3)
	_level.remove_child(_level.carry)
	assert_null(_player.carrier)
	assert_false(_player.input_locked)
	assert_ne(_player.collision_layer, 0)
	assert_false((_player.get_node(^"%Flashlight") as Flashlight).locked_off)
	_level.add_child(_level.carry)


func test_a_friend_who_stands_in_the_cage_is_shut_in_as_well() -> void:
	var friend: Player = _friend(_level.cages.bed(0))
	await wait_physics_frames(2)
	_player.global_position = _level.cages.bed(0) + Vector3(0.8, 0.0, 0.0)
	_level.cages.shut_in(1, 0)
	assert_true(_level.cages.is_held(friend.get_multiplayer_authority()))
	assert_false(_level.cages.is_anybody_free())
	assert_ne(_level.cages._bolts[1].collision_layer, 0, "with nobody outside the bolt gives from inside")


func test_the_host_takes_no_e_from_somebody_on_his_shoulder() -> void:
	var hand: Interactor = _player.find_children("*", "Interactor", true, false)[0] as Interactor
	assert_true(hand.accepts_request_from(1))
	_farmer._catch(_player)
	assert_false(hand.accepts_request_from(1))


func test_creeping_behind_him_goes_unnoticed() -> void:
	_farmer.set_physics_process(false)
	_farmer.rotation.y = 0.0
	_player.global_position = _farmer.global_position + Vector3(0.0, 0.0, 3.4)
	await wait_physics_frames(2)
	assert_true(_farmer._has_line_of_sight(_player))
	(_player.get_node(^"%Stance") as Stance).is_crouched = true
	assert_false(_farmer._has_line_of_sight(_player))
