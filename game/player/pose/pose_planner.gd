class_name PosePlanner
extends RefCounted
## Turns "what is the body doing" into hand, foot and hip targets, all in the model's own space and all
## scaled by what RigMeasure found on the skeleton. Pure functions: nothing here reads the scene.

const LEFT: int = RigMeasure.LEFT
const RIGHT: int = RigMeasure.RIGHT
## On a bike the arms stay this share of their full length: bent, never locked.
const BIKE_ARM_EXTENSION: float = 0.86
const BIKE_LEAN_MIN: float = deg_to_rad(10.0)
const BIKE_LEAN_MAX: float = deg_to_rad(62.0)
## How the lean is split: the pelvis tips a little, the spine does the rest.
const HIPS_SHARE: float = 0.3
## The legs stay this share of their full length at the bottom of a pedal stroke.
const LEG_EXTENSION: float = 0.96
## Where the eyes are, seen from the head bone (scale 1): above and in front of it.
const EYE_IN_HEAD: Vector3 = Vector3(0.0, 0.09, -0.10)
## A rider's body leans into a turn by this much at full steering and speed.
const MAX_ROLL: float = deg_to_rad(9.0)


## A bike rider: seated on the saddle, torso leaned onto the bars, both hands on the grips, feet on
## the pedals. `saddle`, `grips` and `pedals` are model-space points; `roll` leans into a turn.
static func bike(rig: RigMeasure, saddle: Vector3, grips: Array[Vector3], pedals: Array[Vector3], roll: float) -> PoseTargets:
	var out: PoseTargets = PoseTargets.new()
	var hips: Vector3 = _bike_hips(rig, saddle, pedals)
	var lean: float = _lean_for_reach(rig, hips, grips, BIKE_ARM_EXTENSION)
	out.hips_weight = 1.0
	out.spine_weight = 1.0
	out.hips_position = hips
	out.hips_pitch = lean * HIPS_SHARE
	out.spine_pitch = lean * (1.0 - HIPS_SHARE)
	out.hips_roll = roll * 0.6
	out.spine_roll = roll * 0.4
	out.head_pitch_comp = lean
	for side: int in 2:
		var sign: float = 1.0 if side == RIGHT else -1.0
		out.arm_weight[side] = 1.0
		out.arm_target[side] = grips[side]
		out.arm_pole[side] = Vector3(sign * 0.8, -0.6, 0.35)
		out.leg_weight[side] = 1.0
		out.leg_target[side] = pedals[side] + Vector3(0.0, rig.ankle_drop() + 0.02, rig.ball_ahead())
		out.leg_pole[side] = Vector3(sign * 0.25, 0.15, -1.0)
	return out


## Where the hips bone goes on a saddle: on top of it, but never so high that the legs cannot reach
## the lowest pedal.
static func _bike_hips(rig: RigMeasure, saddle: Vector3, pedals: Array[Vector3]) -> Vector3:
	var hips: Vector3 = Vector3(saddle.x, saddle.y + rig.seat_depth(), saddle.z + 0.085 * rig.scale)
	var joint_below: float = rig.hips_rest.y - rig.hip_joint_rest[RIGHT].y
	for side: int in 2:
		var ankle: Vector3 = pedals[side] + Vector3(0.0, rig.ankle_drop() + 0.02, rig.ball_ahead())
		var reach: float = rig.leg_length(side) * LEG_EXTENSION
		var across: float = Vector2(ankle.x - (hips.x + rig.hip_joint_rest[side].x), ankle.z - hips.z).length()
		var lowest_hips: float = ankle.y + joint_below + sqrt(maxf(reach * reach - across * across, 0.0))
		hips.y = minf(hips.y, lowest_hips)
	return hips


## The trunk's forward lean (radians) at which the shoulders are `extension` of an arm's length from the grips.
static func _lean_for_reach(rig: RigMeasure, hips: Vector3, grips: Array[Vector3], extension: float) -> float:
	var wanted: float = rig.arm_length() * extension
	var best: float = BIKE_LEAN_MIN
	var best_error: float = INF
	var steps: int = 52
	for step: int in steps + 1:
		var lean: float = lerpf(BIKE_LEAN_MIN, BIKE_LEAN_MAX, float(step) / float(steps))
		var shoulder: Vector3 = shoulder_position(rig, hips, lean * HIPS_SHARE, lean * (1.0 - HIPS_SHARE), RIGHT)
		var error: float = absf(shoulder.distance_to(grips[RIGHT]) - wanted)
		if error < best_error:
			best_error = error
			best = lean
	return best


