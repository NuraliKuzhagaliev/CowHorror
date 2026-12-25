extends GutTest
## The way in at the start of chapter 2 (`ArrivalChase`): she is behind them, does not catch them as long as they go on, stops at the fence,
## goes into the corn, and two seconds later the bell rings.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _chase: ArrivalChase


func before_each() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = _level.spawn_point
	_player.set_physics_process(false)
	_chase = _level.story._chase


func _cow() -> N1Zorka:
	return _level.hunters.cow


func test_she_is_behind_them_all_the_way_and_stops_at_the_fence() -> void:
	watch_signals(_chase)
	await wait_physics_frames(4)
	assert_true(_cow().visible, "the chase goes on from the steppe")
	assert_eq(_cow().leg_length, Zorka.GIANT_LEGS, "in the same body")
	assert_gt(_cow().global_position.z, _player.global_position.z + 12.0)
	var nearest: float = INF
	var spent: float = 0.0
	while spent < 11.0:
		await wait_physics_frames(1)
		spent += 1.0 / 60.0
		_player.global_position.z = maxf(_player.global_position.z - 9.0 / 60.0, 5.0)
		nearest = minf(nearest, _cow().global_position.distance_to(_player.global_position))
	assert_gt(nearest, 5.0, "she catches nobody here")
	assert_lt(nearest, 15.0, "but she is close")
	await wait_until(func() -> bool: return _chase.state >= ArrivalChase.State.STAND, 12.0)
	assert_eq(_chase.state, ArrivalChase.State.STAND)
	assert_almost_eq(_cow().global_position.z, SteppeKit.marker(_level.farm, "trigger_cow_stop_fence").z, 3.5)
	await wait_until(func() -> bool: return _chase.state == ArrivalChase.State.DONE, 8.0)
	assert_signal_emit_count(_chase, "rang", 1)
	assert_false(_player.is_dead)


func test_inside_from_the_start_there_is_no_chase() -> void:
	_player.global_position = FarmsteadStory.SPAWN_BY_TRUCK
	await wait_physics_frames(6)
	assert_eq(_chase.state, ArrivalChase.State.DONE)
	assert_false(_cow().visible)


func test_she_closes_up_but_near_them_only_creeps() -> void:
	assert_eq(ArrivalChase.pace(60.0), FarmHunters.COW_SPEED)
	assert_eq(ArrivalChase.pace(10.0), ArrivalChase.CREEP)


## A checkpoint of the arrival brings her back, a later one does not.
func test_a_checkpoint_sets_the_chase_again() -> void:
	await wait_physics_frames(4)
	_level.story.set_state({"phase": FarmsteadStory.Phase.SEARCH})
	assert_eq(_chase.state, ArrivalChase.State.DONE)
	assert_eq(_cow().leg_length, 0.0, "not the body of that chase")
	_level.story.set_state({"phase": FarmsteadStory.Phase.ARRIVE})
	await wait_physics_frames(4)
	assert_true(_cow().visible)


## Whoever stands about on the way so that she has to wait is warned, and then hers.
func test_one_who_dawdles_on_the_way_is_hers_after_a_warning() -> void:
	await wait_physics_frames(4)
	var team: Array[Player] = [_player]
	_player.global_position.z -= 30.0
	_chase.state = ArrivalChase.State.CHASE
	_cow().global_position = _player.global_position + Vector3(0.0, 0.0, 6.0)
	for step: int in int((ArrivalChase.WARNS_AFTER - 1.0) / 0.1):
		_chase._lose_patience(0.1, team)
	assert_false(_chase._warned)
	assert_false(_level.hunters.is_hunting())
	for step: int in 20:
		_chase._lose_patience(0.1, team)
	assert_true(_chase._warned, "she roars")
	assert_false(_level.hunters.is_hunting(), "and only then")
	for step: int in int((ArrivalChase.TAKES_AFTER - ArrivalChase.WARNS_AFTER) / 0.1):
		_chase._lose_patience(0.1, team)
	assert_true(_level.hunters.is_hunting())
	assert_eq(_level.hunters.prey(), _player)


func test_at_the_gap_she_does_not_lose_her_patience() -> void:
	await wait_physics_frames(4)
	var team: Array[Player] = [_player]
	_player.global_position = _level.gap_point + Vector3(0.0, 0.1, 3.0)
	for step: int in 300:
		_chase._lose_patience(0.1, team)
	assert_false(_level.hunters.is_hunting(), "that is the business of the gap rule")


## However the chase ended, once she is out of sight she is the cow of the farm again.
func test_out_of_sight_she_loses_the_long_legs() -> void:
	await wait_physics_frames(4)
	assert_eq(_cow().leg_length, Zorka.GIANT_LEGS)
	_chase.state = ArrivalChase.State.DONE
	await wait_physics_frames(3)
	assert_eq(_cow().leg_length, Zorka.GIANT_LEGS, "not while she is there")
	_level.hunters.stage.cut()
	await wait_physics_frames(3)
	assert_eq(_cow().leg_length, 0.0)
	assert_false(_cow().form.is_combat())
