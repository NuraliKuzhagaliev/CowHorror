class_name TorchBeam
extends RefCounted
## What a flashlight throws on the wall: not a white disc but the picture of its lens. A small hot core, a softer pool
## round it, a broken ring near the edge, dirt on the glass; each make paints its own. The pictures are made in code, once,
## and hang before the light as its projector.

const SIZE: int = 128
## Nothing is lit outside this (1 is the edge of the cone).
const EDGE: float = 0.92
const SPECKS: int = 14
## The pool is this much brighter towards the feet: in the open there is no wall, and what one walks on must be seen.
const DOWN: float = 0.95
## How each make shines. `core`: how wide the hot spot is; `pool`: how bright the soft light round it; `rings`: where they
## lie; `ring`: how strong; `filament`: the smear of the wire in the bulb; `holder`: the dark dot of the bulb's own foot.
const MAKES: Dictionary[StringName, Dictionary] = {
	ItemCatalog.FLASHLIGHT: {"core": 0.22, "pool": 0.52, "rings": [0.74], "ring": 0.24, "filament": 0.16, "holder": 0.0, "tint": Color(1.0, 1.0, 1.0), "seed": 11},
	ItemCatalog.FLASHLIGHT_YELLOW: {"core": 0.31, "pool": 0.44, "rings": [0.58, 0.82], "ring": 0.18, "filament": 0.0, "holder": 0.0, "tint": Color(1.0, 0.98, 0.9), "seed": 23},
	ItemCatalog.FLASHLIGHT_ARMY: {"core": 0.17, "pool": 0.44, "rings": [0.68], "ring": 0.36, "filament": 0.0, "holder": 0.055, "tint": Color(1.0, 0.9, 0.74), "seed": 37},
}
## The bar a friend's beam draws in the air: how long and how wide it is at its end (metres), how strong.
const BAR_LENGTH: float = 7.0
const BAR_WIDTH: float = 1.3
const BAR_POWER: float = 0.13

static var _pictures: Dictionary[StringName, ImageTexture] = {}


## The picture of this make, for `Light3D.light_projector`.
static func picture(kind: StringName) -> ImageTexture:
	var make: StringName = kind if MAKES.has(kind) else ItemCatalog.FLASHLIGHT
	if not _pictures.has(make):
		_pictures[make] = ImageTexture.create_from_image(paint(make))
	return _pictures[make]


static func paint(make: StringName) -> Image:
	var look: Dictionary = MAKES[make]
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = look["seed"]
	noise.frequency = 1.0
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = look["seed"]
	var specks: Array[Vector3] = []
	for index: int in SPECKS:
		var way: Vector2 = Vector2.from_angle(luck.randf() * TAU) * luck.randf_range(0.12, 0.8)
		specks.append(Vector3(way.x, way.y, luck.randf_range(0.012, 0.04)))
	var tint: Color = look["tint"]
	var image: Image = Image.create_empty(SIZE, SIZE, true, Image.FORMAT_RGB8)
	for y: int in SIZE:
		for x: int in SIZE:
			var at: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) / SIZE * 2.0 - Vector2.ONE
			var bright: float = light_at(look, at, noise)
			for speck: Vector3 in specks:
				if at.distance_to(Vector2(speck.x, speck.y)) < speck.z:
					bright *= 0.66
			# The rim is redder than the core: the light goes through the edge of the lens there.
			var warm: Color = tint * Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.86, 0.66), smoothstep(0.3, 0.85, at.length()))
			image.set_pixel(x, y, Color(warm.r * bright, warm.g * bright, warm.b * bright).linear_to_srgb())
	image.generate_mipmaps()
	return image


## How bright the picture is at a point (-1 to 1 each way), 0 to 1.
static func light_at(look: Dictionary, at: Vector2, noise: FastNoiseLite) -> float:
	var far: float = at.length()
	if far >= EDGE:
		return 0.0
	var angle: float = at.angle()
	var core: float = look["core"]
	var bright: float = exp(-pow(far / core, 2.0))
	# The pool is a little uneven, as a cheap mirror makes it.
	var uneven: float = 1.0 + 0.16 * noise.get_noise_2d(cos(angle) * 2.2 + far * 3.0, sin(angle) * 2.2)
	var feet: float = 1.0 + DOWN * smoothstep(0.12, 0.5, at.y)
	bright = maxf(bright, float(look["pool"]) * (1.0 - smoothstep(0.24, 0.88, far)) * uneven * feet)
	for ring: float in look["rings"]:
		var broken: float = clampf(0.62 + 0.9 * noise.get_noise_2d(cos(angle) * 3.1 + ring * 9.0, sin(angle) * 3.1), 0.05, 1.0)
		bright += float(look["ring"]) * exp(-pow((far - ring) / 0.045, 2.0)) * broken
	# The wire of the bulb: a short streak across the pool, a little aside.
	var streak: Vector2 = (at - Vector2(0.06, -0.3)).rotated(0.5)
	bright += float(look["filament"]) * exp(-pow(streak.x / 0.035, 2.0)) * (1.0 - smoothstep(0.1, 0.2, absf(streak.y)))
	bright *= 1.0 - 0.75 * (1.0 - smoothstep(float(look["holder"]) * 0.6, float(look["holder"]) + 0.001, far)) * float(float(look["holder"]) > 0.0)
	return clampf(bright * (1.0 - smoothstep(EDGE - 0.08, EDGE, far)), 0.0, 1.0)


## A friend's beam seen from aside: a pale bar in the air that goes with the light (its child: gone when it is out).
static func bar(light: SpotLight3D) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.name = "Bar"
	var form: CylinderMesh = CylinderMesh.new()
	form.top_radius = 0.03
	form.bottom_radius = BAR_WIDTH
	form.height = BAR_LENGTH
	form.radial_segments = 10
	form.rings = 1
	form.cap_top = false
	form.cap_bottom = false
	made.mesh = form
	made.material_override = MapDress.beam_material(light.light_color, BAR_POWER)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = 60.0
	# The light looks down its own -Z; the narrow end of the cone (its top) stands in the lens.
	made.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.0, -BAR_LENGTH / 2.0))
	light.add_child(made)
	return made
