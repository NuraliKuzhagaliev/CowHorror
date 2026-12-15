class_name KillPieces
extends RefCounted
## Cuts a limb out of a character's own skinned mesh (docs/KILL_SCENE.md): the triangles whose corners are carried mostly by
## the limb's bones, in the model's rest pose, as a plain mesh with the model's own materials. The torn arm that flies and
## stays is this mesh, so it looks like the victim's sleeve and hand on every rig. Cached per character and side.

## A corner belongs to the limb when the limb's bones carry at least this much of it.
const LIMB_WEIGHT: float = 0.5

## Key "character:side" -> [ArrayMesh, root (the shoulder joint, mesh space), centre (mesh space)].
static var _cache: Dictionary[String, Array] = {}


## The arm of `body`'s character (`side` 0 right, 1 left): [mesh, shoulder, centre], both points in the mesh's space,
## or an empty array when the rig has no such arm.
static func arm_of(body: KillBody, side: int) -> Array:
	var key: String = "%d:%d" % [body.character, side]
	if _cache.has(key):
		return _cache[key]
	var made: Array = _cut_arm(body, side)
	if not made.is_empty():
		_cache[key] = made
	return made


static func _cut_arm(body: KillBody, side: int) -> Array:
	if body.skeleton == null or body.pose == null:
		return []
	var root: int = body.pose.part_bone(KillPose.arm_part(side))
	if root < 0:
		return []
	var limb: Dictionary[int, bool] = {}
	_collect(body.skeleton, root, limb)
	var mesh: ArrayMesh = ArrayMesh.new()
	var all_points: PackedVector3Array = PackedVector3Array()
	var source: MeshInstance3D = null
	for candidate: MeshInstance3D in body.meshes():
		if HumanRig.is_head_mesh(candidate.name):
			continue
		var before: int = mesh.get_surface_count()
		_cut_mesh(candidate, body.skeleton, limb, mesh, all_points)
		if mesh.get_surface_count() > before:
			source = candidate
	if mesh.get_surface_count() == 0 or source == null:
		return []
	# The skeleton's rest space -> the mesh's space (the same in these models, but not assumed).
	var to_mesh: Transform3D = _to_root(source, body).affine_inverse() * _to_root(body.skeleton, body)
	var shoulder: Vector3 = to_mesh * body.skeleton.get_bone_global_rest(root).origin
	var centre: Vector3 = Vector3.ZERO
	for point: Vector3 in all_points:
		centre += point
	centre /= float(all_points.size())
	return [mesh, shoulder, centre]


## A node's transform relative to `root` (works outside the scene tree, where `global_transform` does not).
static func _to_root(node: Node3D, root: Node) -> Transform3D:
	var result: Transform3D = Transform3D.IDENTITY
	var walk: Node = node
	while walk != null and walk != root:
		if walk is Node3D:
			result = (walk as Node3D).transform * result
		walk = walk.get_parent()
	return result


static func _collect(skeleton: Skeleton3D, bone: int, into: Dictionary[int, bool]) -> void:
	into[bone] = true
	for child: int in skeleton.get_bone_children(bone):
		_collect(skeleton, child, into)


## Adds one surface per source surface that has limb triangles.
static func _cut_mesh(source: MeshInstance3D, skeleton: Skeleton3D, limb: Dictionary[int, bool], into: ArrayMesh, points: PackedVector3Array) -> void:
	var binds: PackedInt32Array = _bind_bones(source.skin, skeleton)
	for surface: int in source.mesh.get_surface_count():
		var arrays: Array = source.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		if bones.is_empty() or vertices.is_empty():
			continue
		var per: int = bones.size() / vertices.size()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if indices.is_empty():
			indices.resize(vertices.size())
			for index: int in vertices.size():
				indices[index] = index
		var in_limb: PackedByteArray = PackedByteArray()
		in_limb.resize(vertices.size())
		for vertex: int in vertices.size():
			var share: float = 0.0
			for slot: int in per:
				var bind: int = bones[vertex * per + slot]
				if bind >= 0 and bind < binds.size() and limb.has(binds[bind]):
					share += weights[vertex * per + slot]
			in_limb[vertex] = 1 if share >= LIMB_WEIGHT else 0
		var out_vertices: PackedVector3Array = PackedVector3Array()
		var out_normals: PackedVector3Array = PackedVector3Array()
		var out_uvs: PackedVector2Array = PackedVector2Array()
		for corner: int in range(0, indices.size() - 2, 3):
			var a: int = indices[corner]
			var b: int = indices[corner + 1]
			var c: int = indices[corner + 2]
			if in_limb[a] == 0 or in_limb[b] == 0 or in_limb[c] == 0:
				continue
			for vertex: int in [a, b, c]:
				out_vertices.append(vertices[vertex])
				points.append(vertices[vertex])
				if not normals.is_empty():
					out_normals.append(normals[vertex])
				if not uvs.is_empty():
					out_uvs.append(uvs[vertex])
		if out_vertices.is_empty():
			continue
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = out_vertices
		if not out_normals.is_empty():
			out[Mesh.ARRAY_NORMAL] = out_normals
		if not out_uvs.is_empty():
			out[Mesh.ARRAY_TEX_UV] = out_uvs
		into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		into.surface_set_material(into.get_surface_count() - 1, source.get_active_material(surface))


## Skin bind index -> skeleton bone index (by the bind's bone, or its name).
static func _bind_bones(skin: Skin, skeleton: Skeleton3D) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for bind: int in skin.get_bind_count():
		var bone: int = skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(bind))
		result.append(bone)
	return result
