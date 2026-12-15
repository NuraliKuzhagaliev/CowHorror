class_name N3Roadside
extends RefCounted
## What stands outside the plots of chapter 3: the district road at the spawn, the village street and the dirt road to the police post
## (poplars, bushes, power poles, a signpost, a broken cart). Models of the riverside kit, boxes otherwise. Built on every peer.

const SEED: int = 20061216
const DISTRICT: PackedVector3Array = [Vector3(-300.0, 0.0, 10.0), Vector3(200.0, 0.0, 10.0)]
const STREET: PackedVector3Array = [Vector3(0.0, 0.0, 10.0), Vector3(0.0, 0.0, -320.0)]
const WOOD: Color = Color(0.3, 0.2, 0.12)
const RUST: Color = Color(0.32, 0.17, 0.1)
const BOARD: Color = Color(0.1, 0.28, 0.16)


static func build(level: Node3D) -> void:
	var holder: Node3D = Node3D.new()
	holder.name = "Roadside"
	level.add_child(holder)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var clear_district: Callable = _clear_district
	RoadDressing.trees(holder, DISTRICT, 10.0, 490.0, rng, 4.0, clear_district, 30.0, 0.25)
	RoadDressing.poles(holder, DISTRICT, 10.0, 490.0, 4.0, clear_district, 60.0)
	RoadDressing.poles(holder, STREET, 20.0, 310.0, 3.0, _clear_street, 50.0)
	var post_road: PackedVector3Array = PackedVector3Array(N3Rules.POST_ROAD)
	var length: float = PathWalker.length(post_road)
	RoadDressing.trees(holder, post_road, 10.0, length - 10.0, rng, 3.0, _clear_post, 26.0, 0.15)
	RoadDressing.poles(holder, post_road, 20.0, length - 20.0, 3.0, _clear_post, 55.0)
	_signpost(holder)
	_cart(holder, post_road)


## The village itself (plots, yards) and the street are left to the village builder.
static func _clear_district(at: Vector3) -> bool:
	return at.z < 4.0 and absf(at.x) < 80.0


static func _clear_street(at: Vector3) -> bool:
	return false if absf(at.x) < 11.0 else true


static func _clear_post(at: Vector3) -> bool:
	if at.z < -585.0:
		return true
	return at.x > 85.0 and at.z > -585.0 and at.z < -520.0


## "ПОСТ" at the end of the street, pointing up the dirt road.
static func _signpost(holder: Node3D) -> void:
	var at: Vector3 = Vector3(5.5, 0.0, N3Rules.STREET_END_Z + 2.0)
	Graybox.box(holder, Vector3(0.2, 3.0, 0.2), at + Vector3(0.0, 1.5, 0.0), WOOD).name = "SignPost"
	Graybox.box(holder, Vector3(0.1, 0.9, 2.2), at + Vector3(0.0, 2.7, 0.0), BOARD).name = "SignBoard"
	Graybox.label(holder, "ПОСТ →", at + Vector3(0.08, 2.7, 0.0), 40).rotation.y = PI / 2.0


## A broken hay cart on the verge of the post road.
static func _cart(holder: Node3D, points: PackedVector3Array) -> void:
	var at: Vector3 = RoadDressing.side_point(points, 110.0, 6.0)
	Graybox.box(holder, Vector3(3.0, 0.4, 1.6), at + Vector3(0.0, 0.7, 0.0), WOOD).name = "CartBed"
	Graybox.box(holder, Vector3(0.1, 0.9, 0.9), at + Vector3(-1.2, 0.5, 1.0), RUST).name = "CartWheelA"
	var tilt: StaticBody3D = Graybox.box(holder, Vector3(0.1, 0.9, 0.9), at + Vector3(1.0, 0.3, -1.0), RUST)
	tilt.name = "CartWheelB"
	tilt.rotation.z = 0.9
