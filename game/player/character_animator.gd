class_name CharacterAnimator
extends Node
## Drives a character model from its body: animation, body turning and head look.

## Slower than this counts as standing still.
const MOVING_SPEED: float = 0.4
## Faster than this is a run: between Player.walk_speed and Player.sprint_speed.
const RUN_SPEED: float = 4.4
## Rising or falling faster than this counts as being in the air.
const AIR_SPEED: float = 1.6
const BLEND_SECONDS: float = 0.15
## The speed each moving animation was drawn for, in metres per second.
const DRAWN_SPEED: Dictionary[StringName, float] = {&"walk": 3.74, &"run": 5.2, &"crouch_walk": 1.4}
const LOOPED: Array[StringName] = [&"idle", &"walk", &"run", &"crouch_idle", &"crouch_walk", &"sit", &"carry"]
## Visual layer of the viewer's own body, so their flashlight can ignore its shadow.
const OWN_BODY_LAYER: int = 1 << 1
## The viewer's own body sits behind the camera, so that looking down shows the legs.
const OWN_STANDING_OFFSET: Vector3 = Vector3(0.0, 0.0, 0.2)
## A crouched body leans forward and is taller than the crouched camera.
const OWN_CROUCHED_OFFSET: Vector3 = Vector3(0.0, -0.18, 0.40)
const OFFSET_SPEED: float = 2.0
const HAND_BONE: StringName = &"forearm.r"
## The hand, seen from the forearm bone (which starts at the elbow and points up).
const HAND_IN_BONE: Vector3 = Vector3(0.03, -0.33, 0.06)
## Looking down moves it further back still, or the chest would hide the legs.
const LOOK_DOWN_EXTRA: float = 0.14
const LOOK_DOWN_FULL: float = deg_to_rad(65.0)

var _player: AnimationPlayer
var _model: Node3D
var _head_look: HeadLook
var _turn: BodyTurn = BodyTurn.new()
var _is_own: bool = false
## Where the right hand holds things, on the model's arm (null for the owner's own model).
var hand_point: Node3D
## Set by the owner of the body before each update: in a vehicle seat, or hugging a heavy thing.
var seated: bool = false
var carrying: bool = false
## The vehicle and seat this body rides; the interaction layer puts hands on the bars and feet on the pedals.
var ride: Vehicle
var ride_seat: int = 0
## A small item in the right hand, and the flashlight burning in it.
var holding: bool = false
var light_on: bool = false
## Cowering in a hiding place (known on the owner's and the host's copy of the body).
var hiding: bool = false
## Seconds left of a one-shot gesture (a throw, a press); the movement animation waits for it.
var _gesture_left: float = 0.0
var _driver: InteractionDriver = InteractionDriver.new()
var _context: InteractionContext = InteractionContext.new()
## Where the model stands inside its Body node, before the mount slide.
var _offset_now: Vector3 = Vector3.ZERO


## The animation for a body with this velocity.
static func pick(velocity: Vector3, crouched: bool, in_seat: bool = false, hugging: bool = false) -> StringName:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if in_seat:
		return &"sit"
	if hugging and not crouched and speed <= MOVING_SPEED and absf(velocity.y) <= AIR_SPEED:
		return &"carry"
	if crouched:
		return &"crouch_walk" if speed > MOVING_SPEED else &"crouch_idle"
	if absf(velocity.y) > AIR_SPEED:
		return &"jump"
	if speed > RUN_SPEED:
		return &"run"
	return &"walk" if speed > MOVING_SPEED else &"idle"


## Takes over a character model. An own model is the one its viewer plays.
func setup(model: Node3D, is_own: bool) -> void:
	_model = model
	_is_own = is_own
	var found: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or skeletons.is_empty():
		push_error("The character model has no animations or no skeleton.")
		return
	_player = found[0] as AnimationPlayer
	for animation_name: StringName in LOOPED:
		_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	_player.play(&"idle")
	_driver.setup(skeletons[0] as Skeleton3D)
	if is_own:
		_hide_own_head()
		return
	_head_look = HeadLook.new()
	skeletons[0].add_child(_head_look)
	_attach_hand(skeletons[0] as Skeleton3D)


