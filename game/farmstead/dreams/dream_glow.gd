class_name DreamGlow
extends RefCounted
## Light one sees from afar in a dream: a soft round halo and a shaft that falls from above. Seen by the dream's camera only.

static var _dot: GradientTexture2D
static var _fall: GradientTexture2D


static func halo(colour: Color, size: float) -> MeshInstance3D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.gradient = _fading()
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	var material: StandardMaterial3D = _shining(Color(colour, 0.45), _dot)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	return _shown(quad, material)


## An open tube of light, brightest at the ground.
static func shaft(colour: Color, radius: float, height: float) -> MeshInstance3D:
	if _fall == null:
		_fall = GradientTexture2D.new()
		_fall.gradient = _fading()
		_fall.fill_from = Vector2(0.0, 1.0)
		_fall.fill_to = Vector2(0.0, 0.0)
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 14
	tube.rings = 1
	var shown: MeshInstance3D = _shown(tube, _shining(Color(colour, 0.14), _fall))
	shown.position.y = height / 2.0
	# The texture of a tube covers its side in the upper half of the picture.
	(shown.material_override as StandardMaterial3D).uv1_scale = Vector3(1.0, 2.0, 1.0)
	return shown


static func _fading() -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	# Soft towards the edge.
	gradient.add_point(0.35, Color(1.0, 1.0, 1.0, 0.35))
	gradient.add_point(0.7, Color(1.0, 1.0, 1.0, 0.07))
	return gradient


static func _shining(colour: Color, texture: Texture2D) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _shown(mesh: Mesh, material: Material) -> MeshInstance3D:
	var shown: MeshInstance3D = MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = material
	shown.layers = DreamBuilder.LAYER
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shown
