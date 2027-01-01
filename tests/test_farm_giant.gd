extends GutTest
## The giant of chapter 2 on the real farm: his size and senses, and the whole way from the catch to the cage.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7
## Nine metres of open yard all round.
const YARD: Vector3 = Vector3(60.0, 0.1, -70.0)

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
	_level.carry.by_leg_chance = 0.0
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
	_farmer.tune_for_team(4)
	assert_almost_eq(_farmer.walk_speed, Farmer.WALK * 1.5, 0.01)
	assert_almost_eq(_farmer.trot_speed, Farmer.STALK * 1.5, 0.01)
	assert_almost_eq(_farmer.chase_speed, Farmer.HURRY * 1.5, 0.01)
	assert_almost_eq(FarmsteadFarmer.CARRY_SPEED, Farmer.HURRY * 3.0, 0.01)


func test_he_sees_further_than_before() -> void:
	_farmer.tune_for_team(4)
	assert_true(_farmer.sees_player(Vector3(0.0, 0.0, -25.0), false, false), "in the dark")
	assert_true(_farmer.sees_player(Vector3(0.0, 0.0, -50.0), true, false), "with a torch on")
	assert_false(_farmer.sees_player(Vector3(0.0, 0.0, 25.0), false, false), "not behind him")
	assert_true(_farmer.sees_player(Vector3(0.0, 0.0, 3.0), false, false), "but he feels somebody at his back")


## Tuned for four; a smaller team meets a slower farmer who sees less far and less wide (owner, 2026-12-21).
func test_a_smaller_team_meets_a_slower_and_shorter_sighted_farmer() -> void:
	var last_speed: float = 0.0
	var last_sight: float = 0.0
	for count: int in [1, 2, 3, 4]:
		_farmer.tune_for_team(count)
		assert_almost_eq(_farmer.chase_speed, Farmer.HURRY * 1.5 * DifficultyTable.pace_for(count), 0.01, "run, %d" % count)
		assert_almost_eq(_farmer.sight_dark, FarmsteadFarmer.EYES_DARK * DifficultyTable.sight_for(count), 0.01, "sight, %d" % count)
		assert_almost_eq(_farmer.sight_half_angle, FarmsteadFarmer.EYES_HALF * DifficultyTable.sight_for(count), 0.01, "angle, %d" % count)
		assert_gt(_farmer.chase_speed, last_speed, "faster with %d" % count)
		assert_gt(_farmer.sight_lit, last_sight, "farther with %d" % count)
		last_speed = _farmer.chase_speed
		last_sight = _farmer.sight_lit
	_farmer.tune_for_team(1)
	assert_between(_farmer.chase_speed, 3.9, 4.4, "solo: slower than a sprint (5.2), faster than a walk (3.74)")
	assert_between(_farmer.sight_dark / FarmsteadFarmer.EYES_DARK, 0.6, 0.7, "solo sees 60-70 % as far")
	assert_false(_farmer.sees_player(Vector3(0.0, 0.0, -25.0), false, false), "solo: not 25 m off in the dark")


## The host counts the living players; a new count is taken between two hunts, never under a chase.
func test_he_counts_the_living_and_never_changes_under_a_chase() -> void:
	await wait_physics_frames(2)
	assert_eq(_farmer.team, 1, "one player")
	var friend: Player = _friend(YARD + Vector3(-30.0, 0.1, 0.0))
	await wait_physics_frames(2)
	assert_eq(_farmer.team, 2, "a friend joined")
	friend.is_dead = true
	await wait_physics_frames(2)
	assert_eq(_farmer.team, 1, "the dead do not count")
	friend.is_dead = false
	_farmer.selector.current = 1
	_farmer._enter(Zorka.State.CHASE, 0.0)
	await wait_physics_frames(2)
	assert_eq(_farmer.team, 1, "not under a chase")
	_farmer._enter(Zorka.State.PATROL, 0.0)
	await wait_physics_frames(2)
	assert_eq(_farmer.team, 2, "after it")


