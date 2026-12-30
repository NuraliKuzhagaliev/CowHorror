class_name EarTag
extends SkeletonModifier3D
## The cow tag the farmer wires to the left wrist of whomever he locks up: yellow after the first time, red after the
## second. Red tags are for slaughter. The number is the one on the farmer's board (`HerdBoard`). It stays on the arm,
## swings when one runs and is seen by everybody. Whoever wakes with a tag that is new or has changed its colour lifts the
## wrist before their eyes and looks at it. Every peer makes it from what `FarmCages` tells (whose it is, which colour).
##
## It runs last of all that move the arms, so it hangs from the wrist as it is drawn.

enum Colour { NONE, YELLOW, RED }

const PLASTIC: Dictionary[Colour, Color] = {Colour.YELLOW: Color(0.8, 0.62, 0.08), Colour.RED: Color(0.62, 0.05, 0.04)}
const INK: Color = Color(0.07, 0.06, 0.06)
const NUMBERS: Array[String] = ["0408", "0409", "0410", "0411"]
## The plate (metres; a little bigger than life, to be seen on this screen) and the wire it hangs by.
const PLATE: Vector3 = Vector3(0.07, 0.085, 0.005)
const WIRE: float = 0.03
const WIRE_COLOUR: Color = Color(0.09, 0.085, 0.08)
## On the forearm: this share of the way from the elbow to the wrist, and how thick the sleeve is there.
const ALONG: float = 0.93
const SLEEVE: float = 0.045
## It swings like a small pendulum: the pull back, the rub of the wire, how much of the arm's jerks it takes, how far.
const PULL: float = 130.0
const RUB: float = 5.0
const TAKES: float = 0.55
const FAR: float = 1.1
## Swung past this it ticks against the wire (own ears only), no oftener than so.
const TICKS_AT: float = 0.5
const TICK_EVERY: float = 0.16
const TICK_DB: float = -17.0
## Woken with a new tag: the arm comes up when the eyes are open and the body is nearly up, stays, and sinks.
const LOOK_AFTER: float = 1.35
const LOOK_SECONDS: float = 2.6
const LIFT_SECONDS: float = 0.55
## The wrist before the eyes (the view's own space), where the elbow goes, and how the hand is turned.
const BEFORE_EYES: Vector3 = Vector3(-0.05, 0.02, -0.37)
const ELBOW: Vector3 = Vector3(-0.75, -0.75, -0.1)

var colour: Colour = Colour.NONE
## `func() -> bool`: there is something before their eyes that goes first (`KeyShown`); the wrist waits. Invalid: never.
var waits: Callable = Callable()

var _player: Player
var _rig: RigMeasure
var _plate: MeshInstance3D
var _wire: MeshInstance3D
var _ring: MeshInstance3D
var _label: Label3D
var _hang: Vector2 = Vector2.ZERO
var _hang_speed: Vector2 = Vector2.ZERO
var _was_at: Vector3 = Vector3.INF
var _was_moving: Vector3 = Vector3.ZERO
var _tick_in: float = 0.0
## Seconds since the eyes opened with a tag not looked at yet; -1 when there is nothing to look at.
var _looking: float = -1.0
var _is_new: bool = false
var _slept: bool = false
var _lift: float = 0.0


## On this player's arm. Null while they have no body to hang it on.
static func on(player: Player, shown: Colour) -> EarTag:
	var skeletons: Array[Node] = player.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton: Skeleton3D = skeletons[0] as Skeleton3D
	var rig: RigMeasure = RigMeasure.from_skeleton(skeleton)
	if not rig.valid or not rig.has_hands():
		return null
	var tag: EarTag = EarTag.new()
	tag.name = "EarTag"
	tag._player = player
	tag._rig = rig
	skeleton.add_child(tag)
	tag.show_colour(shown)
	return tag


