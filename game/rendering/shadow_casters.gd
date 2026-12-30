class_name ShadowCasters
extends RefCounted
## The artist's houses are single models of up to 34 materials. For a shadow only their form counts, yet each material is
## drawn by itself, six times over for a bulb. Here every such model gets a stand-in that only throws shadows, all its solid
## materials in one: the same shadow for a sixth of the work. The stand-in is a child of the model: moved and hidden with it.
## Call it when the materials of the model are the game's own (PsxMaterial.apply_to).

const NODE_NAME: String = "Shadow"
## Models of fewer materials are not worth a stand-in.
const LEAST_SURFACES: int = 4


## Returns how many models got a stand-in: `most` of those that have none yet, so that it can be done over several frames.
static func join(root: Node3D, most: int = 1000, least: int = LEAST_SURFACES) -> int:
	var made: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		if made >= most:
			break
		var source: MeshInstance3D = node as MeshInstance3D
		if not _is_joinable(source, least):
			continue
		var shadow: MeshInstance3D = _stand_in(source)
		if shadow == null:
			continue
		source.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		source.add_child(shadow)
		made += 1
	return made


static func _is_joinable(source: MeshInstance3D, least: int) -> bool:
	return source.name != NODE_NAME and source.mesh is ArrayMesh and source.mesh.get_surface_count() >= least and source.skin == null \
		and source.material_override == null and (source.mesh as ArrayMesh).get_blend_shape_count() == 0 \
		and source.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Null when too little of it can be joined.
static func _stand_in(source: MeshInstance3D) -> MeshInstance3D:
	var solid: PackedInt32Array = []
	var others: PackedInt32Array = []
	for surface: int in source.mesh.get_surface_count():
		var material: Material = source.get_active_material(surface)
		if is_solid(material):
			solid.append(surface)
		elif not is_clear(material):
			others.append(surface)
	if solid.size() < 2:
		return null
	var form: ArrayMesh = _joined(source.mesh as ArrayMesh, solid)
	# Leaves and wire have holes: they are drawn with their own pictures, as before.
	for surface: int in others:
		form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.mesh.surface_get_arrays(surface))
		form.surface_set_material(form.get_surface_count() - 1, source.get_active_material(surface))
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.name = NODE_NAME
	shadow.mesh = form
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.layers = source.layers
	shadow.visibility_range_begin = source.visibility_range_begin
	shadow.visibility_range_end = source.visibility_range_end
	return shadow


## Without holes and without inner faces, like every surface of the PS1 material.
static func is_solid(material: Material) -> bool:
	var shaded: ShaderMaterial = material as ShaderMaterial
	if shaded != null:
		return shaded.shader == PsxMaterial.SHADER
	var plain: BaseMaterial3D = material as BaseMaterial3D
	return plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and plain.cull_mode == BaseMaterial3D.CULL_BACK


## Glass and stains: the engine draws no shadow for them.
static func is_clear(material: Material) -> bool:
	var plain: BaseMaterial3D = material as BaseMaterial3D
	return plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA


static func _joined(mesh: ArrayMesh, surfaces: PackedInt32Array) -> ArrayMesh:
	var points: PackedVector3Array = []
	var corners: PackedInt32Array = []
	for surface: int in surfaces:
		var arrays: Array = mesh.surface_get_arrays(surface)
		var first: int = points.size()
		points.append_array(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		if arrays[Mesh.ARRAY_INDEX] == null:
			for index: int in range(first, points.size()):
				corners.append(index)
			continue
		var own: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var at: int = corners.size()
		corners.resize(at + own.size())
		for index: int in own.size():
			corners[at + index] = own[index] + first
	var joined: Array = []
	joined.resize(Mesh.ARRAY_MAX)
	joined[Mesh.ARRAY_VERTEX] = points
	joined[Mesh.ARRAY_INDEX] = corners
	var form: ArrayMesh = ArrayMesh.new()
	form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, joined)
	return form
