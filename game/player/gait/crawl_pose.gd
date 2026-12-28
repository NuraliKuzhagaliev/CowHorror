class_name CrawlPose
extends RefCounted
## A body on its hands and knees, under a fence or in a tunnel, and flat on the ground after a fall: the back is level,
## a knee and the opposite hand go together, the palms and the knees stay where they are put. Works for both rigs in the
## canonical space (RigMeasure); GaitPose asks for as much of it as is needed.

const LEFT: int = RigMeasure.LEFT
const RIGHT: int = RigMeasure.RIGHT
## How far the trunk is tipped forward (radians): on hands and knees, and flat.
const TIPPED: float = 1.38
const TIPPED_FLAT: float = 1.5
## The hips stand over the knees, so high as a share of the thigh; behind the middle of the body (metres, scale 1).
const HIPS_HIGH: float = 0.93
const HIPS_BACK: float = 0.30
const FLAT_HIGH: float = 0.15
const FLAT_BACK: float = -0.05
const KNEE: float = 0.065
const PALM: float = 0.03
## A knee or a hand is on the ground for this share of its cycle, goes so far each way under the body, and so high.
const SHARE: float = 0.5
const LIFT: float = 0.07
const HAND_LIFT: float = 0.10
## The ankle of a leg that lies on the ground, and how the foot is turned (toes down and back).
const ANKLE: float = 0.115
const TOES_BACK: float = 1.95
## The older model's shoe is one piece with its shin and stands on its tip.
const STIFF_ANKLE: float = 0.225
## The hands are so far aside. The viewer's own reach out higher, late in their way, so that they come up into the lower edge
## of the view before they go down on the earth.
const HANDS_APART: float = 0.19
const OWN_AHEAD: float = 0.5
const OWN_AHEAD_FLAT: float = 0.46
const OWN_HAND_LIFT: float = 0.27
const OWN_ARM_GIVES: float = 0.4
const OWN_LATE: float = 1.7
const ELBOW_WAY: Vector3 = Vector3(0.55, 0.15, 0.8)
const ELBOW_FLAT: Vector3 = Vector3(1.0, 0.3, 0.3)

var rig: RigMeasure
## Where the hands are asked for: a free one goes to the ground, one that holds something keeps it.
var arms: InteractionPose
## Where the palms and the knees are wanted (canonical; tests).
var palm_out: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var knee_out: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

var _chest: int = -2
var _neck: int = -1
## The request this wrote into, and which hands of it are its own.
var _wrote: PoseTargets
var _mine: Array[bool] = [false, false]


## `amount` of the pose (0 to 1), `flat` how much of it is lying on the chest, `phase` and `going` of the steps, `way` the
## body goes (radians from its front), `eyes_at` how far the viewer's own eyes are ahead of the model (metres; INF: a body
## seen by others).
func apply(skeleton: Skeleton3D, amount: float, flat: float, phase: float, going: float, way: float, eyes_at: float) -> void:
	if _chest == -2:
		_chest = skeleton.find_bone(&"chest")
		_neck = skeleton.find_bone(&"neck")
	var step: float = cos(TAU * phase) * going
	_pose_trunk(skeleton, amount, flat, step)
	for side: int in 2:
		_pose_leg(skeleton, side, amount, flat, phase, going, way)
	if arms != null:
		arms.own_shoulder = lerpf(InteractionPose.OWN_SHOULDER, OWN_ARM_GIVES, amount)
	for side: int in 2:
		_ask_for_palm(skeleton, side, amount, flat, phase, going, way, eyes_at)


func _pose_trunk(skeleton: Skeleton3D, amount: float, flat: float, step: float) -> void:
	var tip: float = lerpf(TIPPED, TIPPED_FLAT, flat)
	var hips_turn: Basis = Basis(Vector3.UP, -step * 0.09) * Basis(Vector3.RIGHT, -tip)
	var to_joint: Vector3 = hips_turn * ((rig.hip_joint_rest[LEFT] + rig.hip_joint_rest[RIGHT]) * 0.5 - rig.hips_rest)
	var high: float = lerpf(KNEE + rig.thigh_vec[LEFT].length() * HIPS_HIGH, FLAT_HIGH * rig.scale, flat) + absf(step) * 0.012
	var back: float = lerpf(HIPS_BACK, FLAT_BACK, flat) * rig.scale
	_turn_bone(skeleton, rig.hips, hips_turn, amount, Vector3(step * -0.015, high, back) - to_joint)
	if _chest >= 0:
		_rest_bone(skeleton, _chest, amount)
	_turn_bone(skeleton, rig.spine, Basis(Vector3.UP, step * 0.07) * Basis(Vector3.RIGHT, -tip - 0.06), amount)
	# The face stays where the body goes.
	if _neck >= 0:
		_turn_bone(skeleton, _neck, Basis(Vector3.RIGHT, -tip * 0.55), amount)
	_turn_bone(skeleton, rig.head, Basis(Vector3.RIGHT, -0.2 - 0.1 * flat), amount)


