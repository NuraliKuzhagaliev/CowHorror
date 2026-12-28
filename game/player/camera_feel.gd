extends Camera3D
## Field of view, head bob, camera shake and the exhausted sway (MOVEMENT_CONTROLS section 4), and the
## steady view of a rider. The eyes go by the clock of the legs (GaitClock): they are lowest just after a shoe has come
## down, in the moment it is heard. A landing, a hard stop and a knee that gives are one short dip each.
## `Settings.head_bob` off takes the walking out of the view, `Settings.camera_shake` 0 the blows: then nothing moves.
##
## A rider's eye comes from the animated head bone, which is posed once per physics tick (60 Hz) and wobbles
## with the pedalling and the handlebar IK; the rider's heading also changes once per tick. Followed directly,
## the view stood still for a frame and then jumped (23 cm a tick at 14 m/s) on any screen faster than 60 Hz.
## While riding, the camera instead rides on the vehicle's interpolated transform: the eye's place on the
## vehicle is low-passed (it follows a lean or a mount, not the wobble), then a gentle pedalling bob is added.

## Head bob up and down (metres, either way of the middle) at a walk, shrinking to RUN_BOB_HEIGHT at a sprint: a
## running eye steadies itself, and a big bob at speed read as the camera jolting. Was 0.035 at every speed.
const BOB_HEIGHT: float = 0.015
const RUN_BOB_HEIGHT: float = 0.006
const WALK_SPEED: float = 3.74
const SPRINT_SPEED: float = 5.2
## How much of that height the eyes really take: a body gives where a camera on a stick would not.
const BOB_SOFT: float = 0.65
## The eyes go over to the foot that stands (metres, radians), and are lowest this share of a step after it landed.
const BOB_ASIDE: float = 0.005
const BOB_ROLL: float = deg_to_rad(0.25)
const BOB_LATE: float = 0.12
## How fast the walk comes into the view and goes out of it (per second): smooth, never a step.
const BOB_FOLLOW: float = 9.0
## A sprint opens the view by so many degrees, a share a second.
const SPRINT_VIEW: float = 3.0
const SPRINT_VIEW_IN: float = 3.3
## A landing: the eyes sink by so much for each m/s of the fall, at most so far (metres), and nod (radians at the most).
const SINK_PER_SPEED: float = 0.018
const SINK_MOST: float = 0.14
const SINK_NOD: float = deg_to_rad(2.2)
const SINK_PACE: float = 14.3
## Letting go of a sprint: the weight goes on for a moment, then back (radians, metres).
const SKID_NOD: float = deg_to_rad(1.4)
const SKID_AHEAD: float = 0.04
## Out of breath a knee gives: down (metres), over to that side (radians).
const KNEE_DOWN: float = 0.09
const KNEE_ROLL: float = deg_to_rad(2.2)
const KNEE_PACE: float = 8.3
## Held by the jacket the view is dragged back (metres) and aside (radians).
const TUG_BACK: float = 0.05
const TUG_ROLL: float = deg_to_rad(2.0)
const TUG_FOLLOW: float = 12.0
const SHAKE_OFFSET: float = 0.12
const SHAKE_DECAY: float = 1.5
const SWAY_ROLL: float = deg_to_rad(1.2)
## The view's roll on a bike at the limit of its balance (radians).
const RIDE_ROLL: float = deg_to_rad(5.0)
const RIDE_ROLL_FOLLOW: float = 8.0
## Looking aside on a bike the head goes over the shoulder, out and up (metres), from one turn of the look to another
## (radians); else the own shoulder would fill the view.
const SIDE_LOOK_OUT: float = 0.2
const SIDE_LOOK_UP: float = 0.09
const SIDE_LOOK_FROM: float = 0.6
const SIDE_LOOK_FULL: float = 1.3
## In a seat with a window beside it: from where on (radians) the eyes go round the neck, and how far they are from it.
const BACK_LOOK_FROM: float = 1.1
const BACK_LOOK_FULL: float = 2.2
const BACK_LOOK_NECK: float = 0.08
const SWAY_SPEED: float = 4.0
## How fast the rider's eye follows its place on the vehicle, in seconds (a low-pass filter).
const RIDE_EYE_SMOOTHING: float = 0.15
## How fast the rider's view follows the vehicle up and down, in seconds: small bumps of the road are
## absorbed (a rider's arms and legs do that), hills and drops are followed.
const RIDE_HEIGHT_SMOOTHING: float = 0.1
## The smoothed height never trails the vehicle by more than this (a drop off a ledge).
const RIDE_HEIGHT_MAX_LAG: float = 0.2
## Pedalling bob on a bike: up to this height (metres) at top speed, once per crank turn.
const RIDE_BOB_HEIGHT: float = 0.008
## An optional, barely noticeable road buzz on a bike (metres at top speed), e.g. 0.0015; 0 = off (default).
const RIDE_VIBRATION: float = 0.0
const RIDE_VIBRATION_HZ: float = 9.0

