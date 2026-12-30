class_name DreamCreature
extends Node3D
## The one who is always behind the sleeper (after the artist's stand-in of map set v25): thin and stooped, the skull of a cow
## with one horn broken off, arms to the ground, rags. It has no eyes, only holes. It looks to -Z. Moved by code, by twelve
## pictures a second, as everything in a dream. `DreamFollower` leads it.

const BONE: StringName = &"creature_bone"
const FLESH: StringName = &"creature_flesh"
const CLOTH: StringName = &"creature_cloth"
const HOLE: StringName = &"dream_dark"
const PICTURES_A_SECOND: float = 12.0
## Radians of the step for a metre of way.
const STRIDE: float = 3.4
## How far the skull hangs when it stares: a little, so that the holes are seen and the open mouth too.
const STARES: float = -0.72

## 0 it stands, 1 it runs; 0 the jaw is shut, 1 wide open; 1 the arms are stretched out to the front.
var pace: float = 0.0
var jaw: float = 0.0
var reach: float = 0.0

var _phase: float = 0.0
var _clock: float = 0.0
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _spine: Node3D
var _head: Node3D
var _jaw: Node3D


func _init() -> void:
	name = "Creature"
	_spine = _part(self, Vector3(0.0, 1.02, 0.12), _build_trunk)
	for side: float in [-1.0, 1.0]:
		var hip: Node3D = _part(self, Vector3(side * 0.11, 1.0, 0.12), func(build: DreamBuilder) -> void:
			build.limb(Vector3.ZERO, Vector3(side * 0.02, -0.5, -0.06), 0.075, 0.045, FLESH))
		_hips.append(hip)
		_knees.append(_part(hip, Vector3(side * 0.02, -0.5, -0.06), func(build: DreamBuilder) -> void:
			build.limb(Vector3.ZERO, Vector3(0.0, -0.47, 0.08), 0.05, 0.03, FLESH)
			build.limb(Vector3(0.0, -0.46, 0.09), Vector3(0.0, -0.5, -0.17), 0.04, 0.02, BONE)))
		var shoulder: Node3D = _part(_spine, Vector3(side * 0.24, 0.62, -0.08), func(build: DreamBuilder) -> void:
			build.limb(Vector3.ZERO, Vector3(side * 0.07, -0.55, 0.02), 0.055, 0.035, FLESH))
		_shoulders.append(shoulder)
		_elbows.append(_part(shoulder, Vector3(side * 0.07, -0.55, 0.02), _build_forearm))
	_head = _part(_spine, Vector3(0.0, 0.8, -0.27), _build_skull)
	_jaw = _part(_head, Vector3(0.0, -0.06, 0.02), _build_jaw)
	_pose()


static func _part(parent: Node3D, at: Vector3, build_it: Callable) -> Node3D:
	var part: Node3D = Node3D.new()
	part.position = at
	parent.add_child(part)
	var build: DreamBuilder = DreamBuilder.new()
	build_it.call(build)
	build.commit(part, DreamKit.materials())
	return part


## Hips, ribs, the hump, the ridge of the back, rags.
static func _build_trunk(build: DreamBuilder) -> void:
	build.limb(Vector3(0.0, -0.06, 0.0), Vector3(0.0, 0.3, 0.05), 0.15, 0.11, FLESH)
	build.limb(Vector3(0.0, 0.28, 0.05), Vector3(0.0, 0.62, -0.05), 0.13, 0.19, FLESH)
	build.limb(Vector3(0.0, 0.6, -0.05), Vector3(0.0, 0.78, -0.24), 0.2, 0.11, FLESH)
	for rib: int in 5:
		var y: float = 0.3 + rib * 0.075
		for side: float in [-1.0, 1.0]:
			var bend: Vector3 = Vector3(side * 0.2, y, 0.02 - rib * 0.03)
			build.limb(Vector3(side * 0.05, y + 0.03, 0.14 - rib * 0.02), bend, 0.016, 0.014, BONE)
			build.limb(bend, Vector3(side * 0.05, y - 0.05, -0.13 - rib * 0.02), 0.014, 0.01, BONE)
	for knob: int in 7:
		build.limb(Vector3(0.0, 0.05 + knob * 0.1, 0.13 - knob * 0.018), Vector3(0.0, 0.1 + knob * 0.1, 0.21 - knob * 0.02), 0.028, 0.006, BONE)
	var whole: PackedVector2Array = PackedVector2Array([Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, Vector2.ZERO])
	for rag: int in 6:
		var one: Vector2 = Vector2.from_angle(TAU * rag / 6.0)
		var next: Vector2 = Vector2.from_angle(TAU * rag / 6.0 + 1.1)
		build.face(CLOTH, Vector3(one.x * 0.26, -0.62 - 0.12 * (rag % 3), one.y * 0.2 + 0.03), Vector3(next.x * 0.26, -0.55, next.y * 0.2 + 0.03),
			Vector3(next.x * 0.17, 0.12, next.y * 0.13 + 0.03), Vector3(one.x * 0.17, 0.12, one.y * 0.13 + 0.03), Vector3(one.x, 0.0, one.y), whole)
	build.face(CLOTH, Vector3(-0.24, 0.2, 0.2), Vector3(0.22, 0.12, 0.2), Vector3(0.2, 0.74, 0.06), Vector3(-0.22, 0.72, 0.06), Vector3.BACK, whole)


