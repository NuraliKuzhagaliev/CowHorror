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
## Marks a material that was copied for the one thing it is on.
const OWN: StringName = &"held_look"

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


## Text on a thing (Label3D) takes no material of ours: with such a thing the hands stay at their real depth, or the text
## would be behind what it is written on.
static func near_for(node: Node3D) -> float:
	return 1.0 if is_instance_valid(node) and not node.find_children("*", "Label3D", true, false).is_empty() else NEAR


## Draws everything under `node` so. `angle` 0: the camera's own. `near` 1: like anything in the world.
static func show(node: Node3D, angle: float, near: float) -> void:
	if not is_instance_valid(node):
		return
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var mesh: GeometryInstance3D = child as GeometryInstance3D
		_dress(mesh)
		mesh.set_instance_shader_parameter(&"held_angle", angle)
		mesh.set_instance_shader_parameter(&"held_near", near)
		for plain: BaseMaterial3D in _plain_ones(mesh):
			_make_common(plain)
			plain.z_clip_scale = near
			plain.use_fov_override = angle > 0.0
			if angle > 0.0:
				plain.fov_override = angle


## A material that somebody else has made for the one thing it is on, and goes on changing: it is not copied again.
static func adopt(material: Material) -> void:
	material.set_meta(OWN, true)


static func _dress(mesh: GeometryInstance3D) -> void:
	if mesh.material_override != null:
		# A material that its look goes on setting (a screen, a flame, a lamp): changed in place, it is this thing's own.
		var own: ShaderMaterial = mesh.material_override as ShaderMaterial
		if own != null:
			_give_variant(own)
		return
	var solid: MeshInstance3D = mesh as MeshInstance3D
	if solid == null or solid.mesh == null:
		return
	for surface: int in solid.mesh.get_surface_count():
		if solid.get_surface_override_material(surface) != null and solid.get_surface_override_material(surface).has_meta(OWN):
			continue
		# The model's materials belong to everything made from it.
		var material: Material = solid.get_active_material(surface)
		if material == null:
			continue
		material = material.duplicate() as Material
		material.set_meta(OWN, true)
		if material is ShaderMaterial:
			_give_variant(material as ShaderMaterial)
		OwnPaint.give(solid, surface, material)


## The engine builds another shader for every switch of a plain material, and on a machine that never ran the game each one is a tenth of
## a second or more in which the picture stands still. So what is held has as few kinds as can be, the ones of the phone in the pocket,
## which are drawn behind the first loading picture (LightWarmUp): its depth is always shared out (1 leaves it as it is), and what
## does not glow glows black.
static func _make_common(plain: BaseMaterial3D) -> void:
	plain.use_z_clip_scale = true
	if not plain.emission_enabled and plain.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
		plain.emission = Color.BLACK
		plain.emission_texture = null
		plain.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		plain.emission_enabled = true


static func _give_variant(material: ShaderMaterial) -> void:
	if material.shader == null or material.shader.get_mode() != Shader.MODE_SPATIAL or _variants.values().has(material.shader):
		return
	material.shader = variant(material.shader)


static func _plain_ones(mesh: GeometryInstance3D) -> Array[BaseMaterial3D]:
	var found: Array[BaseMaterial3D] = []
	if mesh.material_override is BaseMaterial3D:
		found.append(mesh.material_override as BaseMaterial3D)
	var solid: MeshInstance3D = mesh as MeshInstance3D
	for surface: int in solid.get_surface_override_material_count() if solid != null else 0:
		if solid.get_surface_override_material(surface) is BaseMaterial3D:
			found.append(solid.get_surface_override_material(surface) as BaseMaterial3D)
	var burst: CPUParticles3D = mesh as CPUParticles3D
	if burst != null and burst.mesh is PrimitiveMesh and (burst.mesh as PrimitiveMesh).material is BaseMaterial3D:
		found.append((burst.mesh as PrimitiveMesh).material as BaseMaterial3D)
	return found
