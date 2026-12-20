class_name CarrySeat
extends Node
## Where the one the farmer has in his hands hangs, the same on every peer: on his shoulder, or by the neck from his hand.
## `GiantRig` moves the shoulder, `FarmCarry` says where between the ground and the shoulder the body is; `FarmChoke` says
## where the one in his hand is.

enum Pose { SHOULDER, HELD_UP }

## The eyes of somebody who hangs down his back, from the middle of their body: behind him and lower (his space, -Z forward).
const EYES_BEHIND: Vector3 = Vector3(0.0, -0.22, 0.56)
const EYES_STANDING: float = 1.62
const HIPS: float = 0.95
## How much of his bounding the eyes feel.
const EYE_BOB: float = 0.35
const EYE_FOLLOW: float = 5.0

var giant: Node3D
var pose: Pose = Pose.SHOULDER
## The middle of the body on the shoulder, in the giant's space.
var shoulder: Vector3 = Vector3(-0.25, 2.8, 0.0)
## 0: at `ground` (the world), 1: up on him.
var up: float = 0.0
var ground: Transform3D = Transform3D.IDENTITY
## HELD_UP: the feet of the one who hangs from his hand.
var held: Transform3D = Transform3D.IDENTITY

var _calm: Vector3 = Vector3.INF


## Where the body's feet would be and which way it faces, in the world. Its model folds over the shoulder from there.
func body_place() -> Transform3D:
	return held if pose == Pose.HELD_UP else _between(giant.global_transform)


## The eyes of the carried one, for a view that does not shake with every step.
func eye_place() -> Vector3:
	if pose == Pose.HELD_UP:
		return held * (Vector3.UP * EYES_STANDING)
	var his: Transform3D = giant.get_global_transform_interpolated() if giant.is_inside_tree() else giant.global_transform
	var standing: Vector3 = _between(his).origin + Vector3.UP * EYES_STANDING
	var calm: Vector3 = shoulder if not _calm.is_finite() else _calm + (shoulder - _calm) * EYE_BOB
	return standing.lerp(his * (calm + EYES_BEHIND), smoothstep(0.35, 1.0, up))


## 0 to 1: how far the body is folded over the shoulder.
func fold() -> float:
	return smoothstep(0.15, 0.8, up) if pose == Pose.SHOULDER else 0.0


func _physics_process(delta: float) -> void:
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
