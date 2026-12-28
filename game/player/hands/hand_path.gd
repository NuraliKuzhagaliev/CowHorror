class_name HandPath
extends RefCounted
## The way of a hand with a thing in it, from where the thing is kept to where it is held. Its owner sees it come in over
## the lower edge of the picture, all of it; everybody else sees the arm go to the pocket (or the strap) and come up. On the
## way the thing turns: a flashlight comes up looking at the ground, a bottle tipped. Pure: the same on every peer.

## Just under the lower edge of the owner's picture, seen from the eyes (the right hand's; mirrored for the left one).
const UNDER_THE_EDGE: Vector3 = Vector3(0.24, -0.42, -0.34)
## Everybody else: the pocket, and the elbow side the hand comes round by.
const POCKET: Vector3 = Vector3(0.24, -0.78, 0.0)
const ROUND_BY: Vector3 = Vector3(0.32, -0.46, -0.22)
## How far a thing is turned when it is still down (degrees, about the axes of the view): what shines, and the rest.
const LAMP_TURN: Vector3 = Vector3(-52.0, 0.0, 6.0)
const PLAIN_TURN: Vector3 = Vector3(-34.0, 0.0, 16.0)
## The arm leaves the walk of the body for this first part of the way.
const ARM_BY: float = 0.3


## Where the palm is and how the thing in it is turned at `amount` of the way to `hold` (both in the world). `kept_at` is
## where the thing is kept when that is not the pocket (INF: the pocket).
static func on_the_way(hold: Transform3D, eyes: Transform3D, aims: bool, side: int, amount: float, is_own: bool, kept_at: Vector3 = Vector3.INF) -> Transform3D:
	if amount >= 1.0:
		return hold
	var steady: Basis = HeldPose.steady_basis(eyes)
	var from: Vector3 = eyes.origin + steady * HeldPose.side_point(UNDER_THE_EDGE, side)
	if not is_own:
		var heading: Basis = HeldPose.heading_basis(eyes)
		var pocket: Vector3 = kept_at if kept_at.is_finite() else eyes.origin + heading * HeldPose.side_point(POCKET, side)
		var round_by: Vector3 = eyes.origin + heading * HeldPose.side_point(ROUND_BY, side)
		from = pocket.lerp(round_by, amount).lerp(round_by.lerp(hold.origin, amount), amount)
	else:
		from = from.lerp(hold.origin, amount)
	var turn: Vector3 = (LAMP_TURN if aims else PLAIN_TURN) * (PI / 180.0) * (1.0 - amount)
	if side != RigMeasure.RIGHT:
		turn = Vector3(turn.x, -turn.y, -turn.z)
	return Transform3D(steady * Basis.from_euler(turn) * steady.inverse() * hold.basis, from)


## How much of the arm the hold has at `amount`.
static func arm_share(amount: float) -> float:
	return smoothstep(0.0, ARM_BY, amount)
