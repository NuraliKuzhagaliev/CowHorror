extends GutTest
## The old blood (BloodMarks): it lies on what is there, never in the air, and a place has no more of it than the lamps leave room for.

const MOST: int = 90

var _level: Node3D


func before_each() -> void:
	_level = add_child_autofree(Node3D.new()) as Node3D


func _solid(body: PhysicsBody3D, at: Vector3, size: Vector3) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_level.add_child(body)
	body.global_position = at


func _laid(marks: Array[BloodMarks.Mark]) -> Array[Node]:
	var made: BloodMarks = BloodMarks.create(_level, marks)
	await wait_physics_frames(4)
	return made.get_children()


func test_a_hand_lies_on_the_wall_with_its_fingers_up() -> void:
	_solid(StaticBody3D.new(), Vector3(0.0, 1.0, -2.5), Vector3(4.0, 4.0, 1.0))
	var laid: Array[Node] = await _laid([BloodMarks.on_wall(BloodMarks.Kind.HAND, Vector3(0.0, 1.0, 0.0), 0.0)])
	assert_eq(laid.size(), 1)
	var decal: Decal = laid[0] as Decal
	assert_almost_eq(decal.global_position, Vector3(0.0, 1.0, -2.0), Vector3.ONE * 0.01)
	assert_almost_eq(decal.global_basis.y, Vector3.BACK, Vector3.ONE * 0.01, "it looks out of the wall")
	assert_almost_eq(-decal.global_basis.z, Vector3.UP, Vector3.ONE * 0.01, "the top of the picture is up")
	assert_gt(decal.global_basis.determinant(), 0.0, "not turned inside out")


func test_a_trail_goes_from_end_to_end_on_the_floor() -> void:
	_solid(StaticBody3D.new(), Vector3(0.0, -0.5, 0.0), Vector3(20.0, 1.0, 20.0))
	var laid: Array[Node] = await _laid(BloodMarks.trail([Vector3(-4.0, 1.0, 0.0), Vector3(4.0, 1.0, 0.0)]))
	assert_eq(laid.size(), 4)
	for node: Node in laid:
		assert_almost_eq((node as Decal).global_position.y, 0.0, 0.01)
		assert_almost_eq(absf((node as Decal).global_basis.z.x), 1.0, 0.01, "along the way")


func test_nothing_hangs_in_the_air_nor_on_a_door() -> void:
	_solid(AnimatableBody3D.new(), Vector3(0.0, 1.0, -2.0), Vector3(1.0, 2.0, 0.1))
	assert_eq((await _laid([BloodMarks.on_wall(BloodMarks.Kind.HAND, Vector3(0.0, 1.0, 0.0), 0.0), BloodMarks.on_floor(BloodMarks.Kind.POOL, Vector3(9.0, 1.0, 9.0))])).size(), 0)


func test_no_place_has_more_than_the_lamps_leave_room_for() -> void:
	for marks: Array[BloodMarks.Mark] in [BloodPlaces.farm(), BloodPlaces.station(), BloodPlaces.steppe(PackedVector3Array([Vector3.ZERO, Vector3(300.0, 0.0, 0.0)]))] as Array[Array]:
		assert_between(marks.size(), 1, MOST)
