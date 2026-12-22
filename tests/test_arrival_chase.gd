extends GutTest
## The way in at the start of chapter 2 (`ArrivalChase`): she is behind them, does not catch them, stops at the fence,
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
	_level.story.set_state({"phase": FarmsteadStory.Phase.ARRIVE})
	await wait_physics_frames(4)
	assert_true(_cow().visible)
