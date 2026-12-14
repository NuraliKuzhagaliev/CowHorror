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

## Radius of the (invisible) steering wheel, where the hands go.
const WHEEL_RADIUS: float = 0.19
## Where on the wheel the hands rest, as an angle from 3 o'clock (counter-clockwise, seen by the driver).
const WHEEL_HAND_ANGLE: float = deg_to_rad(18.0)
## A full turn of the wheel is this many radians at full steering.
const WHEEL_LOCK: float = 1.4


## The driver: both hands on the wheel (`wheel` is the marker's transform in model space: +Y up along
## the wheel, +Z towards the driver), turned by `turn` (left positive, -1..1). Feet on the pedals.
static func car_driver(rig: RigMeasure, wheel: Transform3D, turn: float, gas: float, brake: float) -> PoseTargets:
	var out: PoseTargets = PoseTargets.new()
	var turned: float = turn * WHEEL_LOCK
	for side: int in 2:
		var angle: float = (WHEEL_HAND_ANGLE if side == RIGHT else PI - WHEEL_HAND_ANGLE) + turned
		var on_wheel: Vector3 = Vector3(cos(angle), sin(angle), 0.0) * WHEEL_RADIUS * minf(rig.scale + 0.05, 1.0)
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


## Cowering in a hiding place: both hands up by the head, elbows in.
static func cower(rig: RigMeasure, out: PoseTargets) -> void:
	var scale: float = rig.scale
	for side: int in 2:
		out.arm_weight[side] = 1.0
		out.arm_in_spine[side] = true
		out.arm_target[side] = Vector3(_side_sign(side) * 0.13 * scale, 1.50 * scale, -0.16 * scale)
		out.arm_pole[side] = Vector3(_side_sign(side) * 0.4, -1.0, 0.2)


## A heavy thing hugged in both arms against the chest.
static func carry(rig: RigMeasure, out: PoseTargets) -> void:
	var scale: float = rig.scale
	for side: int in 2:
		out.arm_weight[side] = 1.0
		out.arm_in_spine[side] = true
		out.arm_target[side] = Vector3(_side_sign(side) * 0.26 * scale, 1.02 * scale, -0.40 * scale)
		out.arm_pole[side] = Vector3(_side_sign(side) * 0.7, -1.0, 0.4)


## A small item in the right hand: the forearm angled up in front of the chest, the elbow relaxed.
static func hold_item(rig: RigMeasure, out: PoseTargets) -> void:
	var scale: float = rig.scale
	out.arm_weight[RIGHT] = 1.0
	out.arm_in_spine[RIGHT] = true
	out.arm_target[RIGHT] = Vector3(0.27 * scale, 1.12 * scale, -0.32 * scale)
	out.arm_pole[RIGHT] = Vector3(0.5, -1.0, 0.6)


## The right arm raised and pointing along the view: a flashlight held out. `look` is a unit direction in
## model space (already limited so the arm never crosses the body).
static func flashlight(rig: RigMeasure, look: Vector3, out: PoseTargets) -> void:
	var shoulder: Vector3 = rig.shoulder_rest[RIGHT]
	out.arm_weight[RIGHT] = 1.0
	out.arm_in_spine[RIGHT] = true
	out.arm_target[RIGHT] = shoulder + look * rig.arm_length() * 0.74 + Vector3(0.03, -0.02, 0.0) * rig.scale
	out.arm_pole[RIGHT] = Vector3(0.7, -0.9, 0.3)


## Limits a look direction (model space) so that an arm following it stays in front of the body.
static func arm_direction(look: Vector3) -> Vector3:
	var flat: Vector2 = Vector2(look.x, look.z)
	var yaw: float = atan2(flat.x, -flat.y)
	yaw = clampf(yaw, deg_to_rad(-25.0), deg_to_rad(75.0))
	var pitch: float = clampf(asin(clampf(look.y, -1.0, 1.0)), deg_to_rad(-55.0), deg_to_rad(65.0))
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


# ---------------------------------------------------------------- one-shot gestures

const THROW_SECONDS: float = 0.5
## The hand passes the release point this many seconds after the throw starts.
const THROW_RELEASE: float = 0.22
const REACH_SECONDS: float = 0.7
const PICKUP_SECONDS: float = 0.7
const CLIMB_SECONDS: float = 0.7


## An overhand throw by the right arm: snap back, whip forward past the release point, follow through.
static func throw_arm(rig: RigMeasure, look: Vector3, seconds: float, out: PoseTargets) -> void:
	var length: float = rig.arm_length()
	var shoulder: Vector3 = rig.shoulder_rest[RIGHT]
	var cocked: Vector3 = shoulder + Vector3(0.30, 0.42, 0.62) * length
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
	out.arm_pole[RIGHT] = Vector3(0.8, 0.3, 0.4)


## Reaching for a button or a door handle: the right hand goes to the point (model space), stays, comes back.
static func reach(rig: RigMeasure, point: Vector3, seconds: float, out: PoseTargets) -> void:
	out.arm_weight[RIGHT] = _smooth(seconds / 0.22) * (1.0 - _smooth((seconds - 0.42) / 0.26))
	out.arm_target[RIGHT] = point
	out.arm_pole[RIGHT] = Vector3(0.5, -1.0, 0.3)


## Picking something up from low down: bend the knees and the back, plant the feet, reach down with the hand.
static func pickup(rig: RigMeasure, point: Vector3, seconds: float, out: PoseTargets) -> void:
	var bend: float = sin(PI * clampf(seconds / PICKUP_SECONDS, 0.0, 1.0))
	bend = pow(bend, 0.7)
	var scale: float = rig.scale
	var drop: float = clampf(rig.hips_rest.y - 0.30 * scale - point.y * 0.35, 0.3 * scale, rig.hips_rest.y - 0.45 * scale)
	out.hips_weight = bend
	out.hips_position = Vector3(0.0, lerpf(rig.hips_rest.y, drop, 1.0), 0.14 * scale)
	out.hips_pitch = deg_to_rad(18.0)
	out.spine_weight = bend
	out.spine_pitch = deg_to_rad(32.0)
	for side: int in 2:
		out.leg_weight[side] = bend
		out.leg_target[side] = Vector3(_side_sign(side) * 0.10 * scale, rig.ankle_drop(), -0.05 * scale)
		out.leg_pole[side] = Vector3(_side_sign(side) * 0.2, 0.3, -1.0)
	out.arm_weight[RIGHT] = _smooth(seconds / 0.25) * (1.0 - _smooth((seconds - 0.46) / 0.24))
	out.arm_target[RIGHT] = point
	out.arm_pole[RIGHT] = Vector3(0.6, -0.6, 0.6)


## Scrambling over a ledge: both hands on its edge (model-space points), trunk leaned in, one knee up.
static func climb(rig: RigMeasure, edge_left: Vector3, edge_right: Vector3, seconds: float, out: PoseTargets) -> void:
	var scale: float = rig.scale
	var grip: float = _smooth(seconds / 0.12) * (1.0 - _smooth((seconds - 0.50) / 0.20))
	out.arm_weight = [grip, grip]
	out.arm_target = [edge_left, edge_right]
	out.arm_pole = [Vector3(-0.8, -0.5, 0.6), Vector3(0.8, -0.5, 0.6)]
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
