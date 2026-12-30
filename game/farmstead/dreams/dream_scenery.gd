@abstract
class_name DreamScenery
extends RefCounted
## One of the four worlds of the dreams: what stands in each 16 m piece of its endless ground, and the quiet stretch it
## starts with. Everything comes from the seed and the place alone, so whoever goes back finds the same things. After the
## artist's generator (docs/reference/artist_v15/godot/dream_world.gd); one subclass for each world.

const PIECE: float = 16.0
const CELL: float = 4.0
const WALK: float = 1.9
## How much larger than life Arman's camera stands in a dream (`tripod`).
const CAMERA_SIZE: float = 1.6
## Its plate over the ground.
const CAMERA_HIGH: float = 1.32
## Things stand at least this far from the edge of a hole.
const FROM_EDGE: float = 1.2
## Where the traps of the open worlds stand: in every so many-th piece (z) along a slant of x and y.
const TRAPS: Dictionary[StringName, Vector3i] = {&"bridge": Vector3i(3, 1, 7), &"tree": Vector3i(3, 1, 8), &"field": Vector3i(3, 4, 13)}
## No nearer to the start than this.
const TRAP_FROM_INTRO: float = 9.0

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
## All lamps are out now (DreamWorld): under the doors it is dark too.
var is_dark: bool = false
## A trap has the sleeper (DreamTrap): the world is another one, without end, and `clearing` is its middle.
var is_swallowed: bool = false
var clearing: Vector3 = Vector3.INF
## What the traps are made of, by their pieces: the wells under the bridge, the rings in the corn.
var wells: Dictionary[Vector2i, Node3D] = {}
var rings: Dictionary[Vector2i, Node3D] = {}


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
	scenery.holes.is_trap = scenery.is_trap_piece
	return scenery


## The stretch of the start, which the pieces leave alone (x, z).
@abstract func intro_area() -> Rect2


## Says what fills one piece, step by step (DreamPiece.then); its node stands in its middle.
@abstract func plan_piece(piece: DreamPiece) -> void


@abstract func build_intro(build: DreamBuilder, node: Node3D, rng: RandomNumberGenerator) -> void


## Room for a thing at a place in the piece `node`: no hole within `margin`.
func has_floor(node: Node3D, at: Vector3, margin: float = FROM_EDGE) -> bool:
	return holes.distance(node.position.x + at.x, node.position.z + at.z) > margin


## Whether a trap stands in this piece (DreamTrap).
func is_trap_piece(piece: Vector2i) -> bool:
	if not TRAPS.has(theme) or in_intro(piece.x * PIECE, piece.y * PIECE, TRAP_FROM_INTRO):
		return false
	var every: Vector3i = TRAPS[theme]
	return posmod(piece.x * every.x + piece.y * every.y + number(0, 0, 61), every.z) == 0


## A long corridor or a straight path, in which the horizon leans (DreamHorizon).
func is_long(_at: Vector3) -> bool:
	return false


## A number from 0 to 99 that belongs to a place.
func roll(a: int, b: int, salt: int) -> int:
	return number(a, b, salt) % 100


func number(a: int, b: int, salt: int) -> int:
	return absi(hash(Vector4i(a, b, salt, seed_value)))


func in_intro(x: float, z: float, margin: float = 0.0) -> bool:
	return intro_area().grow(margin).has_point(Vector2(x, z))


func lamp(parent: Node3D, at: Vector3, colour: Color, energy: float, reach: float, fire: bool = false) -> OmniLight3D:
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
	return light


## A wall along z (at x = `across`) or along x, from `from` to `to`, with holes [from, to, low, high] measured from `from`.
static func wall(build: DreamBuilder, along_z: bool, across: float, from: float, to: float, height: float, half_thick: float, holes: Array[Vector4], material: StringName, tile: float = 2.0) -> void:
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
			build.box(Vector3(across - half_thick, part.z, part.x), Vector3(across + half_thick, part.w, part.y), material, tile)
		else:
			build.box(Vector3(part.x, part.z, across - half_thick), Vector3(part.y, part.w, across + half_thick), material, tile)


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


## A scarecrow in a ragged coat, its face of sackcloth to -Z, all in one (`DreamCrow` is one that moves).
static func scarecrow(build: DreamBuilder, at: Vector3) -> void:
	crow_post(build, at)
	crow_coat(build, at)
	crow_head(build, at + DreamCrow.NECK)
	crow_mouth(build, at + DreamCrow.NECK + CROW_MOUTH)


