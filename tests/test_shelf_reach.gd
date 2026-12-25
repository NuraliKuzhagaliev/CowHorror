extends GutTest
## Every good of the petrol station can be aimed at from some place on the floor, past the shop's own furniture.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const EYE: float = 1.6
const REACH: float = 2.0
const FLOOR: float = 9.2


func test_every_shelf_can_be_reached_from_the_floor() -> void:
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child_autofree(level)
	await wait_physics_frames(4)
	assert_eq(await _places(level, ShopGoods.Good.WATER), 0, "the fridge is shut")
	var fridge: Door = level.get_node(^"RiversideFar/Fridge3") as Door
	fridge.swing(true, RiversideKit.to_world(Vector3(1576.0, FLOOR, -104.5)), 0.0)
	assert_lt(fridge.global_basis.x.dot(RiversideKit.to_world(Vector3.ZERO) - RiversideKit.to_world(Vector3.BACK)), -0.5, "out into the hall")
	await wait_physics_frames(3)
	for good: int in AzsShop.BOXES:
		assert_gt(await _places(level, good), 3, "good %d can be taken out of its box" % good)


## From how many places on the floor round it the box of this good is hit by the ray of the hand.
func _places(level: Node3D, good: int) -> int:
	await wait_physics_frames(1)
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.34
	body.height = 1.6
	var stand: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	stand.shape = body
	stand.collision_mask = 1
	var shelf: ShopShelf = level.story.shop.shelves[good]
	var at: Vector3 = RiversideKit.to_model(shelf.global_position)
	var places: int = 0
	for x: int in range(-8, 9):
		for z: int in range(-8, 9):
			var foot: Vector3 = Vector3(at.x + x * 0.25, FLOOR, at.z + z * 0.25)
			var eye: Vector3 = RiversideKit.to_world(foot) + Vector3.UP * EYE
			if eye.distance_to(shelf.global_position) > REACH or not level.story.shop.is_inside(eye):
				continue
			stand.transform = Transform3D(Basis.IDENTITY, RiversideKit.to_world(foot) + Vector3.UP * 0.95)
			if not space.intersect_shape(stand, 1).is_empty():
				continue
			var to: Vector3 = eye + (shelf.global_position - eye) * 1.05
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, WorldItem.MASK))
			if not hit.is_empty() and hit["collider"] == shelf:
				places += 1
	return places
