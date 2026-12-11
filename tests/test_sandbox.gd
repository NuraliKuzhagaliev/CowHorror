extends GutTest
## Walks the player over the sandbox obstacles, so level or movement changes can't break them.

const SANDBOX: PackedScene = preload("res://levels/sandbox/sandbox.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player


func before_each() -> void:
	var level: Node = SANDBOX.instantiate()
	add_child_autofree(level)
	_player = PLAYER.instantiate()
	level.add_child(_player)


func after_each() -> void:
	Input.action_release(&"move_forward")


func test_climbs_the_stairs() -> void:
	await _walk_north_from(Vector3(-8.0, 0.0, 3.0), 80)
	assert_almost_eq(_player.global_position.y, 1.2, 0.05)


func test_climbs_the_30_degree_ramp() -> void:
	await _walk_north_from(Vector3(-4.0, 0.0, 2.0), 80)
	assert_gt(_player.global_position.y, 0.6)


func test_cannot_climb_the_50_degree_ramp() -> void:
	await _walk_north_from(Vector3(-0.5, 0.0, 2.0), 120)
	assert_lt(_player.global_position.y, 0.35)


func test_a_closed_door_stops_a_walking_player() -> void:
	await _walk_north_from(Vector3(4.0, 0.0, 6.0), 120)
	assert_gt(_player.global_position.z, 4.0)


func test_cannot_walk_standing_under_the_low_ceiling() -> void:
	await _walk_north_from(Vector3(8.0, 0.0, -3.0), 120)
	assert_gt(_player.global_position.z, -4.5)


func _walk_north_from(start: Vector3, frames: int) -> void:
	_player.global_position = start
	_player.reset_physics_interpolation()
	await wait_physics_frames(10)
	Input.action_press(&"move_forward")
	await wait_physics_frames(frames)
