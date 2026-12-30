class_name SlumpedPose
extends CarriedPose
## Somebody who sits as they were put down: the hands on the knees, the back round, the chin on the chest. On top of the idle
## clip, on both rigs.

## How far the back is bent, and how far the head hangs (radians).
var bent: float = 0.34
var hangs: float = 0.75
## The head falls so far to a side, no two alike.
var aside: float = 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	var side_axis: Vector3 = Vector3.UP.cross(_forward).normalized()
	var has_chest: bool = bone(&"chest") >= 0
	_turn(skeleton, &"spine", side_axis, bent * (0.55 if has_chest else 1.0))
	_turn(skeleton, &"chest", side_axis, bent * 0.45)
	_turn(skeleton, &"neck", side_axis, hangs * 0.4)
	_turn(skeleton, &"head", side_axis, hangs * (0.6 if bone(&"neck") >= 0 else 1.0))
	_turn(skeleton, &"head", _forward, aside)
	for tag: String in ["r", "l"]:
		var out: Vector3 = Vector3.RIGHT * signf(skeleton.get_bone_global_rest(bone(StringName("upper_arm." + tag))).origin.x)
		_aim(skeleton, StringName("thigh." + tag), StringName("shin." + tag), (_forward + out * 0.1 + Vector3.DOWN * 0.04).normalized(), 1.0)
		if bone(StringName("foot." + tag)) >= 0:
			_aim(skeleton, StringName("shin." + tag), StringName("foot." + tag), (Vector3.DOWN - _forward * 0.08).normalized(), 1.0)
		else:
			_turn(skeleton, StringName("shin." + tag), side_axis, PI * 0.52)
		_aim(skeleton, StringName("upper_arm." + tag), StringName("forearm." + tag), (Vector3.DOWN + _forward * 0.42 + out * 0.16).normalized(), 1.0)
		_aim(skeleton, StringName("forearm." + tag), StringName("hand." + tag), (Vector3.DOWN * 0.55 + _forward - out * 0.12).normalized(), 1.0)


func setup(skeleton: Skeleton3D, faces_back: bool) -> void:
	super(skeleton, faces_back)
	for index: int in skeleton.get_bone_count():
		var key: String = skeleton.get_bone_name(index).to_lower()
		if key in ["foot.r", "foot.l"]:
			_bones[StringName(key)] = index
