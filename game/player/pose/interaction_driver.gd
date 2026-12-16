class_name InteractionDriver
extends RefCounted
## Decides which interaction a body is in and drives the InteractionPose modifier: it finds the targets
## (grips, pedals, wheel, seat, the point being reached for), asks PosePlanner for the pose, blends it in and
## out and keeps the little state that needs time (crank phase, lean, gesture clock). It runs on every peer
## from locally measured data, so nothing here is replicated.

enum Mode { NONE, BIKE, CAR_DRIVER, CAR_PASSENGER }
enum Gesture { NONE, THROW, REACH, PICKUP, CLIMB }
## What the arms do when nothing else asks for them (held items and the torch are HeldHands' job).
enum Base { NONE, HIDE, THROW_READY }

## Seconds to blend a ride pose in (mounting) and out (dismounting).
const BLEND_IN: float = 0.35
const BLEND_OUT: float = 0.30
## A mount or dismount hops this high on the way (metres).
const HOP_HEIGHT: float = 0.10
const ROLL_SMOOTHING: float = 4.0
const BASE_BLEND_SECONDS: float = 0.25
## A mount or dismount further than this is a teleport (a respawn), not a step onto a seat.
const MAX_SLIDE: float = 4.0
## The chest takes this share of the head's turn away from the body; the head the rest.
const SPINE_TWIST_SHARE: float = 0.35
## Forward lean at a sprint, and per m/s² of speeding up (slowing down leans back), radians.
const RUN_LEAN: float = deg_to_rad(7.0)
const SPRINT_SPEED: float = 5.2
const ACCEL_LEAN: float = 0.018
const MAX_ACCEL_LEAN: float = deg_to_rad(9.0)
## Leaning into a turn: radians per (rad/s of turning x m/s of speed).
const TURN_LEAN: float = 0.03
const MAX_TURN_LEAN: float = deg_to_rad(8.0)
## Walking up or down a slope leans into it by this share of the slope's angle.
const SLOPE_LEAN: float = 0.35
const LEAN_SMOOTHING: float = 6.0
## Crouched bodies lean less.
const CROUCH_LEAN_SCALE: float = 0.5
## A palm on a bar lies this far above the bar's middle (the bar's radius and the palm's skin).
const BAR_PALM_LIFT: float = 0.02
## The most a clip-seated rider leans forward on top of the clip to reach the bars (radians): the clip already sits
## on the saddle, so the planner's lean for a body built from rest would fold it in half.
const CLIP_RIDER_LEAN: float = deg_to_rad(42.0)
## Fingers and thumb round a handlebar grip or a steering wheel's rim.
const BAR_CURL: Vector2 = Vector2(deg_to_rad(95.0), deg_to_rad(50.0))
## Walking a bike: how far the chest turns to it and the trunk leans (radians), and how far the hand on the far
## grip comes in along the bar towards the stem (share of the bar between the grips).
const PUSH_TWIST: float = deg_to_rad(18.0)
const PUSH_LEAN: float = deg_to_rad(12.0)
const PUSH_ROLL: float = deg_to_rad(5.0)
const PUSH_FAR_GRIP_IN: float = 0.16

var rig: RigMeasure
var modifier: InteractionPose
## False for the human rig, whose rides are baked clips: only gestures, the hide pose and the trunk are planned for it.
var rides: bool = true
var mode: Mode = Mode.NONE
## 0 outside any ride, 1 fully in a ride pose.
var ride_weight: float = 0.0
var crank: BikeCrank = BikeCrank.new()
var gesture_kind: Gesture = Gesture.NONE

var _skeleton: Skeleton3D
var _vehicle: Vehicle
var _seat: int = 0
var _roll: float = 0.0
var _last_speed: float = 0.0
var _acceleration: float = 0.0
var _last_body: Vector3 = Vector3.ZERO
var _was_seated: bool = false
var _slide: Vector3 = Vector3.ZERO
var _slide_left: float = 0.0
var _slide_total: float = 0.0
var _hips_height: float = INF
## How far a human-rig rider's hands are on the bars or the wheel (its body rides on baked clips).
var _ride_hands: float = 0.0
var _current: PoseTargets = PoseTargets.new()
var _push_weight: float = 0.0
var _pushed: Vehicle
var _push_side: int = 1
var _gesture_time: float = 0.0
var _gesture_point: Vector3 = Vector3.ZERO
var _gesture_forward: Vector3 = Vector3.FORWARD
var _base_shown: Base = Base.NONE
var _base_weight: float = 0.0
## The lean of the trunk while moving, smoothed (radians), and what it was measured from.
var _lean_pitch: float = 0.0
var _lean_roll: float = 0.0
var _last_velocity: Vector3 = Vector3.ZERO
var _last_yaw: float = 0.0
var _has_last: bool = false