## Model-space position of a shoulder joint for a given hips position and trunk pitches (forward positive).
static func shoulder_position(rig: RigMeasure, hips: Vector3, hips_pitch: float, spine_pitch: float, side: int) -> Vector3:
	var hips_basis: Basis = Basis(Vector3.RIGHT, -hips_pitch)
	var spine_basis: Basis = hips_basis * Basis(Vector3.RIGHT, -spine_pitch)
	return hips + hips_basis * (rig.spine_rest - rig.hips_rest) + spine_basis * (rig.shoulder_rest[side] - rig.spine_rest)


# ---------------------------------------------------------------- car

## Radius of the steering wheel, where the hands go.
const WHEEL_RADIUS: float = 0.19
## Where on the wheel the hands rest, as an angle from 3 o'clock (counter-clockwise, seen by the driver).
const WHEEL_HAND_ANGLE: float = deg_to_rad(18.0)
## A full turn of the wheel is this many radians at full steering.
const WHEEL_LOCK: float = 1.4


## The frame of the rim under a hand, in the wheel's space: +Y up along the rim, +Z towards the driver, +X to the right.
static func rim_frame(_rig: RigMeasure, side: int, turn: float, radius: float = WHEEL_RADIUS, rest: float = WHEEL_HAND_ANGLE) -> Transform3D:
	var angle: float = (rest if side == RIGHT else PI - rest) + turn * WHEEL_LOCK
	var radial: Vector3 = Vector3(cos(angle), sin(angle), 0.0)
	var right: Vector3 = radial if side == RIGHT else -radial
	return Transform3D(Basis(right, Vector3.BACK.cross(right), Vector3.BACK), radial * radius)


## The driver: both hands on the wheel (`wheel` is the marker's transform in model space: +Y up along
## the wheel, +Z towards the driver), turned by `turn` (left positive, -1..1). Feet on the pedals.
static func car_driver(rig: RigMeasure, wheel: Transform3D, turn: float, gas: float, brake: float) -> PoseTargets:
	var out: PoseTargets = PoseTargets.new()
	var turned: float = turn * WHEEL_LOCK
	for side: int in 2:
		var angle: float = (WHEEL_HAND_ANGLE if side == RIGHT else PI - WHEEL_HAND_ANGLE) + turned
		var on_wheel: Vector3 = Vector3(cos(angle), sin(angle), 0.0) * WHEEL_RADIUS
		var sign: float = 1.0 if side == RIGHT else -1.0
		out.arm_weight[side] = 1.0
		out.arm_target[side] = wheel * on_wheel
		out.arm_pole[side] = Vector3(sign * 0.9, -0.8, 0.5)
	# Feet stay where the seated pose put them; the right one presses the gas, the left one the brake.
	var ankle_y: float = rig.ankle_drop()
	var ahead: float = 0.78 * rig.scale
	out.leg_weight = [1.0, 1.0]
	out.leg_target[LEFT] = Vector3(-0.10 * rig.scale, ankle_y + 0.0, -ahead - 0.04 * brake)
	out.leg_target[RIGHT] = Vector3(0.10 * rig.scale, ankle_y + 0.012 * (1.0 - gas), -ahead - 0.04 * gas)
	out.leg_pole[LEFT] = Vector3(-0.15, 1.0, -0.2)
	out.leg_pole[RIGHT] = Vector3(0.15, 1.0, -0.2)
	return out


## A passenger: one hand rests on the lap, the one next to the door on the door.
static func car_passenger(rig: RigMeasure, seat_side: float) -> PoseTargets:
	var out: PoseTargets = PoseTargets.new()
	var scale: float = rig.scale
	var door_side: int = LEFT if seat_side < 0.0 else RIGHT
	var lap_side: int = RIGHT if door_side == LEFT else LEFT
	var lap_x: float = 0.15 * scale * (1.0 if lap_side == RIGHT else -1.0)
	var door_x: float = 0.40 * scale * (1.0 if door_side == RIGHT else -1.0)
	out.arm_weight = [1.0, 1.0]
	out.arm_in_spine = [true, true]
	out.arm_target[lap_side] = Vector3(lap_x, rig.hips_rest.y + 0.03, -0.24 * scale)
	out.arm_target[door_side] = Vector3(door_x, rig.hips_rest.y + 0.20 * scale, -0.14 * scale)
	out.arm_pole[lap_side] = Vector3(0.5 if lap_side == RIGHT else -0.5, -1.0, 0.8)
	out.arm_pole[door_side] = Vector3(0.9 if door_side == RIGHT else -0.9, -0.6, 0.5)
	return out