## Owner's playtest of 2026-12-21: he stopped in a chase without having caught anybody. He lunged from a standing
## wind-up and stood again to recover; now the lunge is a burst on the run.
func test_his_lunge_never_stops_him() -> void:
	_farmer.global_position = YARD
	_player.global_position = YARD + Vector3(0.0, 0.1, -6.0)
	_farmer.rotation.y = 0.0
	_farmer.selector.current = 1
	_farmer.set(&"_last_known", _player.global_position)
	_farmer._enter(Zorka.State.CHASE, 0.0)
	var lunged: bool = false
	for tick: int in 120:
		# The player backs away at a sprint, straight ahead of him.
		_player.global_position += Vector3(0.0, 0.0, -5.2 / 60.0)
		_player.velocity = Vector3.ZERO
		await wait_physics_frames(1)
		if _level.carry.is_on():
			break
		assert_false(_farmer.state in [Zorka.State.WINDUP, Zorka.State.RECOVER], "no standing wind-up or recovery")
		lunged = lunged or _farmer.is_lunging()
	assert_true(lunged, "he did lunge")


## Out of sight he does not stand where he saw them last and wait: for a moment he still knows where they ran.
func test_out_of_sight_he_goes_after_them_for_a_moment() -> void:
	_farmer.global_position = YARD
	_player.global_position = YARD + Vector3(0.0, 0.1, 12.0)
	_farmer.selector.current = 1
	_farmer.set(&"_last_known", YARD + Vector3(0.0, 0.0, -12.0))
	_farmer._enter(Zorka.State.CHASE, 0.0)
	_farmer.set(&"_lost_for", 0.5)
	var goal: Vector3 = _farmer._chase_goal(_player, false)
	assert_almost_eq(goal, _player.global_position, Vector3.ONE * 0.01, "a hunch: where they really are")
	_farmer.set(&"_lost_for", FarmsteadFarmer.HUNCH_SECONDS + 0.5)
	_farmer.set(&"_last_known", YARD + Vector3(0.5, 0.0, 0.0))
	_farmer._chase_goal(_player, false)
	assert_eq(_farmer.state, Zorka.State.SEARCH, "arrived where he lost them: he looks round at once")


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
	assert_true(_player.is_asleep and _player.input_locked, "shut in, they dream")
	assert_ne(_player.collision_layer, 0)
	assert_eq(_level.cages._bolts[1].seconds, FarmCages.PRY_SLOW_SECONDS, "while a friend is free it is slow work from inside")
	assert_ne(_level.cages._bolts[0].collision_layer, 0, "the friend can open it")
	friend.is_dead = true
	await wait_seconds(FarmCages.LOOK_EVERY + 0.1)
	assert_ne(_level.cages._bolts[1].collision_layer, 0)
	assert_eq(_level.cages._bolts[1].seconds, FarmCages.PRY_SECONDS, "nobody is left: the bolt gives sooner")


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
	assert_true(_farmer._is_left_alone(1), "still asleep behind the open door")
	_level.cages.dreams.wake(1)
	await wait_seconds(Dream.EYES_SHUT + 0.3)
	assert_false(_level.cages.is_held(1))
	assert_true(_farmer._is_left_alone(1), "for a moment he does not wait at the door of the cage")
	await wait_seconds(FarmCages.SPARED_MSEC / 1000.0)
	assert_false(_farmer._is_left_alone(1), "he hunts them again")
	assert_false(_player.input_locked)
	assert_false(_player.is_dead)
	assert_false((_player.get_node(^"%Flashlight") as Flashlight).locked_off)


func _last_catch(player: Player) -> FarmChoke:
	for time: int in FarmCages.CATCHES:
		assert_false(_level.cages.count_catch(player.get_multiplayer_authority()), "time %d" % (time + 1))
	_farmer._catch(player)
	return _level.carry.choke


## The scene goes on from here: nobody waits ten seconds for a test.
func _jump_to(choke: FarmChoke, stage: FarmChoke.Stage, seconds: float = 0.0) -> void:
	choke.clock = maxf(choke.clock, choke.starts_at(stage) + seconds)


