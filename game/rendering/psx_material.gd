class_name PsxMaterial
extends RefCounted
## Swaps the plain materials of a scene for the PS1 material (assets/shaders/psx_lit.gdshader):
## vertex snapping, affine texture warp, nearest filtering. Materials that need something the
## shader does not do (see, glow, both-sided, tri-planar) stay as they are. Also holds the strength
## of the effect for each "PS1 effect" setting (globals_for).

## The "PS1 effect" setting, from none to the full wobble.
enum Effect { OFF, WEAK, DEFAULT, STRONG }

const SHADER: Shader = preload("res://assets/shaders/psx_lit.gdshader")

## Meshes longer than this (in metres) keep their vertices still.
const MAX_SNAPPED_SIZE: float = 6.0
## Share of the texture warp left on those large meshes: their triangles are the longest.
const LARGE_AFFINE_SCALE: float = 0.5
## The vertex snap grid in screen cells: half the 640x360 picture, two pixels a cell.
const SNAP_GRID: Vector2 = Vector2(320.0, 180.0)

## Global shader parameters per Effect. Snap and warp fade in between the two distances (metres),
## so nothing within arm's reach moves; the warp is capped to psx_affine_pixels of the 640x360
## picture, and a snapped vertex moves at most psx_jitter_strength pixels.
const PRESETS: Array[Dictionary] = [
	{
		&"psx_jitter_strength": 0.0, &"psx_snap_fade": Vector2(1000.0, 1001.0),
		&"psx_affine_strength": 0.0, &"psx_affine_pixels": 0.0, &"psx_affine_fade": Vector2(1000.0, 1001.0),
	},
	{
		&"psx_jitter_strength": 0.35, &"psx_snap_fade": Vector2(4.0, 12.0),
		&"psx_affine_strength": 1.0, &"psx_affine_pixels": 0.5, &"psx_affine_fade": Vector2(3.0, 8.0),
	},
	{
		&"psx_jitter_strength": 0.6, &"psx_snap_fade": Vector2(2.5, 8.0),
		&"psx_affine_strength": 1.0, &"psx_affine_pixels": 1.0, &"psx_affine_fade": Vector2(2.0, 6.0),
	},
	{
		&"psx_jitter_strength": 1.0, &"psx_snap_fade": Vector2(1.0, 4.0),
		&"psx_affine_strength": 1.0, &"psx_affine_pixels": 3.0, &"psx_affine_fade": Vector2(1.2, 4.0),
	},
]

## What the smooth picture changes in them: it is made of several frames, each looked at from a hair's breadth aside, and
## snapped vertices would jump from cell to cell in every one of them.
const UNSNAPPED: Dictionary[StringName, Variant] = {&"psx_jitter_strength": 0.0, &"psx_snap_grid": Vector2.ZERO}

const DRAIN: String = """	float light = dot(colour, vec3(0.35, 0.5, 0.15));
	float skin = smoothstep(0.02, 0.1, colour.r - colour.b) * smoothstep(-0.02, 0.02, colour.g - colour.b * 0.92);
	// Very blue, because the light it is seen by is a lantern's.
	colour = mix(colour, vec3(0.05, 0.11, 0.8) * (light * 0.6 + 0.09), drained * skin * 0.92);
"""
static var _cache: Dictionary[String, ShaderMaterial] = {}
static var _two_sided_shader: Shader
static var _drained_shader: Shader


## The global shader parameters of one "PS1 effect" setting (an Effect value; out of range = default).
static func globals_for(effect: int) -> Dictionary[StringName, Variant]:
	var values: Dictionary[StringName, Variant] = {}
	values.assign(PRESETS[effect if effect >= Effect.OFF and effect <= Effect.STRONG else Effect.DEFAULT])
	values[&"psx_snap_grid"] = SNAP_GRID if effect != Effect.OFF else Vector2.ZERO
	return values