@export var player: Player
@export var stamina: Stamina

## How much of the walk is in the view, and of the sprint.
var _bob: float = 0.0
var _bob_size: float = 0.0
var _wide: float = 0.0
var _sink: BodySpring = BodySpring.new(SINK_PACE)
var _lurch: BodySpring = BodySpring.new(11.0, 0.55)
var _knee: BodySpring = BodySpring.new(KNEE_PACE)
var _knee_side: float = 1.0
## Something holds the clothes: how much (0 to 1), and how much of it the view has now.
var tug: float = 0.0
var _tugged: float = 0.0
var _trauma: float = 0.0
var _sway_time: float = 0.0
var _ride_phase: float = 0.0
var _ride_time: float = 0.0
## The rider's eye in the vehicle's own space, low-passed; INF while not riding.
var _ride_eye_local: Vector3 = Vector3.INF
var _riding: bool = false
## The vehicle's low-passed height while riding a bike; INF while not riding.
var _ride_height: float = INF
var _roll_now: float = 0.0
## A heavy thing in the hands (HandFeel).
var _load: LoadFeel = LoadFeel.new()


func _process(delta: float) -> void:
	_wide = move_toward(_wide, 1.0 if player.is_sprinting and Settings.head_bob else 0.0, SPRINT_VIEW_IN * delta)
	fov = player.fov_override if player.fov_override > 0.0 else Settings.field_of_view + SPRINT_VIEW * smoothstep(0.0, 1.0, _wide)
	var walk_roll: float = _update_bob(delta)
	_update_shake(delta)
	_sway_time += delta
	var is_swaying: bool = stamina.is_exhausted and Settings.camera_shake > 0.0
	rotation.z = sin(_sway_time * SWAY_SPEED) * SWAY_ROLL if is_swaying else 0.0
	rotation.z += _ride_roll(delta) + walk_roll
	_update_blows(delta)
	_load.step(player, _step_angle(), delta)
	v_offset += _load.dip
	rotation.z += _load.roll
	_update_ride(delta)


## Shakes the camera: 0.3 for a hard landing, 1.0 for something huge.
func add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


## As long as something shakes the ground or the air (said again every frame): it trembles at least so much.
func hold_trauma(level: float) -> void:
	_trauma = maxf(_trauma, clampf(level, 0.0, 1.0))


## The knees give under what the hands have just lifted (metres).
func nod(metres: float) -> void:
	_load.nod(metres)


## The feet hit the ground at so many m/s: the eyes sink and come up softly.
func land(speed: float) -> void:
	_sink.kick(clampf(SINK_PER_SPEED * speed, 0.0, SINK_MOST), SINK_MOST)


## A sprint let go at full speed: the weight goes forward, then back.
func skid() -> void:
	_lurch.kick(1.0, 1.0)


## Out of breath: the knee of this side (RigMeasure) gives.
func buckle(side: int) -> void:
	_knee_side = 1.0 if side == RigMeasure.LEFT else -1.0
	_knee.kick(KNEE_DOWN, KNEE_DOWN)


