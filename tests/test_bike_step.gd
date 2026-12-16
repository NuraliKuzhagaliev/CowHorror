extends GutTest
## A bike rolls up a kerb instead of hitting it, and still stops at a wall.


func _box(at: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child_autofree(body)


func _ride_at(height: float, ticks: int) -> Vehicle:
	_box(Vector3(500.0, -0.5, 500.0), Vector3(30.0, 1.0, 30.0))
	_box(Vector3(500.0, height / 2.0, 495.0), Vector3(4.0, height, 4.0))
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.position = Vector3(500.0, 0.05, 500.0)
	add_child_autofree(bike)
	bike.set_physics_process(false)
	for tick: int in ticks:
		bike.speed = 6.0
		bike.velocity = Vector3(0.0, -1.0 if bike.is_on_floor() else bike.velocity.y - 0.33, -6.0)
		bike._step_up(Vector3(0.0, 0.0, -0.2))
		bike.move_and_slide()
		await wait_physics_frames(1)
	return bike


func test_a_kerb_is_ridden_over() -> void:
	var bike: Vehicle = await _ride_at(0.18, 45)
	assert_lt(bike.position.z, 496.5, "it went on over the kerb")
	assert_almost_eq(bike.position.y, 0.18, 0.08, "and stands on it")


func test_a_wall_still_stops_it() -> void:
	var bike: Vehicle = await _ride_at(0.9, 60)
	assert_gt(bike.position.z, 497.0)
	assert_almost_eq(bike.position.y, 0.0, 0.08)
