class_name FootPlanter
extends SkeletonModifier3D
## Keeps the feet on the ground on steps, stairs and slopes. Each ankle is raised or lowered by how far the ground
## under it is from the floor the body stands on, the hips drop for a foot that must go lower, and the legs are
## solved again. The walk's own lift is kept: only the difference in ground height is added. Runs on every peer from
## the body's position and the world's static geometry, so it needs no network traffic.

## The ground under a foot is looked for this far above and below the body's floor (metres).
const PROBE_UP: float = 0.45
const PROBE_DOWN: float = 0.5
## A larger height difference is a ledge's edge, not a step: the foot is left alone.
const MAX_STEP: float = 0.4
## The hips never drop further than this.
const MAX_HIPS_DROP: float = 0.3
## Per second: how fast planting fades in and out (landing, sitting down), and how fast a foot follows the ground.
const BLEND_RATE: float = 6.0
const FOLLOW_RATE: float = 14.0
## Only the level's static world (layer 1): not players, not items.
const GROUND_MASK: int = 1
## Knees bend forward.
const KNEE_POLE: Vector3 = Vector3(0.0, 0.0, -1.0)

var rig: RigMeasure
## Standing or walking on something (not jumping, seated, hiding or climbing).
var grounded: bool = true
## The height of the floor the body stands on (the player's origin).
var floor_height: float = 0.0
## How far each foot was raised (negative: lowered) in the last frame, and how far the hips dropped (for tests).
var offsets: Array[float] = [0.0, 0.0]
var hips_drop: float = 0.0

var _weight: float = 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or rig == null or not rig.valid:
		return
	_weight = move_toward(_weight, 1.0 if grounded else 0.0, delta * BLEND_RATE)
	var follow: float = clampf(delta * FOLLOW_RATE, 0.0, 1.0)
	var to_world: Transform3D = skeleton.global_transform
	for side: int in 2:
		var ankle: Vector3 = to_world * _ankle(skeleton, side)
		offsets[side] = lerpf(offsets[side], ground_offset(skeleton, ankle) * _weight, follow)
	hips_drop = clampf(minf(minf(offsets[0], offsets[1]), 0.0), -MAX_HIPS_DROP, 0.0)
	if is_zero_approx(offsets[0]) and is_zero_approx(offsets[1]):
		return
	var up: Vector3 = (to_world.basis.inverse() * Vector3.UP).normalized()
	var ankles: Array[Vector3] = [_ankle(skeleton, 0), _ankle(skeleton, 1)]
	if hips_drop < 0.0:
		skeleton.set_bone_pose_position(rig.hips, skeleton.get_bone_pose_position(rig.hips) + _parent_space(skeleton, up * hips_drop))
	for side: int in 2:
		# The shoe keeps the way it was tipped: only the leg is bent again.
		var shoe: Basis = skeleton.get_bone_global_pose(rig.foot[side]).basis if rig.human else Basis.IDENTITY
		var goal: Vector3 = ankles[side] + up * offsets[side]
		InteractionPose.solve_limb(
			skeleton, rig.thigh[side], rig.shin[side], rig.thigh_vec[side], rig.shin_vec[side], goal,
			rig.to_skeleton(KNEE_POLE), 1.0
		)
		if rig.human:
			var pose: Transform3D = skeleton.get_bone_global_pose(rig.foot[side])
			pose.basis = shoe
			skeleton.set_bone_global_pose(rig.foot[side], pose)


## How far above the body's floor the ground under a world point is (0 when there is none, or it is a ledge).
func ground_offset(skeleton: Skeleton3D, at: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = skeleton.get_world_3d().direct_space_state
	var from: Vector3 = Vector3(at.x, floor_height + PROBE_UP, at.z)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, Vector3(at.x, floor_height - PROBE_DOWN, at.z), GROUND_MASK)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	var offset: float = (hit["position"] as Vector3).y - floor_height
	return offset if absf(offset) <= MAX_STEP else 0.0


## The ankle in skeleton space, where the animation and the layers before this one left it.
func _ankle(skeleton: Skeleton3D, side: int) -> Vector3:
	return skeleton.get_bone_global_pose(rig.shin[side]) * rig.shin_vec[side]


## A skeleton-space offset in the hips bone's parent space (the human rig's hips hang from `root`).
func _parent_space(skeleton: Skeleton3D, offset: Vector3) -> Vector3:
	var parent: int = skeleton.get_bone_parent(rig.hips)
	return offset if parent < 0 else skeleton.get_bone_global_pose(parent).basis.inverse() * offset
