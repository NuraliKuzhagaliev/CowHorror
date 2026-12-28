extends GutTest
## A bottle that bursts at his feet makes the farmer let a friend go (`FarmCarry.startle`): once for each of them.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7
const YARD: Vector3 = Vector3(60.0, 0.1, -70.0)
const BOTTLE: float = 20.0

var _level: Node3D
## The one he has got, and the one who throws.
var _player: Player
var _friend: Player
var _farmer: FarmsteadFarmer
var _carry: FarmCarry
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = YARD + Vector3(1.6, 0.1, 0.0)
	_friend = PLAYER.instantiate()
	_friend.name = str(FRIEND)
	_friend.set_multiplayer_authority(FRIEND)
	add_child_autofree(_friend)
	_friend.global_position = YARD + Vector3(-3.0, 0.1, 9.0)
	_farmer = _level.hunters.farmer
	_carry = _level.carry
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_carry.by_leg_chance = 0.0
	_level.hunters.wake_farmer(YARD)
	await wait_physics_frames(2)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _carried_off() -> void:
	_farmer._catch(_player)
	await wait_until(func() -> bool: return _carry.phase == FarmCarry.Phase.RUN, 4.0)


func _burst(metres: float, radius: float = BOTTLE) -> void:
	NoiseSystem.report(_farmer.global_position + Vector3(metres, 0.0, 0.0), radius, NoiseSystem.Kind.ITEM)


func test_at_his_feet_it_frees_a_friend_and_the_catch_does_not_count() -> void:
	watch_signals(_carry)
	await _carried_off()
	assert_eq(_level.cages.catches[1], 1)
	var high: float = _carry.seat.up
	_burst(1.5)
	assert_eq(_carry.phase, FarmCarry.Phase.STARTLED)
	var stopped: Vector3 = _farmer.global_position
	await wait_physics_frames(24)
	assert_lt(_carry.seat.up, high * 0.8, "they slide off him")
	assert_lt(_farmer.global_position.distance_to(stopped), 0.6, "he stops dead")
	await wait_until(func() -> bool: return not _carry.is_on(), 2.0)
	assert_null(_player.carrier)
	assert_eq(_level.cages.catches[1], 0)
	assert_signal_emitted(_carry, "slipped")
	assert_true(_farmer._is_left_alone(1), "he has no eyes for them for a moment")
	await wait_physics_frames(6)
	assert_true(_farmer.wary_level == FarmerWary.NEARLY or _farmer.is_hunting(), "but for whoever threw it")
	assert_true(_farmer.wary_peer == FRIEND or _farmer.selector.current == FRIEND)


func test_it_works_once_for_each() -> void:
	await _carried_off()
	_burst(1.5)
	await wait_until(func() -> bool: return not _carry.is_on(), 2.0)
	await _carried_off()
	assert_eq(_carry.phase, FarmCarry.Phase.RUN)
	_burst(1.5)
	assert_eq(_carry.phase, FarmCarry.Phase.RUN, "he knows it now")
	_level.cages.reset()
	assert_false(_level.cages.was_dropped(1), "after a checkpoint he does not")


func test_too_far_too_quiet_or_no_thing_at_all_does_not() -> void:
	await _carried_off()
	_burst(6.0)
	_burst(1.0, 5.0)
	NoiseSystem.report(_farmer.global_position, 60.0, NoiseSystem.Kind.VOICE, FRIEND)
	assert_eq(_carry.phase, FarmCarry.Phase.RUN)


func test_when_the_story_takes_them_no_bottle_helps() -> void:
	_carry.is_story = true
	await _carried_off()
	_burst(1.0)
	assert_eq(_carry.phase, FarmCarry.Phase.RUN)


func test_the_last_time_no_bottle_helps() -> void:
	_level.cages.catches[1] = FarmCages.CATCHES
	_farmer._catch(_player)
	assert_eq(_carry.phase, FarmCarry.Phase.CHOKE)
	_burst(1.0)
	assert_eq(_carry.phase, FarmCarry.Phase.CHOKE)


func test_a_real_bottle_from_the_woodpile_does_it() -> void:
	var bottle: WorldItem = (_level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items["BottleWoodpile"]
	assert_true(bottle.data.breaks)
	_farmer._catch(_player)
	await wait_until(func() -> bool: return _carry.phase == FarmCarry.Phase.GRAB, 2.0)
	bottle.throw(_farmer.global_position + Vector3(0.9, 2.2, 0.9), Vector3(0.0, -9.0, 0.0))
	await wait_until(func() -> bool: return _carry.phase == FarmCarry.Phase.STARTLED, 1.0)
	assert_eq(_carry.phase, FarmCarry.Phase.STARTLED)
	await wait_physics_frames(2)
	assert_eq(bottle.state, WorldItem.State.CONSUMED, "in pieces")


func test_after_a_checkpoint_somebody_startled_away_is_whole() -> void:
	await _carried_off()
	_burst(1.0)
	_carry.drop()
	assert_false(_carry.is_on())
	assert_null(_player.carrier)
	assert_eq(_farmer.rig().carry, 0.0)