static func crow_post(build: DreamBuilder, at: Vector3) -> void:
	const POST: StringName = &"mat_wood_planks"
	build.limb(at + Vector3(0.0, -0.1, 0.06), at + Vector3(0.03, 2.2, 0.05), 0.06, 0.045, POST)
	build.limb(at + Vector3(-0.86, 1.74, 0.0), at + Vector3(0.86, 1.84, 0.02), 0.045, 0.04, POST)


static func crow_coat(build: DreamBuilder, at: Vector3) -> void:
	const COAT: StringName = &"mat_bloody_clothes"
	for rag: int in 7:
		var one: Vector3 = Vector3(cos(TAU * rag / 7.0), 0.0, sin(TAU * rag / 7.0))
		var next: Vector3 = Vector3(cos(TAU * (rag + 1) / 7.0), 0.0, sin(TAU * (rag + 1) / 7.0))
		var low: float = 0.55 + 0.35 * float((rag * 5) % 4) / 3.0
		var u: float = rag * 0.3
		build.face(COAT, at + one * Vector3(0.4, 0.0, 0.27) + Vector3.UP * low, at + next * Vector3(0.4, 0.0, 0.27) + Vector3.UP * (low + 0.12),
			at + next * Vector3(0.22, 0.0, 0.13) + Vector3.UP * 1.86, at + one * Vector3(0.22, 0.0, 0.13) + Vector3.UP * 1.86, (one + next).normalized(),
			PackedVector2Array([Vector2(u, 1.2), Vector2(u + 0.3, 1.2), Vector2(u + 0.3, 0.0), Vector2(u, 0.0)]))
	for side: float in [-1.0, 1.0]:
		for front: float in [-1.0, 1.0]:
			build.face(COAT, at + Vector3(side * 0.8, 1.33, 0.04 * front), at + Vector3(side * 0.2, 1.43, 0.11 * front), at + Vector3(side * 0.2, 1.86, 0.09 * front),
				at + Vector3(side * 0.8, 1.87, 0.04 * front), Vector3.BACK * front, PackedVector2Array([Vector2(0.0, 0.6), Vector2(0.5, 0.6), Vector2(0.5, 0.0), Vector2.ZERO]))
		for straw: int in 4:
			build.limb(at + Vector3(side * 0.82, 1.82, 0.0), at + Vector3(side * (1.0 + 0.05 * straw), 1.72 - 0.09 * straw, 0.07 * (straw - 1.5)), 0.014, 0.005, &"mat_hay")


## The head over the neck `at`: a pale stuffed face that stands out in front, round it a dark hood, a hat.
static func crow_head(build: DreamBuilder, at: Vector3) -> void:
	const SACK: StringName = &"dream_sack"
	const HOOD: StringName = &"dream_hood"
	build.box(at + Vector3(-0.175, -0.04, -0.06), at + Vector3(0.175, 0.43, 0.17), HOOD, 0.4, false)
	build.limb(at + Vector3(0.0, 0.4, 0.05), at + Vector3(0.05, 0.68, 0.12), 0.25, 0.04, HOOD)
	# The face bulges: a smaller square in front of a larger one, and the slopes between them.
	const BACK_TO: float = -0.06
	const FRONT_TO: float = -0.2
	var back: Array[Vector2] = [Vector2(-0.15, 0.0), Vector2(0.15, 0.0), Vector2(0.16, 0.4), Vector2(-0.16, 0.4)]
	var front: Array[Vector2] = [Vector2(-0.1, 0.03), Vector2(0.09, 0.02), Vector2(0.115, 0.36), Vector2(-0.12, 0.35)]
	var uv: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in front:
		uv.append(corner * 2.0)
	build.face(SACK, _on_face(at, front[0], FRONT_TO), _on_face(at, front[1], FRONT_TO), _on_face(at, front[2], FRONT_TO), _on_face(at, front[3], FRONT_TO), Vector3.FORWARD, uv)
	for side: int in 4:
		var next: int = (side + 1) % 4
		var out: Vector2 = (back[side] + back[next]) / 2.0 - Vector2(0.0, 0.2)
		build.face(SACK, _on_face(at, back[side], BACK_TO), _on_face(at, back[next], BACK_TO), _on_face(at, front[next], FRONT_TO), _on_face(at, front[side], FRONT_TO),
			Vector3(out.x, out.y, -0.12).normalized(), PackedVector2Array([Vector2.ZERO, Vector2(0.6, 0.0), Vector2(0.6, 0.3), Vector2(0.0, 0.3)]))
	for eye: float in [-0.062, 0.058]:
		var middle: Vector2 = Vector2(eye, 0.245 + eye * 0.12)
		build.face(&"dream_dark", _on_face(at, middle + Vector2(-0.036, -0.04), -0.205), _on_face(at, middle + Vector2(0.034, -0.05), -0.205),
			_on_face(at, middle + Vector2(0.04, 0.036), -0.205), _on_face(at, middle + Vector2(-0.03, 0.045), -0.205), Vector3.FORWARD, uv)