## Which interaction a seat is: a bike rider, a car's driver, or a car's passenger.
static func mode_for(vehicle: Vehicle, seat: int) -> Mode:
	if vehicle == null:
		return Mode.NONE
	if vehicle.kind == Vehicle.Kind.BIKE:
		return Mode.BIKE
	return Mode.CAR_DRIVER if seat == 0 else Mode.CAR_PASSENGER


## A vehicle that can still be asked for its transform (not freed, not taken out of the tree).
static func is_alive(vehicle: Variant) -> bool:
	return is_instance_valid(vehicle) and (vehicle as Node).is_inside_tree()


## What the arms do while standing when no gesture runs: cower in a hiding place, or hold a throw ready.
static func base_for(hiding: bool, throw_ready: bool) -> Base:
	if hiding:
		return Base.HIDE
	if throw_ready:
		return Base.THROW_READY
	return Base.NONE


## The gesture for a baked clip name and the point it is aimed at (INF: no point known).
static func gesture_for(clip: StringName, point_is_low: bool, has_point: bool) -> Gesture:
	match clip:
		&"throw":
			return Gesture.THROW
		&"climb":
			return Gesture.CLIMB
		&"interact":
			if not has_point:
				return Gesture.NONE
			return Gesture.PICKUP if point_is_low else Gesture.REACH
	return Gesture.NONE


static func gesture_seconds(kind: Gesture) -> float:
	match kind:
		Gesture.THROW:
			return PosePlanner.THROW_SECONDS
		Gesture.REACH:
			return PosePlanner.REACH_SECONDS
		Gesture.PICKUP:
			return PosePlanner.PICKUP_SECONDS
		Gesture.CLIMB:
			return PosePlanner.CLIMB_SECONDS
	return 0.0


func setup(skeleton: Skeleton3D, with_rides: bool = true) -> void:
	_skeleton = skeleton
	rides = with_rides
	rig = RigMeasure.from_skeleton(skeleton)
	modifier = InteractionPose.new()
	modifier.name = "InteractionPose"
	modifier.rig = rig
	skeleton.add_child(modifier)


## True while a ride pose is (even partly) on the body.
func is_riding() -> bool:
	return ride_weight > 0.001


## The world-space slide that hides the snap onto a seat or off it: add it to where the body is drawn.
func slide() -> Vector3:
	if _slide_left <= 0.0 or _slide_total <= 0.0:
		return Vector3.ZERO
	var done: float = 1.0 - _slide_left / _slide_total
	var remaining: float = 1.0 - done * done * (3.0 - 2.0 * done)
	return _slide * remaining + Vector3.UP * HOP_HEIGHT * sin(PI * done)


## How much the eyes follow the rider's real head: on a bike, whose rider leans forward and low. A car's cabin
## is closed and the view is meant to be over its roof, so a driver keeps the standing eye height.
func eye_weight() -> float:
	return ride_weight if mode == Mode.BIKE or (mode == Mode.NONE and _vehicle != null and _vehicle.kind == Vehicle.Kind.BIKE) else 0.0


## Where the eyes are in the world with the ride pose, valid while `eye_weight()` is above 0.
func eye_world() -> Vector3:
	var head: Transform3D = _skeleton.get_bone_global_pose(rig.head)
	return _skeleton.global_transform * (head * rig.to_skeleton(PosePlanner.EYE_IN_HEAD * rig.scale))


## What the head must add to the look pitch to keep looking where the player looks.
func head_pitch_comp() -> float:
	return _current.head_pitch_comp * ride_weight


func current_targets() -> PoseTargets:
	return _current


## A one-shot hand action starts. `world_point` is what is reached for or climbed to (INF: unknown);
## `forward` is the way the body faces.
func start_gesture(clip: StringName, world_point: Vector3, forward: Vector3) -> void:
	if rig == null or not rig.valid:
		return
	var has_point: bool = world_point.is_finite()
	var low: bool = false
	if has_point:
		low = (rig.world_to_canon(_skeleton) * world_point).y < rig.hips_rest.y - 0.25 * rig.scale
	var kind: Gesture = gesture_for(clip, low, has_point)
	if kind == Gesture.NONE:
		return
	gesture_kind = kind
	_gesture_time = 0.0
	_gesture_point = world_point if has_point else Vector3.ZERO
	_gesture_forward = forward