func test_the_third_time_is_a_short_scare() -> void:
	assert_eq(FarmCages.CATCHES, 2, "twice a cage, then no more")
	var whole: PackedFloat32Array = FarmChoke.schedule(true)
	assert_between(whole[whole.size() - 1], 2.0, 3.0, "two or three seconds, not eighteen")
	_farmer.rotation.y = -PI / 2.0
	_player.rotation.y = -PI / 2.0
	var choke: FarmChoke = _last_catch(_player)
	assert_eq(_level.carry.phase, FarmCarry.Phase.CHOKE)
	assert_eq(choke.stage(), FarmChoke.Stage.TURN, "with their back to him")
	assert_true(_player.input_locked)
	assert_true(choke.is_in_group(MusicDirector.QUIET), "the score keeps quiet")
	await wait_until(func() -> bool: return choke.share(FarmChoke.Stage.CHOKE) > 0.4, 3.0)
	var to_him: Vector3 = (_farmer.global_position - choke.body.global_position) * Vector3(1.0, 0.0, 1.0)
	assert_gt((-choke.body.global_basis.z * Vector3(1.0, 0.0, 1.0)).normalized().dot(to_him.normalized()), 0.8, "turned to him")
	assert_gt(choke.body.global_position.y - _farmer.global_position.y, 0.6, "their feet are off the ground")
	assert_lt(choke.throat_place().distance_to(_farmer.global_transform * _farmer.rig().face()), 1.1, "before his face")
	assert_null(choke.camera, "they see it with their own eyes")
	assert_has(choke.heard, FarmChoke.SCREAM)
	assert_has(choke.heard, "choke")
	assert_false(choke.is_committed())
	assert_false(_player.is_dead)
	await wait_until(func() -> bool: return _player.is_dead, 3.0)
	assert_true(_player.is_dead)
	assert_has(choke.heard, "neck_snap")
	assert_null(_player.carrier)
	assert_false(_level.carry.is_on())
	await wait_until(func() -> bool: return choke.heard.has("body_drop"), 2.0)
	assert_has(choke.heard, "body_drop")
	assert_false(choke.is_in_group(MusicDirector.QUIET), "the body that stays keeps nothing quiet")
	assert_almost_eq(choke.body.global_position.y, _farmer.global_position.y, 0.25, "on the ground")
	assert_eq(_farmer.rig().choke, 0.0, "his hand is his own again")
	_player.set_dead(false)
	await wait_process_frames(3)
	assert_false(is_instance_valid(choke), "a checkpoint raises them: no second body")


func test_a_flare_saves_them_only_before_the_neck_breaks() -> void:
	var choke: FarmChoke = _last_catch(_player)
	_jump_to(choke, FarmChoke.Stage.CHOKE, 0.2)
	await wait_seconds(0.2)
	_farmer.on_stunned(3.0)
	await wait_process_frames(2)
	assert_false(_level.carry.is_on())
	assert_false(_player.is_dead)
	assert_false(_player.input_locked)
	assert_null(_player.carrier)
	assert_true((_player.get_node(^"%Body") as Node3D).visible)
	assert_false(is_instance_valid(choke))
	assert_true(_player.get_viewport().get_camera_3d() == _player.get_node(^"%Camera"), "their own eyes again")


func test_every_height_of_him_can_be_shot_at() -> void:
	var choke: FarmChoke = _last_catch(_player)
	await wait_until(func() -> bool: return choke.share(FarmChoke.Stage.CHOKE) > 0.3, 3.0)
	var face: Vector3 = _farmer.global_transform * _farmer.rig().face()
	for height: float in [0.6, 1.4, 1.9, 2.3, face.y - _farmer.global_position.y]:
		var at: Vector3 = _farmer.global_position.lerp(Vector3(face.x, _farmer.global_position.y, face.z), 0.7 if height > 1.65 else 0.0) + Vector3.UP * height
		# From the open side: the house stands two metres behind the other one.
		var from: Vector3 = at - _farmer.global_basis.x * 6.0
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + (at - from) * 1.5)
		var hit: Dictionary = _farmer.get_world_3d().direct_space_state.intersect_ray(ray)
		assert_eq(Inventory.stunnable_of(hit.get("collider") as Node), _farmer, "at %.1f m" % height)
	_farmer.on_stunned(3.0)
	await wait_physics_frames(3)
	assert_false(_level.carry.is_on(), "what the flare really does")
	assert_false(_player.is_dead)
	assert_false(is_instance_valid(choke))


func test_who_was_killed_starts_from_nothing() -> void:
	var choke: FarmChoke = _last_catch(_player)
	_jump_to(choke, FarmChoke.Stage.FALL, FarmChoke.FALL_SECONDS)
	await wait_seconds(0.8)
	assert_true(_player.is_dead)
	assert_true((_player.get_node(^"%Flashlight") as Flashlight).locked_off, "the dead light no torch")
	_player.set_dead(false)
	assert_false(_level.cages.count_catch(1), "a cage again")


