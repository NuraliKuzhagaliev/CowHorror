class_name TapeShot
extends RefCounted
## How one frame of Arman's camcorder is taken: from where, how near it is zoomed, and by what light (TapeLens).

## The sun; the lamp on top of the camera; NightShot, which sees in the dark and sees green.
enum Light { DAY, LAMP, NIGHT_SHOT }

## Somebody fills this much of the height of the picture, as far as the zoom allows (degrees).
const TALL: float = 0.7
const HEIGHT: float = 1.85
const NEAREST_ZOOM: float = 7.0
const WIDEST: float = 70.0
## Others are in the picture with the nearest one when they are so near to him (metres).
const TOGETHER: float = 5.0
## Room on either side of a body (metres).
const ELBOWS: float = 0.55
## A group is not made smaller than this share of what one alone would be.
const LEAST_OF_ONE: float = 0.55

var from: Transform3D = Transform3D.IDENTITY
## Vertical, degrees.
var fov: float = WIDEST
var light: Light = Light.DAY
## How far off the one is who is filmed (metres); 0: whoever of the players is nearest.
var far: float = 0.0
## Not in this frame, though the eyes of the players would see them there.
var hidden: Array[Node] = []


static func make(at: Transform3D, angle: float, by: Light) -> TapeShot:
	var shot: TapeShot = TapeShot.new()
	shot.from = at
	shot.fov = angle
	shot.light = by
	return shot


## Pure: a picture from `eye` of whoever stands at `feet`: the nearest of them large and in the middle, and those beside him too.
static func of_people(eye: Vector3, feet: Array[Vector3], by: Light) -> TapeShot:
	var nearest: Vector3 = feet[0]
	for one: Vector3 in feet:
		if one.distance_squared_to(eye) < nearest.distance_squared_to(eye):
			nearest = one
	var away: float = maxf(_flat(nearest - eye).length(), 0.3)
	var middle: float = PathWalker.yaw_of(nearest - eye)
	var left: float = 0.0
	var right: float = 0.0
	for one: Vector3 in feet:
		if one.distance_to(nearest) <= TOGETHER:
			var off: float = wrapf(PathWalker.yaw_of(one - eye) - middle, -PI, PI)
			left = minf(left, off)
			right = maxf(right, off)
	var alone: float = _angle(HEIGHT / TALL, away)
	var wide: float = minf(right - left, PI * 0.6) + _angle(ELBOWS * 2.0, away)
	var all: float = 2.0 * atan(tan(wide * 0.5) * float(TapeLens.SIZE.y) / float(TapeLens.SIZE.x))
	var angle: float = clampf(maxf(alone, all), alone, alone / LEAST_OF_ONE)
	if angle >= all - 0.001:
		middle += (left + right) * 0.5
	# So near that he does not fit in: his face and not his belt.
	var height: float = lerpf(1.42, 0.95, smoothstep(1.2, 3.2, away))
	var pitch: float = atan2(nearest.y + height - eye.y, away)
	return make(Transform3D(Basis.from_euler(Vector3(pitch, middle, 0.0)), eye), clampf(rad_to_deg(angle), NEAREST_ZOOM, WIDEST), by)


## The angle under which so many metres are seen from `away`.
static func _angle(metres: float, away: float) -> float:
	return 2.0 * atan(metres * 0.5 / away)


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)