func update(ctx: InteractionContext, delta: float) -> void:
	if rig == null or not rig.valid:
		return
	var seated_now: bool = rides and is_alive(ctx.vehicle)
	if not seated_now and ride_weight <= 0.0:
		_hips_height = INF
	_track_ride(ctx, seated_now, delta)
	var planned: PoseTargets = PoseTargets.new()
	if ride_weight > 0.0 and is_alive(_vehicle):
		mode = mode_for(_vehicle, _seat)
		planned = _plan_ride(delta)
		_scale_weights(planned, ride_weight)
		_base_weight = 0.0
	else:
		mode = Mode.NONE
		_plan_base(ctx, planned, delta)
		_plan_motion(ctx, planned, delta)
		if not rides:
			_plan_ride_hands(ctx, planned, delta)
		_plan_push(ctx, planned, delta)
	_plan_gesture(ctx, planned, delta)
	_current = planned
	modifier.targets = planned


func _track_ride(ctx: InteractionContext, seated_now: bool, delta: float) -> void:
	if seated_now != _was_seated:
		# Boarding or leaving: the body jumped between the ground spot and the seat; slide it across.
		var jump: Vector3 = _last_body - ctx.body_world
		if jump.length() <= MAX_SLIDE:
			_slide = jump
			_slide_total = BLEND_IN if seated_now else BLEND_OUT
			_slide_left = _slide_total
		else:
			_slide_left = 0.0
		_was_seated = seated_now
	if seated_now:
		_vehicle = ctx.vehicle
		_seat = ctx.seat
	var rate: float = (1.0 / BLEND_IN) if seated_now else (1.0 / BLEND_OUT)
	ride_weight = move_toward(ride_weight, 1.0 if seated_now else 0.0, rate * delta)
	_slide_left = maxf(_slide_left - delta, 0.0)
	_last_body = ctx.body_world


func _scale_weights(targets: PoseTargets, weight: float) -> void:
	targets.hips_weight *= weight
	targets.spine_weight *= weight
	for side: int in 2:
		targets.arm_weight[side] *= weight
		targets.hand_weight[side] *= weight
		targets.leg_weight[side] *= weight


func _plan_ride(delta: float) -> PoseTargets:
	match mode:
		Mode.BIKE:
			return _plan_bike(delta)
		Mode.CAR_DRIVER:
			return _plan_car_driver(delta)
		Mode.CAR_PASSENGER:
			var side: float = signf(_vehicle.seat_offsets[_seat].x) if _seat < _vehicle.seat_offsets.size() else 1.0
			return PosePlanner.car_passenger(rig, side)
	return PoseTargets.new()


func _measure_motion(delta: float) -> void:
	var speed: float = _vehicle.speed
	_acceleration = lerpf(_acceleration, (speed - _last_speed) / maxf(delta, 0.0001), clampf(delta * 6.0, 0.0, 1.0))
	_last_speed = speed


func _turn_amount() -> float:
	var steer: float = _vehicle.limb.steer if _vehicle.limb != null else 0.0
	return clampf(steer / LimbAnimator.MAX_STEER, -1.0, 1.0)


