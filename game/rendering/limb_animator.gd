class_name LimbAnimator
extends Node
## Moves the separate limbs and wheels of our own models in code: cows trot, the farmer swings
## his arms and reaches when hunting, wheels roll and the front wheel steers. It works from how
## the body actually moves on this peer, so remote peers animate the same without any network
## traffic. The model's nodes (LegFL..., ArmL, WheelFL...) are named in art_source/creatures.

enum Kind { QUADRUPED, BIPED, CAR, BICYCLE }

## Radians of stride per metre walked.
const STRIDE_PER_METRE: float = 2.4
const MAX_LEG_SWING: float = 0.75
const FULL_SWING_SPEED: float = 4.0
const ARM_REACH: float = -1.35
const REACH_SPEED: float = 6.0
const WHEEL_RADIUS: float = 0.33
const BICYCLE_WHEEL_RADIUS: float = 0.335
const MAX_STEER: float = 0.5
const SMOOTH: float = 10.0

var kind: Kind = Kind.QUADRUPED
## Current speed along the body's forward direction (metres per second), smoothed.
var speed: float = 0.0
var steer: float = 0.0
## The front wheel turns no further than this (radians): less on a bike that is walked, whose bars two hands hold.
var steer_limit: float = MAX_STEER

var _model: Node3D
var _mover: Node3D
var _last_position: Vector3
var _last_forward: Vector3 = Vector3.FORWARD
var _phase: float = 0.0
var _spin: float = 0.0
var _reach: float = 0.0
var _limbs: Dictionary[String, Node3D] = {}


## Makes the animator a child of the mover and points it at the model's limbs.
static func attach(model: Node3D, mover: Node3D, animator_kind: Kind) -> LimbAnimator:
	var animator: LimbAnimator = LimbAnimator.new()
	mover.add_child(animator)
	animator.setup(model, mover, animator_kind)
	return animator


func setup(model: Node3D, mover: Node3D, animator_kind: Kind) -> void:
	_model = model
	_mover = mover
	kind = animator_kind
	_last_position = mover.global_position
	_last_forward = -mover.global_basis.z
	var names: Array[String] = []
	match kind:
		Kind.QUADRUPED:
			names = ["LegFL", "LegFR", "LegBL", "LegBR"]
		Kind.BIPED:
			names = ["LegL", "LegR", "ArmL", "ArmR"]
		Kind.CAR:
			names = ["WheelFL", "WheelFR", "WheelBL", "WheelBR", RideMarkers.WHEEL_RIM]
		Kind.BICYCLE:
			names = ["WheelF", "WheelR", "Front"]
	for limb_name: String in names:
		_limbs[limb_name] = model.find_child(limb_name, true, false) as Node3D


func _process(delta: float) -> void:
	if _mover == null or delta <= 0.0:
		return
	_measure(delta)
	match kind:
		Kind.QUADRUPED:
			_trot()
		Kind.BIPED:
			_walk(delta)
		Kind.CAR, Kind.BICYCLE:
			_roll(delta)


func _measure(delta: float) -> void:
	var forward: Vector3 = -_mover.global_basis.z
	forward.y = 0.0
	var moved: Vector3 = _mover.global_position - _last_position
	moved.y = 0.0
	var along: float = moved.dot(forward.normalized()) / delta if forward.length() > 0.001 else 0.0
	speed = lerpf(speed, along, clampf(delta * SMOOTH, 0.0, 1.0))
	var yaw: float = _last_forward.signed_angle_to(forward, Vector3.UP) / delta
	steer = lerpf(steer, clampf(yaw * 0.35 * signf(speed if absf(speed) > 0.3 else 1.0), -steer_limit, steer_limit), clampf(delta * SMOOTH, 0.0, 1.0))
	_last_position = _mover.global_position
	_last_forward = forward


func _swing() -> float:
	return sin(_phase) * MAX_LEG_SWING * clampf(absf(speed) / FULL_SWING_SPEED, 0.0, 1.0)


func _trot() -> void:
	_phase += absf(speed) * STRIDE_PER_METRE * get_process_delta_time()
	var swing: float = _swing()
	_swing_limb("LegFL", swing)
	_swing_limb("LegBR", swing)
	_swing_limb("LegFR", -swing)
	_swing_limb("LegBL", -swing)


func _walk(delta: float) -> void:
	_phase += absf(speed) * STRIDE_PER_METRE * 0.6 * delta
	var swing: float = _swing()
	var hunting: bool = _mover.has_method(&"is_hunting") and bool(_mover.call(&"is_hunting"))
	_reach = move_toward(_reach, 1.0 if hunting else 0.0, REACH_SPEED * delta)
	_swing_limb("LegL", swing)
	_swing_limb("LegR", -swing)
	_swing_limb("ArmL", lerpf(-swing * 0.6, ARM_REACH, _reach))
	_swing_limb("ArmR", lerpf(swing * 0.6, ARM_REACH, _reach))


func _roll(delta: float) -> void:
	var radius: float = WHEEL_RADIUS if kind == Kind.CAR else BICYCLE_WHEEL_RADIUS
	# Forward is -Z: a wheel rolling that way turns negatively about its X axis.
	_spin -= speed * delta / radius
	# `steer` is positive for a left turn, and a positive turn about Y is to the left: the wheels point where the vehicle goes.
	var turn: Basis = Basis(Vector3.UP, steer)
	var rolling: Basis = Basis(Vector3.RIGHT, _spin)
	if kind == Kind.CAR:
		for wheel_name: String in ["WheelFL", "WheelFR"]:
			_orient(wheel_name, turn * rolling)
		for wheel_name: String in ["WheelBL", "WheelBR"]:
			_orient(wheel_name, rolling)
		# The driver's wheel goes round with the hands on it.
		_orient(RideMarkers.WHEEL_RIM, Basis(Vector3.BACK, steer / MAX_STEER * PosePlanner.WHEEL_LOCK))
	else:
		_orient("WheelF", turn * rolling)
		_orient("WheelR", rolling)
		_orient("Front", turn)


func _swing_limb(limb_name: String, angle: float) -> void:
	var limb: Node3D = _limbs.get(limb_name)
	if limb != null:
		limb.rotation.x = angle


func _orient(limb_name: String, value: Basis) -> void:
	var limb: Node3D = _limbs.get(limb_name)
	if limb != null:
		limb.basis = value
