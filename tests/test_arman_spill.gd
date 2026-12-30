extends GutTest
## Arman comes off his bike once before the fence, and is pulled up by the wrist or gets up by himself.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: RiversideStory
var _player: Player


func before_each() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(4)
	_story = _level.story
	_story.intro.end()
	_level.begin_at_night()
	_story.friend.mount()
	_story._go(RiversideStory.ROUTE_BACK, RiversideStory.RIDE_SPEED, RiversideStory.Phase.TO_BRIDGE)
	_story.friend.distance = PathWalker.length(_story._route) - 12.0
	_player.global_position = PathWalker.point_at(_story._route, PathWalker.length(_story._route) - 3.0) + Vector3(1.6, 0.4, 0.0)


func after_each() -> void:
	_player.free()
	_level.free()


func test_he_falls_and_is_pulled_up() -> void:
	await wait_until(func() -> bool: return _story.spill.step == ArmanSpill.Step.LIES, 8.0)
	assert_eq(_story.spill.step, ArmanSpill.Step.LIES)
	assert_true(_story.gate.may_be_moved(), "nobody has to wait for him")
	await wait_seconds(0.8)
	_player.global_position = _story.spill._ground * Vector3(0.0, 0.2, 1.6)
	(_story.spill._body.get_node(^"Interactable") as Interactable).interact(_player)
	assert_eq(_story.spill.helper, 1)
	await wait_seconds(0.5)
	assert_eq(_story.spill._closed, 1.0)
	await wait_until(func() -> bool: return not _story.spill.is_on(), 3.0)
	assert_false(_story.friend.is_taken)
	assert_almost_eq(_story.friend.global_basis.y.y, 1.0, 0.01, "he stands")
	_story.gate.open_at_once()
	await wait_until(func() -> bool: return _story.phase == RiversideStory.Phase.CROSSING, 8.0)
	assert_eq(_story.phase, RiversideStory.Phase.CROSSING)
	assert_true(_story.friend.is_walking_bike)
	assert_null(_story.friend.parked_bike(), "it is in his hands again")


func test_nobody_helps_and_he_does_the_fence_himself_as_before() -> void:
	await wait_until(func() -> bool: return _story.spill.step == ArmanSpill.Step.LIES, 8.0)
	await wait_until(func() -> bool: return not _story.spill.is_on(), ArmanSpill.LIES_FOR + 3.0)
	assert_false(_story.spill.is_on())
	assert_eq(_story.spill.helper, 0)
	_story._is_at_gate = true
	await wait_until(func() -> bool: return _story.phase == RiversideStory.Phase.CROSSING, 25.0)
	assert_eq(_story.phase, RiversideStory.Phase.CROSSING)


func test_a_game_loaded_at_the_bridge_does_not_begin_with_it() -> void:
	_story._resume_at_the_bridge()
	await wait_seconds(1.0)
	assert_eq(_story.spill.step, ArmanSpill.Step.BEFORE)
