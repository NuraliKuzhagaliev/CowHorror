extends GutTest
## Somebody who runs ahead by the river on foot takes nobody into the night with them, before the ride or on it, and nobody
## is stuck there for it: as soon as all of them are over the line the night comes.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TICK: float = 0.1

var _level: Node3D
var _story: RiversideStory
var _runner: Player
var _other: Player


func before_each() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_level.set_physics_process(false)
	_story = _level.story
	_story.set_physics_process(false)
	_runner = _join("1")
	_other = _join("2")
	_other.position.x += 2.0
	await wait_physics_frames(4)


func after_each() -> void:
	_runner.free()
	_other.free()
	_level.free()


func _join(called: String) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = called
	player.position = _level.spawn_point
	add_child(player)
	player.set_physics_process(false)
	return player


func _far_ahead() -> Vector3:
	return Vector3(-9.0, 1.0, _level.LAST_Z - 4.0)


func _ticks(seconds: float) -> void:
	for step: int in int(seconds / TICK):
		_level._physics_process(TICK)


func test_a_runner_on_foot_takes_nobody_into_the_night() -> void:
	_runner.global_position = _far_ahead()
	for phase: RiversideStory.Phase in [RiversideStory.Phase.GATHER, RiversideStory.Phase.RIDE] as Array[RiversideStory.Phase]:
		_story.phase = phase
		assert_false(_level._is_somebody_at_the_last(), str(RiversideStory.Phase.find_key(phase)))
		_ticks(5.0)
		assert_false(_level.get(&"_is_cutting") or _level.is_night)


func test_a_rider_at_the_last_does_and_only_on_the_ride() -> void:
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.return_to(_far_ahead())
	bike.seat(_runner)
	_runner.global_position = _far_ahead()
	_story.phase = RiversideStory.Phase.RIDE
	assert_true(_level._is_somebody_at_the_last())
	_story.phase = RiversideStory.Phase.GATHER
	assert_false(_level._is_somebody_at_the_last())
	bike.release_rider(1)


func test_all_over_on_foot_before_the_ride_come_to_the_night_and_his_half_bar_is_put_away() -> void:
	_story.phase = RiversideStory.Phase.GATHER
	_story._gather_step = RiversideStory.GatherStep.BAR
	_story.half.offer(_other)
	assert_eq(_story.half.step, HalfBar.Step.HELD_OUT)
	_runner.global_position = _far_ahead()
	_ticks(1.0)
	assert_false(_level.get(&"_is_cutting"), "one of two")
	_other.global_position = _far_ahead() + Vector3(1.5, 0.0, 2.0)
	_ticks(0.2)
	await wait_until(func() -> bool: return _story.phase == RiversideStory.Phase.FAR_RIDE, 5.0)
	assert_eq(_story.phase, RiversideStory.Phase.FAR_RIDE)
	assert_eq(_story.half.step, HalfBar.Step.GONE)
	await wait_seconds(0.5)
	assert_lt(_story.friend.left_palm().y, _story.friend.global_position.y + 1.2, "his hand is down again")


## Away from the keyboard at the start, and the other is at the end already: the sleeper is brought there.
func test_whoever_sleeps_at_the_start_does_not_keep_the_runner_there() -> void:
	_story.phase = RiversideStory.Phase.GATHER
	_runner.global_position = _far_ahead()
	_ticks(TeamPatience.SECONDS - 2.0)
	assert_false(_level.is_night)
	_ticks(4.0)
	await wait_until(func() -> bool: return _story.phase == RiversideStory.Phase.FAR_RIDE, 5.0)
	assert_eq(_story.phase, RiversideStory.Phase.FAR_RIDE)
