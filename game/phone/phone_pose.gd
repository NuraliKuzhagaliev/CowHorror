class_name PhonePose
extends RefCounted
## The way of the phone from the hand that shines with it to the face that reads it, as one number `lift` (0 to 1). Pure:
## the same on every peer.

const SECONDS: float = 0.28
## Where the phone's foot is from the eyes of who reads, and its tilt (degrees); others see it held further off, so that
## it does not stand in the reader's nose.
const OWN: Vector3 = Vector3(0.0, -0.053, -0.178)
const SEEN: Vector3 = Vector3(0.02, -0.25, -0.34)
## The reader's own hand is so much lower on the case and behind it (in the phone): no finger lies on a key.
const HAND_OFF: Vector3 = Vector3(0.0, -0.036, -0.017)
## The phone and the arm with it have an angle of view of their own while they are read (HeldLook): the phone stays at an
## arm's natural distance, is big enough to read, and the world behind it does not swell. The angle is chosen near ANGLE so
## that a pixel of the little screen is a whole number of pixels of the window: then its letters are not bent.
const ANGLE: float = 42.0
const LEAST_ANGLE: float = 36.0
const MOST_ANGLE: float = 58.0
const TILT_OWN: float = 0.0
const TILT_SEEN: float = -28.0


static func place(eyes: Transform3D, in_hand: Transform3D, lift: float, is_own: bool) -> Transform3D:
	return in_hand.interpolate_with(eyes * before_eyes(is_own), smoothstep(0.0, 1.0, lift))


static func before_eyes(is_own: bool) -> Transform3D:
	var tilt: float = deg_to_rad(TILT_OWN if is_own else TILT_SEEN)
	return Transform3D(Basis(Vector3.RIGHT, tilt), OWN if is_own else SEEN)


## The four corners of its glass seen from the reader's eyes: upper left, upper right, lower right, lower left. `nod`: how
## the case has moved under a pressed key (PhoneLook.nod).
static func glass_corners(nod: Transform3D = Transform3D.IDENTITY) -> PackedVector3Array:
	var half: Vector2 = PhoneLook.SCREEN_SIZE * 0.5
	var place_own: Transform3D = before_eyes(true) * nod
	var corners: PackedVector3Array = []
	for side: Vector2 in [Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
		corners.append(place_own * (PhoneLook.SCREEN_AT + Vector3(side.x * half.x, side.y * half.y, 0.0)))
	return corners


## The angle for a window of this height (pixels), once the phone is before the face.
static func angle_for(height: float) -> float:
	var ahead: float = absf(OWN.z + PhoneLook.SCREEN_AT.z)
	var best: float = ANGLE
	var off: float = INF
	for times: int in range(1, 9):
		var angle: float = rad_to_deg(2.0 * atan(height * PhoneLook.SCREEN_SIZE.y / (2.0 * ahead * float(PhoneUi.SIZE.y * times))))
		if angle >= LEAST_ANGLE and angle <= MOST_ANGLE and absf(angle - ANGLE) < off:
			off = absf(angle - ANGLE)
			best = angle
	return best


## The angle on the way there: `rest` in the hand, `read` before the face.
static func angle_at(lift: float, rest: float, read: float) -> float:
	return lerpf(rest, read, smoothstep(0.0, 1.0, lift))


## Where the corners of the glass are in a picture of this size drawn with this angle (pixels).
static func glass_in(size: Vector2, angle: float, nod: Transform3D = Transform3D.IDENTITY) -> PackedVector2Array:
	var tall: float = tan(deg_to_rad(angle) * 0.5)
	var corners: PackedVector2Array = []
	for corner: Vector3 in glass_corners(nod):
		var at: Vector2 = Vector2(corner.x, -corner.y) / (-corner.z * tall)
		corners.append(size * 0.5 + at * size.y * 0.5)
	return corners


## The other way round: what a point of such a picture (pixels) points at on the plane of the keys (x, y in the model,
## metres).
static func on_the_keys(at: Vector2, size: Vector2, angle: float) -> Vector2:
	var tall: float = tan(deg_to_rad(angle) * 0.5)
	var off: Vector2 = (at - size * 0.5) / (size.y * 0.5) * tall
	var into: Transform3D = before_eyes(true).affine_inverse()
	var way: Vector3 = into.basis * Vector3(off.x, -off.y, -1.0)
	var hit: Vector3 = into.origin + way * ((PhoneLook.KEYS_AT - into.origin.z) / way.z)
	return Vector2(hit.x, hit.y)