func test_another_hunter_does_not_take_them_out_of_his_hand() -> void:
	_last_catch(_player)
	await wait_physics_frames(2)
	_farmer.yield_hunt()
	await wait_physics_frames(3)
	assert_true(_level.carry.is_choking())


func test_after_the_neck_a_flare_only_makes_him_drop_the_body() -> void:
	var choke: FarmChoke = _last_catch(_player)
	_jump_to(choke, FarmChoke.Stage.SNAP, FarmChoke.SNAP_AT + 0.02)
	# Drawn frames: the body hangs from his hand only after a pose of his.
	await wait_process_frames(6)
	_farmer.on_stunned(3.0)
	assert_true(_player.is_dead)
	assert_false(_level.carry.is_on())
	assert_false(_level.cages.catches.has(1), "raised at once, they start from nothing")
	# At once: under load a few frames are long enough for the whole fall.
	await wait_process_frames(1)
	assert_gt(choke.body.global_position.y - _farmer.global_position.y, 0.4, "they fall, they are not put down")
	await wait_seconds(1.2)
	assert_has(choke.heard, "body_drop")


func test_a_friend_who_leaves_in_his_hand_takes_the_scene_with_them() -> void:
	var friend: Player = _friend(YARD + Vector3(0.0, 0.1, 2.0))
	await wait_physics_frames(2)
	var choke: FarmChoke = _last_catch(friend)
	_jump_to(choke, FarmChoke.Stage.CHOKE, 0.2)
	await wait_seconds(0.2)
	friend.remove_from_group(&"players")
	_level.carry._on_peer_left(FRIEND)
	await wait_process_frames(2)
	assert_false(is_instance_valid(choke))
	assert_eq(_farmer.rig().choke, 0.0)
	assert_eq(_farmer.state, Zorka.State.PATROL)


func test_a_flare_makes_him_drop_whom_he_carries() -> void:
	_farmer._catch(_player)
	await wait_seconds(FarmCarry.SCREAM_SECONDS + FarmCarry.GRAB_SECONDS + 0.5)
	_farmer.on_stunned(3.0)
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


## Caught from behind they are turned round and have to look at him while he screams.
func test_the_first_time_he_screams_in_their_face() -> void:
	_farmer.rotation.y = -PI / 2.0
	_player.global_position = _farmer.global_position + Vector3(1.6, 0.1, 0.0)
	_player.rotation.y = -PI / 2.0
	await wait_physics_frames(2)
	_farmer._catch(_player)
	assert_eq(_level.carry.phase, FarmCarry.Phase.SCREAM)
	assert_has(_farmer.throat.heard, "roar_1")
	await wait_seconds(FarmCarry.FACED_AFTER + 0.25)
	var to: Vector3 = (_farmer.global_position - _player.global_position) * Vector3(1.0, 0.0, 1.0)
	assert_gt((-_player.global_basis.z).dot(to.normalized()), 0.95, "face to face")
	assert_gt(_player.get_pitch(), 0.2, "up at him")
	await wait_until(func() -> bool: return _level.carry.phase == FarmCarry.Phase.GRAB, 1.0)
	assert_has(_farmer.throat.heard, "grunt")


func test_he_may_drag_them_by_a_leg_to_the_same_cage() -> void:
	_level.carry.by_leg_chance = 1.0
	_farmer._catch(_player)
	assert_not_null(_level.carry.get_node_or_null(^"FaceScream"), "the picture tears for whoever is caught")
	await wait_until(func() -> bool: return _level.carry.phase == FarmCarry.Phase.RUN, 3.0)
	await wait_seconds(0.5)
	assert_eq(_level.carry.seat.pose, CarrySeat.Pose.DRAG)
	assert_lt(_player.global_position.distance_to(_farmer.global_position), 2.0, "right behind him")
	assert_null(_level.carry.get_node_or_null(^"FaceScream"), "over by now")
	await wait_until(_is_put_away, 20.0)
	assert_true(_is_put_away())
	assert_false(_level.cages.is_outside(_player.global_position, 0))


