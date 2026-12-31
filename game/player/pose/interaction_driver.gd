class_name InteractionDriver
extends RefCounted
## Decides which interaction a body is in and drives the InteractionPose modifier: it finds the targets
## (grips, pedals, wheel, seat, the point being reached for), asks PosePlanner for the pose, blends it in and
## out and keeps the little state that needs time (crank phase, lean, gesture clock). It runs on every peer
## from locally measured data, so nothing here is replicated.

enum Mode { NONE, BIKE, CAR_DRIVER, CAR_PASSENGER }
## REACH presses something, PUSH lays the open palm against it, TAKE grabs an item, HANDLE works a door, WORK goes on while the use button is held.
## WAVE raises the free hand beside the head.
enum Gesture { NONE, THROW, REACH, PICKUP, CLIMB, TAKE, HANDLE, WORK, PUSH, WAVE }
## What the arms do when nothing else asks for them (held items and the torch are HeldHands' job).
enum Base { NONE, HIDE, THROW_READY, HUDDLE }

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
## The most a clip-seated rider leans forward on top of the clip to reach the bars (radians): the clip already sits
## on the saddle, so the planner's lean for a body built from rest would fold it in half.
const CLIP_RIDER_LEAN: float = deg_to_rad(42.0)
## Reaching for something further than the arm is long, the trunk leans this far (radians), the body goes this far ahead
## (metres) and the shoulder comes out this far (metres), as much of each as is needed.
const REACH_LEAN: float = deg_to_rad(20.0)
const REACH_SLIDE: float = 0.5
const REACH_SHOULDER: float = 0.07
## The viewer's own body stays behind its camera: it hardly moves, but its shoulder, out of sight, goes ahead with the
## arm.
const OWN_REACH_SLIDE: float = 0.1
const OWN_REACH_SHOULDER: float = 0.5
## A hand a scene has out there may go right across the view: its shoulder stays near, the arm behind the picture is longer.
const OWN_ACROSS: float = 0.06
## The shoulder comes out no further than this for something far out of reach (metres).
const FAR_SHOULDER: float = 0.12
## The body goes ahead and comes back no faster than this (metres a second), also when one gesture cuts off another.
const SLIDE_SPEED: float = 3.0
## A bent arm reaches this share of its length without any of that.
const EASY_REACH: float = 0.9
## A hand that works (the use button held) is done this long after the first word of it: each further one (Interactor
## sends them every WORK_EVERY) puts the clock back to WORK_IN, well before the hand starts to leave, with time to spare
## for a slow network.
const WORK_SECONDS: float = 1.1
## A hand that works holds on to a handle this near to the place (metres) and goes with it.
const HOLDS_WITHIN: float = 0.2
## Told of a place this far from the handle it holds, it takes the one that is there.
const LEAVES_FROM: float = 0.12
## Walking a bike: how far the chest turns to it and the trunk leans (radians), and how far the hand on the far
## grip comes in along the bar towards the stem (share of the bar between the grips).
const PUSH_TWIST: float = deg_to_rad(18.0)
const PUSH_LEAN: float = deg_to_rad(12.0)
const PUSH_ROLL: float = deg_to_rad(5.0)
const PUSH_FAR_GRIP_IN: float = 0.16
## From the gas pedal to the brake in the pickup (right, up, back), and how long the foot takes.
const GAS_TO_BRAKE: Vector3 = Vector3(-0.115, 0.015, 0.0)
## The way of a pedal under the shoe, pressed down.
const PEDAL_WAY: Vector3 = Vector3(0.0, -0.004, -0.018)
## Where the elbows of the pickup's driver point: the left one stays by the body, for the window is right beside it.
const ELBOW_AT_DOOR: Vector3 = Vector3(0.1, -0.7, 1.0)
const ELBOW_FREE: Vector3 = Vector3(0.7, -0.6, 0.7)
const BRAKE_FOOT_SECONDS: float = 0.16

