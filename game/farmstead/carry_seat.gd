class_name CarrySeat
extends Node
## Where the one the farmer has in his hands hangs, the same on every peer: on his shoulder, by the neck from his hand, or
## dragged along the ground behind him by a leg (in the holes under the farm, where he goes on all fours).
## `GiantRig` moves the shoulder, `FarmCarry` says where between the ground and the shoulder the body is; `FarmChoke` says
## where the one in his hand is.

enum Pose { SHOULDER, HELD_UP, DRAG }

## The eyes of somebody who hangs down his back, from the middle of their body: behind him and lower (his space, -Z forward).
const EYES_BEHIND: Vector3 = Vector3(0.0, -0.22, 0.56)
## However he bends, they stay so far off the line of his back (to the middle of it), and go up round the side of his shoulder:
## nobody sees his inside.
const OFF_HIS_BACK: float = 0.46
const ROUND_THE_SHOULDER: Vector3 = Vector3(-0.45, 0.3, 0.0)
## So much room round the eyes: what stands nearer moves them aside, that share of the way a second, never further than this.
const EYE_ROOM: float = 0.15
const EYE_YIELDS: float = 16.0
const EYE_ASIDE: float = 0.6
const WORLD: int = 1
const EYES_STANDING: float = 1.62
const HIPS: float = 0.95
## How much of his bounding the eyes feel.
const EYE_BOB: float = 0.35
const EYE_FOLLOW: float = 5.0
## Dragged: how far behind him the middle of the body is, and how high its eyes are over the ground.
const ROPE: float = 1.5
const EYES_LYING: float = 0.34
## Above the ground he runs upright: the leg is in his hand, only the back and the head drag along.
const LEG_UP: float = 0.8
const ROPE_UPRIGHT: float = 0.95
const BODY: float = 1.7
const EYES_BACK: float = 0.7

var giant: Node3D
var pose: Pose = Pose.SHOULDER
## DRAG: 0 on all fours in the holes, 1 upright in the open.
var upright: float = 0.0
## The middle of the body on the shoulder, in the giant's space.
var shoulder: Vector3 = Vector3(-0.25, 2.8, 0.0)
## His back, in his space: from here to there.
var hips: Vector3 = Vector3(0.0, 1.65, 0.0)
var neck: Vector3 = Vector3(0.0, 2.75, 0.0)
## 0: at `ground` (the world), 1: up on him.
var up: float = 0.0
var ground: Transform3D = Transform3D.IDENTITY
## HELD_UP: the feet of the one who hangs from his hand.
var held: Transform3D = Transform3D.IDENTITY

var _calm: Vector3 = Vector3.INF
## Dragged: where the body has come to, following him round the bends like a sack on a rope.
var _dragged: Vector3 = Vector3.INF
## How far the eyes are moved aside by what stands too near.
var _aside: Vector3 = Vector3.ZERO
var _room: SphereShape3D


## Where the body's feet would be and which way it faces, in the world. Its model folds over the shoulder from there.
func body_place() -> Transform3D:
	if pose == Pose.DRAG:
		return _behind_him()
	return held if pose == Pose.HELD_UP else _between(giant.global_transform)


## The eyes of the carried one, for a view that does not shake with every step.
func eye_place() -> Vector3:
	if pose == Pose.HELD_UP:
		return held * (Vector3.UP * EYES_STANDING)
	return _wanted_eyes() + _aside


func _wanted_eyes() -> Vector3:
	if pose == Pose.DRAG:
		var lying: Transform3D = _behind_him()
		var head: Vector3 = lying.basis.z * EYES_BACK + Vector3.DOWN * LEG_UP * 0.6
		return lying.origin + head * upright * up + Vector3.UP * lerpf(EYES_STANDING, EYES_LYING, up)
	var his: Transform3D = giant.get_global_transform_interpolated() if giant.is_inside_tree() else giant.global_transform
	var standing: Vector3 = _between(his).origin + Vector3.UP * EYES_STANDING
	var calm: Vector3 = shoulder if not _calm.is_finite() else _calm + (shoulder - _calm) * EYE_BOB
	var share: float = smoothstep(0.35, 1.0, up)
	return standing.lerp(his * off_his_back(calm + EYES_BEHIND, hips, neck), share) + his.basis * ROUND_THE_SHOULDER * sin(PI * share)