func test_a_level_that_goes_while_he_carries_somebody_leaves_them_whole() -> void:
	_farmer._catch(_player)
	await wait_seconds(FarmCarry.SCREAM_SECONDS + FarmCarry.GRAB_SECONDS + 0.3)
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
	# His back to the open yard: the house stands two metres to the other side.
	_farmer.rotation.y = PI
	_player.global_position = _farmer.global_position + Vector3(0.0, 0.0, -3.4)
	await wait_physics_frames(2)
	assert_true(_farmer._has_line_of_sight(_player))
	(_player.get_node(^"%Stance") as Stance).is_crouched = true
	assert_false(_farmer._has_line_of_sight(_player))


## Whoever is in a cage is no prey: the one left free meets a farmer tuned for one.
func test_the_caged_do_not_count() -> void:
	var friend: Player = _friend(YARD + Vector3(-30.0, 0.1, 0.0))
	await wait_physics_frames(2)
	assert_eq(_farmer.team, 2)
	_farmer.is_out_of_play = func(peer: int) -> bool: return peer == FRIEND
	await wait_physics_frames(2)
	assert_eq(_farmer.team, 1, "the friend is caged")
	friend.queue_free()


## Frightened to the top by the catch, alone, with a bolt that takes as long as a heart holds: they get out alive.
func test_fear_does_not_kill_a_prisoner() -> void:
	var stress: StressDirector = add_child_autofree(StressDirector.new())
	stress.forced_active = true
	_farmer.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = _level.cages.bed(0)
	await wait_physics_frames(3)
	stress._meter(1).add(StressMeter.MAXIMUM)
	assert_gt(stress.value_of(1), 95.0)
	_level.cages.shut_in(1, 0)
	await wait_seconds(FarmCages.LOOK_EVERY + 0.2)
	assert_lte(stress.value_of(1), FarmCages.STRESS_AT_MOST + 3.0)
	stress._meter(1).at_top = StressMeter.HEART_SECONDS - 0.5
	stress.add_stress(1, 30.0)
	await wait_seconds(1.2)
	assert_false(_player.is_dead)
	assert_true(_level.cages.is_held(1))


## One of two and three of four dead (a death does not take the team back): the last one alive, caged, works the bolt
## loose with a real hold of the key and is free.
func test_the_last_one_alive_gets_out_of_the_cage(dead: int = use_parameters([1, 3])) -> void:
	_farmer.process_mode = Node.PROCESS_MODE_DISABLED
	var friends: Array[Player] = []
	for index: int in dead:
		var friend: Player = PLAYER.instantiate()
		friend.name = str(FRIEND + index)
		friend.set_multiplayer_authority(FRIEND + index)
		add_child_autofree(friend)
		friend.global_position = YARD + Vector3(-20.0 - 2.0 * index, 0.1, 0.0)
		friends.append(friend)
	_player.global_position = _level.cages.bed(0)
	await wait_physics_frames(3)
	_level.cages.shut_in(1, 0)
	await wait_seconds(FarmCages.LOOK_EVERY + 0.1)
	var bolt: RepairPoint = _level.cages._bolts[1]
	assert_ne(bolt.collision_layer, 0)
	bolt.interactable().progress = 0.4
	for friend: Player in friends:
		assert_eq(bolt.interactable().hold_seconds, FarmCages.PRY_SLOW_SECONDS, "somebody is still free")
		friend.is_dead = true
		await wait_seconds(FarmCages.LOOK_EVERY + 0.1)
	assert_eq(bolt.interactable().hold_seconds, FarmCages.PRY_SECONDS, "nobody is left to open it")
	assert_almost_eq(bolt.interactable().progress, 0.4, 0.001, "what was done stays done")
	bolt.start_over()
	# Whoever is put in there sleeps, and the dream ends by itself.
	_level.cages.dreams._sleepers[1].asleep_for = DreamRules.LONGEST - 0.5
	await wait_until(func() -> bool: return not _level.cages.dreams.is_asleep(1), 5.0)
	assert_false(_level.cages.dreams.is_asleep(1), "awake again")
	var camera: Camera3D = _player.get_node(^"%Camera") as Camera3D
	_player.global_position = Vector3(12.6, _player.global_position.y, -71.0)
	await wait_physics_frames(2)
	var to: Vector3 = (bolt.get_child(0) as Node3D).global_position - camera.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	(_player.get_node(^"%Head") as Node3D).rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await wait_physics_frames(3)
	Input.action_press(&"interact")
	await wait_until(func() -> bool: return not _level.cages.is_held(1), FarmCages.PRY_SECONDS + 3.0)
	Input.action_release(&"interact")
	assert_false(_level.cages.is_held(1), "out by themselves")
	assert_false(_player.is_dead)
	_level.cages.open(0)
	await wait_seconds(0.6)


