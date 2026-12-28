class_name HeldLook
extends RefCounted
## How what the viewer holds is drawn on their own screen (all others see it as anything else in the world):
## - it is never cut by a wall: it is drawn nearer than anything the body cannot walk into, while light and shadow stay
##   where they are (Z_CLIP_SCALE);
## - the phone before the face and the arm with it have an angle of view of their own, so that they can be read while the
##   world behind them does not swell (OwnBodyLook does the arm).
## The shaders are the game's own ones with a few lines more, made at run time, so they never drift from them.

## With the camera's near plane at 3 cm nothing drawn like this is deeper than 0.03 / (1 - 0.9) = 0.3 m: the body's radius.
const NEAR: float = 0.9
const START: String = "void vertex() {"
const DECLARE: String = "// Held by the viewer: its own angle of view (degrees, 0 the camera's) and its share of the depth.\ninstance uniform float held_angle = 0.0;\ninstance uniform float held_near = 1.0;\n"
## A story camcorder that films the viewer (OwnBodyLook.WHOLE_BODY_LAYER) sees everything as it is.
const IN_VERTEX: String = "\n\tif (!IN_SHADOW_PASS && (CAMERA_VISIBLE_LAYERS & 1048576u) == 0u) {\n\t\tif (held_angle > 0.0) {\n\t\t\tfloat held_zoom = 1.0 / (tan(radians(held_angle) * 0.5) * abs(PROJECTION_MATRIX[1][1]));\n\t\t\tPROJECTION_MATRIX[0][0] *= held_zoom;\n\t\t\tPROJECTION_MATRIX[1][1] *= held_zoom;\n\t\t}\n\t\tZ_CLIP_SCALE = held_near;\n\t}"
const DRESSED: StringName = &"held_look"

static var _variants: Dictionary[Shader, Shader] = {}


## The code of a spatial shader with these lines in it.
static func variant_code(code: String) -> String:
	if code.contains(START):
		return code.replace(START, DECLARE + START + IN_VERTEX)
	return code + "\n" + DECLARE + START + IN_VERTEX + "\n}\n"


static func variant(shader: Shader) -> Shader:
	if not _variants.has(shader):
		var made: Shader = Shader.new()
		made.code = variant_code(shader.code)
		_variants[shader] = made
	return _variants[shader]


## Every surface under `node` can be drawn so from now on (once is enough).
static func dress(node: Node3D) -> void:
	for mesh: GeometryInstance3D in _meshes(node):
		if mesh.has_meta(DRESSED):
			continue
		mesh.set_meta(DRESSED, true)
		if mesh.material_override != null:
			mesh.material_override = _dressed(mesh.material_override)
			continue
		var solid: MeshInstance3D = mesh as MeshInstance3D
		if solid == null or solid.mesh == null:
			continue
		for surface: int in solid.mesh.get_surface_count():
			var material: Material = solid.get_active_material(surface)
			if material != null:
				solid.set_surface_override_material(surface, _dressed(material))


## `angle` 0: the camera's own. `near` 1: like anything in the world.
static func show(node: Node3D, angle: float, near: float) -> void:
	for mesh: GeometryInstance3D in _meshes(node):
		if not mesh.has_meta(DRESSED):
			continue
		mesh.set_instance_shader_parameter(&"held_angle", angle)
		mesh.set_instance_shader_parameter(&"held_near", near)
		var plain: BaseMaterial3D = mesh.material_override as BaseMaterial3D
		if plain != null:
			_show_plain(plain, angle, near)
		var solid: MeshInstance3D = mesh as MeshInstance3D
		for surface: int in solid.get_surface_override_material_count() if solid != null else 0:
			plain = solid.get_surface_override_material(surface) as BaseMaterial3D
			if plain != null:
				_show_plain(plain, angle, near)


static func _show_plain(material: BaseMaterial3D, angle: float, near: float) -> void:
	material.z_clip_scale = near
	material.fov_override = angle if angle > 0.0 else Settings.field_of_view


## A material in use elsewhere too is copied; one that its look goes on setting (a screen, a flame) is changed in place.
static func _dressed(material: Material) -> Material:
	var own: ShaderMaterial = material as ShaderMaterial
	if own != null:
		if own.shader == null or own.shader.get_mode() != Shader.MODE_SPATIAL:
			return material
		if own.shader == PsxMaterial.SHADER:
			own = own.duplicate() as ShaderMaterial
		own.shader = variant(own.shader)
		return own
	var plain: BaseMaterial3D = material as BaseMaterial3D
	if plain == null:
		return material
	plain.use_z_clip_scale = true
	plain.use_fov_override = true
	return plain


static func _meshes(node: Node3D) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	if not is_instance_valid(node):
		return found
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		found.append(child as GeometryInstance3D)
	return found
