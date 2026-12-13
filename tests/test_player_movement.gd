extends GutTest
## Drives the real player scene with input actions on a small test floor.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const SECOND: int = 60

var _player: Player


func before_each() -> void:
	# Wide enough that nobody walks off the edge in the 8 s stamina test (a body below -50 m is put back).
	_add_box(Vector3(200.0, 1.0, 200.0), Vector3(0.0, -0.5, 0.0))
	_player = PLAYER_SCENE.instantiate()
	add_child_autofree(_player)
	await wait_physics_frames(10)


func after_each() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"sprint"]:
		Input.action_release(action)


func test_walks_forward_at_walk_speed() -> void:
	await _hold(&"move_forward", SECOND)
	assert_almost_eq(_player.velocity.z, -_player.walk_speed, 0.05)


func test_walks_backwards_slower() -> void:
	await _hold(&"move_back", SECOND)
	assert_almost_eq(_player.velocity.z, _player.walk_speed * _player.backward_factor, 0.05)


func test_strafes_slightly_slower() -> void:
	await _hold(&"move_left", SECOND)
	assert_almost_eq(_player.velocity.x, -_player.walk_speed * _player.strafe_factor, 0.05)


func test_sprints_forward_with_shift() -> void:
	Input.action_press(&"sprint")
	await _hold(&"move_forward", SECOND)
	assert_almost_eq(_player.velocity.z, -_player.sprint_speed, 0.05)


func test_cannot_sprint_backwards() -> void:
	Input.action_press(&"sprint")
	await _hold(&"move_back", SECOND)
	assert_almost_eq(_player.velocity.z, _player.walk_speed * _player.backward_factor, 0.05)


func test_falls_back_to_walking_when_out_of_stamina() -> void:
	Input.action_press(&"sprint")
	await _hold(&"move_forward", SECOND * 8)
	assert_false(_player.is_sprinting)
	assert_almost_eq(_player.velocity.z, -_player.walk_speed, 0.05)


func test_stops_after_releasing_the_key() -> void:
	await _hold(&"move_forward", SECOND)
	Input.action_release(&"move_forward")
	await wait_physics_frames(SECOND)
	assert_almost_eq(_player.velocity.length(), 0.0, 0.05)


func test_steps_up_a_low_ledge() -> void:
	_add_box(Vector3(4.0, 0.25, 4.0), Vector3(0.0, 0.125, -3.0))
	await _hold(&"move_forward", SECOND)
	assert_almost_eq(_player.global_position.y, 0.25, 0.05)


func test_is_stopped_by_a_high_ledge() -> void:
	_add_box(Vector3(4.0, 0.5, 4.0), Vector3(0.0, 0.25, -3.0))
	await _hold(&"move_forward", SECOND)
	assert_almost_eq(_player.global_position.y, 0.0, 0.05)
	assert_gt(_player.global_position.z, -1.0)


func test_climbs_a_30_degree_ramp() -> void:
	_add_ramp(30.0)
	await _hold(&"move_forward", SECOND)
	assert_gt(_player.global_position.y, 0.5)


func test_cannot_climb_a_50_degree_ramp() -> void:
	_add_ramp(50.0)
	await _hold(&"move_forward", SECOND * 2)
	assert_lt(_player.global_position.y, 0.35)


func test_looking_up_and_down_is_limited() -> void:
	var head: Node3D = _player.get_node("Head")
	_player.look(Vector2(0.0, -100000.0))
	await wait_process_frames(2)
	assert_almost_eq(head.global_rotation.x, deg_to_rad(85.0), 0.01)


func _hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await wait_physics_frames(frames)


## A ramp that starts on the floor 1 m in front of the player and rises away from it.
func _add_ramp(degrees: float) -> void:
	var size: Vector3 = Vector3(4.0, 0.2, 6.0)
	var angle: float = deg_to_rad(degrees)
	var turn: Basis = Basis(Vector3.RIGHT, angle)
	var near_top_edge: Vector3 = Vector3(0.0, 0.0, -1.0)
	var center: Vector3 = near_top_edge - turn * Vector3(0.0, size.y, size.z) / 2.0
	_add_box(size, center).rotation.x = angle


func _add_box(size: Vector3, center: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = center
	add_child_autofree(body)
	return body