## How near the skin of his body is to a point (metres), as his bones have it now.
func _skin_to(point: Vector3) -> float:
	var mesh: MeshInstance3D = _farmer.find_children("farmer_body", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skeleton: Skeleton3D = mesh.get_node(mesh.skeleton) as Skeleton3D
	# What moves him is only there while the skeleton is posed.
	await skeleton.skeleton_updated
	var binds: Array[Transform3D] = []
	for bind: int in mesh.skin.get_bind_count():
		var bone: int = mesh.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
		binds.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
	var nearest: float = INF
	for surface: int in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var each: int = bones.size() / points.size()
		for index: int in points.size():
			var at: Vector3 = Vector3.ZERO
			for slot: int in each:
				at += binds[bones[index * each + slot]] * points[index] * weights[index * each + slot]
			points[index] = at
		for first: int in range(0, order.size(), 3):
			var a: Vector3 = points[order[first]]
			var b: Vector3 = points[order[first + 1]]
			var c: Vector3 = points[order[first + 2]]
			for spot: Vector3 in [a, b, c, (a + b) / 2.0, (b + c) / 2.0, (c + a) / 2.0, (a + b + c) / 3.0] as Array[Vector3]:
				nearest = minf(nearest, spot.distance_to(point))
	# The test goes on outside of the signal: it may free him.
	await get_tree().process_frame
	return nearest


func test_the_eyes_on_his_shoulder_stay_out_of_his_back_when_he_bends() -> void:
	_farmer._catch(_player)
	await wait_until(func() -> bool: return _level.carry.phase == FarmCarry.Phase.RUN, 4.0)
	_farmer.set_physics_process(false)
	for ceiling: float in [INF, 2.6, 2.1]:
		for tick: int in 90:
			_farmer.rig().drive(1.0 / 60.0, 0.0, ceiling)
			if tick % 3 == 0:
				await wait_physics_frames(1)
		await wait_process_frames(2)
		var eyes: Vector3 = _level.carry.seat.eye_place()
		var room: float = await _skin_to(eyes)
		gut.p("under %.1f m: %.2f m from his skin" % [ceiling, room])
		assert_gt(room, 0.15, "under %.1f m" % ceiling)
		assert_lt(eyes.distance_to(_farmer.global_transform * _farmer.rig().shoulder()), 1.0, "still on him under %.1f m" % ceiling)


func test_a_wall_behind_him_does_not_cut_through_their_eyes() -> void:
	_farmer._catch(_player)
	await wait_until(func() -> bool: return _level.carry.phase == FarmCarry.Phase.RUN, 4.0)
	_farmer.set_physics_process(false)
	await wait_seconds(0.5)
	var seat: CarrySeat = _level.carry.seat
	var out: Vector3 = _farmer.global_basis.z
	var wall: StaticBody3D = StaticBody3D.new()
	wall.name = "TestWall"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.0, 4.0, 0.1)
	shape.shape = box
	wall.add_child(shape)
	_level.add_child(wall)
	# Its near side is where the eyes are.
	wall.global_transform = Transform3D(_farmer.global_basis, seat.eye_place() + out * 0.05)
	await wait_seconds(0.5)
	assert_lt((seat.eye_place() - wall.global_position).dot(out), -0.05 - 0.1, "on his side of it, with some room")
	wall.queue_free()
	await wait_seconds(0.7)
	assert_almost_eq(seat.eye_place(), seat._wanted_eyes(), Vector3.ONE * 0.03, "and back again")


func test_who_falls_does_not_look_through_their_own_chest() -> void:
	_level.carry.by_leg_chance = 1.0
	_farmer._catch(_player)
	await wait_until(func() -> bool: return _level.carry.seat.up > 0.3, 4.0)
	await wait_process_frames(1)
	var body: GeometryInstance3D = _player.animator._own_meshes[0]
	var left_out: Vector4 = body.get_instance_shader_parameter(&"psx_hide_sphere") as Vector4
	assert_lt(Vector3(left_out.x, left_out.y, left_out.z).distance_to(_player.camera().global_position), 0.15)
	assert_gt(left_out.w, 0.3)