func _pose_leg(skeleton: Skeleton3D, side: int, amount: float, flat: float, phase: float, going: float, way: float) -> void:
	var out: float = 1.0 if side == RIGHT else -1.0
	var joint: Vector3 = rig.to_canon(skeleton.get_bone_global_pose(rig.thigh[side]).origin)
	var step: Vector2 = creep(fposmod(phase + (0.5 if side == RIGHT else 0.0), 1.0), LIFT) * going
	var thigh: float = rig.thigh_vec[side].length()
	var high: float = KNEE + step.y
	var reach: float = sqrt(maxf(thigh * thigh - (joint.y - high) * (joint.y - high), 0.0))
	var ahead: float = clampf(lerpf(step.x * cos(way), -reach, flat), -reach * 0.98, reach * 0.98)
	# The thigh is as long as it is: what is left of it goes aside.
	var aside: float = sqrt(maxf(reach * reach - ahead * ahead, 0.0))
	var knee: Vector3 = Vector3(joint.x + out * aside, high, joint.z - ahead)
	var shin: float = rig.shin_vec[side].length()
	var ankle_high: float = (ANKLE if rig.human else STIFF_ANKLE) * rig.scale + step.y * 0.5
	var back: float = sqrt(maxf(shin * shin - (ankle_high - high) * (ankle_high - high), 0.0))
	var ankle: Vector3 = knee + Vector3(-out * 0.16, 0.0, 1.0).normalized() * back
	ankle.y = ankle_high
	knee_out[side] = knee
	InteractionPose.solve_limb(
		skeleton, rig.thigh[side], rig.shin[side], rig.thigh_vec[side], rig.shin_vec[side],
		rig.to_skeleton(ankle), rig.to_skeleton((knee - (joint + ankle) * 0.5).normalized()), amount
	)
	if rig.human:
		_turn_bone(skeleton, rig.foot[side], Basis(Vector3.UP, out * 0.12) * Basis(Vector3.RIGHT, -TOES_BACK), amount)


## A free hand is put on the earth. The interaction layer brings it there after this pose, with the palm down.
func _ask_for_palm(skeleton: Skeleton3D, side: int, amount: float, flat: float, phase: float, going: float, way: float, eyes_at: float) -> void:
	var out: float = 1.0 if side == RIGHT else -1.0
	var is_own: bool = is_finite(eyes_at)
	var shoulder: Vector3 = rig.to_canon(skeleton.get_bone_global_pose(rig.upper_arm[side]).origin)
	var part: float = fposmod(phase + (0.0 if side == RIGHT else 0.5), 1.0)
	var step: Vector2 = creep(part, OWN_HAND_LIFT, OWN_LATE) * going if is_own else creep(part, HAND_LIFT) * going
	var ahead: float = -shoulder.z + lerpf(0.05, 0.02, flat)
	if is_own:
		ahead = eyes_at + lerpf(OWN_AHEAD, OWN_AHEAD_FLAT, flat)
	var along: Vector3 = Vector3(sin(way), 0.0, -cos(way)) * step.x
	var at: Vector3 = Vector3(out * lerpf(HANDS_APART, HANDS_APART + 0.07, flat), PALM + step.y, -ahead) + along
	palm_out[side] = at
	if arms == null or arms.targets == null:
		return
	var asked: PoseTargets = arms.targets
	if asked != _wrote:
		_wrote = asked
		_mine = [false, false]
	var is_full: bool = arms.hands != null and arms.hands.weight[side] > 0.02
	if is_full or (asked.arm_weight[side] > 0.0 and not _mine[side]):
		return
	_mine[side] = true
	asked.arm_in_spine[side] = false
	asked.arm_target[side] = at
	asked.arm_weight[side] = amount
	var pole: Vector3 = ELBOW_WAY.lerp(ELBOW_FLAT, flat)
	asked.arm_pole[side] = Vector3(pole.x * out, pole.y, pole.z)
	asked.hand_weight[side] = 1.0
	asked.hand_normal[side] = Vector3.DOWN
	asked.hand_thumb[side] = Vector3(-out, 0.0, 0.0)
	asked.hand_shape[side] = HandRig.open_palm()
	asked.shoulder_shift[side] = OWN_ARM_GIVES if is_own else 0.08


## Along its way and over the ground, a knee or a hand at this part of its cycle (x ahead of its place, y up).
static func creep(part: float, lift: float, late: float = 1.0) -> Vector2:
	var half: float = GaitClock.CRAWL_STEP * SHARE
	if part < SHARE:
		return Vector2(lerpf(half, -half, part / SHARE), 0.0)
	var swing: float = (part - SHARE) / (1.0 - SHARE)
	return Vector2(lerpf(-half, half, smoothstep(0.0, 1.0, swing)), sin(PI * pow(swing, late)) * lift)


## Turns a bone away from its rest (canonical), and puts it somewhere if a place is given, a share of the way.
func _turn_bone(skeleton: Skeleton3D, bone: int, turned: Basis, amount: float, place: Vector3 = Vector3.INF) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var goal: Basis = rig.basis_to_skeleton(turned) * skeleton.get_bone_global_rest(bone).basis
	pose.basis = Basis(pose.basis.get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), amount))
	if place.is_finite():
		pose.origin = pose.origin.lerp(rig.to_skeleton(place), amount)
	skeleton.set_bone_global_pose(bone, pose)


## A bone goes back to where its rest has it against its parent.
static func _rest_bone(skeleton: Skeleton3D, bone: int, amount: float) -> void:
	var now: Quaternion = skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, now.slerp(skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(), amount))