# ---------------------------------------------------------------- hands and items

static func _side_sign(side: int) -> float:
	return 1.0 if side == RIGHT else -1.0


## Holding still in a narrow place: both hands before the mouth, the elbows in. Nothing of it is further out than a
## wardrobe is deep.
static func cower(rig: RigMeasure, out: PoseTargets) -> void:
	var scale: float = rig.scale
	for side: int in 2:
		out.arm_weight[side] = 1.0
		out.arm_in_spine[side] = true
		out.arm_target[side] = Vector3(_side_sign(side) * 0.05 * scale, 1.40 * scale, -0.16 * scale)
		out.arm_pole[side] = Vector3(_side_sign(side) * 0.35, -1.0, 0.1)
		turn_palm(out, side, Vector3(-_side_sign(side) * 0.5, 0.0, 1.0), Vector3(-_side_sign(side) * 0.5, 0.9, 0.0), HandRig.cupped())


## Where the hips are when somebody sits huddled (canonical, scale 1), how far the trunk is bent, where the feet stand and
## where the hands hold the shins.
const HUDDLE_HIPS: Vector3 = Vector3(0.0, 0.17, 0.16)
const HUDDLE_LEAN: float = deg_to_rad(8.0)
const HUDDLE_SPINE: float = deg_to_rad(34.0)
const HUDDLE_FEET: Vector3 = Vector3(0.085, 0.0, -0.20)
const HUDDLE_HANDS: Vector3 = Vector3(0.045, 0.36, -0.33)


## Under a table: bent down so far more, the arms lower.
const HUDDLE_BEND: float = deg_to_rad(30.0)
const HUDDLE_LOW_HANDS: float = 0.13


## Sitting on the ground with the knees to the chin and the arms round them; `bend` (0 to 1): with the head down.
static func huddle(rig: RigMeasure, out: PoseTargets, bend: float = 0.0) -> void:
	var scale: float = rig.scale
	out.hips_weight = 1.0
	out.hips_position = HUDDLE_HIPS * scale
	out.hips_pitch = HUDDLE_LEAN
	out.spine_weight = 1.0
	out.spine_pitch = HUDDLE_SPINE + HUDDLE_BEND * bend
	out.head_pitch_comp = HUDDLE_LEAN + out.spine_pitch
	for side: int in 2:
		var sign: float = _side_sign(side)
		out.leg_weight[side] = 1.0
		out.leg_target[side] = Vector3(sign * HUDDLE_FEET.x, 0.0, HUDDLE_FEET.z) * scale + Vector3.UP * rig.ankle_drop()
		out.leg_pole[side] = Vector3(sign * 0.12, 1.0, -0.5)
		out.arm_weight[side] = 1.0
		out.arm_in_spine[side] = false
		out.arm_target[side] = Vector3(sign * HUDDLE_HANDS.x, HUDDLE_HANDS.y - HUDDLE_LOW_HANDS * bend, HUDDLE_HANDS.z) * scale
		out.arm_pole[side] = Vector3(sign * 1.0, -0.25, 0.25)
		turn_palm(out, side, Vector3(-sign * 0.2, -0.25, 1.0), Vector3(-sign, 0.0, -0.1), HandRig.shape(Vector3(30.0, 34.0, 20.0), Vector3(10.0, 16.0, 16.0)))


## A throw held ready: the right hand cocked back over the shoulder, waiting for the button to be let go.
static func throw_ready(rig: RigMeasure, out: PoseTargets) -> void:
	out.arm_weight[RIGHT] = 1.0
	out.arm_in_spine[RIGHT] = true
	out.arm_target[RIGHT] = _cocked(rig)
	out.arm_pole[RIGHT] = THROW_POLE


## Where the throwing hand is drawn back to, behind and above the right shoulder.
static func _cocked(rig: RigMeasure) -> Vector3:
	return rig.shoulder_rest[RIGHT] + Vector3(0.30, 0.42, 0.62) * rig.arm_length()


## Limits a look direction (model space) so that an arm following it stays in front of the body.
static func arm_direction(look: Vector3) -> Vector3:
	var flat: Vector2 = Vector2(look.x, look.z)
	var yaw: float = atan2(flat.x, -flat.y)
	yaw = clampf(yaw, deg_to_rad(-25.0), deg_to_rad(75.0))
	var pitch: float = clampf(asin(clampf(look.y, -1.0, 1.0)), deg_to_rad(-55.0), deg_to_rad(65.0))
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


