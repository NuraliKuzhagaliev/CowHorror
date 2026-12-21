class_name OwnBodyLook
extends RefCounted
## The viewer's own body is drawn with a copy of the PS1 world shader that can leave out a ball of it (the neck the
## first-person camera sits in) while its shadow stays whole. Only the own body's few materials use the copy: a
## `discard` in the shader every level mesh uses would cost early depth testing everywhere.
##
## The copy is made from assets/shaders/psx_lit.gdshader at run time, so it never drifts from the world's look.

const BASE: Shader = preload("res://assets/shaders/psx_lit.gdshader")
## Where the additions go in the base shader's code; each must appear exactly once.
const AFTER_VARYINGS: String = "varying float clip_w;"
const AFTER_POSITION: String = "POSITION = placed;"
const AFTER_ROUGHNESS: String = "ROUGHNESS = roughness;"
const DECLARE: String = "\n// Own body: fragments inside this world sphere (xyz centre, w radius; 0 = none) are not drawn.\ninstance uniform vec4 psx_hide_sphere = vec4(0.0);\nvarying vec3 own_world;\nvarying float own_hides;"
const IN_VERTEX: String = "\n\town_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n\town_hides = IN_SHADOW_PASS ? 0.0 : 1.0;"
## A camera that also sees layer 21 (`WHOLE_BODY_LAYER`: a story camcorder filming the viewer) sees the whole body.
const WHOLE_BODY_LAYER: int = 1 << 20
const IN_FRAGMENT: String = "\n\tif (own_hides > 0.5 && psx_hide_sphere.w > 0.0 && (CAMERA_VISIBLE_LAYERS & 1048576u) == 0u && distance(own_world, psx_hide_sphere.xyz) < psx_hide_sphere.w) {\n\t\tdiscard;\n\t}"

static var _variant: Shader


## The base shader's code with the hiding ball added, or "" if the base changed so the additions no longer fit.
static func variant_code(base: String) -> String:
	for anchor: String in [AFTER_VARYINGS, AFTER_POSITION, AFTER_ROUGHNESS]:
		if base.count(anchor) != 1:
			return ""
	return (
		base.replace(AFTER_VARYINGS, AFTER_VARYINGS + DECLARE)
		.replace(AFTER_POSITION, AFTER_POSITION + IN_VERTEX)
		.replace(AFTER_ROUGHNESS, AFTER_ROUGHNESS + IN_FRAGMENT)
	)


## The own-body shader, made once; null if the base no longer takes the additions (then nothing is hidden).
static func variant() -> Shader:
	if _variant == null:
		var code: String = variant_code(BASE.code)
		if code.is_empty():
			push_warning("OwnBodyLook: psx_lit.gdshader changed, the own neck is not hidden")
			return null
		_variant = Shader.new()
		_variant.code = code
	return _variant


## Gives one own-body mesh the hiding shader: a copy of each of its PS1 materials (others are left alone).
static func apply(mesh: MeshInstance3D) -> void:
	var shader: Shader = variant()
	if shader == null or mesh.mesh == null:
		return
	for surface: int in mesh.mesh.get_surface_count():
		var material: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
		if material == null or material.shader != BASE:
			continue
		var own: ShaderMaterial = material.duplicate() as ShaderMaterial
		own.shader = shader
		mesh.set_surface_override_material(surface, own)


## Parts of these meshes inside a world sphere are not drawn (their shadow is). A radius of 0 hides nothing.
static func hide_sphere(meshes: Array[GeometryInstance3D], centre: Vector3, radius: float) -> void:
	var sphere: Vector4 = Vector4(centre.x, centre.y, centre.z, radius)
	for mesh: GeometryInstance3D in meshes:
		mesh.set_instance_shader_parameter(&"psx_hide_sphere", sphere)