## Call once per physics frame. Yaw and pitch are where the owner looks.
func update(
	velocity: Vector3, crouched: bool, look_yaw: float, look_pitch: float, delta: float
) -> void:
	if _player == null:
		return
	_gesture_left = maxf(_gesture_left - delta, 0.0)
	if _gesture_left <= 0.0:
		_animate(velocity, crouched)
	_update_interaction(velocity, crouched, look_yaw, look_pitch, delta)
	var moving: bool = Vector2(velocity.x, velocity.z).length() > MOVING_SPEED
	var body_offset: float = 0.0
	var twist: float = 0.0
	if _driver.is_riding() and InteractionDriver.is_alive(ride):
		# A rider faces where the vehicle goes; only the head follows the look.
		_turn.reset(ride.global_rotation.y)
		body_offset = angle_difference(look_yaw, _turn.yaw)
		twist = clampf(-body_offset, -BodyTurn.MAX_TWIST, BodyTurn.MAX_TWIST)
	else:
		twist = _turn.step(look_yaw, moving, delta)
		body_offset = -twist
	_model.rotation.y = body_offset
	if _head_look != null:
		_head_look.twist = twist
		_head_look.pitch = look_pitch + _driver.head_pitch_comp()
	if _is_own:
		var offset: Vector3 = OWN_CROUCHED_OFFSET if crouched else OWN_STANDING_OFFSET
		if not crouched:
			offset.z += LOOK_DOWN_EXTRA * clampf(-look_pitch / LOOK_DOWN_FULL, 0.0, 1.0)
		if _driver.is_riding():
			offset = Vector3.ZERO
		_offset_now = _offset_now.move_toward(offset, OFFSET_SPEED * delta)
	var parent: Node3D = _model.get_parent() as Node3D
	var slide: Vector3 = parent.global_basis.inverse() * _driver.slide() if parent != null and _driver.is_riding() else Vector3.ZERO
	_model.position = _offset_now + slide


## Puts the synthetic bike crank at an angle (tests and the capture stage).
func set_crank_phase(phase: float) -> void:
	_driver.crank.phase = phase


## How far the body is in a ride pose, 0 to 1.
func ride_weight() -> float:
	return _driver.ride_weight


## How far the owner's camera follows the rider's head instead of a standing person's eye height.
func eye_weight() -> float:
	return _driver.eye_weight()


## Where the eyes sit in the world while riding (the view of the owner's own camera).
func ride_eye() -> Vector3:
	return _driver.eye_world()


## The mount or dismount slide, for the owner's camera to follow.
func ride_slide() -> Vector3:
	return _driver.slide() if _driver.is_riding() else Vector3.ZERO


func _update_interaction(velocity: Vector3, crouched: bool, look_yaw: float, look_pitch: float, delta: float) -> void:
	var anchor: Node3D = get_parent() as Node3D
	_context.vehicle = ride if InteractionDriver.is_alive(ride) else null
	_context.seat = ride_seat
	_context.body_world = anchor.global_position if anchor != null else Vector3.ZERO
	_context.look_yaw = look_yaw
	_context.look_pitch = look_pitch
	_context.velocity = velocity
	_context.crouched = crouched
	_context.carrying = carrying
	_context.holding = holding
	_context.light_on = light_on
	_context.hiding = hiding
	_driver.update(_context, delta)


## A one-shot animation on top of walking: &"throw", &"interact" or &"climb". `point` is what the hand
## reaches for or the ledge climbed to (Vector3.INF: not known). Ignored in a seat; a clip the model has
## no baked animation for only moves the arms.
func gesture(clip: StringName, point: Vector3 = Vector3.INF) -> void:
	if _player == null or seated:
		return
	var anchor: Node3D = get_parent() as Node3D
	var forward: Vector3 = -anchor.global_basis.z if anchor != null else Vector3.FORWARD
	_driver.start_gesture(clip, point, forward)
	if not _player.has_animation(clip):
		return
	_gesture_left = _player.get_animation(clip).length
	_player.speed_scale = 1.0
	_player.play(clip, 0.05)


## A point at the right hand, which follows the arm through every animation.
func _attach_hand(skeleton: Skeleton3D) -> void:
	if skeleton.find_bone(HAND_BONE) < 0:
		return
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = HAND_BONE
	skeleton.add_child(attachment)
	hand_point = Node3D.new()
	hand_point.position = HAND_IN_BONE
	attachment.add_child(hand_point)


## Faces the body where the player looks, without turning there slowly.
func face(look_yaw: float) -> void:
	_turn.reset(look_yaw)


func _animate(velocity: Vector3, crouched: bool) -> void:
	var wanted: StringName = pick(velocity, crouched, seated, carrying)
	var rate: float = 1.0
	if DRAWN_SPEED.has(wanted):
		rate = Vector2(velocity.x, velocity.z).length() / DRAWN_SPEED[wanted]
	_player.speed_scale = rate
	if _player.assigned_animation != wanted:
		_player.play(wanted, BLEND_SECONDS)


## A spectator's camera sits inside this head: hide it while keeping its shadow.
func show_head(is_shown: bool) -> void:
	for node: Node in _model.find_children("Head", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_shown
			else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		)
		(node as MeshInstance3D).visible = is_shown


## The camera sits inside the head: keep its shadow, never draw it.
func _hide_own_head() -> void:
	_offset_now = OWN_STANDING_OFFSET
	_model.position = OWN_STANDING_OFFSET
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.layers = OWN_BODY_LAYER
		if mesh.name == &"Head":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