# ---------------------------------------------------------------- one-shot gestures

const THROW_SECONDS: float = 0.5
## The throwing elbow points out to the side and a little up.
const THROW_POLE: Vector3 = Vector3(0.8, 0.3, 0.4)
## The hand passes the release point this many seconds after the throw starts.
const THROW_RELEASE: float = 0.22
const REACH_SECONDS: float = 0.7
const PICKUP_SECONDS: float = 0.7
const CLIMB_SECONDS: float = 0.7


## An overhand throw by the right arm: snap back, whip forward past the release point, follow through.
static func throw_arm(rig: RigMeasure, look: Vector3, seconds: float, out: PoseTargets) -> void:
	var length: float = rig.arm_length()
	var shoulder: Vector3 = rig.shoulder_rest[RIGHT]
	var cocked: Vector3 = _cocked(rig)
	var release: Vector3 = shoulder + look * length * 0.97 + Vector3(0.0, 0.12, 0.0) * length
	var follow: Vector3 = shoulder + Vector3(-0.10, -0.55, -0.62) * length
	var target: Vector3
	if seconds < 0.1:
		target = cocked
	elif seconds < THROW_RELEASE:
		target = cocked.lerp(release, _smooth((seconds - 0.1) / (THROW_RELEASE - 0.1)))
	else:
		target = release.lerp(follow, _smooth((seconds - THROW_RELEASE) / (THROW_SECONDS - THROW_RELEASE)))
	out.arm_weight[RIGHT] = _smooth(seconds / 0.08) * (1.0 - _smooth((seconds - 0.34) / 0.16))
	out.arm_in_spine[RIGHT] = true
	out.arm_target[RIGHT] = target
	out.arm_pole[RIGHT] = THROW_POLE


const WAVE_SECONDS: float = 1.6
const WAVE_SWINGS: float = 2.6
const WAVE_WIDE: float = 0.11
## From the shoulder outwards (arm lengths).
const WAVE_OUT: float = 0.26


## The open hand up beside the head, swinging: its owner sees it too, at the edge of the view. So far out that it never passes before
## the face for whoever stands opposite: there it looks like somebody who does not want to be filmed.
static func wave(rig: RigMeasure, seconds: float, out: PoseTargets, side: int = RIGHT) -> void:
	var away: float = _side_sign(side)
	var swing: float = sin(seconds * TAU * WAVE_SWINGS)
	var up: Vector3 = Vector3(away * WAVE_OUT, 0.5, -0.6) * rig.arm_length(side) + Vector3(swing * WAVE_WIDE, -0.02 * absf(swing), 0.0)
	_arm_to(out, side, rig.shoulder_rest[side] + up, _smooth(seconds / 0.2) * (1.0 - _smooth((seconds - WAVE_SECONDS + 0.3) / 0.3)))
	out.arm_pole[side] = Vector3(away * 0.9, -0.8, 0.2)
	turn_palm(out, side, Vector3(0.0, 0.05, -1.0), Vector3(swing * 0.45, 1.0, 0.0), HandRig.open_palm())


const HANDLE_SECONDS: float = 1.08
const HANDLE_IN: float = 0.17
const HANDLE_OUT: float = 0.22
## Seconds for a working hand to get there, and its small round (metres, rounds per second).
const WORK_IN: float = 0.2
const WORK_ROUND: float = 0.012
const WORK_RATE: float = 1.6
## From the middle of the palm to the tip of the pointing finger, and to the middle of a cupped hand's hollow.
const FINGERTIP: float = 0.105
const HOLLOW: float = 0.06
const PALM_OFF: float = 0.015


## Turns a hand: the palm's way and where the fingers point (both canonical), with a shape.
static func turn_palm(out: PoseTargets, side: int, normal: Vector3, fingers: Vector3, shape: PackedFloat32Array) -> void:
	var palm: Vector3 = normal.normalized()
	var ahead: Vector3 = (fingers - palm * fingers.dot(palm)).normalized()
	out.hand_weight[side] = 1.0
	out.hand_normal[side] = palm
	# The right hand's thumb side is (fingers x palm); the left one's is the other way round.
	out.hand_thumb[side] = ahead.cross(palm) * _side_sign(side)
	out.hand_shape[side] = shape


