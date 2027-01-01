class_name StruckMarks
extends RefCounted
## What the ambushes leave behind: the yellow tag with a number of the farmer's board, and the wet prints of bare feet.

const FOOT_PIXELS: Vector2i = Vector2i(14, 30)
const FOOT: Vector2 = Vector2(0.13, 0.3)
## Each part of a foot: middle and radii (pixels, the toes at the top).
const FOOT_PARTS: Array[Rect2] = [
	Rect2(6.6, 24.0, 3.6, 4.4), Rect2(7.6, 17.0, 2.4, 6.0), Rect2(6.6, 10.0, 4.8, 4.2), Rect2(3.2, 3.2, 1.9, 2.4), Rect2(6.4, 2.6, 1.3, 1.8),
	Rect2(8.8, 3.2, 1.2, 1.6), Rect2(10.8, 4.4, 1.1, 1.5), Rect2(12.4, 6.2, 1.0, 1.3),
]
const OVER_GROUND: float = 0.012

static var _foot: ImageTexture


## A tag of the herd on the ground, or wherever `at` says: its face to +Y, its top to -Z.
static func tag(parent: Node3D, number: String, at: Transform3D) -> Node3D:
	var made: Node3D = Node3D.new()
	made.name = "Tag" + number
	parent.add_child(made)
	made.global_transform = at
	var size: Vector3 = Vector3(EarTag.PLATE.x, EarTag.PLATE.z, EarTag.PLATE.y)
	FarmThings.box(made, size, Vector3.ZERO, EarTag.PLASTIC[EarTag.Colour.YELLOW])
	FarmThings.drum(made, 0.012, 0.007, Vector3(0.0, 0.0, -size.z * 0.34), EarTag.WIRE_COLOUR)
	var words: Label3D = Label3D.new()
	words.text = number
	words.font_size = 48
	words.pixel_size = 0.0005
	words.outline_size = 0
	words.modulate = EarTag.INK
	words.shaded = true
	words.rotation.x = -PI / 2.0
	words.position = Vector3(0.0, size.y * 0.5 + 0.001, size.z * 0.1)
	made.add_child(words)
	return made


## One wet print of a bare foot, the toes along `way`.
static func foot(parent: Node3D, at: Vector3, way: Vector3, is_left: bool) -> MeshInstance3D:
	var mark: MeshInstance3D = MeshInstance3D.new()
	mark.name = "WetFoot"
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = FOOT
	sheet.orientation = PlaneMesh.FACE_Y
	mark.mesh = sheet
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = WetPalm.SHADER
	look.set_shader_parameter(&"hand", foot_picture())
	mark.material_override = look
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	mark.global_transform = Transform3D(Struck.turned_to(Vector3.ZERO, way), at + Vector3.UP * OVER_GROUND).scaled_local(Vector3(-1.0 if is_left else 1.0, 1.0, 1.0))
	return mark


static func foot_picture() -> ImageTexture:
	if _foot != null:
		return _foot
	var drawn: Image = Image.create_empty(FOOT_PIXELS.x, FOOT_PIXELS.y, false, Image.FORMAT_L8)
	for y: int in FOOT_PIXELS.y:
		for x: int in FOOT_PIXELS.x:
			var on: float = 0.0
			for part: Rect2 in FOOT_PARTS:
				on = maxf(on, 1.0 - ((Vector2(x + 0.5, y + 0.5) - part.position) / part.size).length())
			drawn.set_pixel(x, y, Color.WHITE * clampf(on * 2.2, 0.0, 1.0))
	_foot = ImageTexture.create_from_image(drawn)
	return _foot


## The ground under a point; the point itself where there is none.
static func ground(at: Node3D, point: Vector3, from: float = 1.2, down: float = 4.0) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point + Vector3.UP * from, point + Vector3.DOWN * down, 1)
	var hit: Dictionary = at.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] as Vector3 if not hit.is_empty() else point