## Every blow is one dip on top of the walk. Returns nothing left behind: at rest the camera is where it always is.
func _update_blows(delta: float) -> void:
	var amount: float = Settings.camera_shake
	var sunk: float = _sink.step(delta) * amount
	var ahead: float = _lurch.step(delta) * amount
	var knee: float = _knee.step(delta) * amount
	v_offset -= sunk + knee
	rotation.x = -SINK_NOD * sunk / SINK_MOST - SKID_NOD * ahead
	rotation.z += KNEE_ROLL * _knee_side * knee / KNEE_DOWN
	_tugged = lerpf(_tugged, tug * amount, 1.0 - exp(-TUG_FOLLOW * delta))
	position.z = -SKID_AHEAD * ahead + TUG_BACK * _tugged
	rotation.z += TUG_ROLL * _tugged


## Where the legs are, a moment late (radians: TAU for each step, the left foot's first).
func _step_angle() -> float:
	return TAU * (player.gait.shown_phase() * 2.0 - BOB_LATE)


## The walk in the eyes; returns how far the view leans over to the foot that stands.
func _update_bob(delta: float) -> float:
	var clock: GaitClock = player.gait
	var goes: bool = Settings.head_bob and player.is_on_floor() and clock.is_going and player.vehicle == null
	_bob = lerpf(_bob, 1.0 if goes else 0.0, 1.0 - exp(-BOB_FOLLOW * delta))
	if goes:
		_bob_size = bob_height(clock.speed) * smoothstep(0.0, 1.6, clock.speed)
	var step: float = _step_angle()
	var share: float = _bob * _bob_size / BOB_HEIGHT
	position.y = -cos(step) * _bob_size * BOB_SOFT * _bob
	# The left foot stands in the first half of the cycle.
	var over: float = -cos(step * 0.5) * share
	position.x = over * BOB_ASIDE
	return -over * BOB_ROLL


## How far the head bobs either way at a speed (m/s): BOB_HEIGHT walking, down to RUN_BOB_HEIGHT sprinting.
static func bob_height(speed: float) -> float:
	return lerpf(BOB_HEIGHT, RUN_BOB_HEIGHT, clampf((speed - WALK_SPEED) / (SPRINT_SPEED - WALK_SPEED), 0.0, 1.0))


func _update_shake(delta: float) -> void:
	_trauma = maxf(_trauma - SHAKE_DECAY * delta, 0.0)
	var strength: float = _trauma * _trauma * SHAKE_OFFSET * Settings.camera_shake
	h_offset = randf_range(-strength, strength)
	v_offset = randf_range(-strength, strength)


## While riding: the view turns with the vehicle's interpolated heading and, on a bike, sits on its
## interpolated body. Off the vehicle the camera goes back to its place in the head.
func _update_ride(delta: float) -> void:
	var ride: Vehicle = player.vehicle
	if ride == null or not is_instance_valid(ride) or not ride.is_inside_tree() or player.is_dead:
		if _riding:
			_riding = false
			_ride_eye_local = Vector3.INF
			_ride_height = INF
			position = Vector3.ZERO
			rotation = Vector3(0.0, 0.0, rotation.z)
		return
	_riding = true
	var head: Node3D = get_parent() as Node3D
	var smooth: Transform3D = ride.get_global_transform_interpolated()
	# The look relative to the vehicle changes on physics ticks together with the body; the vehicle's own
	# heading is taken interpolated, so steering turns the view smoothly.
	var look: float = angle_difference(ride.global_rotation.y, head.global_rotation.y)
	var yaw: float = smooth.basis.get_euler().y + look
	var eye: Vector3 = head.global_position
	var weight: float = _ride_eye_weight()
	if weight > 0.0:
		eye = eye.lerp(_steady_eye(ride, smooth, head.global_position, delta), weight)
		if ride.leans_out():
			eye += (Basis(Vector3.UP, yaw) * Vector3.FORWARD * SIDE_LOOK_OUT + Vector3.UP * SIDE_LOOK_UP) * smoothstep(SIDE_LOOK_FROM, SIDE_LOOK_FULL, absf(angle_difference(ride.seat_yaw(player.seat), look))) * weight
		else:
			eye += back_look(ride.seat_yaw(player.seat), look, smooth.basis.get_euler().y) * weight
	else:
		_ride_eye_local = Vector3.INF
		_ride_height = INF
		if player.seat < 2:
			eye.y -= ride.cab_eye_drop
	global_transform = Transform3D(Basis.from_euler(Vector3(head.global_rotation.x, yaw, rotation.z)), eye)