var rig: RigMeasure
var modifier: InteractionPose
## False for the human rig, whose rides are baked clips: only gestures, the hide pose and the trunk are planned for it.
var rides: bool = true
var mode: Mode = Mode.NONE
## 0 outside any ride, 1 fully in a ride pose.
var ride_weight: float = 0.0
var crank: BikeCrank = BikeCrank.new()
var gesture_kind: Gesture = Gesture.NONE
## The body's line is on the screen: what its free hands do to it, or null.
var speech: SpeechGesture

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
## How far the hands are under a thing carried by two, and where it was last.
var _bears: float = 0.0
var _borne: Array[Vector3] = []
## How far a hand is out there for a scene (0 to 1), for how it is drawn.
var hands_out: float = 0.0
## How far the driver's right hand is at the ignition key, and where that is (world).
const KEY_SECONDS: float = 0.28
const KEY_SHOULDER: float = 0.16
const KEY_LEAN: float = 0.12
var _at_key: float = 0.0
var _key_place: Vector3 = Vector3.ZERO
var _clip_ride: bool = false
var _braking: float = 0.0
var _current: PoseTargets = PoseTargets.new()
var _push_weight: float = 0.0
var _pushed: Vehicle
var _push_side: int = 1
var _gesture_time: float = 0.0
var _gesture_point: Vector3 = Vector3.ZERO
var _gesture_forward: Vector3 = Vector3.FORWARD
## The hand that does it (the left one while the right one is full) and the door handle it is on.
var _gesture_side: int = RigMeasure.RIGHT
var _gesture_handle: DoorHandle
var _handle_held: bool = false
## How far the body has gone ahead to reach (metres, along its own facing). CharacterAnimator moves the model.
var reach_slide: float = 0.0
var _slide_wanted: float = 0.0
## How far the gesture's hand is at what it reaches for (0 to 1).
var _gesture_weight: float = 0.0
## True for the body its viewer plays.
var is_own: bool = false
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
		&"wave":
			return Gesture.WAVE
		&"push":
			return Gesture.PUSH if has_point else Gesture.NONE
		&"interact", &"door":
			if not has_point:
				return Gesture.NONE
			return Gesture.PICKUP if point_is_low else Gesture.REACH
		&"take", &"take_light":
			if not has_point:
				return Gesture.NONE
			return Gesture.PICKUP if point_is_low else Gesture.TAKE
		&"work":
			return Gesture.WORK if has_point else Gesture.NONE
	return Gesture.NONE


static func gesture_seconds(kind: Gesture) -> float:
	match kind:
		Gesture.THROW:
			return PosePlanner.THROW_SECONDS
		Gesture.REACH, Gesture.TAKE, Gesture.PUSH:
			return PosePlanner.REACH_SECONDS
		Gesture.HANDLE:
			return PosePlanner.HANDLE_SECONDS
		Gesture.WORK:
			return WORK_SECONDS
		Gesture.PICKUP:
			return PosePlanner.PICKUP_SECONDS
		Gesture.CLIMB:
			return PosePlanner.CLIMB_SECONDS
		Gesture.WAVE:
			return PosePlanner.WAVE_SECONDS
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
	return _current.head_pitch_comp * maxf(ride_weight, _base_weight if _base_shown == Base.HUDDLE else 0.0)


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
	if kind == Gesture.WORK and gesture_kind == Gesture.WORK:
		# Still at it: the hand stays, only the end moves on.
		_gesture_time = minf(_gesture_time, PosePlanner.WORK_IN)
		_gesture_point = world_point
		var has_left: bool = is_instance_valid(_gesture_handle) and _gesture_handle.global_position.distance_to(world_point) > LEAVES_FROM
		if not is_instance_valid(_gesture_handle) or has_left:
			var next: DoorHandle = DoorHandle.nearest(_skeleton.get_tree(), world_point, _skeleton.global_position, HOLDS_WITHIN)
			if next != null and next != _gesture_handle:
				# The work goes on at another handle (from the wheel to the pump): the hand reaches out for it anew.
				_gesture_time = 0.0 if has_left else _gesture_time
				_gesture_handle = next
		return
	var side: int = _free_side(kind, clip == &"take_light")
	_gesture_handle = null
	if kind == Gesture.WORK:
		_gesture_handle = DoorHandle.nearest(_skeleton.get_tree(), world_point, _skeleton.global_position, HOLDS_WITHIN)
	if clip == &"door":
		_gesture_handle = DoorHandle.nearest(_skeleton.get_tree(), world_point, _skeleton.global_position)
		if _gesture_handle != null:
			kind = Gesture.HANDLE
			_gesture_handle.press()
	if side < 0:
		# Both arms are round something big: whatever it is, it is done without a hand.
		return
	# The same hand sent again goes on from where it is.
	_gesture_time = PosePlanner.reached_at(_gesture_weight) if is_reaching() and side == _gesture_side else 0.0
	_gesture_side = side
	gesture_kind = kind
	_handle_held = false
	_gesture_point = world_point if has_point else Vector3.ZERO
	_gesture_forward = forward


