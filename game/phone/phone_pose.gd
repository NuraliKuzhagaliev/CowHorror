class_name PhonePose
extends RefCounted
## The way of the phone from the hand that shines with it to the face that reads it, as one number `lift` (0 to 1). Pure:
## the same on every peer.

const SECONDS: float = 0.28
## Where the phone's foot is from the eyes of who reads, and its tilt (degrees); others see it held further off, so that
## it does not stand in the reader's nose.
const OWN: Vector3 = Vector3(0.02, -0.080, -0.178)
const SEEN: Vector3 = Vector3(0.02, -0.25, -0.34)
## The angle of the view of who reads: the phone stays at an arm's natural distance and can be read.
const READING_FOV: float = 48.0
const TILT_OWN: float = 0.0
const TILT_SEEN: float = -28.0


static func place(eyes: Transform3D, in_hand: Transform3D, lift: float, is_own: bool) -> Transform3D:
	return in_hand.interpolate_with(eyes * before_eyes(is_own), smoothstep(0.0, 1.0, lift))


static func before_eyes(is_own: bool) -> Transform3D:
	var tilt: float = deg_to_rad(TILT_OWN if is_own else TILT_SEEN)
	return Transform3D(Basis(Vector3.RIGHT, tilt), OWN if is_own else SEEN)


## The four corners of its glass seen from the reader's eyes: upper left, upper right, lower right, lower left.
static func glass_corners() -> PackedVector3Array:
	var half: Vector2 = PhoneLook.SCREEN_SIZE * 0.5
	var place_own: Transform3D = before_eyes(true)
	var corners: PackedVector3Array = []
	for side: Vector2 in [Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
		corners.append(place_own * (PhoneLook.SCREEN_AT + Vector3(side.x * half.x, side.y * half.y, 0.0)))
	return corners
