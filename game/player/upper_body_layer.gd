class_name UpperBodyLayer
extends SkeletonModifier3D
## Plays the arms and the chest of a clip over whatever the legs are doing: the flashlight and the phone held up while walking,
## the hand reaching out for a button. A clip of the human rig moves only the chest and one arm (the other arm rests in the
## A-pose), so the bones taken from a clip are the upper-body ones whose keys really differ from the rest pose.
## It runs on every peer from the same state, nothing in it is sent over the network.

## Bone name prefixes of the upper body.
const UPPER: Array[String] = ["spine", "chest", "neck", "shoulder.", "upper_arm.", "forearm.", "hand.", "fingers.", "thumb."]
## A bone moves in a clip when a key turns it more than this from the rest pose (radians) or shifts it this far (metres).
const MOVES_ROTATION: float = 0.04
const MOVES_POSITION: float = 0.01
const BLEND_SECONDS: float = 0.22

class Layer:
	var animation: Animation
	var tracks: Array[Vector3i] = []   # x = track, y = bone, z = 0 rotation / 1 position
	var time: float = 0.0
	var weight: float = 0.0
	var goal: float = 0.0
	var loop: bool = true

var hold: Layer = Layer.new()
var gesture: Layer = Layer.new()
var _cache: Dictionary[Animation, Array] = {}


## The clip held while it is wanted (a looping one): null lets it fade out.
func set_hold(animation: Animation) -> void:
	if animation == hold.animation:
		hold.goal = 1.0 if animation != null else 0.0
		return
	if animation == null:
		hold.goal = 0.0
		return
	# a different clip: fade the old one out first, then start
	if hold.weight > 0.01 and hold.animation != null:
		hold.goal = 0.0
		return
	_start(hold, animation, true)
	hold.goal = 1.0


## A one-shot clip over the body; it fades out by itself at its end.
func play_gesture(animation: Animation) -> void:
	_start(gesture, animation, false)
	gesture.goal = 1.0


func gesture_active() -> bool:
	return gesture.animation != null and gesture.goal > 0.0


func active_bones(animation: Animation) -> Array[String]:
	var skeleton: Skeleton3D = get_skeleton()
	var out: Array[String] = []
	for entry: Vector3i in _tracks_of(animation, skeleton):
		var bone: String = skeleton.get_bone_name(entry.y)
		if not out.has(bone):
			out.append(bone)
	return out


func _start(layer: Layer, animation: Animation, loop: bool) -> void:
	layer.animation = animation
	layer.tracks = _tracks_of(animation, get_skeleton())
	layer.time = 0.0
	layer.loop = loop


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	_step(hold, delta)
	_step(gesture, delta)
	if hold.animation != null and hold.weight <= 0.0 and hold.goal <= 0.0:
		hold.animation = null
	_apply(skeleton, hold)
	_apply(skeleton, gesture)


func _step(layer: Layer, delta: float) -> void:
	if layer.animation == null:
		return
	layer.time += delta
	var length: float = layer.animation.length
	if layer.loop:
		layer.time = fposmod(layer.time, maxf(length, 0.01))
	elif layer.time >= length - BLEND_SECONDS:
		layer.goal = 0.0
	layer.weight = move_toward(layer.weight, layer.goal, delta / BLEND_SECONDS)
	if not layer.loop and layer.time >= length and layer.weight <= 0.0:
		layer.animation = null


func _apply(skeleton: Skeleton3D, layer: Layer) -> void:
	if layer.animation == null or layer.weight <= 0.0:
		return
	var eased: float = smoothstep(0.0, 1.0, layer.weight)
	for entry: Vector3i in layer.tracks:
		if entry.z == 0:
			var rotation: Quaternion = layer.animation.rotation_track_interpolate(entry.x, layer.time)
			skeleton.set_bone_pose_rotation(entry.y, skeleton.get_bone_pose_rotation(entry.y).slerp(rotation, eased))
		else:
			var position: Vector3 = layer.animation.position_track_interpolate(entry.x, layer.time)
			skeleton.set_bone_pose_position(entry.y, skeleton.get_bone_pose_position(entry.y).lerp(position, eased))


func _tracks_of(animation: Animation, skeleton: Skeleton3D) -> Array[Vector3i]:
	if animation == null or skeleton == null:
		return []
	if _cache.has(animation):
		return _cache[animation] as Array[Vector3i]
	var out: Array[Vector3i] = []
	for track: int in animation.get_track_count():
		var type: Animation.TrackType = animation.track_get_type(track)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var bone: int = skeleton.find_bone(String(animation.track_get_path(track).get_concatenated_subnames()))
		if bone < 0 or not _is_upper(skeleton.get_bone_name(bone)):
			continue
		if _moves(animation, track, type, skeleton, bone):
			out.append(Vector3i(track, bone, 0 if type == Animation.TYPE_ROTATION_3D else 1))
	_cache[animation] = out
	return out


func _moves(animation: Animation, track: int, type: Animation.TrackType, skeleton: Skeleton3D, bone: int) -> bool:
	var rest: Transform3D = skeleton.get_bone_rest(bone)
	for key: int in animation.track_get_key_count(track):
		if type == Animation.TYPE_ROTATION_3D:
			var q: Quaternion = animation.track_get_key_value(track, key) as Quaternion
			if rest.basis.get_rotation_quaternion().angle_to(q) > MOVES_ROTATION:
				return true
		else:
			var v: Vector3 = animation.track_get_key_value(track, key) as Vector3
			if v.distance_to(rest.origin) > MOVES_POSITION:
				return true
	return false


func _is_upper(bone_name: String) -> bool:
	for prefix: String in UPPER:
		if bone_name == prefix or bone_name.begins_with(prefix):
			return true
	return false
