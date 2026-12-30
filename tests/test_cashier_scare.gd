extends GutTest
## S1, the cashier who catches them (docs/SCARES.md), by itself in the level: whoever turns round gets it sooner, a palm fetches
## whoever does not; a late guest, somebody who leaves in the middle, a pause and the soft mode do it no harm; he counts one
## more than there are; the hall goes dark behind them. What the story makes of it is in test_station_shop.gd.

var _level: Node3D
var _story: RiversideStory
var _scare: CashierScare
var _player: Player
var _mate: Player


func before_each() -> void:
	ScareKit.forget_seized()
	_level = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	_story = _level.get(&"story") as RiversideStory
	_story.set_physics_process(false)
	_story.intro.end()
	_scare = _story.scare
	_player = _add_player("1", 1576.7, -99.3)
	await wait_physics_frames(3)


func after_each() -> void:
	Settings.scares = Settings.Scares.FULL
	if is_instance_valid(_mate):
		_mate.free()
	_player.free()
	_level.free()
	AudioMix.set_hush(0.0)
	await wait_process_frames(1)


func _add_player(called: String, x: float, z: float) -> Player:
	var made: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	made.name = called
	made.position = _model(x, z)
	add_child(made)
	return made


func _model(x: float, z: float) -> Vector3:
	return RiversideKit.to_world(Vector3(x, 9.25, z))


func _reaches(state: CashierScare.State, seconds: float) -> bool:
	for tick: int in int(seconds * 60.0):
		if _scare.state == state:
			return true
		await wait_physics_frames(1)
	return _scare.state == state


func _face(way: Vector3) -> void:
	_player.rotation.y = atan2(-way.x, -way.z)


## To the glass of the door, with him behind the back.
func _catch() -> void:
	_face(RiversideKit.to_world(CashierScare.DOOR_AT) - _player.global_position)
	_scare.catch_them([] as Array[Player], _player)


func test_whoever_turns_round_has_him_before_them_sooner_than_the_palm() -> void:
	_catch()
	assert_true(await _reaches(CashierScare.State.BEHIND, CashierScare.STANDS + 0.4))
	assert_false(_scare.power.is_on, "the lamps are out")
	assert_eq(_scare.power.running(), 0, "and the fridges still")
	assert_true(_scare.mirror.is_on, "the glass shows what stands behind them")
	assert_eq(_scare._cashier.face.open, 0.0, "with his mouth shut")
	await wait_physics_frames(20)
	assert_eq(_scare.state, CashierScare.State.BEHIND, "nothing comes while they look into the glass")
	_face(_scare._spot - _player.global_position)
	assert_true(await _reaches(CashierScare.State.HIT, 0.2))
	assert_false(_scare._by_hand)
	await wait_physics_frames(12)
	assert_eq(_scare._cashier.face.open, 1.0, "as wide as it goes")
	assert_true(await _reaches(CashierScare.State.STANDING, CashierScare.FACE + 0.3))
	assert_eq(_scare._cashier.face.open, 0.0)
	assert_true(_scare.power.is_on)
	assert_false(_player.feet_locked, "they can walk again")


func test_a_palm_fetches_whoever_does_not_turn() -> void:
	_catch()
	assert_true(await _reaches(CashierScare.State.HIT, CashierScare.STANDS + CashierScare.HAND + 0.4))
	assert_true(_scare._by_hand)
	assert_true(await _reaches(CashierScare.State.STANDING, CashierScare.FACE + CashierScare.BY_HAND + 0.4))
	assert_lte(CashierScare.FACE + CashierScare.BY_HAND, 1.5, "the look is held no longer than that")


func test_in_a_pause_he_waits() -> void:
	_catch()
	assert_true(await _reaches(CashierScare.State.BEHIND, CashierScare.STANDS + 0.4))
	GameClock.stop(get_tree())
	var clock: float = _scare.clock
	for frame: int in 40:
		await get_tree().process_frame
	assert_eq(_scare.state, CashierScare.State.BEHIND)
	assert_almost_eq(_scare.clock, clock, 0.02)
	GameClock.go(get_tree())
	assert_true(await _reaches(CashierScare.State.STANDING, CashierScare.longest()), "and goes on")


