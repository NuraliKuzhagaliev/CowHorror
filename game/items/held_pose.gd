class_name HeldPose
extends RefCounted
## Where a carried item sits for the one who carries it. It is held in front of the body, not
## glued to the camera: looking down only tilts it a little, so it never sinks into the legs
## or the lap, and with nothing in the hands the arms are out of sight.

## How much of the look-up/down angle the hands follow.
const PITCH_FOLLOW: float = 0.3
## Seen from the eyes: right and low in front, for one hand.
const HAND: Vector3 = Vector3(0.26, -0.30, -0.55)
## Both hands, against the chest and lower.
const HEAVY: Vector3 = Vector3(0.0, -0.50, -0.62)
## Below the picture, where the hand is when it is empty.
const POCKET: Vector3 = Vector3(0.24, -1.0, -0.2)


## The view turned the way the hands follow it: all of the turning, a part of the tilt.
static func steady_basis(view: Transform3D) -> Basis:
	var angles: Vector3 = view.basis.get_euler(EULER_ORDER_YXZ)
	return Basis.from_euler(Vector3(angles.x * PITCH_FOLLOW, angles.y, 0.0), EULER_ORDER_YXZ)


static func hand_transform(view: Transform3D, heavy: bool) -> Transform3D:
	var basis: Basis = steady_basis(view)
	return Transform3D(basis, view.origin + basis * (HEAVY if heavy else HAND))


static func pocket_transform(view: Transform3D) -> Transform3D:
	var basis: Basis = steady_basis(view)
	return Transform3D(basis, view.origin + basis * POCKET)