static func number_of(character: int) -> String:
	return NUMBERS[clampi(character, 0, NUMBERS.size() - 1)]


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_plate = _part(PLATE, PLASTIC[Colour.YELLOW])
	_plate.name = "Plate"
	# Its upper corners are cut, as on a cow's ear.
	var neck: MeshInstance3D = FarmThings.box(_plate, Vector3(PLATE.x * 0.55, 0.022, PLATE.z), Vector3(0.0, PLATE.y * 0.5 + 0.01, 0.0), PLASTIC[Colour.YELLOW])
	neck.name = "Neck"
	FarmThings.box(_plate, Vector3(0.012, 0.012, PLATE.z * 1.3), Vector3(0.0, PLATE.y * 0.5 + 0.008, 0.0), INK)
	_wire = _part(Vector3(0.005, WIRE, 0.005), WIRE_COLOUR)
	var round: TorusMesh = TorusMesh.new()
	round.inner_radius = SLEEVE - 0.004
	round.outer_radius = SLEEVE + 0.003
	round.rings = 8
	round.ring_segments = 4
	_ring = MeshInstance3D.new()
	_ring.mesh = round
	_ring.material_override = FarmThings.paint(WIRE_COLOUR, 0.9)
	_top(_ring)


func _part(size: Vector3, paint: Color) -> MeshInstance3D:
	var made: MeshInstance3D = FarmThings.box(self, size, Vector3.ZERO, paint)
	remove_child(made)
	_top(made)
	return made


## In the world by itself: it is put on the wrist every frame, where the wrist is drawn.
func _top(part: MeshInstance3D) -> void:
	part.top_level = true
	part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)


func show_colour(shown: Colour) -> void:
	if shown == colour:
		return
	# Going back from red (a checkpoint) is nothing to wake up to.
	_is_new = shown > colour
	colour = shown
	for part: Node in [_plate, _plate.get_node(^"Neck")]:
		(part as MeshInstance3D).material_override = FarmThings.paint(PLASTIC[colour], 0.55)
	if _label == null:
		var number: String = number_of(_player.character)
		_label = FarmThings.written(_plate, number, Vector3(0.0, -0.006, PLATE.z * 0.5 + 0.0012), Vector2(PLATE.x, PLATE.y * 0.62), INK)
		var back: Label3D = FarmThings.written(_plate, number, Vector3(0.0, -0.006, -PLATE.z * 0.5 - 0.0012), Vector2(PLATE.x, PLATE.y * 0.62), INK)
		back.rotation.y = PI


## Whether the wrist is before the eyes now (0 to 1).
func lifted() -> float:
	return _lift


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or not is_instance_valid(_player):
		return
	_wake_up(delta)
	if _lift > 0.0:
		_raise(skeleton)
	_follow(skeleton, delta)


## The arm goes up once after they wake, when the tag is new.
func _wake_up(delta: float) -> void:
	if _player.is_asleep or _player.carrier != null or _player.is_dead:
		_slept = _slept or _player.is_asleep
		_looking = -1.0
	elif _slept:
		_slept = false
		if _is_new:
			_is_new = false
			_looking = 0.0
	if _looking >= 0.0:
		_looking = minf(_looking + delta, LOOK_AFTER) if _has_to_wait() else _looking + delta
		if _looking > LOOK_AFTER + LOOK_SECONDS:
			_looking = -1.0
	_lift = move_toward(_lift, 1.0 if _looking > LOOK_AFTER else 0.0, delta / LIFT_SECONDS)


## Something else is to be seen first, or the own hands are at work: the arm would be before it.
func _has_to_wait() -> bool:
	if waits.is_valid() and bool(waits.call()):
		return true
	return _looking <= LOOK_AFTER and (_player.get_node(^"%Interactor") as Interactor).is_at_work()


## As one looks at a watch: the forearm across the view, the back of the hand to the eyes, the plate hangs from it.
func _raise(skeleton: Skeleton3D) -> void:
	var side: int = RigMeasure.LEFT
	var to_skeleton: Transform3D = RigMeasure.shown(skeleton).affine_inverse()
	var view: Transform3D = _player.view_transform().orthonormalized()
	var share: float = smoothstep(0.0, 1.0, _lift)
	var wrist: Vector3 = to_skeleton * (view * BEFORE_EYES)
	var pole: Vector3 = to_skeleton.basis * (view.basis * ELBOW)
	InteractionPose.solve_limb(skeleton, _rig.upper_arm[side], _rig.forearm[side], _rig.upper_arm_vec[side], _rig.wrist_vec[side], wrist, pole, share)
	# The palm away from the eyes, the thumb up.
	var wanted: Basis = _rig.hand_basis(side, to_skeleton.basis * -view.basis.z, to_skeleton.basis * (view.basis.y * 0.9 + view.basis.z * 0.2))
	var hand: int = _rig.hand[side]
	var forearm: Basis = skeleton.get_bone_global_pose(_rig.forearm[side]).basis.orthonormalized()
	var turned: Quaternion = (forearm.inverse() * wanted).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(hand, skeleton.get_bone_pose_rotation(hand).slerp(turned, share))
	_rig.ease_wrist(skeleton, side)


