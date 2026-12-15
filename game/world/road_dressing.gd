class_name RoadDressing
extends RefCounted
## Generic trimmings along a road polyline (the graybox chapters have long empty roads): clusters of poplars and bushes, power
## poles, km posts. Models are from the riverside kit. The layout depends only on the arguments and the seed, so every peer builds
## the same one. `clear` is a Callable(Vector3) -> bool that says where nothing may stand (a yard, a field, a junction).

const TREE: PackedScene = preload("res://assets/riverside/models/env_tree_poplar.glb")
const BUSH_A: PackedScene = preload("res://assets/riverside/models/env_bush_a.glb")
const BUSH_B: PackedScene = preload("res://assets/riverside/models/env_bush_b.glb")
const KM_POST: PackedScene = preload("res://assets/riverside/models/prop_km_post.glb")
const POLE_COLOUR: Color = Color(0.22, 0.15, 0.1)


## Where `offset` metres to the right of the road (left when negative) is at `along` metres.
static func side_point(points: PackedVector3Array, along: float, offset: float) -> Vector3:
	var heading: Vector3 = PathWalker.heading_at(points, along)
	return PathWalker.point_at(points, along) + heading.cross(Vector3.UP) * offset


static func place(holder: Node3D, scene: PackedScene, at: Vector3, yaw: float, model_scale: float = 1.0) -> Node3D:
	var model: Node3D = PsxMaterial.spawn(scene, model_scale)
	model.position = at
	model.rotation.y = yaw
	holder.add_child(model)
	return model


## A poplar with a trunk the players and bikes bump into.
static func tree(holder: Node3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	place(holder, TREE, at, rng.randf() * TAU, rng.randf_range(0.8, 1.25))
	var trunk: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var cylinder: CylinderShape3D = CylinderShape3D.new()
	cylinder.radius = 0.35
	cylinder.height = 6.0
	shape.shape = cylinder
	trunk.position = at + Vector3(0.0, 3.0, 0.0)
	trunk.add_child(shape)
	holder.add_child(trunk)


## Tree clusters and bushes on both sides, between `from` and `to` metres along the road.
static func trees(holder: Node3D, points: PackedVector3Array, from: float, to: float, rng: RandomNumberGenerator, half_width: float, clear: Callable, step: float = 28.0, skip: float = 0.2) -> void:
	var along: float = from
	while along < to:
		for side: float in [-1.0, 1.0]:
			if rng.randf() < skip:
				continue
			var centre: Vector3 = side_point(points, along + rng.randf_range(-12.0, 12.0), side * (half_width + rng.randf_range(10.0, 38.0)))
			if clear.call(centre):
				continue
			for index: int in rng.randi_range(1, 3):
				tree(holder, centre + Vector3(rng.randf_range(-5.0, 5.0), 0.0, rng.randf_range(-5.0, 5.0)), rng)
			for index: int in rng.randi_range(2, 4):
				var bush_at: Vector3 = side_point(points, along + rng.randf_range(-14.0, 14.0), side * (half_width + rng.randf_range(3.0, 9.0)))
				if not clear.call(bush_at):
					place(holder, BUSH_A if rng.randf() < 0.5 else BUSH_B, bush_at, rng.randf() * TAU, rng.randf_range(0.8, 1.4))
		along += step


## Power poles with a cross arm on the left, every `step` metres.
static func poles(holder: Node3D, points: PackedVector3Array, from: float, to: float, half_width: float, clear: Callable, step: float = 60.0) -> void:
	var along: float = from
	while along < to:
		var at: Vector3 = side_point(points, along, -(half_width + 4.5))
		if not clear.call(at):
			var heading: Vector3 = PathWalker.heading_at(points, along)
			Graybox.box(holder, Vector3(0.3, 8.5, 0.3), at + Vector3(0.0, 4.25, 0.0), POLE_COLOUR).name = "Pole%d" % int(along)
			var arm: StaticBody3D = Graybox.box(holder, Vector3(2.4, 0.18, 0.18), at + Vector3(0.0, 7.9, 0.0), POLE_COLOUR)
			arm.rotation.y = atan2(heading.x, heading.z) + PI / 2.0
		along += step


## A km post on the right every `step` metres, facing the traffic.
static func km_posts(holder: Node3D, points: PackedVector3Array, from: float, to: float, half_width: float, clear: Callable, step: float = 100.0) -> void:
	var along: float = from
	while along < to:
		var at: Vector3 = side_point(points, along, half_width + 1.2)
		if not clear.call(at):
			var heading: Vector3 = PathWalker.heading_at(points, along)
			place(holder, KM_POST, at, atan2(-heading.x, -heading.z))
		along += step