func test_whoever_leaves_in_the_middle_leaves_it_to_the_next() -> void:
	_mate = _add_player("2", 1576.4, -99.4)
	await wait_physics_frames(2)
	_scare.catch_them([] as Array[Player], _mate)
	assert_eq(_scare.victim_id, 2)
	assert_true(await _reaches(CashierScare.State.BEHIND, CashierScare.STANDS + 0.4))
	_mate.free()
	await wait_physics_frames(3)
	assert_eq(_scare.victim_id, 1, "the one who is left")
	assert_true(await _reaches(CashierScare.State.STANDING, CashierScare.longest()))


func test_when_the_hall_is_empty_the_light_comes_back_all_the_same() -> void:
	_catch()
	assert_true(await _reaches(CashierScare.State.BEHIND, CashierScare.STANDS + 0.4))
	_player.global_position = _model(1577.0, -80.0)
	_scare.victim_id = 0
	assert_true(await _reaches(CashierScare.State.STANDING, 0.5))
	assert_true(_scare.power.is_on)


func test_a_late_guest_gets_the_end_and_not_the_hit() -> void:
	# This machine plays the guest here: what the host decides in the meantime is not its business.
	_scare.set_physics_process(false)
	_scare._apply_state(CashierScare.State.HIT, 0.3, 2, _model(1576.9, -100.0))
	assert_false(_scare.power.is_on, "it is as dark for them as for the others")
	await wait_process_frames(6)
	assert_eq(_scare._cashier.face.open, 0.0, "nobody screams at them out of nothing")
	_scare._apply_state(CashierScare.State.STANDING, 1.0, 2, _model(1576.9, -100.0))
	assert_true(_scare.power.is_on)
	assert_eq(AudioMix.hush(), 0.0, "and no heart in their ears")


func test_the_soft_mode_takes_no_look_and_keeps_him_smaller() -> void:
	Settings.scares = Settings.Scares.SOFT
	_catch()
	assert_true(await _reaches(CashierScare.State.HIT, CashierScare.STANDS + CashierScare.HAND + 0.4))
	assert_eq(_scare._kit._look_left, 0.0, "nobody turns their head for them")
	assert_true(await _reaches(CashierScare.State.STANDING, 1.5))


func test_he_counts_everybody_arman_and_one_more() -> void:
	_mate = _add_player("2", 1577.4, -100.4)
	await wait_physics_frames(2)
	watch_signals(_scare)
	_scare._count_them()
	assert_eq(_scare._counted.size(), 4)
	assert_eq(_scare._counted[3], CashierScare.NOBODY, "the last one is not there")
	assert_has(_scare._counted, CashierScare.ARMAN)
	var last: Vector3 = _scare._place_of(3)
	for who: Vector3 in [_player.global_position, _mate.global_position, _story.friend.global_position]:
		assert_gt(Vector2(last.x - who.x, last.z - who.z).length(), 0.5, "past all of them")
	assert_true(await _reaches(CashierScare.State.AT_COUNTER, 8.0))
	assert_has(_story.narrator.heard, CashierScare.DOES_NOT_ADD_UP)
	assert_signal_emit_count(_scare, "at_counter", 1)


func test_the_hall_goes_dark_when_all_are_far_enough_off() -> void:
	_scare.skip()
	var team: Array[Player] = [_player]
	_scare.watch_them_leave(team)
	assert_eq(_scare.state, CashierScare.State.AT_COUNTER, "not while somebody is there")
	_player.global_position = _model(1577.0, -78.0)
	_scare.watch_them_leave(team)
	assert_eq(_scare.state, CashierScare.State.LEAVING)
	await wait_seconds(CashierScare.ROWS_OUT[1] + 0.3)
	var figure: Node3D = _scare._cashier.figure
	assert_true(figure.visible)
	assert_lt(figure.global_position.distance_to(RiversideKit.to_world(CashierScare.AT_THE_GLASS)), 0.05, "at the last lit glass")
	await wait_seconds(CashierScare.ROWS_OUT[2] - CashierScare.ROWS_OUT[1])
	assert_false(figure.visible, "and then nobody")
	assert_true(_scare.power._pane.visible, "the glass is the artist's again")


func test_the_man_on_the_monitor_stands_nowhere_in_the_shop() -> void:
	var monitor: TillMonitor = _scare.monitor
	for node: Node in monitor._man.find_children("*", "MeshInstance3D", true, false):
		assert_eq((node as MeshInstance3D).layers, TillMonitor.MAN_LAYER)
	assert_eq(_player.camera().cull_mask & TillMonitor.MAN_LAYER, 0, "their own eyes never see him")
