class_name OwnBodyLook
extends RefCounted
## The viewer's own body is drawn with a copy of the PS1 world shader that can leave out a ball of it (the neck the
## first-person camera sits in) while its shadow stays whole. Only the own body's few materials use the copy: a
## `discard` in the shader every level mesh uses would cost early depth testing everywhere.
##
## The copy is made from assets/shaders/psx_lit.gdshader at run time, so it never drifts from the world's look.

const BASE: Shader = preload("res://assets/shaders/psx_lit.gdshader")
## Where the additions go in the base shader's code; each must appear exactly once.
const START: String = "void vertex() {"
const AFTER_VARYINGS: String = "varying float clip_w;"
const AFTER_POSITION: String = "POSITION = placed;"
const AFTER_ROUGHNESS: String = "ROUGHNESS = roughness;"
## The arms belong to what they hold (HeldLook): the left one takes the phone's angle of view
## (the right one, with `held_right`, that of the camcorder over its files), both are drawn before the
## walls, and the ball leaves the hands alone. `arm_bones`: for each bind of the skin, x its share in the left arm, y in
## either arm, z in a hand, w in the left arm but for its hand: that much of it (`held_fade`) is not drawn, pixel by
## pixel (the wide cuff of one hero stands before the phone).
const BINDS: int = 160
const ARMS: String = "\n\tvec4 own_arm = vec4(0.0);\n\tfor (int i = 0; i < 4; i++) {\n\t\town_arm += arm_bones[min(BONE_INDICES[i], 159u)] * BONE_WEIGHTS[i];\n\t}\n\tif (!IN_SHADOW_PASS && (CAMERA_VISIBLE_LAYERS & 1048576u) == 0u) {\n\t\tif (held_angle > 0.0) {\n\t\t\tfloat held_zoom = mix(1.0, 1.0 / (tan(radians(held_angle) * 0.5) * abs(PROJECTION_MATRIX[1][1])), mix(own_arm.x, own_arm.y - own_arm.x, held_right));\n\t\t\tPROJECTION_MATRIX[0][0] *= held_zoom;\n\t\t\tPROJECTION_MATRIX[1][1] *= held_zoom;\n\t\t}\n\t\tZ_CLIP_SCALE = mix(1.0, held_near, own_arm.y);\n\t}"
const DECLARE: String = "\n// Own body: fragments inside this world sphere (xyz centre, w radius; 0 = none) are not drawn.\ninstance uniform vec4 psx_hide_sphere = vec4(0.0);\nvarying vec3 own_world;\nvarying float own_hides;\ninstance uniform float held_angle = 0.0;\ninstance uniform float held_near = 1.0;\ninstance uniform float held_right = 0.0;\nuniform vec4 arm_bones[160];\nvarying float own_sleeve;\ninstance uniform float held_fade = 0.0;"
const IN_VERTEX: String = "\n\town_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n\town_hides = IN_SHADOW_PASS ? 0.0 : 1.0 - own_arm.z;\n\town_sleeve = IN_SHADOW_PASS ? 0.0 : own_arm.w * held_fade;"
## A camera that also sees layer 21 (`WHOLE_BODY_LAYER`: a story camcorder filming the viewer) sees the whole body.
const WHOLE_BODY_LAYER: int = 1 << 20
const IN_FRAGMENT: String = "\n\tif (own_hides > 0.5 && psx_hide_sphere.w > 0.0 && (CAMERA_VISIBLE_LAYERS & 1048576u) == 0u && distance(own_world, psx_hide_sphere.xyz) < psx_hide_sphere.w) {\n\t\tdiscard;\n\t}\n\tif (own_sleeve > 0.0 && (CAMERA_VISIBLE_LAYERS & 1048576u) == 0u && fract(dot(floor(FRAGCOORD.xy), vec2(0.25, 0.5625)) + 0.03) < own_sleeve) {\n\t\tdiscard;\n\t}"

static var _variant: Shader


## The base shader's code with the hiding ball added, or "" if the base changed so the additions no longer fit.
static func variant_code(base: String) -> String:
	for anchor: String in [START, AFTER_VARYINGS, AFTER_POSITION, AFTER_ROUGHNESS]:
		if base.count(anchor) != 1:
			return ""
	return (
		base.replace(START, START + ARMS)
		.replace(AFTER_VARYINGS, AFTER_VARYINGS + DECLARE)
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
static func apply(mesh: MeshInstance3D, rig: RigMeasure = null) -> void:
	var shader: Shader = variant()
	if shader == null or mesh.mesh == null:
		return
	var arms: PackedVector4Array = _arms_of(mesh, rig)
	for surface: int in mesh.mesh.get_surface_count():
		var material: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
		if material == null or material.shader != BASE:
			continue
		var own: ShaderMaterial = material.duplicate() as ShaderMaterial
		own.shader = shader
		own.set_shader_parameter(&"arm_bones", arms)
		mesh.set_surface_override_material(surface, own)


## Which binds of its skin are arms (see ARMS). None without a rig or a skin.
static func _arms_of(mesh: MeshInstance3D, rig: RigMeasure) -> PackedVector4Array:
	var arms: PackedVector4Array = PackedVector4Array()
	arms.resize(BINDS)
	var skeleton: Skeleton3D = mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
	if rig == null or mesh.skin == null or skeleton == null:
		return arms
	for bind: int in mini(mesh.skin.get_bind_count(), BINDS):
		var bone: int = mesh.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
		var is_hand: bool = false
		while bone >= 0:
			is_hand = is_hand or rig.hand.has(bone)
			if rig.upper_arm.has(bone):
				var left: float = 1.0 if bone == rig.upper_arm[RigMeasure.LEFT] else 0.0
				arms[bind] = Vector4(left, 1.0, 1.0 if is_hand else 0.0, 0.0 if is_hand else left)
				break
			bone = skeleton.get_bone_parent(bone)
	return arms


## The own angle of view of the left arm (degrees, 0 the camera's; of the right one with `is_right`), the arms' share of the
## depth (HeldLook), and how much of the left sleeve is left out.
static func show_arms(meshes: Array[GeometryInstance3D], angle: float, near: float, fade: float, is_right: bool = false) -> void:
	for mesh: GeometryInstance3D in meshes:
		mesh.set_instance_shader_parameter(&"held_angle", angle)
		mesh.set_instance_shader_parameter(&"held_near", near)
		mesh.set_instance_shader_parameter(&"held_fade", fade)
		mesh.set_instance_shader_parameter(&"held_right", 1.0 if is_right else 0.0)


## Parts of these meshes inside a world sphere are not drawn (their shadow is). A radius of 0 hides nothing.
static func hide_sphere(meshes: Array[GeometryInstance3D], centre: Vector3, radius: float) -> void:
	var sphere: Vector4 = Vector4(centre.x, centre.y, centre.z, radius)
	for mesh: GeometryInstance3D in meshes:
		mesh.set_instance_shader_parameter(&"psx_hide_sphere", sphere)
