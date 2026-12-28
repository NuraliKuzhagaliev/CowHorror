class_name FarmThings
extends RefCounted
## The small things by which the farmer is known: folded blankets, tin mugs with a name on a strip of plaster, a milk can,
## a basin. Low, flat-shaded shapes in the paints of the game (PsxMaterial), made alike on every peer.

const WOOL: Array[Color] = [Color(0.33, 0.27, 0.22), Color(0.26, 0.29, 0.3), Color(0.36, 0.3, 0.2)]
const STRIPE: Color = Color(0.56, 0.5, 0.4)
const ENAMEL: Color = Color(0.72, 0.71, 0.66)
const RIM: Color = Color(0.11, 0.17, 0.33)
const TIN: Color = Color(0.42, 0.43, 0.42)
const PLASTER: Color = Color(0.78, 0.69, 0.55)
const PENCIL: Color = Color(0.1, 0.09, 0.12)
const DARK: Color = Color(0.05, 0.045, 0.04)
const MILK: Color = Color(0.62, 0.61, 0.57)
const MUG: Vector2 = Vector2(0.047, 0.095)
const STRIP: Vector2 = Vector2(0.092, 0.034)
## The letters fill this much of what they are written on.
const FILLS: float = 0.86
const LETTERS_HIGH: float = 7.0

static var _paints: Dictionary[String, Material] = {}


static func paint(colour: Color, roughness: float = 0.95) -> Material:
	var key: String = "%s %.2f" % [colour.to_html(), roughness]
	if not _paints.has(key):
		var plain: StandardMaterial3D = StandardMaterial3D.new()
		plain.albedo_color = colour
		plain.roughness = roughness
		_paints[key] = PsxMaterial.convert_material(plain)
	return _paints[key]


static func box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var shape: BoxMesh = BoxMesh.new()
	shape.size = size
	return _add(parent, shape, at, paint(colour))


## Upright, `at` the middle of its foot.
static func drum(parent: Node3D, radius: float, height: float, at: Vector3, colour: Color, sides: int = 8, top: float = -1.0) -> MeshInstance3D:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if top < 0.0 else top
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 1
	return _add(parent, shape, at + Vector3.UP * height / 2.0, paint(colour))


static func _add(parent: Node3D, shape: Mesh, at: Vector3, colours: Material) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = colours
	mesh.position = at
	parent.add_child(mesh)
	return mesh


## Folded in four, with a light stripe near its edge. Its foot is at the middle of the node.
static func blanket(size: Vector3, index: int = 0) -> Node3D:
	var folded: Node3D = Node3D.new()
	folded.name = "Blanket"
	var wool: Color = WOOL[index % WOOL.size()]
	for layer: int in 2:
		var high: float = size.y / 2.0
		var smaller: float = 1.0 - 0.04 * layer
		box(folded, Vector3(size.x * smaller, high * 0.92, size.z * smaller), Vector3(0.01 * layer, high * (layer + 0.5), -0.008 * layer), wool.darkened(0.12 * (1 - layer)))
	box(folded, Vector3(size.x * 0.07, size.y * 0.97, size.z * 1.01), Vector3(size.x * 0.33, size.y * 0.52, 0.0), STRIPE)
	return folded


## A tin mug, its foot at the node, the name (a key) on the strip of plaster towards +Z. `wet`: somebody drank from it.
static func mug(name_key: String, wet: bool = false) -> Node3D:
	var made: Node3D = Node3D.new()
	made.name = "Mug"
	drum(made, MUG.x, MUG.y, Vector3.ZERO, ENAMEL)
	drum(made, MUG.x * 1.07, 0.009, Vector3.UP * (MUG.y - 0.006), RIM)
	# One looks into it: dark, or white with what is left of the milk.
	var inside: MeshInstance3D = drum(made, MUG.x * 0.9, 0.002, Vector3.UP * (MUG.y + 0.003), MILK if wet else DARK)
	if wet:
		inside.material_override = paint(MILK, 0.08)
	for part: Array in [[Vector3(0.035, 0.01, 0.012), 0.076], [Vector3(0.035, 0.01, 0.012), 0.024], [Vector3(0.01, 0.06, 0.012), 0.05]]:
		var size: Vector3 = part[0]
		box(made, size, Vector3(-MUG.x - (0.016 if size.x > 0.02 else 0.03), float(part[1]), 0.0), RIM)
	box(made, Vector3(STRIP.x, STRIP.y, 0.003), Vector3(0.0, MUG.y * 0.5, MUG.x), PLASTER)
	written(made, name_key, Vector3(0.0, MUG.y * 0.5, MUG.x + 0.0025), STRIP, PENCIL)
	return made


## A milk can, its foot at the node.
static func can() -> Node3D:
	var made: Node3D = Node3D.new()
	made.name = "Can"
	drum(made, 0.105, 0.23, Vector3.ZERO, TIN, 10)
	drum(made, 0.105, 0.05, Vector3.UP * 0.23, TIN.lightened(0.05), 10, 0.062)
	drum(made, 0.062, 0.035, Vector3.UP * 0.28, TIN, 10)
	drum(made, 0.075, 0.018, Vector3.UP * 0.315, TIN.lightened(0.12), 10)
	return made


## A basin somebody was washed from, a cloth over its edge.
static func basin() -> Node3D:
	var made: Node3D = Node3D.new()
	made.name = "Basin"
	drum(made, 0.13, 0.085, Vector3.ZERO, ENAMEL.darkened(0.15), 10, 0.19)
	drum(made, 0.196, 0.008, Vector3.UP * 0.083, RIM, 10)
	drum(made, 0.172, 0.002, Vector3.UP * 0.0905, Color(0.17, 0.045, 0.035), 10).material_override = paint(Color(0.17, 0.045, 0.035), 0.1)
	var cloth: MeshInstance3D = box(made, Vector3(0.15, 0.012, 0.26), Vector3(0.14, 0.08, 0.04), Color(0.55, 0.5, 0.43))
	cloth.rotation_degrees = Vector3(0.0, 24.0, -38.0)
	return made


## Pixel letters on a plate of this size, in the language of whoever looks; lit by the lamps like the thing they are on.
static func written(parent: Node3D, key: String, at: Vector3, size: Vector2, colour: Color, big: float = 1.0) -> Label3D:
	var label: Label3D = Label3D.new()
	label.font = Pixel.FONT
	label.font_size = Pixel.SIZE
	label.outline_size = 0
	label.uppercase = true
	label.text = key
	label.modulate = colour
	label.shaded = true
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var wide: float = maxf(Pixel.width_of(String(TranslationServer.translate(key)).to_upper()), 1.0)
	label.pixel_size = minf(size.x * FILLS / wide, size.y * FILLS / LETTERS_HIGH) * big
	label.position = at
	parent.add_child(label)
	return label
