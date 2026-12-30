class_name KillPieces
extends RefCounted
## Cuts a limb out of a character's own skinned mesh (docs/KILL_SCENE.md): the triangles whose corners are carried mostly by
## the limb's bones, skinned into the arm's bent pose (`KillPose.bent_arm`: the elbow and wrist bent, the upper arm at
## rest), as a plain mesh with the model's own materials. The torn arm that flies and stays is this mesh, so it looks like
## the victim's sleeve and hand on every rig, and like the arm the body held out just before. Cached per character, side and
## set of clothes (HeroLook).
## Points are in the skeleton's space.

## A corner belongs to the limb when the limb's bones carry at least this much of it.
const LIMB_WEIGHT: float = 0.5

## Key "character:side:is dirty" -> [ArrayMesh, shoulder joint, centre, elbow joint, the far end of the hand].
static var _cache: Dictionary[String, Array] = {}


## The arm of `body`'s character (`side` 0 right, 1 left): [mesh, shoulder, centre, elbow, hand end], the points in the
## skeleton's space, or an empty array when the rig has no such arm.
static func arm_of(body: KillBody, side: int) -> Array:
	var key: String = "%d:%d:%s" % [body.character, side, HeroLook.is_dirty]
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
	var bent: Dictionary = body.pose.bent_arm(body.skeleton, side)
	var mesh: ArrayMesh = ArrayMesh.new()
	var all_points: PackedVector3Array = PackedVector3Array()
	for candidate: MeshInstance3D in body.meshes():
		if HumanRig.is_head_mesh(candidate.name):
			continue
		if not _skinned_at_skeleton(candidate, body.skeleton):
			push_warning("KillPieces: %s is not at its skeleton's origin; the torn arm may sit off" % candidate.name)
		_cut_mesh(candidate, body.skeleton, limb, bent, mesh, all_points)
	if mesh.get_surface_count() == 0 or all_points.is_empty():
		return []
	var shoulder: Vector3 = body.skeleton.get_bone_global_rest(root).origin
	var forearm: int = body.pose.bone(StringName("forearm." + ("r" if side == 0 else "l")))
	var elbow: Vector3 = (bent[forearm] as Transform3D).origin if bent.has(forearm) else shoulder
	var centre: Vector3 = Vector3.ZERO
	var hand_end: Vector3 = elbow
	for point: Vector3 in all_points:
		centre += point
		if point.distance_squared_to(elbow) > hand_end.distance_squared_to(elbow) and point.distance_squared_to(shoulder) > elbow.distance_squared_to(shoulder):
			hand_end = point
	centre /= float(all_points.size())
	return [mesh, shoulder, centre, elbow, hand_end]


## The piece is built in the skeleton's space, which is where a skinned mesh draws when it sits at the skeleton (all of
## the player rigs do).
static func _skinned_at_skeleton(mesh: MeshInstance3D, skeleton: Skeleton3D) -> bool:
	var relative: Transform3D = Transform3D.IDENTITY
	var walk: Node = mesh
	while walk != null and walk != skeleton:
		if walk is Node3D:
			relative = (walk as Node3D).transform * relative
		walk = walk.get_parent()
	if walk == null:
		return true
	return relative.is_equal_approx(Transform3D.IDENTITY)


static func _collect(skeleton: Skeleton3D, bone: int, into: Dictionary[int, bool]) -> void:
	into[bone] = true
	for child: int in skeleton.get_bone_children(bone):
		_collect(skeleton, child, into)


## Adds one surface per source surface that has limb triangles.
static func _cut_mesh(source: MeshInstance3D, skeleton: Skeleton3D, limb: Dictionary[int, bool], bent: Dictionary, into: ArrayMesh, points: PackedVector3Array) -> void:
	var binds: PackedInt32Array = _bind_bones(source.skin, skeleton)
	# Each bind's skinning matrix in the bent pose (the bone's pose times its bind), as the renderer would skin it.
	var skinning: Array[Transform3D] = []
	for bind: int in binds.size():
		var bone_index: int = binds[bind]
		var placed: Transform3D = Transform3D.IDENTITY
		if bone_index >= 0:
			placed = (bent[bone_index] as Transform3D) if bent.has(bone_index) else skeleton.get_bone_global_rest(bone_index)
		skinning.append(placed * source.skin.get_bind_pose(bind))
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
				var skinned: Transform3D = _blend(skinning, bones, weights, vertex, per)
				var at: Vector3 = skinned * vertices[vertex]
				out_vertices.append(at)
				points.append(at)
				if not normals.is_empty():
					out_normals.append((skinned.basis * normals[vertex]).normalized())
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


## The weighted sum of a vertex's skinning matrices.
static func _blend(skinning: Array[Transform3D], bones: PackedInt32Array, weights: PackedFloat32Array, vertex: int, per: int) -> Transform3D:
	var basis_sum: Basis = Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	var origin_sum: Vector3 = Vector3.ZERO
	var total: float = 0.0
	for slot: int in per:
		var bind: int = bones[vertex * per + slot]
		var weight: float = weights[vertex * per + slot]
		if weight <= 0.0 or bind < 0 or bind >= skinning.size():
			continue
		var matrix: Transform3D = skinning[bind]
		basis_sum = Basis(basis_sum.x + matrix.basis.x * weight, basis_sum.y + matrix.basis.y * weight, basis_sum.z + matrix.basis.z * weight)
		origin_sum += matrix.origin * weight
		total += weight
	if total <= 0.0:
		return Transform3D.IDENTITY
	return Transform3D(Basis(basis_sum.x / total, basis_sum.y / total, basis_sum.z / total), origin_sum / total)


## Skin bind index -> skeleton bone index (by the bind's bone, or its name).
static func _bind_bones(skin: Skin, skeleton: Skeleton3D) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for bind: int in skin.get_bind_count():
		var bone: int = skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(bind))
		result.append(bone)
	return result