func _plan_bike(delta: float) -> PoseTargets:
	var to_model: Transform3D = rig.world_to_canon(_skeleton)
	_measure_motion(delta)
	var speed: float = _vehicle.speed
	crank.step(speed, _acceleration, delta)
	var roll_goal: float = -_turn_amount() * clampf(absf(speed) / 6.0, 0.0, 1.0) * PosePlanner.MAX_ROLL
	_roll = lerpf(_roll, roll_goal, clampf(delta * ROLL_SMOOTHING, 0.0, 1.0))
	var grip_l: Node3D = RideMarkers.find(_vehicle, RideMarkers.GRIP_LEFT)
	var grip_r: Node3D = RideMarkers.find(_vehicle, RideMarkers.GRIP_RIGHT)
	var saddle: Node3D = RideMarkers.find(_vehicle, RideMarkers.SADDLE)
	var axle: Node3D = RideMarkers.find(_vehicle, RideMarkers.CRANK)
	if grip_l == null or grip_r == null or saddle == null or axle == null:
		return PoseTargets.new()
	# The palms lie on top of the bars, turned with the steering.
	var bar_up: Vector3 = grip_r.global_basis.y.normalized()
	var lift: Vector3 = bar_up * BAR_PALM_LIFT if rig.has_hands() else Vector3.ZERO
	var grips: Array[Vector3] = [to_model * (grip_l.global_position + lift), to_model * (grip_r.global_position + lift)]
	var pedals: Array[Vector3] = [
		to_model * (axle.global_transform * BikeCrank.pedal_offset(crank.phase, RigMeasure.LEFT)),
		to_model * (axle.global_transform * BikeCrank.pedal_offset(crank.phase, RigMeasure.RIGHT)),
	]
	var planned: PoseTargets = PosePlanner.bike(rig, to_model * saddle.global_position, grips, pedals, _roll)
	# A short rider's pelvis would bob with every pedal stroke: smooth it, so the camera does not.
	_hips_height = planned.hips_position.y if is_inf(_hips_height) else lerpf(_hips_height, planned.hips_position.y, clampf(delta * 8.0, 0.0, 1.0))
	planned.hips_position.y = _hips_height
	for side: int in 2:
		# Palm down on the grip, the thumb on the inside towards the stem, the fingers wrapped round the bar.
		var inward: Vector3 = -grip_r.global_basis.x if side == RigMeasure.RIGHT else grip_r.global_basis.x
		planned.hand_weight[side] = 1.0
		planned.hand_normal[side] = (to_model.basis * -bar_up).normalized()
		planned.hand_thumb[side] = (to_model.basis * inward).normalized()
		planned.hand_curl[side] = BAR_CURL
	return planned


func _plan_car_driver(delta: float) -> PoseTargets:
	var wheel: Node3D = RideMarkers.find(_vehicle, RideMarkers.WHEEL)
	if wheel == null:
		return PoseTargets.new()
	_measure_motion(delta)
	var gas: float = clampf(_acceleration / 3.0, 0.0, 1.0) if _vehicle.speed >= 0.0 else 0.0
	var brake: float = clampf(-_acceleration / 6.0, 0.0, 1.0) if _vehicle.speed > 0.3 else 0.0
	var to_model: Transform3D = rig.world_to_canon(_skeleton)
	return PosePlanner.car_driver(rig, to_model * wheel.global_transform, _turn_amount(), gas, brake)


