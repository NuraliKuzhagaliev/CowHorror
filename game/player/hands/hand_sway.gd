class_name HandSway
extends RefCounted
## What keeps the hands of the viewer alive: they come a little after the view when it turns, go with the steps and the
## breath, sink at a run and tremble with fear. One number a frame for both hands, smooth at any frame rate. Only for the
## own view: a friend's hands already move with their body.

## The hands follow the view with this much delay (seconds for half of it), and never fall further behind (radians).
const FOLLOW: float = 0.075
const MOST_BEHIND: float = deg_to_rad(4.0)
## How far aside a hand goes for each radian it is behind (metres).
const ASIDE: float = 0.30
## Steps: metres either way at a walk and at a run; the wave is the one of the legs (GaitClock): a thing in the hand nods
## just after the shoe has come down.
const STEP_WALK: float = 0.005
const STEP_RUN: float = 0.010
const STEP_LATE: float = 0.2
const STEP_SETTLE: float = 9.0
const BREATH: float = 0.0018
const BREATH_RATE: float = 1.5
## At a run the hands are lower and what they hold leans forward.
const RUN_LOW: Vector3 = Vector3(0.0, -0.035, 0.015)
const RUN_TILT: float = deg_to_rad(-9.0)
const RUN_IN: float = 6.0
## The tremble (metres) at full fear, and from where on it begins (share of the bar).
const TREMBLE: float = 0.0022
const TREMBLE_FROM: float = 0.45
## A blow (a landing, something heavy that comes down nearby): the hands give by at most so much (metres).
const JOLT_MOST: float = 0.05
const JOLT_NOD: float = 1.6
## A turn of the view faster than this in one frame is a cut, not a turn (radians).
const CUT: float = 1.2

## Metres, seen from the eyes; radians about their axes.
var offset: Vector3 = Vector3.ZERO
var turn: Vector3 = Vector3.ZERO

var _yaw: float = 0.0
var _pitch: float = 0.0
var _has_view: bool = false
## The clock of the legs, and where in its cycle the wave is (radians: one turn is two steps).
var clock: GaitClock
var _wave: float = 0.0
var _blow: BodySpring = BodySpring.new(10.0, 0.7)
var _step: float = 0.0
var _run: float = 0.0
var _time: float = 0.0


## Something shakes the hands: they give by so many metres, a moment after the view, and come back.
func jolt(metres: float) -> void:
	_blow.kick(clampf(metres, 0.0, JOLT_MOST), JOLT_MOST)


## One drawn frame. `pace` in m/s on the ground (0 in the air), `fear` 0 to 1.
func step(eyes: Transform3D, pace: float, is_running: bool, fear: float, delta: float) -> void:
	if delta <= 0.0:
		return
	_time += delta
	var angles: Vector3 = eyes.basis.get_euler(EULER_ORDER_YXZ)
	if not _has_view or absf(angle_difference(_yaw, angles.y)) > CUT:
		_yaw = angles.y
		_pitch = angles.x
		_has_view = true
	var left: float = pow(0.5, delta / FOLLOW)
	_yaw = angles.y - clampf(angle_difference(_yaw, angles.y) * left, -MOST_BEHIND, MOST_BEHIND)
	_pitch = angles.x - clampf((angles.x - _pitch) * left, -MOST_BEHIND, MOST_BEHIND)
	var behind: Vector2 = Vector2(angle_difference(angles.y, _yaw), _pitch - angles.x)
	var walks: float = clampf(pace / 1.5, 0.0, 1.0) if Settings.head_bob else 0.0
	if clock != null:
		_wave = TAU * (clock.shown_phase() - STEP_LATE * 0.5)
	_step = lerpf(_step, walks, 1.0 - exp(-STEP_SETTLE * delta))
	_run = move_toward(_run, 1.0 if is_running else 0.0, RUN_IN * delta)
	var size: float = lerpf(STEP_WALK, STEP_RUN, _run) * _step
	offset = Vector3(-behind.x * ASIDE, behind.y * ASIDE * 0.7, 0.0)
	offset += Vector3(-cos(_wave) * size, -cos(_wave * 2.0) * size * 0.6, 0.0)
	offset.y += sin(_time * BREATH_RATE) * BREATH
	offset += RUN_LOW * smoothstep(0.0, 1.0, _run)
	turn = Vector3(behind.y * 0.6 + RUN_TILT * smoothstep(0.0, 1.0, _run), behind.x * 0.6, -cos(_wave) * size * 1.5)
	var given: float = _blow.step(delta) * Settings.camera_shake
	offset.y -= given
	turn.x -= given * JOLT_NOD
	var trembles: float = TREMBLE * smoothstep(TREMBLE_FROM, 1.0, fear) * Settings.camera_shake
	if trembles > 0.0:
		offset += Vector3(sin(_time * 47.0) + sin(_time * 71.0), sin(_time * 53.0) + sin(_time * 83.0), 0.0) * 0.5 * trembles


## Where a held thing is with it.
func apply(place: Transform3D, eyes: Transform3D, share: float = 1.0) -> Transform3D:
	var view: Basis = HeldPose.steady_basis(eyes)
	return Transform3D(view * Basis.from_euler(turn * share) * view.inverse() * place.basis, place.origin + view * offset * share)