## The middle of the mouth, from the neck.
const CROW_MOUTH: Vector3 = Vector3(0.0, 0.115, -0.205)


## A slit a little askew, sewn over with three stitches.
static func crow_mouth(build: DreamBuilder, at: Vector3) -> void:
	var blank: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	build.face(&"dream_dark", at + Vector3(-0.075, -0.008, 0.0), at + Vector3(0.07, -0.014, 0.0), at + Vector3(0.062, 0.014, 0.0), at + Vector3(-0.065, 0.01, 0.0), Vector3.FORWARD, blank)
	for stitch: int in 3:
		var x: float = -0.042 + stitch * 0.04
		build.face(&"dream_sack", at + Vector3(x, -0.017, -0.003), at + Vector3(x + 0.007, -0.017, -0.003), at + Vector3(x + 0.012, 0.017, -0.003), at + Vector3(x + 0.004, 0.017, -0.003), Vector3.FORWARD, blank)


static func _on_face(at: Vector3, place: Vector2, z: float) -> Vector3:
	return at + Vector3(place.x, place.y, z)


## The three legs under Arman's camera.
static func tripod(build: DreamBuilder, at: Vector3) -> void:
	const IRON: StringName = &"mat_metal_rust"
	for leg: int in 3:
		var way: Vector3 = Vector3(cos(leg * TAU / 3.0 + 0.5), 0.0, sin(leg * TAU / 3.0 + 0.5))
		build.limb(at + way * 0.46, at + way * 0.04 + Vector3.UP * 1.3, 0.02, 0.024, IRON)
		build.limb(at + way * 0.28 + Vector3.UP * 0.5, at + Vector3.UP * 0.62, 0.012, 0.012, IRON)
	build.limb(at + Vector3.UP * 0.6, at + Vector3.UP * CAMERA_HIGH, 0.02, 0.02, IRON)


## The camera itself on its plate `top`, the lens to -Z: a long dark barrel, and in it the glass, the brightest thing of all.
## Its little screen is folded in: at the side it would take the eye off the lens. Larger than it was in life.
static func camera(build: DreamBuilder, top: Vector3, size: float = CAMERA_SIZE) -> void:
	const BODY: StringName = &"dream_camera"
	build.box(top + Vector3(-0.055, 0.0, -0.1) * size, top + Vector3(0.055, 0.13, 0.17) * size, BODY, 1.0, false)
	build.box(top + Vector3(-0.066, 0.02, -0.05) * size, top + Vector3(-0.055, 0.115, 0.12) * size, &"mat_metal_rust", 1.0, false)
	build.box(top + Vector3(-0.02, 0.13, -0.08) * size, top + Vector3(0.02, 0.165, 0.09) * size, BODY, 1.0, false)
	# The barrel in rings, the shade in front of the glass wider than all.
	build.limb(top + Vector3(0.0, 0.067, -0.09) * size, top + Vector3(0.0, 0.067, -0.2) * size, 0.062 * size, 0.062 * size, &"dream_dark")
	build.limb(top + Vector3(0.0, 0.067, -0.2) * size, top + Vector3(0.0, 0.067, -0.27) * size, 0.07 * size, 0.088 * size, BODY)
	build.turned_to(top + Vector3(0.0, 0.067, -0.272) * size, 0.076 * size, &"dream_dark")
	build.turned_to(top + Vector3(0.0, 0.067, -0.275) * size, 0.058 * size, &"dream_lens")
	build.box(top + Vector3(0.02, 0.13, 0.05) * size, top + Vector3(0.045, 0.148, 0.075) * size, &"dream_recording", 1.0, false)