static func _arm_to(out: PoseTargets, side: int, point: Vector3, weight: float) -> void:
	out.arm_weight[side] = weight
	out.arm_target[side] = point
	out.arm_pole[side] = Vector3(_side_sign(side) * 0.5, -1.0, 0.3)


## The way from a shoulder to a point.
static func _way(rig: RigMeasure, side: int, point: Vector3) -> Vector3:
	var way: Vector3 = point - rig.shoulder_rest[side]
	return way.normalized() if way.length() > 0.05 else Vector3.FORWARD


## Pressing something: the pointing finger goes to the point (model space), stays, comes back.
static func reach(rig: RigMeasure, point: Vector3, seconds: float, out: PoseTargets, side: int = RIGHT) -> void:
	var weight: float = reach_weight(seconds)
	var way: Vector3 = _way(rig, side, point)
	_arm_to(out, side, point - way * (FINGERTIP if rig.has_hands() else 0.0), weight)
	turn_palm(out, side, Vector3(-_side_sign(side) * 0.35, -1.0, 0.0), way, HandRig.pointing())


## Bearing one end of something heavy: the open hands lie under it.
static func bear(rig: RigMeasure, under: Array[Vector3], weight: float, out: PoseTargets) -> void:
	for side: int in 2:
		var way: Vector3 = _way(rig, side, under[side])
		_arm_to(out, side, under[side], weight)
		turn_palm(out, side, Vector3.UP, way, HandRig.cupped())
		out.hand_weight[side] = weight


## Pushing or slapping something: the open palm is laid against the point, the fingers up.
static func push(rig: RigMeasure, point: Vector3, seconds: float, out: PoseTargets, side: int = RIGHT) -> void:
	var way: Vector3 = _way(rig, side, point)
	_arm_to(out, side, point - way * PALM_OFF, reach_weight(seconds))
	turn_palm(out, side, way, Vector3(-_side_sign(side) * 0.15, 1.0, 0.0), HandRig.open_palm())


## Taking something at hand: the cupped hand goes to it and closes.
static func take(rig: RigMeasure, point: Vector3, seconds: float, out: PoseTargets, side: int = RIGHT) -> void:
	var weight: float = reach_weight(seconds)
	var way: Vector3 = _way(rig, side, point)
	_arm_to(out, side, point - way * (HOLLOW if rig.has_hands() else 0.0), weight)
	turn_palm(out, side, Vector3(-_side_sign(side) * 0.6, -0.8, 0.0), way, _closing(seconds, 0.22, 0.38))


## Working at something while the use button is held: the hand stays at it and goes round a little.
static func work(rig: RigMeasure, point: Vector3, seconds: float, length: float, clock: float, out: PoseTargets, side: int = RIGHT) -> void:
	var weight: float = work_weight(seconds, length)
	var way: Vector3 = _way(rig, side, point)
	var turn: float = clock * TAU * WORK_RATE
	var round_: Vector3 = Vector3(cos(turn), sin(turn), 0.0) * WORK_ROUND
	_arm_to(out, side, point - way * (HOLLOW if rig.has_hands() else 0.0) + round_, weight)
	turn_palm(out, side, Vector3(-_side_sign(side) * 0.6, -0.8, 0.0), way, HandRig.shape(Vector3(42.0, 55.0, 30.0), Vector3(14.0, 24.0, 24.0)))


## The moment of a reach at which the hand is wholly there.
const HELD_AT: float = 0.4


## How far a hand is at what it presses or takes: there, a moment, back.
static func reach_weight(seconds: float) -> float:
	return _smooth(seconds / 0.22) * (1.0 - _smooth((seconds - 0.42) / 0.26))


static func work_weight(seconds: float, length: float) -> float:
	return _smooth(seconds / WORK_IN) * (1.0 - _smooth((seconds - length + 0.25) / 0.25))


## How far a hand is on a door's handle: there quickly, along with the swing, away.
static func handle_weight(seconds: float) -> float:
	return _smooth(seconds / HANDLE_IN) * (1.0 - _smooth((seconds - HANDLE_SECONDS + HANDLE_OUT) / HANDLE_OUT))


## The moment of a gesture at which its hand has come `weight` of the way (the quickest of them): where a repeated
## gesture goes on from.
static func reached_at(weight: float) -> float:
	return HANDLE_IN * (0.5 - sin(asin(1.0 - 2.0 * clampf(weight, 0.0, 1.0)) / 3.0))


## A cupped hand that closes between two moments.
static func _closing(seconds: float, from: float, to: float) -> PackedFloat32Array:
	return HandRig.blend(HandRig.cupped(), HandRig.shape(Vector3(62.0, 72.0, 40.0), Vector3(14.0, 30.0, 30.0)), smoothstep(from, to, seconds))