## A model from the game's own art, ready to add: PS1 materials, standing on its origin.
static func spawn(scene: PackedScene, model_scale: float = 1.0) -> Node3D:
	var model: Node3D = scene.instantiate() as Node3D
	model.scale = Vector3.ONE * model_scale
	apply_to(model)
	return model


## Every mesh under this node gets PS1 materials, without touching the shared resources.
static func apply_to(root: Node) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var over: StandardMaterial3D = mesh.material_override as StandardMaterial3D
		var snaps: bool = mesh.get_aabb().get_longest_axis_size() <= MAX_SNAPPED_SIZE
		if over != null:
			var converted: ShaderMaterial = convert_material(over, snaps)
			if converted != null:
				mesh.material_override = converted
			continue
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var swapped: ShaderMaterial = convert_material(source, snaps)
			if swapped != null:
				mesh.set_surface_override_material(surface, swapped)


## The PS1 version of a material, or null if it cannot stand in for it.
static func convert_material(source: StandardMaterial3D, snaps: bool = true) -> ShaderMaterial:
	if not is_convertible(source):
		return null
	var key: String = "%d_%s" % [source.get_instance_id(), snaps]
	if _cache.has(key) and is_instance_valid(_cache[key]):
		return _cache[key]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"albedo", source.albedo_color)
	material.set_shader_parameter(&"snap_vertices", snaps)
	material.set_shader_parameter(&"affine_scale", 1.0 if snaps else LARGE_AFFINE_SCALE)
	material.set_shader_parameter(&"roughness", source.roughness)
	material.set_shader_parameter(&"uv_scale", Vector2(source.uv1_scale.x, source.uv1_scale.y))
	material.set_shader_parameter(&"use_vertex_color", source.vertex_color_use_as_albedo)
	if source.albedo_texture != null:
		material.set_shader_parameter(&"albedo_tex", source.albedo_texture)
		material.set_shader_parameter(&"use_texture", true)
	_cache[key] = material
	return material


## The same material seen from both sides: for thin sheets (a bonnet, a mudguard) that have no inner faces of their own.
static func two_sided(material: ShaderMaterial) -> ShaderMaterial:
	if _two_sided_shader == null:
		_two_sided_shader = Shader.new()
		_two_sided_shader.code = SHADER.code.replace("render_mode ", "render_mode cull_disabled, ")
	var key: String = "two_%d" % material.get_instance_id()
	if not _cache.has(key) or not is_instance_valid(_cache[key]):
		_cache[key] = material.duplicate() as ShaderMaterial
		_cache[key].shader = _two_sided_shader
	return _cache[key]


## The skin of a mesh can lose its blood: gives the mesh materials of its own with a parameter `drained` (0 as it was,
## 1 dark blue). Only warm colours change, so hair and the white of the eyes stay. Returns the new materials.
static func drain_skin(mesh: MeshInstance3D) -> Array[ShaderMaterial]:
	if _drained_shader == null:
		_drained_shader = Shader.new()
		_drained_shader.code = SHADER.code.replace("varying vec2 uv_affine;", "uniform float drained : hint_range(0.0, 1.0) = 0.0;\nvarying vec2 uv_affine;") \
			.replace("	ALBEDO = colour;", DRAIN + "	ALBEDO = colour;")
	var own: Array[ShaderMaterial] = []
	for surface: int in mesh.mesh.get_surface_count():
		var source: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
		if source == null or source.shader != SHADER:
			continue
		var material: ShaderMaterial = source.duplicate() as ShaderMaterial
		material.shader = _drained_shader
		mesh.set_surface_override_material(surface, material)
		own.append(material)
	return own


static func is_convertible(source: StandardMaterial3D) -> bool:
	return (
		source.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		and source.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL
		and source.cull_mode == BaseMaterial3D.CULL_BACK
		and not source.emission_enabled
		and not source.uv1_triplanar
		and not source.normal_enabled
	)
