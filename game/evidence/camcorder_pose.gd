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
## At 2 the screen is this far ahead: at the lens's own angle it fills the height of the picture.
const NEAR_EYE: Vector3 = Vector3(0.0, 0.0, -0.056)


## One step of `lift` towards `goal`.
static func step(lift: float, goal: float, delta: float) -> float:
	var seconds: float = NEAR_SECONDS if lift > OPEN or (is_equal_approx(lift, OPEN) and goal > OPEN) else OPEN_SECONDS
	var next: float = move_toward(lift, goal, delta / seconds)
	# Not past the middle in one step: the two halves have their own pace.
	return OPEN if (lift - OPEN) * (next - OPEN) < 0.0 else next


## Where the camera is for these eyes when the hand alone would hold it at `in_hand` (both in the world).
static func place(eyes: Transform3D, in_hand: Transform3D, lift: float) -> Transform3D:
	var angles: Vector3 = TURNED * (PI / 180.0)
	var before: Transform3D = eyes * _screen_at(BEFORE_FACE, Basis.from_euler(angles))
	if lift <= OPEN:
		return in_hand.interpolate_with(before, smoothstep(0.0, 1.0, lift))
	return before.interpolate_with(eyes * _screen_at(NEAR_EYE, Basis.IDENTITY), smoothstep(0.0, 1.0, lift - OPEN))


static func _screen_at(point: Vector3, turn: Basis) -> Transform3D:
	return Transform3D(turn, point - turn * CamcorderLook.SCREEN_AT)