## How far the back bends to pick something up: at least, at most (radians) and the step it is looked for in.
const PICKUP_BACK: Vector2 = Vector2(deg_to_rad(32.0), deg_to_rad(68.0))
const PICKUP_BACK_STEP: float = deg_to_rad(6.0)


## Picking something up from low down: bend the knees and the back, plant the feet, reach down with the hand. The back
## bends as far as the hand needs to get there (`may_stoop`; the viewer's own chest must stay out of the view).
static func pickup(rig: RigMeasure, point: Vector3, seconds: float, out: PoseTargets, side: int = RIGHT, may_stoop: bool = true) -> void:
	var bend: float = sin(PI * clampf(seconds / PICKUP_SECONDS, 0.0, 1.0))
	bend = pow(bend, 0.7)
	var scale: float = rig.scale
	var drop: float = clampf(rig.hips_rest.y - 0.30 * scale - point.y * 0.35, 0.3 * scale, rig.hips_rest.y - 0.45 * scale)
	out.hips_weight = bend
	out.hips_position = Vector3(0.0, lerpf(rig.hips_rest.y, drop, 1.0), 0.14 * scale)
	out.hips_pitch = deg_to_rad(18.0)
	out.spine_weight = bend
	out.spine_pitch = PICKUP_BACK.x
	while may_stoop and out.spine_pitch < PICKUP_BACK.y \
			and shoulder_position(rig, out.hips_position, out.hips_pitch, out.spine_pitch, side).distance_to(point) > rig.arm_length(side) * 0.95:
		out.spine_pitch += PICKUP_BACK_STEP
	for leg: int in 2:
		out.leg_weight[leg] = bend
		out.leg_target[leg] = Vector3(_side_sign(leg) * 0.10 * scale, rig.ankle_drop(), -0.05 * scale)
		out.leg_pole[leg] = Vector3(_side_sign(leg) * 0.2, 0.3, -1.0)
	out.arm_weight[side] = _smooth(seconds / 0.25) * (1.0 - _smooth((seconds - 0.46) / 0.24))
	out.arm_target[side] = point + Vector3(0.0, HOLLOW if rig.has_hands() else 0.0, 0.0)
	out.arm_pole[side] = Vector3(_side_sign(side) * 0.6, -0.6, 0.6)
	turn_palm(out, side, Vector3(-_side_sign(side) * 0.35, -1.0, 0.1), Vector3(0.0, -0.35, -1.0), _closing(seconds, 0.24, 0.42))


## Scrambling over a ledge: both hands on its edge (model-space points), trunk leaned in, one knee up.
static func climb(rig: RigMeasure, edge_left: Vector3, edge_right: Vector3, seconds: float, out: PoseTargets) -> void:
	var scale: float = rig.scale
	var grip: float = _smooth(seconds / 0.12) * (1.0 - _smooth((seconds - 0.50) / 0.20))
	out.arm_weight = [grip, grip]
	out.arm_target = [edge_left, edge_right]
	out.arm_pole = [Vector3(-0.8, -0.5, 0.6), Vector3(0.8, -0.5, 0.6)]
	for side: int in 2:
		# Palms on the top, the fingers over it.
		turn_palm(out, side, Vector3(0.0, -1.0, 0.0), Vector3(-_side_sign(side) * 0.2, 0.0, -1.0), HandRig.shape(Vector3(10.0, 22.0, 16.0), Vector3(-5.0, 8.0, 8.0)))
	var lean: float = sin(PI * clampf((seconds - 0.1) / 0.55, 0.0, 1.0))
	out.spine_weight = lean
	out.spine_pitch = deg_to_rad(28.0)
	var legs: float = _smooth(seconds / 0.15) * (1.0 - _smooth((seconds - 0.55) / 0.15))
	out.leg_weight = [legs, legs]
	out.leg_target[LEFT] = Vector3(-0.10 * scale, rig.hips_rest.y - 0.55 * scale, -0.28 * scale)
	out.leg_target[RIGHT] = Vector3(0.10 * scale, rig.hips_rest.y - 0.78 * scale, -0.10 * scale)
	out.leg_pole[LEFT] = Vector3(-0.3, 0.3, -1.0)
	out.leg_pole[RIGHT] = Vector3(0.3, 0.3, -1.0)


static func _smooth(value: float) -> float:
	var x: float = clampf(value, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