## The hand that does it: the right one. The left one helps when the right one is full and it holds no light itself, and
## takes the lights; the light never leaves its hand for a door. With both full the right one goes with what it holds.
## -1: both arms hug one thing.
func _free_side(kind: Gesture, is_light: bool = false) -> int:
	var hands: HeldHands = modifier.hands
	if hands == null or kind == Gesture.THROW or kind == Gesture.CLIMB:
		return RigMeasure.RIGHT
	if hands.is_hugging():
		return -1
	var is_left_free: bool = not hands.is_busy(RigMeasure.LEFT)
	if is_left_free and (is_light or hands.is_busy(RigMeasure.RIGHT)):
		return RigMeasure.LEFT
	return RigMeasure.RIGHT


## The hand of the gesture that runs, and how far it is at what it reaches for (0 to 1).
func gesture_side() -> int:
	return _gesture_side


func hand_weight() -> float:
	return _gesture_weight if uses_a_hand() else 0.0


## This hand works at something for as long as the button is held.
func works_with(side: int) -> bool:
	return gesture_kind == Gesture.WORK and _gesture_side == side


func update(ctx: InteractionContext, delta: float) -> void:
	if rig == null or not rig.valid:
		return
	var seated_now: bool = rides and is_alive(ctx.vehicle) and not ctx.clip_ride
	if not seated_now and ride_weight <= 0.0:
		_hips_height = INF
	_track_ride(ctx, seated_now, delta)
	var planned: PoseTargets = PoseTargets.new()
	if ride_weight > 0.0 and is_alive(_vehicle):
		mode = mode_for(_vehicle, _seat)
		planned = _plan_ride(delta)
		_scale_weights(planned, ride_weight)
		for side: int in 2:
			planned.arm_weight[side] *= 1.0 - _torch_share(side)
		_base_weight = 0.0
	else:
		mode = Mode.NONE
		_plan_base(ctx, planned, delta)
		_plan_motion(ctx, planned, delta)
		if not rides or ctx.clip_ride or _clip_ride:
			_plan_ride_hands(ctx, planned, delta)
		_plan_push(ctx, planned, delta)
		_plan_bearing(ctx, planned, delta)
	_plan_gesture(ctx, planned, delta)
	_plan_hands_out(ctx, planned)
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
	return _vehicle.wheel_turn()


func _plan_bike(delta: float) -> PoseTargets:
	var to_model: Transform3D = rig.world_to_canon(_skeleton)
	_measure_motion(delta)
	var speed: float = _vehicle.speed
	crank.step(speed, _acceleration, delta)
	_vehicle.turn_pedals(crank.phase)
	var roll_goal: float = -_turn_amount() * clampf(absf(speed) / 6.0, 0.0, 1.0) * PosePlanner.MAX_ROLL
	_roll = lerpf(_roll, roll_goal, clampf(delta * ROLL_SMOOTHING, 0.0, 1.0))
	var grip_l: Node3D = RideMarkers.find(_vehicle, RideMarkers.GRIP_LEFT)
	var grip_r: Node3D = RideMarkers.find(_vehicle, RideMarkers.GRIP_RIGHT)
	var saddle: Node3D = RideMarkers.find(_vehicle, RideMarkers.SADDLE)
	var axle: Node3D = RideMarkers.find(_vehicle, RideMarkers.CRANK)
	if grip_l == null or grip_r == null or saddle == null or axle == null:
		return PoseTargets.new()
	var markers: Array[Node3D] = [grip_l, grip_r]
	var holds: Array[HandGrip] = [HandGrip.of(RideMarkers.BAR, RigMeasure.LEFT), HandGrip.of(RideMarkers.BAR, RigMeasure.RIGHT)]
	var grips: Array[Vector3] = []
	for side: int in 2:
		grips.append(to_model * (markers[side].global_transform * holds[side].contact) if rig.has_hands() else to_model * markers[side].global_position)
	var pedals: Array[Vector3] = [
		to_model * (axle.global_transform * BikeCrank.pedal_offset(crank.phase, RigMeasure.LEFT)),
		to_model * (axle.global_transform * BikeCrank.pedal_offset(crank.phase, RigMeasure.RIGHT)),
	]
	var planned: PoseTargets = PosePlanner.bike(rig, to_model * saddle.global_position, grips, pedals, _roll)
	# A short rider's pelvis would bob with every pedal stroke: smooth it, so the camera does not.
	_hips_height = planned.hips_position.y if is_inf(_hips_height) else lerpf(_hips_height, planned.hips_position.y, clampf(delta * 8.0, 0.0, 1.0))
	planned.hips_position.y = _hips_height
	for side: int in 2:
		# The hand sits on the grip as it was baked, turning with the steering.
		planned.put_hand(side, grips[side], to_model.basis * markers[side].global_basis, holds[side])
	return planned


