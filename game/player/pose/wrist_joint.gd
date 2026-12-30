class_name WristJoint
extends RefCounted
## What a wrist can do, and what the rest of the arm does for it. A hand bends about 65 degrees to the palm and to the back,
## 30 to the little finger and 22 to the thumb, and hardly rolls: a roll is made by the whole arm, from the shoulder down.
## Pure functions of directions and rotations, the same on every peer; InteractionPose puts them on the bones.
##
## A bend is a Vector3 in radians: x towards the palm, y towards the thumb, z the roll about the forearm, all against the
## model's rest pose (RigMeasure.wrist_bend).

const TO_PALM: float = deg_to_rad(65.0)
const TO_BACK: float = deg_to_rad(65.0)
const TO_THUMB: float = deg_to_rad(22.0)
const TO_LITTLE: float = deg_to_rad(30.0)
## The elbow starts to help when a wrist is bent more than this share of its limits.
const EASY: float = 0.95
## The elbow goes no further round the line from the shoulder to the wrist than this, and all of it for a wrist that is
## bent so much too far (radians).
const MOST_SWIVEL: float = deg_to_rad(28.0)
const MOST_STRAIN: float = deg_to_rad(20.0)
## The hand and the arm that has to come to it are worked out from each other so many times.
const ROUNDS: int = 3
## A hand that holds something is given this share of the limits: the rest is for the body's own movement.
const HELD: float = 0.8
## How a roll of the hand is shared: the upper arm, the elbow, the length of the forearm (its twist bone). The little that
## is left the wrist itself takes.
const UPPER_SHARE: float = 0.36
const ELBOW_SHARE: float = 0.26
const FOREARM_SHARE: float = 0.36
## A drawn clip may turn a hand right round: from this far off the middle to half a turn less and less is shared, so that
## nothing jumps where the roll changes its sign.
const FULL_ROLL: float = deg_to_rad(155.0)
## The middle of what a forearm does, against the hanging hand: a good way towards the upturned palm (radians).
const PALM_UP: float = deg_to_rad(70.0)


## How far outside of `share` of its limits a bend is (radians, 0 inside).
static func excess(bend: Vector3, share: float = 1.0) -> float:
	var over: Vector2 = Vector2(
		maxf(maxf(bend.x - TO_PALM * share, -bend.x - TO_BACK * share), 0.0),
		maxf(maxf(bend.y - TO_THUMB * share, -bend.y - TO_LITTLE * share), 0.0)
	)
	return over.length()


static func is_natural(bend: Vector3, slack: float = 0.02) -> bool:
	return excess(bend) <= slack


## A hand turned to `hand` (its bone's basis) with the forearm coming along `way` (unit, the same space): the nearest turn
## that the wrist can do, `share` of its limits.
static func limit(rig: RigMeasure, side: int, hand: Basis, way: Vector3, share: float = 1.0) -> Basis:
	var back: Vector3 = hand.inverse() * way
	var bend: Vector2 = rig.bend_from(side, back)
	var kept: Vector2 = Vector2(clampf(bend.x, -TO_BACK * share, TO_PALM * share), clampf(bend.y, -TO_LITTLE * share, TO_THUMB * share))
	if kept.is_equal_approx(bend):
		return hand
	var allowed: Vector3 = (
		-rig.thumb_side[side] * sin(kept.y)
		+ (rig.finger_dir[side] * cos(kept.x) - rig.palm_normal[side] * sin(kept.x)) * cos(kept.y)
	).normalized()
	if allowed.dot(back) < -0.9999:
		return hand
	return hand * Basis(Quaternion(allowed, back))