## A point in his space, moved straight off his back when that has come too near to it. Bent over, his back is what is up.
static func off_his_back(point: Vector3, his_hips: Vector3, his_neck: Vector3) -> Vector3:
	var out: Vector3 = Vector3.RIGHT.cross(his_neck - his_hips).normalized()
	return point + out * maxf(OFF_HIS_BACK - (point - his_hips).dot(out), 0.0)


## Walls, bars and furniture do not cut through the picture: the eyes give way to what is nearer than EYE_ROOM.
func _give_way(delta: float) -> void:
	var wanted: Vector3 = Vector3.ZERO
	if up > 0.0 and pose != Pose.HELD_UP and giant.is_inside_tree():
		wanted = (_with_room(_wanted_eyes()) - _wanted_eyes()).limit_length(EYE_ASIDE)
	_aside = _aside.lerp(wanted, 1.0 - exp(-EYE_YIELDS * delta))


func _with_room(eyes: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = giant.get_world_3d().direct_space_state
	var without: Array[RID] = []
	if giant is CollisionObject3D:
		without.append((giant as CollisionObject3D).get_rid())
	# Never behind the wall he walks along.
	var inside: Vector3 = giant.global_transform * hips if pose == Pose.SHOULDER else body_place().origin + Vector3.UP * EYES_LYING
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(inside, eyes, WORLD, without))
	if not hit.is_empty():
		eyes = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * EYE_ROOM
	if _room == null:
		_room = SphereShape3D.new()
		_room.radius = EYE_ROOM
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _room
	query.collision_mask = WORLD
	query.exclude = without
	for _try: int in 3:
		query.transform = Transform3D(Basis.IDENTITY, eyes)
		var rest: Dictionary = space.get_rest_info(query)
		if rest.is_empty():
			break
		var off: Vector3 = eyes - (rest["point"] as Vector3)
		eyes += (rest["normal"] as Vector3) * maxf(EYE_ROOM - off.length(), 0.0)
	return eyes


## 0 to 1: how far the body is folded over the shoulder.
func fold() -> float:
	return smoothstep(0.15, 0.8, up) if pose == Pose.SHOULDER else 0.0


## Dragged by the leg: the feet towards him, the face up.
func _behind_him() -> Transform3D:
	var body: Vector3 = _dragged if _dragged.is_finite() else ground.origin
	var to: Vector3 = (giant.global_position - body) * Vector3(1.0, 0.0, 1.0)
	var facing: Basis = Basis(Vector3.UP, atan2(-to.x, -to.z)) if to.length() > 0.05 else ground.basis
	return Transform3D(
		Basis(ground.basis.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), up)),
		ground.origin.lerp(body, up) + Vector3.UP * LEG_UP * upright * up)


func _follow_him() -> void:
	if pose != Pose.DRAG or up <= 0.0:
		_dragged = Vector3.INF
		return
	if not _dragged.is_finite():
		_dragged = ground.origin
	var him: Vector3 = giant.global_position
	_dragged = him + (_dragged - him).limit_length(lerpf(ROPE, ROPE_UPRIGHT, upright))
	_dragged.y = maxf(_dragged.y, him.y - 1.0)


## How much further than flat the body tips, so that the head is on the ground while a foot is in his hand (radians).
func tip() -> float:
	return asin(LEG_UP / BODY) * upright * up if pose == Pose.DRAG else 0.0


## 0 to 1: how far the body lies on its back.
func lies() -> float:
	return up if pose == Pose.DRAG else 0.0


func _process(delta: float) -> void:
	_give_way(delta)


func _physics_process(delta: float) -> void:
	_follow_him()
	_calm = shoulder if not _calm.is_finite() else _calm.lerp(shoulder, 1.0 - exp(-EYE_FOLLOW * delta))


func _between(his: Transform3D) -> Transform3D:
	var facing: Basis = Basis(Vector3.UP, his.basis.get_euler().y + PI)
	var at: Vector3 = his * shoulder - Vector3.UP * HIPS
	# A little arc, so that nobody is dragged through his belly.
	var arc: Vector3 = (his.basis * Vector3(0.0, 0.0, -0.75)) * sin(PI * clampf(up, 0.0, 1.0))
	return Transform3D(
		Basis(ground.basis.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), clampf(up * 1.6, 0.0, 1.0))),
		ground.origin.lerp(at, up) + arc
	)
