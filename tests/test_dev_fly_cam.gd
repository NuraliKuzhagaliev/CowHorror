extends GutTest
## Developer mode: a free camera that flies along its view, leaves the body alone and gives everything back.

var _player: Player
var _fly: DevFlyCam


func before_each() -> void:
	_player = load("res://game/player/player.tscn").instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_fly = DevFlyCam.create(self)
	add_child_autofree(_fly)
	await wait_physics_frames(3)


func test_it_flies_along_the_view_and_up_is_always_up() -> void:
	var looking_down: Basis = Basis(Vector3.RIGHT, deg_to_rad(-60.0))
	var after: Vector3 = DevFlyCam.moved(Vector3.ZERO, looking_down, Vector3(0.0, 0.0, -1.0), 10.0, 1.0)
	assert_lt(after.y, -8.0, "forward goes down when looking down")
	var up: Vector3 = DevFlyCam.moved(Vector3.ZERO, looking_down, Vector3(0.0, 1.0, 0.0), 10.0, 1.0)
	assert_almost_eq(up, Vector3(0.0, 10.0, 0.0), Vector3.ONE * 0.001, "the up key goes straight up")
	var diagonal: Vector3 = DevFlyCam.moved(Vector3.ZERO, Basis.IDENTITY, Vector3(1.0, 1.0, -1.0), 10.0, 1.0)
	assert_almost_eq(diagonal.length(), 10.0, 0.001, "no faster along a diagonal")


func test_turning_it_on_locks_the_body_and_takes_over_the_view() -> void:
	var feet: Vector3 = _player.global_position
	_fly.set_active(true)
	assert_true(_fly.active)
	assert_true(_player.input_locked, "the body does not walk while you fly")
	var camera: Camera3D = get_viewport().get_camera_3d()
	assert_eq(camera.name, &"DevCamera")
	assert_eq(_player.global_position, feet, "the body stays")
	assert_almost_eq(camera.global_position, _player.get_node(^"Head/Camera").global_position, Vector3.ONE * 0.01, "it starts at the eyes")


func test_turning_it_off_gives_everything_back() -> void:
	_fly.set_active(true)
	await wait_physics_frames(2)
	_fly.set_active(false)
	await wait_physics_frames(2)
	assert_false(_player.input_locked)
	assert_eq(get_viewport().get_camera_3d().name, &"Camera", "the player's own eyes again")


func test_a_lock_that_was_there_before_stays() -> void:
	_player.input_locked = true
	_fly.set_active(true)
	_fly.set_active(false)
	assert_true(_player.input_locked, "a cutscene's lock is not ours to lift")


func test_the_wheel_changes_the_speed_within_limits() -> void:
	_fly.set_active(true)
	for i: int in 80:
		var wheel: InputEventMouseButton = InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		_fly._input(wheel)
	assert_eq(_fly.speed, DevFlyCam.MAX_SPEED)


func test_the_body_can_be_put_where_the_camera_is() -> void:
	_fly.set_active(true)
	var camera: Camera3D = get_viewport().get_camera_3d()
	camera.global_position = Vector3(30.0, 12.0, -40.0)
	_fly.teleport_body_here()
	await wait_physics_frames(3)
	assert_almost_eq(_player.global_position.x, 30.0, 0.5)
	assert_almost_eq(_player.global_position.z, -40.0, 0.5)
	assert_gt(_player.global_position.y, 9.0, "just below the camera, not on the ground far below")
