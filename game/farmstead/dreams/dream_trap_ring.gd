class_name DreamTrapRing
extends DreamTrap
## In the corn: a trampled ring with a lantern, scarecrows round it. Every path out of it leads into it again, and while one
## does not look the scarecrows come nearer. Out of it leads only this: to go backwards, a dozen metres, and never to take
## one's eyes from the lantern.

const CROWS: int = 8
const RING: float = 7.0
const OUT_FROM: float = 12.5
const TAKES_FROM: float = 3.6
const TRAMPLED: float = 5.6
const PATH_HALF: float = 1.2
## The rings lie so far apart (two pieces).
const APART: float = 2.0 * DreamScenery.PIECE
const FACING: float = 0.7
const FORGIVES: float = 0.3
const COMES: float = 0.55
const NEAREST: float = 2.0
const TOUCHES: float = 1.15
## The lantern, and how it burns while one goes right.
const FLAME: Color = Color(1.0, 0.66, 0.34)
const BURNS: Vector2 = Vector2(1.0, 1.9)

## How often a path has led back into the ring.
var loops: int = 0

var _middle: Vector3 = Vector3.ZERO
var _off: PackedFloat32Array = PackedFloat32Array()
var _holds: bool = false
var _slips: float = 0.0


func _takes() -> bool:
	var off: Vector3 = _in_piece()
	return off.is_finite() and Vector2(off.x, off.z).length() < TAKES_FROM


func _enter() -> void:
	var piece: Vector2i = DreamWorld.piece_of(world.walker.position)
	_middle = Vector3(piece.x, 0.0, piece.y) * DreamScenery.PIECE
	loops = 0
	_holds = false
	_slips = 0.0
	_step_back()
	world.scenery.is_swallowed = true
	world.scenery.clearing = _middle
	world.go_dark(0.35)
	world.renew()


func _step_back() -> void:
	_off.resize(CROWS)
	_off.fill(RING)


func _hold(delta: float) -> void:
	var feet: Vector3 = DreamWay.flat(world.walker.position)
	var off: Vector3 = feet - _middle
	var nearest: Vector3 = _middle + Vector3(roundf(off.x / APART), 0.0, roundf(off.z / APART)) * APART
	if nearest != _middle:
		loops += 1
		_middle = nearest
	var to: Vector3 = _middle - feet
	var far: float = to.length()
	var is_facing: bool = far < 0.6 or world.walker.forward().dot(to.normalized()) > FACING
	if far < TRAMPLED:
		_holds = true
		_slips = 0.0
	else:
		_slips = maxf(_slips + (-delta if is_facing else delta), 0.0)
		_holds = _holds and _slips <= FORGIVES
	_come_nearer(delta, feet, far)
	_show(feet, far)
	if _holds and far > OUT_FROM:
		_go_out()


func _come_nearer(delta: float, feet: Vector3, far: float) -> void:
	for crow: int in CROWS:
		var way: Vector3 = _middle + _place(crow) - feet
		if way.length() > 0.01 and world.walker.forward().dot(way.normalized()) > 0.45:
			continue
		if far < RING + 1.0:
			_off[crow] = maxf(_off[crow] - COMES * delta, NEAREST)
			if way.length() < TOUCHES:
				leapt.emit(_middle + _place(crow))
				_step_back()
				return


func _place(crow: int) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, TAU * (crow + 0.5) / CROWS) * _off[crow]


## All the rings are the same one.
func _show(feet: Vector3, far: float) -> void:
	for piece: Vector2i in world.scenery.rings.keys():
		if not is_instance_valid(world.scenery.rings[piece]):
			world.scenery.rings.erase(piece)
			continue
		var ring: Node3D = world.scenery.rings[piece]
		(ring.get_meta(&"lamp") as OmniLight3D).set_meta(&"energy", BURNS.y if _holds and far > TRAMPLED else BURNS.x)
		for crow: int in CROWS:
			var one: Node3D = ring.get_child(crow) as Node3D
			one.position = _place(crow)
			# Those that have moved look at the sleeper now.
			var look: Vector3 = feet - _middle - one.position if _off[crow] < RING - 0.05 else -one.position
			one.rotation.y = atan2(-look.x, -look.z)


func _go_out() -> void:
	blinked.emit()
	world.scenery.is_swallowed = false
	world.scenery.holes.spare(world.walker.position)
	world.renew()
	_let_go()


# ---- the pieces ------------------------------------------------------------------------------------------------

## The ring in the labyrinth, or one of the endless ones, or the corn and the paths between them.
static func build_piece(build: DreamBuilder, scenery: DreamScenery, node: Node3D, piece: Vector2i, rng: RandomNumberGenerator) -> DreamGround:
	var middle: Vector3 = scenery.clearing if scenery.is_swallowed else node.position
	build.box(Vector3(-8.0, -0.3, -8.0), Vector3(8.0, 0.0, 8.0), &"mat_field_soil", 3.0)
	DreamTrapCorn.dense(build, node, rng, func(at: Vector3) -> bool:
		var off: Vector2 = Vector2(absf(wrapf(at.x - middle.x, -APART / 2.0, APART / 2.0)), absf(wrapf(at.z - middle.z, -APART / 2.0, APART / 2.0)))
		return off.x < PATH_HALF or off.y < PATH_HALF or off.length() < TRAMPLED)
	var from: Vector3 = (node.position - middle) / APART
	if from.is_equal_approx(from.round()):
		scenery.rings[piece] = _ring(build, scenery, node)
	return DreamGround.whole()


static func _ring(build: DreamBuilder, scenery: DreamScenery, node: Node3D) -> Node3D:
	const IRON: StringName = &"mat_metal_rust"
	build.limb(Vector3(0.0, -0.1, 0.0), Vector3(0.05, 2.1, 0.0), 0.05, 0.04, &"mat_wood_planks")
	build.limb(Vector3(0.05, 2.05, 0.0), Vector3(0.42, 2.12, 0.0), 0.03, 0.025, &"mat_wood_planks")
	build.limb(Vector3(0.4, 2.1, 0.0), Vector3(0.4, 1.95, 0.0), 0.006, 0.006, IRON)
	build.lantern(Vector3(0.4, 1.75, 0.0))
	build.wall_off(Vector3.UP, Vector3(0.12, 2.0, 0.12))
	var ring: Node3D = Node3D.new()
	ring.name = "Ring"
	node.add_child(ring)
	for crow: int in CROWS:
		var one: Node3D = Node3D.new()
		one.position = Vector3.RIGHT.rotated(Vector3.UP, TAU * (crow + 0.5) / CROWS) * RING
		one.rotation.y = atan2(one.position.x, one.position.z)
		ring.add_child(one)
		var straw: DreamBuilder = DreamBuilder.new()
		DreamScenery.scarecrow(straw, Vector3.ZERO)
		straw.commit(one, DreamKit.materials())
	ring.set_meta(&"lamp", scenery.lamp(node, Vector3(0.4, 1.75, 0.0), FLAME, BURNS.x, 10.0))
	return ring
