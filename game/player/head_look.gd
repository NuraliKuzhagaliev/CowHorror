class_name HeadLook
extends SkeletonModifier3D
## Turns the head bone to where its owner looks, on top of the running animation.

## A model's neck bends less than the camera can look.
const PITCH_LIMIT: float = deg_to_rad(50.0)
const HEAD_BONE: StringName = &"head"

## Relative to the body, in radians.
var twist: float = 0.0
var pitch: float = 0.0
## The model sits turned half a turn in its holder, so the sideways axis of its skeleton points the other way.
var flip_pitch: bool = false
## Which way the trunk is turned inside the model (radians): somebody seated with their back to the truck's nose.
var facing: float = 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var bone: int = skeleton.find_bone(HEAD_BONE)
	if bone < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var tilt: Basis = Basis(Vector3.RIGHT.rotated(Vector3.UP, facing), clampf(-pitch if flip_pitch else pitch, -PITCH_LIMIT, PITCH_LIMIT))
	pose.basis = Basis(Vector3.UP, twist) * tilt * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