## A bare bone and four long fingers.
static func _build_forearm(build: DreamBuilder) -> void:
	build.limb(Vector3.ZERO, Vector3(0.0, -0.62, -0.05), 0.036, 0.024, BONE)
	for finger: int in 4:
		var x: float = (finger - 1.5) * 0.045
		build.limb(Vector3(x * 0.4, -0.61, -0.05), Vector3(x, -0.76, -0.09), 0.013, 0.011, BONE)
		build.limb(Vector3(x, -0.76, -0.09), Vector3(x * 1.2, -0.92, -0.05), 0.011, 0.003, BONE)


static func _build_skull(build: DreamBuilder) -> void:
	_hull(build, [[0.13, 0.07, 0.13, 0.095, 0.05, 0.055, -0.05], [-0.05, 0.085, 0.175, 0.185, 0.095, 0.085, -0.06], [-0.135, 0.04, 0.1, 0.066, -0.005, 0.06, -0.085],
		[-0.33, 0.036, 0.03, 0.06, -0.035, 0.046, -0.1], [-0.44, 0.033, -0.028, 0.051, -0.07, 0.04, -0.112], [-0.468, 0.02, -0.046, 0.034, -0.074, 0.026, -0.1]],
		{Vector2i(1, 0): 0.66, Vector2i(1, 4): 0.66})
	_nose(build)
	build.limb(Vector3(0.1, 0.11, 0.02), Vector3(0.32, 0.17, 0.0), 0.042, 0.032, BONE)
	build.limb(Vector3(0.32, 0.17, 0.0), Vector3(0.44, 0.38, -0.06), 0.032, 0.006, BONE)
	build.limb(Vector3(-0.1, 0.11, 0.02), Vector3(-0.25, 0.15, 0.01), 0.042, 0.034, BONE)
	for tooth: int in 6:
		var x: float = -0.034 + tooth * 0.0136
		build.limb(Vector3(x, -0.1, -0.44), Vector3(x * 1.1, -0.142 + 0.012 * (tooth % 2), -0.45), 0.009, 0.004, BONE)
		for side: float in [-1.0, 1.0]:
			var z: float = -0.18 - tooth * 0.042
			build.limb(Vector3(side * 0.052, -0.085 - tooth * 0.003, z), Vector3(side * 0.05, -0.122 - tooth * 0.003 + 0.01 * (tooth % 2), z), 0.015, 0.008, BONE)


## Two black slits, a bridge of bone between them. They lie a hair above the bone, whose upper side is level across.
static func _nose(build: DreamBuilder) -> void:
	const ABOVE: float = 0.006
	# From the forehead to the mouth: z, then the inner and the outer edge.
	const EDGES: Array[Vector3] = [Vector3(-0.265, 0.006, 0.01), Vector3(-0.33, 0.004, 0.02), Vector3(-0.385, 0.005, 0.029), Vector3(-0.432, 0.01, 0.018)]
	# The upper side of the skull there: z and height.
	const TOP: Array[Vector2] = [Vector2(-0.135, 0.1), Vector2(-0.33, 0.03), Vector2(-0.44, -0.028)]
	var blank: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	for part: int in EDGES.size() - 1:
		var high: Vector3 = EDGES[part]
		var low: Vector3 = EDGES[part + 1]
		var y_high: float = _height_on(TOP, high.x) + ABOVE
		var y_low: float = _height_on(TOP, low.x) + ABOVE
		for side: float in [-1.0, 1.0]:
			build.face(HOLE, Vector3(side * high.y, y_high, high.x), Vector3(side * high.z, y_high, high.x), Vector3(side * low.z, y_low, low.x),
				Vector3(side * low.y, y_low, low.x), Vector3.UP, blank)


static func _height_on(line: Array[Vector2], z: float) -> float:
	for index: int in line.size() - 1:
		if z >= line[index + 1].x:
			return lerpf(line[index].y, line[index + 1].y, inverse_lerp(line[index].x, line[index + 1].x, z))
	return line[-1].y


