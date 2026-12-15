extends GutTest
## The rider's camera (game/player/camera_feel.gd): smoothing rules, and that the view rides the bike.
## Shake numbers before and after the fix come from tools/capture_bike_cam.tscn (see docs in that script).

const CAMERA_FEEL: GDScript = preload("res://game/player/camera_feel.gd")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")


func test_the_steady_height_starts_at_the_vehicle_and_eases_towards_it() -> void:
	assert_eq(CAMERA_FEEL.steady_height(INF, 2.0, 1.0 / 60.0), 2.0)
	var eased: float = CAMERA_FEEL.steady_height(2.0, 2.05, 1.0 / 60.0)
	assert_between(eased, 2.0, 2.05, "a 5 cm bump is only partly followed in one frame")
	assert_lt(eased - 2.0, 0.01)


func test_the_steady_height_never_trails_a_drop_by_more_than_the_cap() -> void:
	var height: float = CAMERA_FEEL.steady_height(5.0, 3.0, 1.0 / 60.0)
	assert_almost_eq(height, 3.0 + CAMERA_FEEL.RIDE_HEIGHT_MAX_LAG, 0.0001)


func test_the_road_buzz_is_tiny_and_silent_when_standing() -> void:
	var biggest: float = 0.0
	for step: int in 600:
		biggest = maxf(biggest, absf(CAMERA_FEEL.ride_vibration(float(step) / 144.0, 1.0)))
	assert_lte(biggest, CAMERA_FEEL.RIDE_VIBRATION + 0.00001)
	assert_lte(CAMERA_FEEL.RIDE_VIBRATION, 0.003, "barely noticeable: a few millimetres at most")
	assert_eq(CAMERA_FEEL.ride_vibration(0.37, 0.0), 0.0)


func test_the_pedalling_bob_stays_within_two_centimetres() -> void:
	assert_lte(CAMERA_FEEL.RIDE_BOB_HEIGHT, 0.01, "amplitude, so at most 2 cm from top to bottom")


func test_a_riders_camera_rides_the_bike_and_comes_home_on_getting_off() -> void:
	var bike: Vehicle = add_child_autofree(Vehicle.create(Vehicle.Kind.BIKE))
	bike.global_position = Vector3(0.0, 0.0, 0.0)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child_autofree(ground)
	var player: Player = PLAYER_SCENE.instantiate()
	player.name = "1"
	add_child_autofree(player)
	player.global_position = Vector3(1.5, 0.05, 0.0)
	await wait_physics_frames(3)
	bike._on_interacted(player)
	assert_eq(player.vehicle, bike)
	await wait_physics_frames(40)
	await wait_process_frames(2)
	var camera: Camera3D = player.get_node(^"%Camera")
	var offset: Vector3 = camera.global_position - bike.get_global_transform_interpolated().origin
	assert_between(offset.y, 1.0, 1.9, "the eye is a seated rider's height above the bike")
	assert_lt(Vector2(offset.x, offset.z).length(), 0.8, "and over the bike, not somewhere else")
	bike.request_exit()
	await wait_process_frames(2)
	assert_null(player.vehicle)
	assert_almost_eq(camera.position.x, 0.0, 0.0001, "back in its place in the head")
	assert_almost_eq(camera.position.z, 0.0, 0.0001)
	assert_almost_eq(camera.rotation.y, 0.0, 0.0001)