## Which way the elbow goes so that the wrist of a hand turned to `hand` can stay easy: `pole` where that is enough, else
## round towards the place straight behind the hand, no further than needed.
static func elbow_pole(
	rig: RigMeasure, side: int, hand: Basis, shoulder: Vector3, wrist: Vector3, upper: float, fore: float, pole: Vector3
) -> Vector3:
	var axis: Vector3 = (wrist - shoulder).normalized()
	var from: Vector3 = pole - axis * pole.dot(axis)
	var behind: Vector3 = -(hand * rig.finger_dir[side])
	var to: Vector3 = behind - axis * behind.dot(axis)
	if from.length() < 0.01 or to.length() < 0.01:
		return pole
	from = from.normalized()
	# Straight behind the hand is no direction at all when the hand points along the arm, and neither is the way round to
	# just the other side: then it hardly counts.
	var apart: float = from.angle_to(to)
	var most: float = minf(apart, MOST_SWIVEL) * smoothstep(0.0, 0.25, to.length()) * (1.0 - smoothstep(2.3, PI, apart))
	var about: Vector3 = axis * signf(axis.dot(from.cross(to)))
	if most < 0.001 or about == Vector3.ZERO:
		return pole
	var solution: TwoBoneIk.Solution = TwoBoneIk.solve(shoulder, wrist, upper, fore, from)
	var middle: Vector3 = shoulder + axis * (solution.joint - shoulder).dot(axis)
	var out: Vector3 = solution.joint - middle
	# As far as the wrist needs it and as it helps: both change smoothly while the hand moves, so the elbow does.
	var strain: float = _strain(rig, side, hand, solution.end, middle + out)
	var eased: float = _strain(rig, side, hand, solution.end, middle + out.rotated(about, most))
	if strain <= eased:
		return pole
	return from.rotated(about, most * smoothstep(0.0, MOST_STRAIN, strain) * (1.0 - eased / strain))


## The turn that a hand asked for `hand` with its palm at `palm` ends up with when the shoulder is at `shoulder` (one space,
## any). For a hold that is placed from the eyes: what it gives up then hangs on the view alone, not on a shoulder that
## breathes and that its owner has elsewhere than the others see it, so the thing stands still in the hand and alike for all.
static func eased(rig: RigMeasure, side: int, hand: Basis, shoulder: Vector3, palm: Vector3, pole: Vector3) -> Basis:
	var upper: float = rig.upper_arm_vec[side].length()
	var fore: float = rig.wrist_vec[side].length()
	var turned: Basis = hand
	for time: int in ROUNDS:
		var wrist: Vector3 = palm - turned * rig.palm_in_hand[side]
		var way_out: Vector3 = elbow_pole(rig, side, hand, shoulder, wrist, upper, fore, pole)
		var solution: TwoBoneIk.Solution = TwoBoneIk.solve(shoulder, wrist, upper, fore, way_out)
		turned = limit(rig, side, hand, (solution.end - solution.joint).normalized(), HELD)
	return turned


static func _strain(rig: RigMeasure, side: int, hand: Basis, wrist: Vector3, elbow: Vector3) -> float:
	var bend: Vector2 = rig.bend_from(side, hand.inverse() * (wrist - elbow).normalized())
	return excess(Vector3(bend.x, bend.y, 0.0), EASY)


## How far the upper arm would roll for the elbow to bend about its `hinge`: the forearm goes along `fore`, the upper arm
## along `way` (unit, one space). An arm that is straight says nothing (0).
static func shoulder_roll(hinge: Vector3, way: Vector3, fore: Vector3) -> float:
	var about: Vector3 = way.cross(fore)
	return hinge.signed_angle_to(about, way) * smoothstep(0.08, 0.3, about.length()) if about.length() > 0.001 else 0.0


## The part of a hand's roll that the arm shares out. The shoulder's own part of it (`shoulder_roll`) says which way round
## the arm has come, and a palm turns up further than down: under a torch it is most of half a turn from a hanging hand.
static func shared_roll(roll: float, shoulder: float, side: int) -> float:
	var middle: float = shoulder + (PALM_UP if side == RigMeasure.RIGHT else -PALM_UP)
	var from_middle: float = wrapf(roll - middle, -PI, PI)
	return (middle + from_middle) * (1.0 - smoothstep(FULL_ROLL, PI, absf(from_middle)))
