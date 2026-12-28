class_name PoseTargets
extends RefCounted
## What the interaction layer wants of a body this frame, in the rig's canonical space (forward is -Z, right +X, up +Y;
## see RigMeasure):
## where the hips are, how the trunk leans, and where each hand and foot goes. A weight of 0 leaves the
## baked animation alone; 1 replaces it. The planner fills one of these, the modifier applies it.

const LEFT: int = RigMeasure.LEFT
const RIGHT: int = RigMeasure.RIGHT

var hips_weight: float = 0.0
## Absolute position of the hips bone.
var hips_position: Vector3 = Vector3.ZERO
## Forward lean (positive is forward) and sideways roll (positive leans to the right), in radians.
var hips_pitch: float = 0.0
var hips_roll: float = 0.0
var spine_pitch: float = 0.0
var spine_roll: float = 0.0
var spine_weight: float = 0.0
## What the head must add to the look pitch so that it still looks where the player looks.
var head_pitch_comp: float = 0.0
## Added on top of whatever else moves the trunk, weightless: the chest turning after the look (radians, positive turns
## left) and the lean of running, braking and cornering (forward and to the right positive).
var spine_yaw: float = 0.0
var lean_pitch: float = 0.0
var lean_roll: float = 0.0

var arm_weight: Array[float] = [0.0, 0.0]
var arm_target: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var arm_pole: Array[Vector3] = [Vector3(-0.5, -1.0, 0.3), Vector3(0.5, -1.0, 0.3)]
## True: the arm target is a point of the rest-pose body that rides with the spine bone (carrying, holding,
## the flashlight: the hands move with the torso). False: a point in model space (grips, a door, a ledge).
var arm_in_spine: Array[bool] = [false, false]
## How much each hand is turned to grip something (bars, a wheel): its palm faces `hand_normal` and its thumb points
## along `hand_thumb` (canonical unit vectors), the fingers bent as `hand_shape` says (HandRig; empty: loose).
var hand_weight: Array[float] = [0.0, 0.0]
var hand_normal: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var hand_thumb: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT]
## The hand goes there as it holds what is in it: turned and closed as before.
var keeps_hold: Array[bool] = [false, false]
## How far a shoulder may move out to let the hand reach its target (metres).
var shoulder_shift: Array[float] = [0.0, 0.0]
var hand_shape: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var leg_weight: Array[float] = [0.0, 0.0]
var leg_target: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var leg_pole: Array[Vector3] = [Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, -1.0)]


## One hand on a thing: its palm at `at`, turned and closed as `grip` says, the thing's axes being `basis` (canonical).
func put_hand(side: int, at: Vector3, basis: Basis, grip: HandGrip, weight: float = 1.0) -> void:
	arm_target[side] = at
	arm_weight[side] = weight
	arm_in_spine[side] = false
	hand_weight[side] = 1.0
	hand_normal[side] = (basis * grip.normal).normalized()
	hand_thumb[side] = (basis * grip.thumb).normalized()
	hand_shape[side] = grip.shape


func any_weight() -> bool:
	return hips_weight > 0.001 or spine_weight > 0.001 or arm_weight[0] > 0.001 or arm_weight[1] > 0.001 \
		or leg_weight[0] > 0.001 or leg_weight[1] > 0.001 or absf(spine_yaw) > 0.001 or absf(lean_pitch) > 0.001 \
		or absf(lean_roll) > 0.001


## Blends this request towards another one. Positions and angles are lerped by `amount`, weights follow too.
func blend_towards(other: PoseTargets, amount: float) -> void:
	hips_weight = lerpf(hips_weight, other.hips_weight, amount)
	hips_position = hips_position.lerp(other.hips_position, amount)
	hips_pitch = lerpf(hips_pitch, other.hips_pitch, amount)
	hips_roll = lerpf(hips_roll, other.hips_roll, amount)
	spine_pitch = lerpf(spine_pitch, other.spine_pitch, amount)
	spine_roll = lerpf(spine_roll, other.spine_roll, amount)
	spine_weight = lerpf(spine_weight, other.spine_weight, amount)
	head_pitch_comp = lerpf(head_pitch_comp, other.head_pitch_comp, amount)
	spine_yaw = lerpf(spine_yaw, other.spine_yaw, amount)
	lean_pitch = lerpf(lean_pitch, other.lean_pitch, amount)
	lean_roll = lerpf(lean_roll, other.lean_roll, amount)
	for side: int in 2:
		arm_weight[side] = lerpf(arm_weight[side], other.arm_weight[side], amount)
		arm_target[side] = arm_target[side].lerp(other.arm_target[side], amount)
		arm_in_spine[side] = other.arm_in_spine[side]
		arm_pole[side] = arm_pole[side].lerp(other.arm_pole[side], amount)
		hand_weight[side] = lerpf(hand_weight[side], other.hand_weight[side], amount)
		hand_normal[side] = _blend_direction(hand_normal[side], other.hand_normal[side], amount)
		hand_thumb[side] = _blend_direction(hand_thumb[side], other.hand_thumb[side], amount)
		hand_shape[side] = HandRig.blend(hand_shape[side], other.hand_shape[side], amount)
		leg_weight[side] = lerpf(leg_weight[side], other.leg_weight[side], amount)
		leg_target[side] = leg_target[side].lerp(other.leg_target[side], amount)
		leg_pole[side] = leg_pole[side].lerp(other.leg_pole[side], amount)


## A unit direction part way from `from` to `to`; opposite ones (no way between) jump at the half.
static func _blend_direction(from: Vector3, to: Vector3, amount: float) -> Vector3:
	var mixed: Vector3 = from.lerp(to, amount)
	if mixed.length() < 0.001:
		return to if amount >= 0.5 else from
	return mixed.normalized()
