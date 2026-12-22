class_name GauntMesh
extends RefCounted
## The farmer after the taking: the same model with the flesh gone. Every vertex is drawn towards the line of the bones
## it hangs on; head, hands and feet stay as big as they were. Made once and kept.

## Bone -> the next joint along it, and how much of the flesh is left round it.
const LIMBS: Dictionary[String, Array] = {
	"hips": ["spine", 0.8], "spine": ["chest", 0.6], "chest": ["neck", 0.74], "neck": ["head", 0.72],
	"shoulder.L": ["upper_arm.L", 0.85], "upper_arm.L": ["forearm.L", 0.62], "forearm.L": ["hand.L", 0.7],
	"shoulder.R": ["upper_arm.R", 0.85], "upper_arm.R": ["forearm.R", 0.62], "forearm.R": ["hand.R", 0.7],
	"thigh.L": ["shin.L", 0.62], "shin.L": ["foot.L", 0.7], "thigh.R": ["shin.R", 0.62], "shin.R": ["foot.R", 0.7],
}

static var _made: Dictionary[Mesh, Mesh] = {}


## The thin mesh for a skinned part of him.
static func of(part: MeshInstance3D, skeleton: Skeleton3D) -> Mesh:
	var full: ArrayMesh = part.mesh as ArrayMesh
	if full == null or part.skin == null:
		return part.mesh
	if not _made.has(full):
		_made[full] = _thin(full, part.skin, skeleton)
	return _made[full]


static func _thin(full: ArrayMesh, skin: Skin, skeleton: Skeleton3D) -> ArrayMesh:
	var joints: Dictionary[String, Vector3] = {}
	var names: PackedStringArray = PackedStringArray()
	for bind: int in skin.get_bind_count():
		var bone: String = String(skin.get_bind_name(bind))
		if bone == "":
			bone = skeleton.get_bone_name(skin.get_bind_bone(bind))
		names.append(bone)
		joints[bone] = skin.get_bind_pose(bind).affine_inverse().origin
	var thin: ArrayMesh = ArrayMesh.new()
	for surface: int in full.get_surface_count():
		var arrays: Array = full.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each: int = floori(float(bones.size()) / maxi(points.size(), 1))
		for index: int in points.size():
			var moved: Vector3 = Vector3.ZERO
			var sum: float = 0.0
			for slot: int in range(index * each, (index + 1) * each):
				if weights[slot] > 0.0:
					moved += drawn_in(points[index], names[bones[slot]], joints) * weights[slot]
					sum += weights[slot]
			if sum > 0.0:
				points[index] = moved / sum
		arrays[Mesh.ARRAY_VERTEX] = points
		var flags: int = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if each == 8 else 0
		thin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		thin.surface_set_material(surface, full.surface_get_material(surface))
	return thin


## A point drawn towards the line of one bone.
static func drawn_in(point: Vector3, bone: String, joints: Dictionary[String, Vector3]) -> Vector3:
	if not LIMBS.has(bone) or not joints.has(str(LIMBS[bone][0])):
		return point
	var from: Vector3 = joints[bone]
	var along: Vector3 = (joints[str(LIMBS[bone][0])] - from).normalized()
	var on_line: Vector3 = from + along * (point - from).dot(along)
	return on_line.lerp(point, float(LIMBS[bone][1]))
