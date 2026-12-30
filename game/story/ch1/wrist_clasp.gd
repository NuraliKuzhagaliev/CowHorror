class_name WristClasp
extends RefCounted
## Two people hold each other by the wrist, right hand to right hand: one hangs, the other has them. Both hands are worked out
## from one frame in the world, so that they meet on every screen, whoever is above and whoever is below: a player who holds
## Arman, or Arman who holds a player.
##
## The frame: its middle is where the two wrists cross, +Y runs up the arm of the one who hangs towards the one who holds, +X is
## the right side of the one who holds. The two hands are the same hand turned round by half a turn.

## From palm to palm along the arms (metres): each palm lies on the other's wrist.
const APART: float = 0.085
## A palm's skin is so far from the plane between the two arms (metres).
const THICK: float = 0.006
## The fingers go round the wrist, not along the arm: so far turned (radians).
const ROUND: float = 0.5
const HAND: int = RigMeasure.RIGHT
## Fingers and thumb closed on a wrist (degrees a joint; HandRig.shape).
const FINGERS: Vector3 = Vector3(48.0, 58.0, 34.0)
const THUMB: Vector3 = Vector3(22.0, 26.0, 22.0)
const THUMB_SWING: float = -6.0


## `middle`: where they meet; `up`: from the one who hangs to the one who holds; `right`: the right of the one who holds.
static func frame(middle: Vector3, up: Vector3, right: Vector3) -> Transform3D:
	var along: Vector3 = up.normalized()
	var across: Vector3 = (right - along * right.dot(along)).normalized()
	return Transform3D(Basis(across, along, across.cross(along)), middle)


## The hand of the one who holds (`is_above`) or of the one who hangs, closed by `closed` (0: open and reaching, 1: a grip).
static func hand(of: Transform3D, is_above: bool, share: float, closed: float = 1.0) -> HandHold:
	var way: float = -1.0 if is_above else 1.0
	var faces: Vector3 = of.basis.x * way
	var place: Vector3 = of.origin + of.basis.y * way * APART / 2.0 - faces * THICK
	# The thumbs are both on the upper side; turned about the palm the fingers go over the wrist and round it.
	var thumb: Vector3 = (-of.basis.z).rotated(faces, ROUND)
	var shape: PackedFloat32Array = HandRig.blend(HandRig.open_palm(), HandRig.shape(FINGERS, THUMB, THUMB_SWING), clampf(closed, 0.0, 1.0))
	return HandHold.make(HAND, place, faces, thumb, shape, share)