## Looking back over the shoulder turns the eyes round the neck, or the rim of one's own neck would stand in the view.
static func back_look(seat_yaw: float, look: float, ride_yaw: float) -> Vector3:
	var turned: float = smoothstep(BACK_LOOK_FROM, BACK_LOOK_FULL, absf(angle_difference(seat_yaw, look)))
	var ahead: Vector3 = Basis(Vector3.UP, ride_yaw + seat_yaw) * Vector3.FORWARD
	var there: Vector3 = Basis(Vector3.UP, ride_yaw + look) * Vector3.FORWARD
	return (there - ahead) * BACK_LOOK_NECK * turned


## The view tips a little with a bike that is losing its balance.
func _ride_roll(delta: float) -> float:
	var ride: Vehicle = player.vehicle
	var lean: float = ride.balance.lean if ride != null and is_instance_valid(ride) and not player.is_dead else 0.0
	_roll_now = lerpf(_roll_now, -lean * RIDE_ROLL * Settings.camera_shake, 1.0 - exp(-RIDE_ROLL_FOLLOW * delta))
	return _roll_now


## Where the eye goes on a bike: its low-passed place on the vehicle, carried by the interpolated
## transform, plus the pedalling bob and the optional buzz.
func _steady_eye(ride: Vehicle, smooth: Transform3D, head_eye: Vector3, delta: float) -> Vector3:
	var measured: Vector3 = ride.global_transform.affine_inverse() * head_eye
	if _ride_eye_local == Vector3.INF:
		_ride_eye_local = measured
	else:
		_ride_eye_local = _ride_eye_local.lerp(measured, 1.0 - exp(-delta / RIDE_EYE_SMOOTHING))
	var pace: float = clampf(absf(ride.speed) / maxf(ride.max_speed, 0.01), 0.0, 1.0)
	_ride_phase = fmod(_ride_phase + TAU * BikeCrank.cadence(absf(ride.speed)) * delta, TAU)
	_ride_time += delta
	var lift: float = ride_vibration(_ride_time, pace) * Settings.camera_shake
	if Settings.head_bob:
		lift += sin(_ride_phase) * RIDE_BOB_HEIGHT * pace
	_ride_height = steady_height(_ride_height, smooth.origin.y, delta)
	return smooth * _ride_eye_local + Vector3.UP * (lift + _ride_height - smooth.origin.y)


## One frame of the low-passed vehicle height: follows `target` with RIDE_HEIGHT_SMOOTHING, never more than
## RIDE_HEIGHT_MAX_LAG behind; `previous` INF starts at the target.
static func steady_height(previous: float, target: float, delta: float) -> float:
	if previous == INF:
		return target
	var eased: float = lerpf(previous, target, 1.0 - exp(-delta / RIDE_HEIGHT_SMOOTHING))
	return clampf(eased, target - RIDE_HEIGHT_MAX_LAG, target + RIDE_HEIGHT_MAX_LAG)


## How much of the view is the rider's own head (0 standing, 1 seated on a bike; a car keeps the
## standing eye height, which is already smooth).
func _ride_eye_weight() -> float:
	var animator: CharacterAnimator = player.get_node_or_null(^"%Animator") as CharacterAnimator
	return animator.eye_weight() if animator != null else 0.0


## The road buzz at a moment: two out-of-step sines, at most RIDE_VIBRATION at full speed.
static func ride_vibration(time: float, pace: float) -> float:
	var wave: float = sin(TAU * RIDE_VIBRATION_HZ * time) * 0.6 + sin(TAU * RIDE_VIBRATION_HZ * 1.73 * time) * 0.4
	return wave * RIDE_VIBRATION * pace
