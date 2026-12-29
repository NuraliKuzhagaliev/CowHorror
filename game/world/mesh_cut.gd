class_name MeshCut
extends RefCounted
## Cuts a thing out of the map's mesh, so that it can move by itself: the artist drew whole rooms as one mesh. The triangles
## that lie wholly inside a box become a mesh of their own; the rest stays, its collision too.

## `box` and `space` go together: the box is given in that node's own space. The piece stands under the parent of `from`,
## exactly where it was drawn; null when nothing lies there.
static func take(from: MeshInstance3D, space: Node3D, box: AABB, piece_name: String) -> MeshInstance3D:
	var to_space: Transform3D = space.global_transform.affine_inverse() * from.global_transform
	var rest: ArrayMesh = ArrayMesh.new()
	var piece: ArrayMesh = ArrayMesh.new()
	for surface: int in from.mesh.get_surface_count():
		var arrays: Array = from.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept: PackedInt32Array = PackedInt32Array()
		var taken: PackedInt32Array = PackedInt32Array()
		for first: int in range(0, order.size(), 3):
			var is_in: bool = true
			for corner: int in 3:
				is_in = is_in and box.has_point(to_space * points[order[first + corner]])
			for corner: int in 3:
				(taken if is_in else kept).append(order[first + corner])
		var material: Material = from.get_active_material(surface)
		for part: Array in [[kept, rest], [taken, piece]]:
			var indices: PackedInt32Array = part[0]
			var mesh: ArrayMesh = part[1]
			if indices.is_empty():
				continue
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _only(arrays, indices))
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	if piece.get_surface_count() == 0:
		push_error("MeshCut: nothing of '%s' lies at %.2v" % [from.name, box.position])
		return null
	from.mesh = rest
	for surface: int in from.get_surface_override_material_count():
		from.set_surface_override_material(surface, null)
	for shape: Node in from.find_children("*", "CollisionShape3D", true, false):
		if (shape as CollisionShape3D).shape is ConcavePolygonShape3D:
			(shape as CollisionShape3D).shape = rest.create_trimesh_shape()
	var made: MeshInstance3D = MeshInstance3D.new()
	made.name = piece_name
	made.mesh = piece
	from.get_parent().add_child(made)
	made.global_transform = from.global_transform
	return made


## The vertices these triangles use, and nothing else: a cut-out thing must have a box of its own size.
static func _only(arrays: Array, indices: PackedInt32Array) -> Array:
	var places: Dictionary[int, int] = {}
	var order: PackedInt32Array = PackedInt32Array()
	for index: int in indices:
		if not places.has(index):
			places[index] = places.size()
		order.append(places[index])
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
	var colours: Variant = arrays[Mesh.ARRAY_COLOR]
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var own_points: PackedVector3Array = PackedVector3Array()
	var own_normals: PackedVector3Array = PackedVector3Array()
	var own_uvs: PackedVector2Array = PackedVector2Array()
	var own_colours: PackedColorArray = PackedColorArray()
	for index: int in places:
		own_points.append(points[index])
		own_normals.append(normals[index])
		if uvs != null:
			own_uvs.append((uvs as PackedVector2Array)[index])
		if colours != null:
			own_colours.append((colours as PackedColorArray)[index])
	out[Mesh.ARRAY_VERTEX] = own_points
	out[Mesh.ARRAY_NORMAL] = own_normals
	if uvs != null:
		out[Mesh.ARRAY_TEX_UV] = own_uvs
	if colours != null:
		out[Mesh.ARRAY_COLOR] = own_colours
	out[Mesh.ARRAY_INDEX] = order
	return out


## The middle of a mesh in the world.
static func middle(mesh: MeshInstance3D) -> Vector3:
	return mesh.global_transform * mesh.mesh.get_aabb().get_center()


## The two halves of a mesh on either side of a plane across Z of the space that `to_space` leads into: below `at_z`, and
## above it. Every triangle on the plane is cut along it. The mesh itself stays as it is.
static func halves(from: MeshInstance3D, to_space: Transform3D, at_z: float) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = [ArrayMesh.new(), ArrayMesh.new()]
	for surface: int in from.mesh.get_surface_count():
		var arrays: Array = from.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
		var colours: Variant = arrays[Mesh.ARRAY_COLOR]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var tools: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
		var used: Array[bool] = [false, false]
		for tool: SurfaceTool in tools:
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for first: int in range(0, order.size(), 3):
			var offs: Array[float] = []
			for corner: int in 3:
				offs.append((to_space * points[order[first + corner]]).z - at_z)
			for side: int in 2:
				var ring: Array[Vector3] = _side_of(offs, side)
				for corner: int in range(1, ring.size() - 1):
					used[side] = true
					for weight: Vector3 in [ring[0], ring[corner], ring[corner + 1]] as Array[Vector3]:
						var a: int = order[first]
						var b: int = order[first + 1]
						var c: int = order[first + 2]
						tools[side].set_normal((normals[a] * weight.x + normals[b] * weight.y + normals[c] * weight.z).normalized())
						if uvs != null:
							tools[side].set_uv((uvs as PackedVector2Array)[a] * weight.x + (uvs as PackedVector2Array)[b] * weight.y + (uvs as PackedVector2Array)[c] * weight.z)
						if colours != null:
							tools[side].set_color((colours as PackedColorArray)[a] * weight.x + (colours as PackedColorArray)[b] * weight.y + (colours as PackedColorArray)[c] * weight.z)
						tools[side].add_vertex(points[a] * weight.x + points[b] * weight.y + points[c] * weight.z)
		for side: int in 2:
			if used[side]:
				tools[side].index()
				tools[side].commit(out[side])
				out[side].surface_set_material(out[side].get_surface_count() - 1, from.get_active_material(surface))
	return out


## The part of a triangle on one side of a plane (0 below it, 1 above), as weights of its corners, in their order; `offs`
## is how far each corner is off the plane.
static func _side_of(offs: Array[float], side: int) -> Array[Vector3]:
	var corners: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var ring: Array[Vector3] = []
	for index: int in 3:
		var next: int = (index + 1) % 3
		if (offs[index] >= 0.0) == (side == 1):
			ring.append(corners[index])
		if (offs[index] >= 0.0) != (offs[next] >= 0.0):
			ring.append(corners[index].lerp(corners[next], offs[index] / (offs[index] - offs[next])))
	return ring