## A human-rig rider: the body is a baked clip, but the hands go onto the bike's grips (and the wheel of a car the
## rider drives), turned with the steering. Blended in and out like a ride.
func _plan_ride_hands(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	var seated_now: bool = is_alive(ctx.vehicle)
	_ride_hands = move_toward(_ride_hands, 1.0 if seated_now else 0.0, delta / (BLEND_IN if seated_now else BLEND_OUT))
	if seated_now:
		_vehicle = ctx.vehicle
		_seat = ctx.seat
	if _ride_hands <= 0.0 or not is_alive(_vehicle):
		return
	var ride: PoseTargets
	match mode_for(_vehicle, _seat):
		Mode.BIKE:
			ride = _plan_bike(delta)
		Mode.CAR_DRIVER:
			ride = _plan_car_driver(delta)
		_:
			return
	# The baked clip sits up straight; the trunk leans on top of it as far as the planner leans a rider to reach.
	out.lean_pitch += minf(ride.hips_pitch + ride.spine_pitch, CLIP_RIDER_LEAN) * _ride_hands
	for side: int in 2:
		if ride.arm_weight[side] <= 0.0:
			continue
		out.arm_weight[side] = ride.arm_weight[side] * _ride_hands
		out.arm_target[side] = ride.arm_target[side]
		out.arm_pole[side] = ride.arm_pole[side]
		out.arm_in_spine[side] = ride.arm_in_spine[side]
		out.hand_weight[side] = ride.hand_weight[side]
		out.hand_normal[side] = ride.hand_normal[side]
		out.hand_thumb[side] = ride.hand_thumb[side]
		out.hand_curl[side] = ride.hand_curl[side]


## Walking a bike: both hands on its handlebar (left hand on the left grip, right on the right, on whichever side
## of the body the bike is), the chest turned a little towards it and leaning into the push.
## The arms of anybody walking a bike by its handlebar (a player, the friend): both palms on the bar, the bike on
## `bike_side` (+1 right of the body).
static func hold_handlebar(
	measured: RigMeasure, skeleton: Skeleton3D, bike: Node3D, bike_side: int, amount: float, out: PoseTargets
) -> void:
	var grip_l: Node3D = RideMarkers.find(bike, RideMarkers.GRIP_LEFT)
	var grip_r: Node3D = RideMarkers.find(bike, RideMarkers.GRIP_RIGHT)
	if grip_l == null or grip_r == null:
		return
	var to_model: Transform3D = measured.world_to_canon(skeleton)
	var bar_up: Vector3 = grip_r.global_basis.y.normalized()
	var lift: Vector3 = bar_up * BAR_PALM_LIFT if measured.has_hands() else Vector3.ZERO
	var points: Array[Vector3] = [grip_l.global_position, grip_r.global_position]
	# The hand across from the bike reaches furthest, so it holds nearer the stem.
	var far: int = RigMeasure.RIGHT if bike_side > 0 else RigMeasure.LEFT
	points[far] = points[far].lerp(points[1 - far], PUSH_FAR_GRIP_IN)
	for side: int in 2:
		var inward: Vector3 = -grip_r.global_basis.x if side == RigMeasure.RIGHT else grip_r.global_basis.x
		out.arm_weight[side] = amount
		out.arm_target[side] = to_model * (points[side] + lift)
		out.arm_pole[side] = Vector3(-0.6 if side == RigMeasure.LEFT else 0.6, -0.8, 0.5)
		out.arm_in_spine[side] = false
		out.hand_weight[side] = amount
		out.hand_normal[side] = (to_model.basis * -bar_up).normalized()
		out.hand_thumb[side] = (to_model.basis * inward).normalized()
		out.hand_curl[side] = BAR_CURL


func _plan_push(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	_push_weight = move_toward(_push_weight, 1.0 if ctx.pushed != null else 0.0, delta / BLEND_IN)
	if ctx.pushed != null:
		_pushed = ctx.pushed
		_push_side = ctx.push_side
	if _push_weight <= 0.0 or not is_alive(_pushed):
		return
	hold_handlebar(rig, _skeleton, _pushed, _push_side, _push_weight, out)
	# The own chest stays upright and straight: leaning it would put it in front of the eyes.
	var others: float = 0.0 if ctx.own else 1.0
	out.spine_yaw = lerpf(out.spine_yaw, -_push_side * PUSH_TWIST * others, _push_weight)
	out.lean_pitch = lerpf(out.lean_pitch, PUSH_LEAN * others, _push_weight)
	out.lean_roll = lerpf(out.lean_roll, _push_side * PUSH_ROLL * others, _push_weight)


## The arms while standing: cowering in a hiding place or a throw held ready, crossfaded when it changes.
func _plan_base(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	var wanted: Base = base_for(ctx.hiding, ctx.throw_ready)
	var rate: float = delta / BASE_BLEND_SECONDS
	if wanted == _base_shown:
		_base_weight = move_toward(_base_weight, 1.0 if wanted != Base.NONE else 0.0, rate)
	else:
		_base_weight = move_toward(_base_weight, 0.0, rate * 2.0)
		if _base_weight <= 0.0:
			_base_shown = wanted
	match _base_shown:
		Base.HIDE:
			PosePlanner.cower(rig, out)
		Base.THROW_READY:
			PosePlanner.throw_ready(rig, out)
	for side: int in 2:
		out.arm_weight[side] *= _base_weight


## The trunk while moving: the chest turns after the head, and the body leans into speeding up, slopes and turns and
## back when braking. Measured from the same replicated movement on every peer.
func _plan_motion(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	if ctx.vehicle != null:
		# A rider's head takes the whole turn (CharacterAnimator) and the seat leans the body.
		_lean_pitch = 0.0
		_lean_roll = 0.0
		_has_last = false
		return
	out.spine_yaw = ctx.twist * SPINE_TWIST_SHARE
	if delta <= 0.0:
		return
	var heading: Basis = Basis(Vector3.UP, ctx.body_yaw)
	var flat: Vector3 = Vector3(ctx.velocity.x, 0.0, ctx.velocity.z)
	var forward_speed: float = (heading.inverse() * flat).z * -1.0
	var pitch_goal: float = 0.0
	var roll_goal: float = 0.0
	if _has_last and ctx.grounded:
		var last_flat: Vector3 = Vector3(_last_velocity.x, 0.0, _last_velocity.z)
		var accel: float = ((heading.inverse() * (flat - last_flat)).z * -1.0) / delta
		var turn_rate: float = angle_difference(_last_yaw, ctx.body_yaw) / delta
		var speed: float = flat.length()
		var slope: float = atan2(ctx.velocity.y, maxf(speed, 0.5)) if speed > 0.4 else 0.0
		pitch_goal = RUN_LEAN * clampf(forward_speed / SPRINT_SPEED, -0.5, 1.0) \
			+ clampf(accel * ACCEL_LEAN, -MAX_ACCEL_LEAN, MAX_ACCEL_LEAN) + slope * SLOPE_LEAN
		roll_goal = clampf(-turn_rate * speed * TURN_LEAN, -MAX_TURN_LEAN, MAX_TURN_LEAN)
		if ctx.crouched:
			pitch_goal *= CROUCH_LEAN_SCALE
			roll_goal *= CROUCH_LEAN_SCALE
	var follow: float = clampf(delta * LEAN_SMOOTHING, 0.0, 1.0)
	_lean_pitch = lerpf(_lean_pitch, pitch_goal, follow)
	_lean_roll = lerpf(_lean_roll, roll_goal, follow)
	out.lean_pitch = _lean_pitch
	out.lean_roll = _lean_roll
	_last_velocity = ctx.velocity
	_last_yaw = ctx.body_yaw
	_has_last = true


func _look_in_model(ctx: InteractionContext) -> Vector3:
	var world: Vector3 = Basis(Vector3.UP, ctx.look_yaw) * Basis(Vector3.RIGHT, ctx.look_pitch) * Vector3.FORWARD
	var local: Vector3 = (rig.canon * (_skeleton.global_transform.basis.inverse() * world)).normalized()
	return PosePlanner.arm_direction(local)


## A throw, a reach, a pick-up or a climb on top of everything else; it ends by itself.
func _plan_gesture(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	if gesture_kind == Gesture.NONE:
		return
	_gesture_time += delta
	if _gesture_time >= gesture_seconds(gesture_kind) or ride_weight > 0.0:
		gesture_kind = Gesture.NONE
		return
	var to_model: Transform3D = rig.world_to_canon(_skeleton)
	var gesture: PoseTargets = PoseTargets.new()
	match gesture_kind:
		Gesture.THROW:
			PosePlanner.throw_arm(rig, _look_in_model(ctx), _gesture_time, gesture)
		Gesture.REACH:
			PosePlanner.reach(rig, to_model * _gesture_point, _gesture_time, gesture)
		Gesture.PICKUP:
			PosePlanner.pickup(rig, to_model * _gesture_point, _gesture_time, gesture)
		Gesture.CLIMB:
			var forward: Vector3 = Vector3(_gesture_forward.x, 0.0, _gesture_forward.z).normalized()
			var across: Vector3 = forward.cross(Vector3.UP) * 0.18
			var edge: Vector3 = _gesture_point - forward * 0.3
			gesture.arm_in_spine = [false, false]
			PosePlanner.climb(rig, to_model * (edge - across), to_model * (edge + across), _gesture_time, gesture)
	_overlay(out, gesture)


## Parts of `gesture` with weight replace the same parts of `base`.
func _overlay(base: PoseTargets, gesture: PoseTargets) -> void:
	if gesture.hips_weight > base.hips_weight:
		base.hips_weight = gesture.hips_weight
		base.hips_position = gesture.hips_position
		base.hips_pitch = gesture.hips_pitch
		base.hips_roll = gesture.hips_roll
	if gesture.spine_weight > base.spine_weight:
		base.spine_weight = gesture.spine_weight
		base.spine_pitch = gesture.spine_pitch
		base.spine_roll = gesture.spine_roll
	for side: int in 2:
		if gesture.arm_weight[side] > 0.0:
			base.arm_weight[side] = maxf(gesture.arm_weight[side], base.arm_weight[side] if base.arm_in_spine[side] == gesture.arm_in_spine[side] else 0.0)
			base.arm_target[side] = gesture.arm_target[side]
			base.arm_pole[side] = gesture.arm_pole[side]
			base.arm_in_spine[side] = gesture.arm_in_spine[side]
		if gesture.leg_weight[side] > 0.0:
			base.leg_weight[side] = gesture.leg_weight[side]
			base.leg_target[side] = gesture.leg_target[side]
			base.leg_pole[side] = gesture.leg_pole[side]
