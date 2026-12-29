class_name DreamTrapCorn
extends DreamTrap
## By the trees: a wall of very dense corn. Whoever goes in has it on all sides, without end. Over its tops one sees a huge dry
## tree with a lantern: that is where one must go, without looking away. Who turns away finds the tree somewhere else.

const TREE_FROM: float = 38.0
const THERE: float = 6.0
## Nearer than this the tree stays where it is.
const HOLDS_FROM: float = 11.0
const LOOKING: float = 0.5
const MOVES_AFTER: float = 0.55
const LEAPS: Vector2 = Vector2(7.0, 13.0)
const PATCH: float = 4.6
const CLEARING: float = 5.0
const LANTERN: Vector3 = Vector3(2.4, 5.2, 0.6)

var _tree: Node3D
var _unseen: float = 0.0
var _leaps_in: float = 0.0


func _takes() -> bool:
	var off: Vector3 = _in_piece()
	return off.is_finite() and absf(off.x) < PATCH and absf(off.z) < PATCH


func _enter() -> void:
	_unseen = 0.0
	_leaps_in = LEAPS.x
	world.scenery.is_swallowed = true
	_tree = Node3D.new()
	_tree.name = "FarTree"
	world.add_child(_tree)
	var trunk: Node3D = Node3D.new()
	trunk.position = -DreamTree.TREE_AT
	_tree.add_child(trunk)
	var build: DreamBuilder = DreamBuilder.new()
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 4
	DreamTree.huge_tree(build, dice)
	# The lantern on a branch is seen over the tops from afar.
	var lantern: Vector3 = DreamTree.TREE_AT + LANTERN
	build.limb(DreamTree.TREE_AT + Vector3.UP * (LANTERN.y + 0.9), lantern + Vector3.UP * 0.9, 0.16, 0.06, DreamTree.BARK)
	build.limb(lantern + Vector3.UP * 0.9, lantern + Vector3.UP * 0.5, 0.012, 0.012, &"lamp_cord")
	build.lantern(lantern, 2.6)
	world.show_built(build, trunk)
	world.scenery.lamp(_tree, LANTERN, Color(1.0, 0.62, 0.3), 2.2, 13.0)
	_place_tree(world.walker.position + world.walker.forward().rotated(Vector3.UP, randf_range(-0.6, 0.6)) * TREE_FROM)
	world.renew()


func _place_tree(at: Vector3) -> void:
	_tree.position = DreamWay.flat(at)
	world.scenery.clearing = _tree.position


func _hold(delta: float) -> void:
	var to: Vector3 = DreamWay.flat(_tree.position - world.walker.position)
	if to.length() < THERE:
		_go_out()
		return
	if to.length() > HOLDS_FROM:
		_unseen = _unseen + delta if world.walker.forward().dot(to.normalized()) < LOOKING else 0.0
		if _unseen > MOVES_AFTER:
			_unseen = 0.0
			var before: Vector3 = _tree.position
			_place_tree(world.walker.position + to.normalized().rotated(Vector3.UP, randf_range(1.3, TAU - 1.3)) * minf(to.length() + 3.0, TREE_FROM))
			world.renew_near(before)
			world.renew_near(_tree.position)
			world.sound.emit(&"crack", _tree.position + Vector3.UP * 3.0)
	_leaps_in -= delta
	if _leaps_in > 0.0:
		return
	_leaps_in = randf_range(LEAPS.x, LEAPS.y)
	if randf() < 0.45:
		# Out of the side: it makes one turn round.
		leapt.emit(Vector3.INF)
	else:
		var side: float = 1.9 if randf() < 0.5 else -1.9
		world.sound.emit(&"corn", world.walker.position + world.walker.forward().rotated(Vector3.UP, side) * 5.0 + Vector3.UP)


## At the trunk: the corn is gone, there are only the fields.
func _go_out() -> void:
	blinked.emit()
	world.scenery.is_swallowed = false
	world.scenery.holes.spare(world.walker.position)
	_tree.queue_free()
	_tree = null
	world.renew()
	_let_go()


## Soil, and stalk by stalk, just higher than the eyes. `is_free` says where none stands (a place of the dream -> bool).
static func dense(piece: DreamPiece, is_free: Callable) -> void:
	const ROWS: int = 30
	const AT_ONCE: int = 5
	piece.then(func() -> void: piece.build.box(Vector3(-8.0, -0.3, -8.0), Vector3(8.0, 0.0, 8.0), &"mat_field_soil", 3.0))
	for row: int in range(0, ROWS, AT_ONCE):
		piece.then(_rows.bind(piece.build, piece.node, piece.rng, is_free, row, row + AT_ONCE))


static func _rows(build: DreamBuilder, node: Node3D, rng: RandomNumberGenerator, is_free: Callable, first: int, end: int) -> void:
	const HALF: float = DreamScenery.PIECE / 2.0
	for row: int in range(first, end):
		var z: float = -HALF + 0.27 + row * 0.53
		var x: float = -HALF + rng.randf_range(0.0, 0.4)
		while x < HALF:
			var foot: Vector3 = Vector3(x, -0.05, z + rng.randf_range(-0.15, 0.15))
			if not bool(is_free.call(node.position + foot)):
				build.card(foot, rng.randf() * PI, rng.randf_range(1.0, 1.35), rng.randf_range(1.95, 2.3), DreamField.CORN, Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15)), 0.8)
			x += rng.randf_range(0.8, 1.05)


## The patch in the fields (`is_swallowed` false), or the corn on all sides.
static func plan_piece(piece: DreamPiece, scenery: DreamScenery) -> void:
	dense(piece, func(at: Vector3) -> bool: return scenery.is_swallowed and DreamWay.flat(at - scenery.clearing).length() < CLEARING)
