class_name CamcorderPose
extends RefCounted
## The way of the camcorder from the hand to the eye (the script of 2026-12-25 v23), as one number `lift`: 0 in the hand
## with its screen shut, 1 before the face with the screen open, 2 so close that the screen fills the picture. Pure: the
## same on every peer, so the others see it go up too.

const OPEN: float = 1.0
const AT_EYE: float = 2.0
## Seconds from 0 to 1 and from 1 to 2.
const OPEN_SECONDS: float = 0.44
const NEAR_SECONDS: float = 0.36
## Where the middle of the screen is from the eyes at 1 (metres) and how the camera is turned there (degrees).
const BEFORE_FACE: Vector3 = Vector3(-0.012, -0.022, -0.19)
const TURNED: Vector3 = Vector3(-5.0, 7.0, 0.0)
## Over the files its flip screen is square before the eyes, with the keys beside it, and it is drawn with an angle of view of
## its own (HeldLook), as the phone is: near LEAF_ANGLE, chosen so that a pixel of the screen is a whole number of pixels of
## the window. LEAF_OFF: where the middle of the screen is then, high enough for what is said to stand under it and low enough
## for a window 540 high. The flip screen stands this far past square (degrees).
const LEAF_SECONDS: float = 0.3
const LEAF_OFF: Vector3 = Vector3(0.008, 0.00236, -0.15)
const LEAF_TURN: float = 3.0
const LEAF_ANGLE: float = 24.0
const LEAF_LEAST: float = 16.0
const LEAF_MOST: float = 36.0
## At 2 the screen is this far ahead: at the lens's own angle it fills the height of the picture.
const NEAR_EYE: Vector3 = Vector3(0.0, 0.0, -0.056)
## Held for others to look too (TapeCircle), as everybody but its holder sees it: the middle of the screen before the breast,
## a bit below the chin (from the head bone of a body of scale 1, along its heading), tipped up to the face (degrees).
const SHARED_OFF: Vector3 = Vector3(0.03, -0.13, -0.31)
const SHARED_TIP: float = -32.0
const SHARED_SECONDS: float = 0.3
## The left hand under its front there: the point in the palm, where the palm faces and the fingers point (camera space).
const UNDER_AT: Vector3 = Vector3(-0.012, 0.004, -0.03)
const UNDER_PALM: Vector3 = Vector3(0.0, 1.0, 0.0)
const UNDER_FINGERS: Vector3 = Vector3(0.5, 0.0, -0.866)


## One step of `lift` towards `goal`.
static func step(lift: float, goal: float, delta: float) -> float:
	var seconds: float = NEAR_SECONDS if lift > OPEN or (is_equal_approx(lift, OPEN) and goal > OPEN) else OPEN_SECONDS
	var next: float = move_toward(lift, goal, delta / seconds)
	# Not past the middle in one step: the two halves have their own pace.
	return OPEN if (lift - OPEN) * (next - OPEN) < 0.0 else next


## Where the camera is for these eyes when the hand alone would hold it at `in_hand` (both in the world). `leaf`: how far it
## has come round for the files.
static func place(eyes: Transform3D, in_hand: Transform3D, lift: float, leaf: float = 0.0) -> Transform3D:
	var angles: Vector3 = TURNED * (PI / 180.0)
	var held: Transform3D = _screen_at(BEFORE_FACE, Basis.from_euler(angles))
	var before: Transform3D = eyes * (held.interpolate_with(leaf_place(), smoothstep(0.0, 1.0, leaf)) if leaf > 0.0 else held)
	if lift <= OPEN:
		return in_hand.interpolate_with(before, smoothstep(0.0, 1.0, lift))
	return before.interpolate_with(eyes * _screen_at(NEAR_EYE, Basis.IDENTITY), smoothstep(0.0, 1.0, lift - OPEN))


## Where the camera is, held for others to look too. `head`: the head bone's place with the heading of the body.
static func shared_place(head: Transform3D, scale: float) -> Transform3D:
	return head * _screen_at(SHARED_OFF * scale, Basis(Vector3.RIGHT, deg_to_rad(SHARED_TIP)))


static func _screen_at(point: Vector3, turn: Basis) -> Transform3D:
	return Transform3D(turn, point - turn * CamcorderLook.SCREEN_AT)


## Where the camera is from the eyes over the files.
static func leaf_place() -> Transform3D:
	return _screen_at(LEAF_OFF, Basis(Vector3.UP, deg_to_rad(LEAF_TURN)))


## Its own angle of view over the files, for a window of this height (pixels).
static func leaf_angle(height: float) -> float:
	var best: float = LEAF_ANGLE
	var off: float = INF
	for times: int in range(1, 13):
		var angle: float = rad_to_deg(2.0 * atan(height * CamcorderLook.SCREEN_SIZE.y / (2.0 * absf(LEAF_OFF.z) * float(CameraMenu.SCREEN.y * times))))
		if angle >= LEAF_LEAST and angle <= LEAF_MOST and absf(angle - LEAF_ANGLE) < off:
			off = absf(angle - LEAF_ANGLE)
			best = angle
	return best


## Where the corners of the flip screen are in a picture of this size drawn with this angle (pixels): upper left, upper
## right, lower right, lower left. `nod`: how the case has moved under a pressed key (CamcorderLook.nod).
static func leaf_glass(size: Vector2, angle: float, nod: Transform3D = Transform3D.IDENTITY) -> PackedVector2Array:
	var tall: float = tan(deg_to_rad(angle) * 0.5)
	var square: Basis = Basis(Vector3.UP, deg_to_rad(-LEAF_TURN))
	var half: Vector2 = CamcorderLook.SCREEN_SIZE * 0.5
	var corners: PackedVector2Array = []
	for side: Vector2 in [Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
		var corner: Vector3 = leaf_place() * nod * (CamcorderLook.SCREEN_AT + square * Vector3(side.x * half.x, side.y * half.y, 0.0))
		corners.append(size * 0.5 + Vector2(corner.x, -corner.y) / (-corner.z * tall) * size.y * 0.5)
	return corners