## The ring sits on the sleeve, the plate hangs from its lower side and swings.
func _follow(skeleton: Skeleton3D, delta: float) -> void:
	var forearm: Transform3D = RigMeasure.shown(skeleton) * skeleton.get_bone_global_pose(_rig.forearm[RigMeasure.LEFT])
	var along: Vector3 = (forearm.basis * _rig.wrist_vec[RigMeasure.LEFT]).normalized()
	var size: float = forearm.basis.get_scale().y
	var wrist: Vector3 = forearm * (_rig.wrist_vec[RigMeasure.LEFT] * ALONG)
	_swing(wrist, delta)
	var shown: bool = colour != Colour.NONE and _player.visible and not (_player.is_multiplayer_authority() and _is_arm_magnified())
	for part: MeshInstance3D in [_plate, _wire, _ring]:
		part.visible = shown
	if not shown:
		return
	var thick: float = _rig.scale * minf(size, 1.0)
	_ring.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, along)).scaled(Vector3.ONE * thick), wrist)
	# Down, but never into the arm: from the lowest point of the ring.
	var down: Vector3 = (Vector3.DOWN - along * Vector3.DOWN.dot(along) * 0.6).normalized()
	var from: Vector3 = wrist + down * SLEEVE * thick
	var hangs: Vector3 = (Vector3.DOWN + Vector3(_hang.x, 0.0, _hang.y)).normalized()
	# Its face: to the eyes that look at it, else out from the side of the arm.
	var face: Vector3 = _player.global_basis.x * -1.0
	face = face.slerp((_player.view_transform().basis.z).normalized(), clampf(_lift, 0.0, 1.0)) if _lift > 0.01 else face
	face = (face - hangs * face.dot(hangs)).normalized()
	var turned: Basis = Basis((-hangs).cross(face).normalized(), -hangs, face)
	_wire.global_transform = Transform3D(turned, from + hangs * WIRE * 0.5)
	_plate.global_transform = Transform3D(turned, from + hangs * (WIRE + 0.018 + PLATE.y * 0.5))


func _swing(wrist: Vector3, delta: float) -> void:
	_tick_in -= delta
	if delta <= 0.0:
		return
	if not _was_at.is_finite() or _was_at.distance_to(wrist) > 1.0:
		_was_at = wrist
		_was_moving = Vector3.ZERO
		return
	var moving: Vector3 = (wrist - _was_at) / delta
	var jerk: Vector3 = (moving - _was_moving) * TAKES
	_was_at = wrist
	_was_moving = moving
	# In steps no longer than a frame at 60: a slow frame does not throw it over the wrist.
	var step: float = minf(delta, 0.033)
	_hang_speed -= Vector2(jerk.x, jerk.z).limit_length(4.0) / maxf(WIRE + PLATE.y, 0.01) * 0.12
	_hang_speed += (-_hang * PULL - _hang_speed * RUB) * step
	_hang = (_hang + _hang_speed * step).limit_length(FAR)
	if _hang.length() > TICKS_AT and _tick_in <= 0.0 and _player.is_multiplayer_authority() and not _player.is_asleep:
		_tick_in = TICK_EVERY
		WorldSfx.play_at(_player, "tag_tick", wrist, TICK_DB, 1.0, 3.0)


## With the phone up the own left arm is drawn by an angle of view of its own: the plate would float beside it.
func _is_arm_magnified() -> bool:
	for mesh: Node in get_skeleton().get_children():
		var skin: GeometryInstance3D = mesh as GeometryInstance3D
		if skin == null:
			continue
		var angle: Variant = skin.get_instance_shader_parameter(&"held_angle")
		return (angle is float) and float(angle) > 0.0
	return false