func _plan_car_driver(delta: float) -> PoseTargets:
	var wheel: Node3D = RideMarkers.find(_vehicle, RideMarkers.WHEEL)
	if wheel == null:
		return PoseTargets.new()
	_measure_motion(delta)
	var gas: float = clampf(_acceleration / 3.0, 0.0, 1.0) if _vehicle.speed >= 0.0 else 0.0
	var brake: float = clampf(-_acceleration / 6.0, 0.0, 1.0) if _vehicle.speed > 0.3 else 0.0
	var to_model: Transform3D = rig.world_to_canon(_skeleton)
	var planned: PoseTargets = PosePlanner.car_driver(rig, to_model * wheel.global_transform, _turn_amount(), gas, brake)
	if rig.has_hands():
		for side: int in 2:
			var rim: Transform3D = to_model * wheel.global_transform * PosePlanner.rim_frame(rig, side, _turn_amount(), _vehicle.wheel_radius(), _vehicle.hands_at())
			var hold: HandGrip = HandGrip.of(RideMarkers.RIM, side)
			planned.put_hand(side, rim * hold.contact, rim.basis, hold)
			if _clip_ride:
				planned.arm_pole[side] = ELBOW_FREE if side == RigMeasure.RIGHT else ELBOW_AT_DOOR
	return planned