static func _build_jaw(build: DreamBuilder) -> void:
	_hull(build, [[0.0, 0.05, -0.02, 0.066, -0.06, 0.045, -0.1], [-0.22, 0.036, -0.055, 0.05, -0.08, 0.03, -0.105], [-0.41, 0.03, -0.085, 0.042, -0.1, 0.024, -0.118]], {})
	for tooth: int in 5:
		var x: float = -0.028 + tooth * 0.014
		build.limb(Vector3(x, -0.088, -0.4), Vector3(x * 1.1, -0.05 - 0.008 * (tooth % 2), -0.415), 0.009, 0.004, BONE)


## A faceted tube along Z of six-cornered rings: [z, half width and height of the top, of the middle, of the foot]. In some
## of its faces (ring, face) is a hole of this size: the sockets, black inside.
static func _hull(build: DreamBuilder, rings: Array[Array], holes: Dictionary[Vector2i, float]) -> void:
	var corners: Array[PackedVector3Array] = []
	for ring: Array in rings:
		var z: float = ring[0]
		corners.append(PackedVector3Array([Vector3(ring[1], ring[2], z), Vector3(ring[3], ring[4], z), Vector3(ring[5], ring[6], z), Vector3(-float(ring[5]), ring[6], z), Vector3(-float(ring[3]), ring[4], z), Vector3(-float(ring[1]), ring[2], z)]))
	for ring: int in corners.size() - 1:
		var core: Vector3 = Vector3(0.0, (corners[ring][1].y + corners[ring + 1][1].y) / 2.0, (corners[ring][0].z + corners[ring + 1][0].z) / 2.0)
		for side: int in 6:
			var quad: PackedVector3Array = PackedVector3Array([corners[ring][side], corners[ring][(side + 1) % 6], corners[ring + 1][(side + 1) % 6], corners[ring + 1][side]])
			var middle: Vector3 = (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
			var out: Vector3 = (quad[2] - quad[0]).cross(quad[3] - quad[1]).normalized()
			out *= 1.0 if out.dot(middle - core) > 0.0 else -1.0
			var uv: PackedVector2Array = PackedVector2Array()
			for corner: int in 4:
				uv.append(Vector2(side * 0.17 + (0.17 if corner in [1, 2] else 0.0), -quad[corner].z * 1.6))
			build.face(BONE, quad[0], quad[1], quad[2], quad[3], out, uv)
			var hole: float = holes.get(Vector2i(ring, side), 0.0)
			if hole > 0.0:
				# Drawn a hair above the bone: black without a gleam, that reads as a hole.
				for corner: int in 4:
					quad[corner] = middle + (quad[corner] - middle) * hole + out * 0.004
				build.face(HOLE, quad[0], quad[1], quad[2], quad[3], out, uv)
	for end: int in [0, corners.size() - 1]:
		var ring: PackedVector3Array = corners[end]
		var out: Vector3 = Vector3.BACK if end == 0 else Vector3.FORWARD
		var uv: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(0.0, 0.1), Vector2(0.2, 0.1), Vector2(0.2, 0.0)])
		build.face(BONE, ring[0], ring[1], ring[4], ring[5], out, uv)
		build.face(BONE, ring[1], ring[2], ring[3], ring[4], out, uv)


## Where its face is now, in the world.
func face() -> Vector3:
	return _head.to_global(Vector3(0.0, 0.0, -0.2))


## It has gone so many metres.
func walk(metres: float) -> void:
	_phase += metres * STRIDE
	pace = 1.0


func _process(delta: float) -> void:
	_clock += delta
	pace = move_toward(pace, 0.0, delta * 3.0)
	_pose()


func _pose() -> void:
	var time: float = floorf(_clock * PICTURES_A_SECOND) / PICTURES_A_SECOND
	var step: float = floorf(_phase * 5.0) / 5.0
	for side: int in 2:
		var at: float = step + side * PI
		_hips[side].rotation.x = sin(at) * 0.75 * pace - 0.12
		_knees[side].rotation.x = -maxf(0.0, sin(at + 1.2)) * pace - 0.1
		_shoulders[side].rotation.x = lerpf(-sin(at) * 0.5 * pace - 0.25 + sin(time * 1.3 + side) * 0.05, 1.35, reach)
		_elbows[side].rotation.x = lerpf(0.35 + 0.1 * sin(time * 2.1 + side * 2.0), 0.2, reach)
	_spine.rotation.x = -0.12 - 0.22 * pace - 0.25 * reach + sin(time * 1.9) * 0.03
	_head.rotation = Vector3(lerpf(0.15, 0.18, reach) + sin(time * 1.9) * 0.06, sin(time * 0.7) * 0.12, sin(time * 0.9) * 0.16 + (0.35 if fmod(time, 5.3) < 0.18 else 0.0))
	if jaw > 0.3:
		# The skull straight at them, only tilted: both holes, the teeth and the gap under them.
		_head.rotation = Vector3(lerpf(_head.rotation.x, STARES, jaw) - _spine.rotation.x, 0.0, 0.16 + sin(time * 0.9) * 0.05)
	_jaw.rotation.x = -0.12 - jaw * 0.85
