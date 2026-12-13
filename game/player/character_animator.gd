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
## Seconds left of a one-shot gesture (a throw, a press); the movement animation waits for it.
var _gesture_left: float = 0.0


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
	var moving: bool = Vector2(velocity.x, velocity.z).length() > MOVING_SPEED
	var twist: float = _turn.step(look_yaw, moving, delta)
	_model.rotation.y = -twist
	if _head_look != null:
		_head_look.twist = twist
		_head_look.pitch = look_pitch
	if _is_own:
		var offset: Vector3 = OWN_CROUCHED_OFFSET if crouched else OWN_STANDING_OFFSET
		if not crouched:
			offset.z += LOOK_DOWN_EXTRA * clampf(-look_pitch / LOOK_DOWN_FULL, 0.0, 1.0)
		_model.position = _model.position.move_toward(offset, OFFSET_SPEED * delta)


## A one-shot animation on top of walking: &"throw" or &"interact". Ignored in a seat or when the
## model has no such clip.
func gesture(clip: StringName) -> void:
	if _player == null or seated or not _player.has_animation(clip):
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
	_model.position = OWN_STANDING_OFFSET
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.layers = OWN_BODY_LAYER
		if mesh.name == &"Head":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
