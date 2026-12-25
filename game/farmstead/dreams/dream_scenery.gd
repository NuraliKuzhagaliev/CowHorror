@abstract
class_name DreamScenery
extends RefCounted
## One of the four worlds of the dreams: what stands in each 16 m piece of its endless ground, and the quiet stretch it
## starts with. Everything comes from the seed and the place alone, so whoever goes back finds the same things. After the
## artist's generator (docs/reference/artist_v15/godot/dream_world.gd); one subclass for each world.

const PIECE: float = 16.0
const CELL: float = 4.0
const WALK: float = 1.9
## Things stand at least this far from the edge of a hole.
const FROM_EDGE: float = 1.2

var theme: StringName
var seed_value: int = 1
## Where the ground is missing.
var holes: DreamHoles
## Lamps made so far; the world takes them.
var lamps: Array[OmniLight3D] = []
## Set by `build_intro`: the ways of the friends (the middle, longest one first: Arman's) and where one sees that they
## are gone.
var routes: Array[DreamRoute] = []
var realize_at: Vector3 = Vector3.ZERO
var realize_radius: float = 3.0


static func create(theme_of: StringName, seed_number: int) -> DreamScenery:
	var scenery: DreamScenery
	match theme_of:
		&"bridge":
			scenery = DreamBridge.new()
		&"house":
			scenery = DreamHouse.new()
		&"field":
			scenery = DreamField.new()
		_:
			scenery = DreamTree.new()
	scenery.theme = theme_of
	scenery.seed_value = seed_number
	scenery.holes = DreamHoles.create(theme_of, seed_number, scenery.intro_area())
	return scenery


## The stretch of the start, which the pieces leave alone (x, z).
@abstract func intro_area() -> Rect2


## Fills one piece; `node` stands in its middle. Returns its ground.
@abstract func build_piece(build: DreamBuilder, node: Node3D, piece: Vector2i, rng: RandomNumberGenerator) -> DreamGround


@abstract func build_intro(build: DreamBuilder, node: Node3D, rng: RandomNumberGenerator) -> void


## Room for a thing at a place in the piece `node`: no hole within `margin`.
func has_floor(node: Node3D, at: Vector3, margin: float = FROM_EDGE) -> bool:
	return holes.distance(node.position.x + at.x, node.position.z + at.z) > margin


## A number from 0 to 99 that belongs to a place.
func roll(a: int, b: int, salt: int) -> int:
	return number(a, b, salt) % 100


func number(a: int, b: int, salt: int) -> int:
	return absi(hash(Vector4i(a, b, salt, seed_value)))


func in_intro(x: float, z: float, margin: float = 0.0) -> bool:
	return intro_area().grow(margin).has_point(Vector2(x, z))


func lamp(parent: Node3D, at: Vector3, colour: Color, energy: float, reach: float, fire: bool = false) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	light.light_cull_mask = DreamBuilder.LAYER
	# A camera leaves out lamps that are not on its layers, too.
	light.layers = DreamBuilder.LAYER
	light.shadow_enabled = false
	light.set_meta(&"energy", energy)
	light.set_meta(&"fire", fire)
	parent.add_child(light)
	lamps.append(light)


## A wall along z (at x = `across`) or along x, from `from` to `to`, with holes [from, to, low, high] measured from `from`.
static func wall(build: DreamBuilder, along_z: bool, across: float, from: float, to: float, height: float, half_thick: float, holes: Array[Vector4], material: StringName) -> void:
	var parts: Array[Vector4] = []
	var done: float = from
	for hole: Vector4 in holes:
		var a: float = from + hole.x
		var b: float = from + hole.y
		parts.append(Vector4(done, a, 0.0, height))
		parts.append(Vector4(a, b, 0.0, hole.z))
		parts.append(Vector4(a, b, hole.w, height))
		done = b
	parts.append(Vector4(done, to, 0.0, height))
	for part: Vector4 in parts:
		if part.y - part.x < 0.01 or part.w - part.z < 0.01:
			continue
		if along_z:
			build.box(Vector3(across - half_thick, part.z, part.x), Vector3(across + half_thick, part.w, part.y), material)
		else:
			build.box(Vector3(part.x, part.z, across - half_thick), Vector3(part.y, part.w, across + half_thick), material)


static func dead_tree(build: DreamBuilder, at: Vector3, rng: RandomNumberGenerator, size: float = 1.0) -> void:
	var height: float = 5.5 * size
	build.limb(at + Vector3.DOWN * 0.2, at + Vector3.UP * height, 0.34 * size, 0.17 * size, &"mat_tree_bark")
	build.wall_off(at + Vector3.UP * height * 0.5, Vector3(0.45 * size, height, 0.45 * size))
	for k: int in 5:
		var angle: float = rng.randf() * TAU
		var from: float = height * rng.randf_range(0.45, 0.95)
		var length: float = rng.randf_range(1.2, 2.6) * size
		var way: Vector3 = Vector3(cos(angle), rng.randf_range(0.2, 0.7), sin(angle)).normalized()
		build.branch(at + Vector3.UP * from, way, length * 1.3, 0.11 * size, &"mat_tree_bark", rng)
	build.branch(at + Vector3.UP * (height - 0.1), Vector3.UP, 2.2 * size, 0.17 * size, &"mat_tree_bark", rng)


static func scarecrow(build: DreamBuilder, at: Vector3) -> void:
	build.box(at + Vector3(-0.05, 0.0, -0.05), at + Vector3(0.05, 2.4, 0.05), &"mat_wood_planks", 1.0)
	build.box(at + Vector3(-0.8, 1.75, -0.04), at + Vector3(0.8, 1.83, 0.04), &"mat_wood_planks", 1.0, false)
	build.box(at + Vector3(-0.32, 1.0, -0.15), at + Vector3(0.32, 1.85, 0.15), &"mat_bloody_clothes", 1.0, false)
	build.box(at + Vector3(-0.16, 1.9, -0.16), at + Vector3(0.16, 2.25, 0.16), &"mat_hay", 1.0, false)


## Arman's camera on its tripod.
static func tripod(build: DreamBuilder, at: Vector3) -> void:
	for leg: int in 3:
		var angle: float = leg * TAU / 3.0
		var foot: Vector3 = at + Vector3(cos(angle) * 0.34, 0.0, sin(angle) * 0.34)
		build.limb(foot, at + Vector3.UP * 1.3, 0.025, 0.02, &"mat_metal_rust")
	build.box(at + Vector3(-0.12, 1.3, -0.07), at + Vector3(0.12, 1.46, 0.07), &"mat_pickup_body", 1.0, false)
	build.box(at + Vector3(0.08, 1.46, 0.0), at + Vector3(0.10, 1.48, 0.02), &"dream_fire", 1.0, false)
