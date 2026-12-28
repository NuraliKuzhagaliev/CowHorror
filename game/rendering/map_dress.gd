class_name MapDress
extends RefCounted
## What the artist's maps of set v23 need beyond the PS1 materials: dithered edges of the ground overlays, the film over
## the names on the signs, the low mist, and the halo and cone of the street lamps. Call `materials` before
## `PsxMaterial.apply_to` (it leaves shader materials alone), `glow` for every lamp that is lit.

const BLEND: Shader = preload("res://assets/shaders/ground_blend.gdshader")
const CENSOR: Shader = preload("res://assets/shaders/censor_holo.gdshader")
const MIST: Shader = preload("res://assets/shaders/ground_mist.gdshader")
const GLOW: Shader = preload("res://assets/shaders/lamp_glow.gdshader")
const HALO: Texture2D = preload("res://assets/sky/textures/tex_lamp_halo.png")
const MIST_GROUP: StringName = &"ground_mist"
## How far a halo and a cone are seen in clear air (metres).
const HALO_REACH: float = 250.0
const CONE_REACH: float = 110.0
const CONE_HEIGHT: float = 9.0
## The light on the ground is seen from this far on, where that of the lamp itself is too far off to be drawn: between the
## two distances it takes over, and it is gone at the third (metres).
const POOL_FROM: Vector2 = Vector2(55.0, 75.0)
const POOL_REACH: float = 175.0
const POOL_LIFT: float = 0.12
const POOL_POWER: float = 0.16

static var _glows: Dictionary[String, ShaderMaterial] = {}


## Returns how many surfaces were changed.
static func materials(model: Node3D) -> int:
	var changed: int = 0
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var dressed: ShaderMaterial = _dress(mesh, surface, source)
			if dressed != null:
				mesh.set_surface_override_material(surface, dressed)
				changed += 1
	return changed


static func _dress(mesh: MeshInstance3D, surface: int, source: StandardMaterial3D) -> ShaderMaterial:
	var called: String = source.resource_name
	if called == "mat_fx_ground_mist":
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.add_to_group(MIST_GROUP)
		var mist: ShaderMaterial = _made(MIST, called)
		mist.render_priority = 5
		return mist
	if source.albedo_texture == null:
		return null
	if called.begins_with("mat_blend_"):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ground: ShaderMaterial = _made(BLEND, called)
		ground.set_shader_parameter(&"albedo_tex", source.albedo_texture)
		ground.set_shader_parameter(&"texels", float(source.albedo_texture.get_width()))
		return ground
	if called.begins_with("mat_censor_"):
		return _film(mesh.mesh.surface_get_arrays(surface), source)
	return null


static func _made(shader: Shader, called: String) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.resource_name = called
	return material


## The film shows the piece of the sign that is under it: its own texture coordinates tell which.
static func _film(arrays: Array, source: StandardMaterial3D) -> ShaderMaterial:
	var corners: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var box: AABB = AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	var piece: Rect2 = Rect2(corners[0], Vector2.ZERO)
	for corner: Vector2 in corners:
		piece = piece.expand(corner)
	var film: ShaderMaterial = _made(CENSOR, source.resource_name)
	film.set_shader_parameter(&"sign_tex", source.albedo_texture)
	film.set_shader_parameter(&"uv_rect", Vector4(piece.position.x, piece.position.y, piece.size.x, piece.size.y))
	film.set_shader_parameter(&"aspect", Vector2(box.size.x, box.size.z).length() / maxf(box.size.y, 0.01))
	return film


## A halo round a lit lamp and, under a street lamp, its cone and the pool of light at its foot as one sees it from far
## off (`pool` metres to each side, `height` metres under the lamp). They are the lamp's children: hide them with it.
static func glow(lamp: Light3D, size: float, pool: float = 0.0, height: float = CONE_HEIGHT) -> void:
	var halo: MeshInstance3D = MeshInstance3D.new()
	halo.name = "Halo"
	halo.mesh = QuadMesh.new()
	halo.material_override = _glow_material(lamp.light_color.lerp(Color.WHITE, 0.25), 0.9 if size > 1.0 else 0.5, false)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.extra_cull_margin = 2.0
	halo.visibility_range_end = HALO_REACH + 10.0
	halo.scale = Vector3.ONE * size
	lamp.add_child(halo)
	if not lamp is SpotLight3D:
		return
	var cone: MeshInstance3D = MeshInstance3D.new()
	cone.name = "Cone"
	var form: CylinderMesh = CylinderMesh.new()
	form.top_radius = 0.18
	form.bottom_radius = 3.6
	form.height = CONE_HEIGHT
	form.radial_segments = 10
	form.rings = 1
	form.cap_top = false
	form.cap_bottom = false
	cone.mesh = form
	cone.material_override = _glow_material(lamp.light_color, 0.3, true)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.visibility_range_end = CONE_REACH + 10.0
	# The lamp looks down its own -Z; the cone hangs along the world's Y.
	cone.transform = Transform3D(lamp.transform.basis.inverse(), Vector3(0.0, 0.0, -CONE_HEIGHT / 2.0))
	lamp.add_child(cone)
	if pool > 0.0:
		var ground: MeshInstance3D = MeshInstance3D.new()
		ground.name = "Pool"
		var plate: PlaneMesh = PlaneMesh.new()
		plate.size = Vector2.ONE * pool * 2.0
		ground.mesh = plate
		ground.material_override = _pool_material(lamp.light_color)
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground.visibility_range_begin = POOL_FROM.x - 5.0
		ground.visibility_range_end = POOL_REACH + 10.0
		ground.transform = Transform3D(lamp.transform.basis.inverse(), Vector3(0.0, 0.0, -height + POOL_LIFT))
		lamp.add_child(ground)


## In fog the glows are not seen from as far: a share of their reach (RoadFog).
static func set_glow_reach(metres: float) -> void:
	for key: String in _glows:
		var full: float = CONE_REACH if key.ends_with("cone") else (POOL_REACH if key.ends_with("pool") else HALO_REACH)
		_glows[key].set_shader_parameter(&"range_m", minf(full, metres))


static func _pool_material(colour: Color) -> ShaderMaterial:
	var key: String = "%s pool" % colour.to_html()
	if not _glows.has(key):
		var material: ShaderMaterial = _made(GLOW, "lamp_glow")
		material.set_shader_parameter(&"color", colour)
		material.set_shader_parameter(&"power", POOL_POWER)
		material.set_shader_parameter(&"pool", true)
		material.set_shader_parameter(&"pool_from", POOL_FROM)
		material.set_shader_parameter(&"range_m", POOL_REACH)
		_glows[key] = material
	return _glows[key]


## The look of a beam seen from aside (TorchBeam.bar): that of the cone under a lamp.
static func beam_material(colour: Color, power: float) -> ShaderMaterial:
	return _glow_material(colour, power, true)


static func _glow_material(colour: Color, power: float, is_cone: bool) -> ShaderMaterial:
	var key: String = "%s %.2f %s" % [colour.to_html(), power, "cone" if is_cone else "halo"]
	if not _glows.has(key):
		var material: ShaderMaterial = _made(GLOW, "lamp_glow")
		material.set_shader_parameter(&"halo_tex", HALO)
		material.set_shader_parameter(&"color", colour)
		material.set_shader_parameter(&"power", power)
		material.set_shader_parameter(&"cone", is_cone)
		material.set_shader_parameter(&"range_m", CONE_REACH if is_cone else HALO_REACH)
		_glows[key] = material
	return _glows[key]
