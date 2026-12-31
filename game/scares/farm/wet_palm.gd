class_name WetPalm
extends RefCounted
## The print of a wet hand: on the boards, on a door. Drawn here, dark and shining, and it dries (`dry`, 0 to 1).

const PIXELS: Vector2i = Vector2i(22, 26)
const SIZE: Vector2 = Vector2(0.17, 0.2)
## On dark boards a wet print is seen by the light it throws back.
const ON_BOARDS: Color = Color(0.46, 0.46, 0.43)
const SHADER: Shader = preload("res://game/scares/farm/wet_palm.gdshader")
## The middle of the palm and its radii; each finger from its root to its tip, and how thick it is (pixels).
const PALM: Rect2 = Rect2(10.5, 18.0, 5.6, 5.8)
const FINGERS: Array[Array] = [
	[Vector2(6.6, 13.5), Vector2(4.2, 4.6), 1.5], [Vector2(9.4, 12.2), Vector2(8.9, 1.6), 1.6], [Vector2(12.4, 12.4), Vector2(13.4, 2.2), 1.6],
	[Vector2(15.0, 14.0), Vector2(17.6, 6.2), 1.4], [Vector2(6.0, 19.5), Vector2(1.4, 15.0), 1.6],
]

static var _picture: ImageTexture


static func picture() -> ImageTexture:
	if _picture != null:
		return _picture
	var drawn: Image = Image.create_empty(PIXELS.x, PIXELS.y, false, Image.FORMAT_L8)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 406
	for y: int in PIXELS.y:
		for x: int in PIXELS.x:
			var at: Vector2 = Vector2(x + 0.5, y + 0.5)
			var on: float = 1.0 - ((at - PALM.position) / PALM.size).length()
			# The hollow of the hand does not touch.
			on = minf(on, ((at - PALM.position - Vector2(1.0, 0.4)) / Vector2(2.4, 2.0)).length() - 0.75)
			for finger: Array in FINGERS:
				var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, finger[0] as Vector2, finger[1] as Vector2)
				on = maxf(on, 1.0 - at.distance_to(near) / float(finger[2]))
			drawn.set_pixel(x, y, Color.WHITE * (clampf(on * 1.6, 0.0, 1.0) * dice.randf_range(0.75, 1.0)))
	_picture = ImageTexture.create_from_image(drawn)
	return _picture


static func paint() -> ShaderMaterial:
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"hand", picture())
	return look


static func quad() -> QuadMesh:
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = SIZE
	sheet.orientation = PlaneMesh.FACE_Y
	return sheet


## One print on a thing, looking along +Y of `at` with the fingers towards its -Z; it stays.
static func on(parent: Node3D, at: Transform3D, is_left: bool = false) -> MeshInstance3D:
	var mark: MeshInstance3D = MeshInstance3D.new()
	mark.name = "Palm"
	mark.mesh = quad()
	mark.material_override = paint()
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.transform = at.scaled_local(Vector3(-1.0 if is_left else 1.0, 1.0, 1.0))
	parent.add_child(mark)
	return mark


## A trail of them on a floor: [place, direction of the fingers] in turns left and right. Each instance keeps its place in the order: the first
## ones dry first.
static func trail(places: Array[Transform3D]) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad()
	many.instance_count = places.size()
	for index: int in places.size():
		many.set_instance_transform(index, places[index].scaled_local(Vector3(-1.0 if index % 2 == 0 else 1.0, 1.0, 1.0)))
		many.set_instance_custom_data(index, Color(float(index) / places.size(), 0.0, 0.0))
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.multimesh = many
	var look: ShaderMaterial = paint()
	look.set_shader_parameter(&"colour", ON_BOARDS)
	look.set_shader_parameter(&"strength", 0.72)
	shown.material_override = look
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shown
