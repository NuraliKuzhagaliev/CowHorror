class_name LanternGlow
extends RefCounted
## The round warm light of a flame at night, as a small picture of big pixels: on a card that faces the eye and that no
## fog puts out, or on the black screen.

static var _made: Dictionary[int, ImageTexture] = {}


## Bright in the middle, gone at the edge, in steps.
static func round_glow(colour: Color, pixels: int) -> ImageTexture:
	var key: int = hash([colour, pixels])
	if not _made.has(key):
		var picture: Image = Image.create_empty(pixels, pixels, false, Image.FORMAT_RGBA8)
		var middle: Vector2 = Vector2.ONE * (pixels - 1) / 2.0
		for y: int in pixels:
			for x: int in pixels:
				var off: float = Vector2(x, y).distance_to(middle) / (pixels / 2.0)
				var bright: float = pow(clampf(1.0 - off, 0.0, 1.0), 1.9)
				bright = roundf(bright * 14.0) / 14.0
				var hot: Color = colour.lerp(Color(1.0, 0.95, 0.78), clampf(bright * 1.5 - 0.7, 0.0, 1.0))
				picture.set_pixel(x, y, Color(hot.r, hot.g, hot.b, bright))
		_made[key] = ImageTexture.create_from_image(picture)
	return _made[key]


## A card with it in the world, so many metres wide.
static func card(colour: Color, wide: float, strength: float) -> MeshInstance3D:
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.billboard_keep_scale = true
	look.disable_fog = true
	look.disable_receive_shadows = true
	look.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	look.albedo_texture = round_glow(colour, 22)
	look.albedo_color = Color(strength, strength, strength)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * wide
	quad.material = look
	var made: MeshInstance3D = MeshInstance3D.new()
	made.name = "Glow"
	made.mesh = quad
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made
