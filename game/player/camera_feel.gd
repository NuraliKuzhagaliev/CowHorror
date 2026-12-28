extends Camera3D
## Field of view, head bob, camera shake and the exhausted sway (MOVEMENT_CONTROLS section 4), and the
## steady view of a rider.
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
## Radians of bob phase per metre walked: about one step every 0.8 m.
const BOB_PER_METRE: float = 4.0
## How fast the bob follows its wave and settles when stopping (per second): smooth, never a step.
const BOB_FOLLOW: float = 14.0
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

var _bob_phase: float = 0.0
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
	fov = player.fov_override if player.fov_override > 0.0 else Settings.field_of_view
	_update_bob(delta)
	_update_shake(delta)
	_sway_time += delta
	var is_swaying: bool = stamina.is_exhausted and Settings.camera_shake > 0.0
	rotation.z = sin(_sway_time * SWAY_SPEED) * SWAY_ROLL if is_swaying else 0.0
	rotation.z += _ride_roll(delta)
	_load.step(player, _bob_phase, delta)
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


func _update_bob(delta: float) -> void:
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	var target: float = 0.0
	if Settings.head_bob and player.is_on_floor() and speed > 0.5:
		_bob_phase = fmod(_bob_phase + speed * delta * BOB_PER_METRE, TAU)
		target = sin(_bob_phase) * bob_height(speed)
	position.y = lerpf(position.y, target, 1.0 - exp(-BOB_FOLLOW * delta))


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
