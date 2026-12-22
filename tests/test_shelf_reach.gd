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
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.34
	body.height = 1.6
	var stand: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	stand.shape = body
	stand.collision_mask = 1
	for good: int in AzsShop.SHELVES:
		var shelf: ShopShelf = level.story.shop.shelves[good]
		var at: Vector3 = AzsShop.SHELVES[good][0]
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
				var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, 1))
				if not hit.is_empty() and hit["collider"] == shelf:
					places += 1
		assert_gt(places, 3, "good %d can be taken off its shelf" % good)
