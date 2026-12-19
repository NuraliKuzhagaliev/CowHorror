class_name CornTurning
extends RefCounted
## The corn of the steppe is green and thin, that of the farm yellow and thick, and the team walks from the one into the
## other (SeamlessCut). So the last part of the field turns, card by card, into the farm's corn: first single stalks,
## and where the level changes all of it (docs/MAP_EDGES.md). Both are cards of the artist's of the same height.

const FIELD: String = "env_loc03_cornfield"
const FARM_LEAVES: Texture2D = preload("res://assets/farm/models/env_farm_tex_corn_row.png")
## Along the field (world Z): no card is the farm's before the first, every card is from the second on.
const FROM_Z: float = 72.0
const ALL_Z: float = 112.0
## The farm's cards are this wide, its rows this close: each turned card gets a neighbour so far behind it.
const CARD_WIDTH: float = 2.0
const NEXT_ROW: float = 1.05
const ROLL_SEED: int = 31


class Cards:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var indices: PackedInt32Array = []

	## Between its two feet, as wide as the farm's.
	func add(foot: Vector3, other_foot: Vector3, height: float) -> void:
		var middle: Vector3 = (foot + other_foot) * 0.5
		var half: Vector3 = (other_foot - foot).normalized() * CARD_WIDTH * 0.5
		var up: Vector3 = Vector3.UP * height
		var first: int = points.size()
		var normal: Vector3 = half.cross(Vector3.UP).normalized()
		points.append_array([middle - half, middle + half, middle + half + up, middle - half + up])
		normals.append_array([normal, normal, normal, normal])
		uvs.append_array([Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0)])
		indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])


## Call it when the model has its wind materials (WindSway).
static func apply_to(steppe: Node3D) -> MeshInstance3D:
	var field: MeshInstance3D = steppe.find_child(FIELD, true, false) as MeshInstance3D
	if field == null:
		push_error("CornTurning: no '%s' in the model" % FIELD)
		return null
	var arrays: Array = field.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var kept: PackedInt32Array = []
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var turned: Cards = Cards.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = ROLL_SEED
	# A card is two triangles: feet at one end, top at the other, top at one, feet at the other (see the model).
	for at: int in range(0, indices.size(), 6):
		var foot: Vector3 = points[indices[at]]
		if rng.randf() >= smoothstep(FROM_Z, ALL_Z, foot.z):
			kept.append_array(indices.slice(at, at + 6))
			continue
		var other_foot: Vector3 = points[indices[at + 2]]
		var top: Vector3 = points[indices[at + 4]]
		turned.add(foot, other_foot, top.y - foot.y)
		var back: Vector3 = (other_foot - foot).cross(Vector3.UP).normalized() * NEXT_ROW
		turned.add(foot + back, other_foot + back, top.y - foot.y)
	var material: ShaderMaterial = field.get_active_material(0) as ShaderMaterial
	var left: ArrayMesh = ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX] = kept
	left.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	field.mesh = left
	field.set_surface_override_material(0, material)
	return _build(field, turned, material)


static func _build(field: MeshInstance3D, turned: Cards, green: ShaderMaterial) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = turned.points
	arrays[Mesh.ARRAY_NORMAL] = turned.normals
	arrays[Mesh.ARRAY_TEX_UV] = turned.uvs
	arrays[Mesh.ARRAY_INDEX] = turned.indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var corn: MeshInstance3D = MeshInstance3D.new()
	corn.name = "FarmCorn"
	corn.mesh = mesh
	var yellow: ShaderMaterial = green.duplicate() as ShaderMaterial
	yellow.set_shader_parameter(&"albedo_tex", FARM_LEAVES)
	corn.set_surface_override_material(0, yellow)
	corn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(corn)
	for parameter: StringName in [&"base_y", &"height"]:
		corn.set_instance_shader_parameter(parameter, field.get_instance_shader_parameter(parameter))
	return corn