## A human-rig rider: the body is a baked clip, but the hands go onto the bike's grips (and the wheel of a car the
## rider drives), turned with the steering. Blended in and out like a ride.
func _plan_ride_hands(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	var seated_now: bool = is_alive(ctx.vehicle) and ctx.hands_on
	_ride_hands = move_toward(_ride_hands, 1.0 if seated_now else 0.0, delta / (BLEND_IN if seated_now else BLEND_OUT))
	if seated_now:
		_vehicle = ctx.vehicle
		_seat = ctx.seat
		_clip_ride = ctx.clip_ride
	if _ride_hands <= 0.0 or not is_alive(_vehicle):
		_clip_ride = false
		_braking = 0.0
		return
	var ride: PoseTargets
	match mode_for(_vehicle, _seat):
		Mode.BIKE:
			ride = _plan_bike(delta)
		Mode.CAR_DRIVER:
			ride = _plan_car_driver(delta)
		_:
			return
	_reach_for_the_key(ride, out, delta)
	# The baked clip sits up straight; the trunk leans on top of it as far as the planner leans a rider to reach.
	if not _clip_ride:
		out.lean_pitch += minf(ride.hips_pitch + ride.spine_pitch, CLIP_RIDER_LEAN) * _ride_hands
	else:
		_plan_pedals(ctx, out, delta)
	for side: int in 2:
		if ride.arm_weight[side] <= 0.0:
			continue
		# The hand that has the torch lets go of the bars as it comes up.
		out.arm_weight[side] = ride.arm_weight[side] * _ride_hands * (1.0 - _torch_share(side))
		out.arm_target[side] = ride.arm_target[side]
		out.arm_pole[side] = ride.arm_pole[side]
		out.arm_in_spine[side] = ride.arm_in_spine[side]
		out.hand_weight[side] = ride.hand_weight[side]
		out.hand_normal[side] = ride.hand_normal[side]
		out.hand_thumb[side] = ride.hand_thumb[side]
		out.hand_shape[side] = ride.hand_shape[side]


## Both hands under a thing that two carry between them.
func _plan_bearing(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	_bears = move_toward(_bears, 1.0 if not ctx.borne.is_empty() else 0.0, delta / BLEND_IN)
	if not ctx.borne.is_empty():
		_borne = ctx.borne
	if _bears <= 0.0 or _borne.size() < 2:
		return
	var to_model: Transform3D = rig.world_to_canon(_skeleton)
	var share: float = smoothstep(0.0, 1.0, _bears)
	PosePlanner.bear(rig, [to_model * _borne[0], to_model * _borne[1]], share, out)
	var side: int = _gesture_side
	for hand: int in 2:
		_gesture_side = hand
		_come_closer(to_model * _borne[hand], share, out)
	_gesture_side = side


## A scene has a hand of this body on something: over whatever else that arm does.
func _plan_hands_out(ctx: InteractionContext, out: PoseTargets) -> void:
	hands_out = 0.0
	modifier.shoulder_cap = INF if ctx.hands_out.is_empty() else OWN_ACROSS
	for hold: HandHold in ctx.hands_out:
		hold.put(out, rig.world_to_canon(_skeleton))
		if is_own:
			out.shoulder_shift[hold.side] = maxf(out.shoulder_shift[hold.side], OWN_REACH_SHOULDER * hold.share)
		hands_out = maxf(hands_out, hold.share)


## The driver's right hand goes from the wheel to the key and turns it.
func _reach_for_the_key(ride: PoseTargets, out: PoseTargets, delta: float) -> void:
	var key: Vector3 = _vehicle.key_in_hand() if mode_for(_vehicle, _seat) == Mode.CAR_DRIVER else Vector3.INF
	_at_key = move_toward(_at_key, 1.0 if key.is_finite() else 0.0, delta / KEY_SECONDS)
	if key.is_finite():
		_key_place = key
	if _at_key <= 0.0:
		return
	var there: PoseTargets = PoseTargets.new()
	PosePlanner.take(rig, rig.world_to_canon(_skeleton) * _key_place, PosePlanner.HELD_AT, there)
	var right: int = RigMeasure.RIGHT
	var share: float = smoothstep(0.0, 1.0, _at_key)
	# The dashboard is further off than the wheel: the shoulder goes there too.
	out.shoulder_shift[right] = KEY_SHOULDER * share
	if not is_own:
		out.lean_pitch += KEY_LEAN * share
	ride.arm_target[right] = ride.arm_target[right].lerp(there.arm_target[right], share)
	ride.hand_normal[right] = ride.hand_normal[right].slerp(there.hand_normal[right], share).normalized()
	ride.hand_thumb[right] = ride.hand_thumb[right].slerp(there.hand_thumb[right], share).normalized()
	ride.hand_shape[right] = HandRig.blend(ride.hand_shape[right], there.hand_shape[right], share)


## The driver's right foot is at the gas and goes over to the brake; either goes down under it. The knee stays up.
func _plan_pedals(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	var right: int = RigMeasure.RIGHT
	_braking = move_toward(_braking, _vehicle.controls.z * _ride_hands, delta / BRAKE_FOOT_SECONDS)
	var to_model: Transform3D = rig.world_to_canon(_skeleton)
	var pressed: float = maxf(_vehicle.controls.y, _braking)
	out.leg_weight[right] = _ride_hands
	out.leg_target[right] = to_model * ctx.gas_ankle + GAS_TO_BRAKE * smoothstep(0.0, 1.0, _braking) + PEDAL_WAY * pressed
	out.leg_pole[right] = to_model.basis * ctx.knee_way


## How far this hand has gone from its grip to the torch (0 to 1).
func _torch_share(side: int) -> float:
	if modifier.hands == null or modifier.hands.torch_side() != side:
		return 0.0
	return smoothstep(0.0, 1.0, modifier.hands.torch_amount)


## The arms of anybody walking a bike by its handlebar (a player, the friend): the left hand on the left grip, the right
## one on the right, the bike on `bike_side` (+1 right of the body, 0 under a rider).
static func hold_handlebar(
	measured: RigMeasure, skeleton: Skeleton3D, bike: Node3D, bike_side: int, amount: float, out: PoseTargets
) -> void:
	var grip_l: Node3D = RideMarkers.find(bike, RideMarkers.GRIP_LEFT)
	var grip_r: Node3D = RideMarkers.find(bike, RideMarkers.GRIP_RIGHT)
	if grip_l == null or grip_r == null:
		return
	var to_model: Transform3D = measured.world_to_canon(skeleton)
	var markers: Array[Node3D] = [grip_l, grip_r]
	for side: int in 2:
		out.arm_pole[side] = Vector3(-0.6 if side == RigMeasure.LEFT else 0.6, -0.8, 0.5)
		if measured.has_hands():
			var hold: HandGrip = HandGrip.of(RideMarkers.BAR, side)
			out.put_hand(side, to_model * (markers[side].global_transform * hold.contact), to_model.basis * markers[side].global_basis, hold, amount)
			out.hand_weight[side] = amount
			# The hand across from the bike reaches furthest: it must be on the rubber, so its shoulder comes out a little.
			out.shoulder_shift[side] = REACH_SHOULDER
		else:
			# A flat hand across from the bike holds nearer the stem instead.
			var is_far: bool = bike_side != 0 and side == (RigMeasure.RIGHT if bike_side > 0 else RigMeasure.LEFT)
			var inwards: Vector3 = markers[1 - side].global_position - markers[side].global_position
			out.arm_weight[side] = amount
			out.arm_target[side] = to_model * (markers[side].global_position + inwards * (PUSH_FAR_GRIP_IN if is_far else 0.0))
			out.arm_in_spine[side] = false


func _plan_push(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	_push_weight = move_toward(_push_weight, 1.0 if ctx.pushed != null else 0.0, delta / BLEND_IN)
	if ctx.pushed != null:
		_pushed = ctx.pushed
		_push_side = ctx.push_side
	if _push_weight <= 0.0 or not is_alive(_pushed):
		return
	hold_handlebar(rig, _skeleton, _pushed, _push_side, _push_weight, out)
	for side: int in 2:
		# The hand with the light lets go of the bar.
		out.arm_weight[side] *= 1.0 - _torch_share(side)
	# The own chest stays upright and straight: leaning it would put it in front of the eyes.
	var others: float = 0.0 if ctx.own else 1.0
	out.spine_yaw = lerpf(out.spine_yaw, -_push_side * PUSH_TWIST * others, _push_weight)
	out.lean_pitch = lerpf(out.lean_pitch, PUSH_LEAN * others, _push_weight)
	out.lean_roll = lerpf(out.lean_roll, _push_side * PUSH_ROLL * others, _push_weight)


## The arms while standing: cowering in a hiding place or a throw held ready, crossfaded when it changes.
func _plan_base(ctx: InteractionContext, out: PoseTargets, delta: float) -> void:
	var wanted: Base = Base.HUDDLE if ctx.huddled else base_for(ctx.hiding, ctx.throw_ready)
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
		Base.HUDDLE:
			PosePlanner.huddle(rig, out, ctx.bend)
	_scale_weights(out, _base_weight)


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
	out.lean_pitch = _lean_pitch + ctx.bent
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
	_gesture_weight = 0.0
	_slide_wanted = 0.0
	if gesture_kind != Gesture.NONE:
		_gesture_time += delta
		if _gesture_time >= gesture_seconds(gesture_kind) or ride_weight > 0.0:
			gesture_kind = Gesture.NONE
		else:
			_shape_gesture(ctx, out)
	if speech != null and gesture_kind == Gesture.NONE:
		speech.pose_arms(rig, out, [_may_talk(RigMeasure.LEFT, out), _may_talk(RigMeasure.RIGHT, out)] as Array[bool])
	if modifier.hands != null and modifier.hands.offer_share > 0.0:
		_lean_to_offer(out)
	reach_slide = move_toward(reach_slide, _slide_wanted, SLIDE_SPEED * delta)


## Nothing is in this hand and nothing else moves it.
func _may_talk(side: int, out: PoseTargets) -> bool:
	var hands: HeldHands = modifier.hands
	return out.arm_weight[side] <= 0.0 and (hands == null or not hands.is_hugging() and not hands.is_busy(side))


## The body comes along with what its hands bring to a place.
func _lean_to_offer(out: PoseTargets) -> void:
	var leaning: PoseTargets = PoseTargets.new()
	var side: int = _gesture_side
	_gesture_side = RigMeasure.RIGHT
	_come_closer(rig.world_to_canon(_skeleton) * modifier.hands.offer.origin, smoothstep(0.0, 1.0, modifier.hands.offer_share), leaning)
	_gesture_side = side
	out.lean_pitch += leaning.lean_pitch


func _shape_gesture(ctx: InteractionContext, out: PoseTargets) -> void:
	var to_model: Transform3D = rig.world_to_canon(_skeleton)
	var gesture: PoseTargets = PoseTargets.new()
	match gesture_kind:
		Gesture.THROW:
			PosePlanner.throw_arm(rig, _look_in_model(ctx), _gesture_time, gesture)
		Gesture.WAVE:
			PosePlanner.wave(rig, _gesture_time, gesture, _gesture_side)
		Gesture.REACH:
			_come_closer(to_model * _gesture_point, PosePlanner.reach_weight(_gesture_time), gesture)
			PosePlanner.reach(rig, to_model * _gesture_point, _gesture_time, gesture, _gesture_side)
		Gesture.PUSH:
			_come_closer(to_model * _gesture_point, PosePlanner.reach_weight(_gesture_time), gesture)
			PosePlanner.push(rig, to_model * _gesture_point, _gesture_time, gesture, _gesture_side)
		Gesture.TAKE:
			_come_closer(to_model * _gesture_point, PosePlanner.reach_weight(_gesture_time), gesture)
			PosePlanner.take(rig, to_model * _gesture_point, _gesture_time, gesture, _gesture_side)
		Gesture.WORK when is_instance_valid(_gesture_handle) and _gesture_handle.is_inside_tree():
			_plan_handle(to_model, gesture, PosePlanner.work_weight(_gesture_time, WORK_SECONDS))
		Gesture.WORK:
			_come_closer(to_model * _gesture_point, PosePlanner.work_weight(_gesture_time, WORK_SECONDS), gesture)
			PosePlanner.work(rig, to_model * _gesture_point, _gesture_time, WORK_SECONDS, GameClock.msec() * 0.001, gesture, _gesture_side)
		Gesture.HANDLE:
			if not is_instance_valid(_gesture_handle) or not _gesture_handle.is_inside_tree():
				gesture_kind = Gesture.NONE
				return
			_plan_handle(to_model, gesture, PosePlanner.handle_weight(_gesture_time))
		Gesture.PICKUP:
			PosePlanner.pickup(rig, to_model * _gesture_point, _gesture_time, gesture, _gesture_side, not is_own)
			gesture.shoulder_shift[_gesture_side] = OWN_REACH_SHOULDER if is_own else REACH_SHOULDER
		Gesture.CLIMB:
			var forward: Vector3 = Vector3(_gesture_forward.x, 0.0, _gesture_forward.z).normalized()
			var across: Vector3 = forward.cross(Vector3.UP) * 0.18
			var edge: Vector3 = _gesture_point - forward * 0.3
			gesture.arm_in_spine = [false, false]
			PosePlanner.climb(rig, to_model * (edge - across), to_model * (edge + across), _gesture_time, gesture)
	_gesture_weight = gesture.arm_weight[_gesture_side]
	if _gesture_side == RigMeasure.RIGHT and gesture_kind in [Gesture.REACH, Gesture.TAKE, Gesture.PUSH, Gesture.HANDLE] and modifier.hands != null and modifier.hands.is_busy(RigMeasure.RIGHT):
		# Full, it only touches with what it holds: the fingers stay closed on that.
		gesture.hand_weight[RigMeasure.RIGHT] = 0.0
		gesture.keeps_hold[RigMeasure.RIGHT] = true
	_overlay(out, gesture)


## The hand on a door's handle: it closes round it, rides along as the door swings and lets go, sooner when the handle
## gets out of reach. While the handle is still too far off the open palm goes out to meet it, and takes it when it comes.
func _plan_handle(to_model: Transform3D, gesture: PoseTargets, how_far: float) -> void:
	var side: int = _gesture_side
	var place: Transform3D = to_model * _gesture_handle.global_transform.orthonormalized()
	var hold: HandGrip = _gesture_handle.grip(side) if rig.has_hands() else null
	if hold == null:
		PosePlanner.take(rig, place.origin, _gesture_time, gesture, side)
		return
	var weight: float = how_far
	var target: Vector3 = place * hold.contact
	var out_of_reach: float = _come_closer(target, weight, gesture)
	_handle_held = _handle_held or (weight > 0.8 and out_of_reach <= 0.0)
	if _handle_held:
		weight *= 1.0 - smoothstep(0.0, 0.12, out_of_reach)
	gesture.put_hand(side, target, place.basis, hold, weight)
	var closed: float = smoothstep(0.55, 1.0, weight) * (1.0 - smoothstep(0.0, 0.1, out_of_reach))
	gesture.hand_shape[side] = HandRig.blend(HandRig.open_palm(), hold.shape, closed)
	gesture.arm_pole[side] = HeldPose.side_point(Vector3(0.6, -1.0, 0.35), side)


## Brings the body to something the arm alone does not reach: leans, goes ahead and puts the shoulder out, each a little.
## Returns how far out of reach the point stays (metres; 0 when the hand gets there).
func _come_closer(target: Vector3, weight: float, gesture: PoseTargets) -> float:
	var side: int = _gesture_side
	var shoulder: Vector3 = rig.shoulder_rest[side]
	# As seen from where the body stands, not from where it has already leaned to.
	var from_here: Vector3 = target + Vector3.FORWARD * reach_slide - shoulder
	var arm: float = rig.arm_length(side)
	var missing: float = maxf(from_here.length() - arm * EASY_REACH, 0.0)
	var leaning: float = 0.0 if is_own else REACH_LEAN * clampf(missing / 0.25, 0.0, 1.0)
	var farthest: float = OWN_REACH_SLIDE if is_own else REACH_SLIDE
	var shoulder_out: float = OWN_REACH_SHOULDER if is_own else REACH_SHOULDER
	gesture.lean_pitch = leaning * weight
	missing -= sin(leaning) * (shoulder.y - rig.spine_rest.y)
	_slide_wanted = clampf(missing, 0.0, farthest) * weight
	var out_of_reach: float = maxf(missing - farthest - shoulder_out - arm * (InteractionPose.STRAIGHT_ARM - EASY_REACH), 0.0)
	# Where the hand does not get anyway the shoulder stays back: pushed right out, its end would come into the viewer's sight.
	gesture.shoulder_shift[side] = lerpf(shoulder_out, minf(shoulder_out, FAR_SHOULDER), smoothstep(0.0, 0.3, out_of_reach))
	return out_of_reach


## A hand reaches for something (the body comes forward for it).
func is_reaching() -> bool:
	return gesture_kind in [Gesture.REACH, Gesture.TAKE, Gesture.PUSH, Gesture.HANDLE, Gesture.WORK]


## True for every gesture that takes a hand somewhere.
func uses_a_hand() -> bool:
	return is_reaching() or gesture_kind == Gesture.PICKUP


## Parts of `gesture` with weight replace the same parts of `base`.
func _overlay(base: PoseTargets, gesture: PoseTargets) -> void:
	if gesture.hips_weight > base.hips_weight:
		base.hips_weight = gesture.hips_weight
		base.hips_position = gesture.hips_position
		base.hips_pitch = gesture.hips_pitch
		base.hips_roll = gesture.hips_roll
	base.lean_pitch += gesture.lean_pitch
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
			base.shoulder_shift[side] = gesture.shoulder_shift[side]
			base.keeps_hold[side] = gesture.keeps_hold[side]
			if gesture.hand_weight[side] > 0.0:
				base.hand_weight[side] = gesture.hand_weight[side]
				base.hand_normal[side] = gesture.hand_normal[side]
				base.hand_thumb[side] = gesture.hand_thumb[side]
				base.hand_shape[side] = gesture.hand_shape[side]
		if gesture.leg_weight[side] > 0.0:
			base.leg_weight[side] = gesture.leg_weight[side]
			base.leg_target[side] = gesture.leg_target[side]
			base.leg_pole[side] = gesture.leg_pole[side]
