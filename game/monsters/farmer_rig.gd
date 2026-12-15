class_name FarmerRig
extends Node
## The farmer's body language: plays his three clips (idle, walk, lean) and reports how tall he is in
## the pose playing right now. He walks with a permanent stoop; ahead of a doorway or under a low
## ceiling he plays `farmer_lean`, and his collision box follows the real height of his head through
## that pose, so the hat and shoulders clear a frame a standing 2.2 m man could not pass.
## It runs on every peer: the rule reads only the doors, the ceiling and his own movement, so
## nothing extra travels over the network.

const CLIP_IDLE: StringName = &"farmer_idle"
const CLIP_WALK: StringName = &"farmer_walk"
const CLIP_LEAN: StringName = &"farmer_lean"
const HEAD_BONE: StringName = &"head"
## The walk clip was made for this ground speed (ASSETS.md).
const WALK_CLIP_SPEED: float = 1.23
const MOVING_ABOVE: float = 0.15
const CROSSFADE: float = 0.2
## From the head bone to the top of the straw hat (measured in the idle pose, see tests).
const HAT_ABOVE_HEAD_BONE: float = 0.29
## A door straight ahead within this distance makes him stoop. The lean clip takes 3.7 s and holds its
## deepest stoop from 1.1 s to 2.7 s; at the stooping pace of 0.8 m/s the door is reached at about 2 s.
const DOOR_STOOP_RANGE: float = 1.7
const DOOR_FACING_DOT: float = 0.8
## He stands 2.18 m with the hat; the collision box never exceeds this and never shrinks below the minimum.
const STAND_HEIGHT: float = 2.25
const MIN_HEIGHT: float = 1.4

var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _head: int = -1
var _leaning: bool = false
var _lean_latched: bool = false


## Finds the skeleton and the clips under the model and starts the idle loop.
func setup(model: Node3D) -> void:
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_skeleton = skeletons.front() as Skeleton3D
		_head = _skeleton.find_bone(HEAD_BONE)
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	_player = players.front() as AnimationPlayer
	_player.playback_default_blend_time = CROSSFADE
	for clip: StringName in [CLIP_IDLE, CLIP_WALK]:
		if _player.has_animation(clip):
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if _player.has_animation(CLIP_LEAN):
		_player.get_animation(CLIP_LEAN).loop_mode = Animation.LOOP_NONE
	_player.animation_finished.connect(_on_animation_finished)
	_player.play(CLIP_IDLE)


## Which clip fits: a lean runs to its end once started; otherwise he walks or stands.
static func clip_for(speed: float, leaning: bool) -> StringName:
	if leaning:
		return CLIP_LEAN
	return CLIP_WALK if speed > MOVING_ABOVE else CLIP_IDLE


## Whether a doorway lies straight ahead within stooping range (or he is standing in it). Pure, so every
## peer and the tests agree.
static func door_ahead(origin: Vector3, forward: Vector3, door_points: Array[Vector3]) -> bool:
	var flat_forward: Vector3 = Vector3(forward.x, 0.0, forward.z).normalized()
	for point: Vector3 in door_points:
		var offset: Vector3 = Vector3(point.x - origin.x, 0.0, point.z - origin.z)
		var distance: float = offset.length()
		if distance > DOOR_STOOP_RANGE:
			continue
		if distance < 0.5 or offset.normalized().dot(flat_forward) >= DOOR_FACING_DOT:
			return true
	return false


## `speed` is his ground speed in m/s; `wants_lean` is true while a doorway or a low ceiling is ahead.
func update(speed: float, wants_lean: bool) -> void:
	if _player == null:
		return
	if wants_lean and not _lean_latched:
		_lean_latched = true
		_leaning = _player.has_animation(CLIP_LEAN)
	elif not wants_lean:
		_lean_latched = false
	var clip: StringName = clip_for(speed, _leaning)
	if _player.current_animation != clip or not _player.is_playing():
		_player.play(clip)
	_player.speed_scale = clampf(speed / WALK_CLIP_SPEED, 0.6, 2.0) if clip == CLIP_WALK else 1.0


func is_leaning() -> bool:
	return _leaning


## Height of the top of his hat above `floor_y` in the pose playing now.
func top_height(floor_y: float) -> float:
	if _skeleton == null or _head < 0:
		return STAND_HEIGHT
	var head: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_pose(_head).origin
	return head.y - floor_y + HAT_ABOVE_HEAD_BONE


## The collision height that fits the pose.
func body_height(floor_y: float) -> float:
	return clampf(top_height(floor_y), MIN_HEIGHT, STAND_HEIGHT)


func _on_animation_finished(clip: StringName) -> void:
	if clip == CLIP_LEAN:
		_leaning = false
