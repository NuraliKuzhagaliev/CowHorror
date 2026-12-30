class_name DreamFrightHanging
extends DreamFright
## By the trees: a branch creaks over them, and one of the friends falls out of the tree head first on a rope, his face to
## theirs, and is pulled up again.

const NEAR: float = 6.5
const CREAKS: float = 0.35
const STRIKES: float = 1.7
const WAITS: float = 4.0
const HOLDS: float = 0.8
const FALLS_FROM: float = 3.4
const ROPE: float = 5.0

var _tree: Vector3
var _one: DreamFigure
var _lunge: DreamLunge


func prepare() -> void:
	_one = hide_away(DreamFigure.hollow(a_friend())) as DreamFigure
	var rope: DreamBuilder = DreamBuilder.new()
	# He hangs by his feet: what is below them is over him.
	rope.limb(Vector3(0.0, 0.1, 0.0), Vector3(0.0, -ROPE, 0.0), 0.02, 0.02, &"mat_hay")
	rope.commit(_one, DreamKit.materials())
	_lunge = DreamLunge.create(world, _one, DreamLunge.PERSON)
	_lunge.hangs = true
	add_child(_lunge)


func may_begin() -> bool:
	var trees: Dictionary[Vector2i, Vector3] = (world.scenery as DreamTree).trees
	for piece: Vector2i in trees:
		if gap(trees[piece]) < NEAR and gap(trees[piece]) > 1.2:
			_tree = trees[piece]
			return true
	return false


func begin() -> void:
	ears.silence(STRIKES + 1.5)


func advance(delta: float) -> bool:
	if has_struck:
		return not _lunge.is_there()
	if clock >= CREAKS and clock - delta < CREAKS:
		ears.play(&"creak", feet().lerp(_tree, 0.4) + Vector3.UP * 4.0)
	if clock >= STRIKES and DreamLunge.has_room(world):
		strike(_lunge, eyes() + world.walker.forward() * 0.5 + Vector3.UP * FALLS_FROM, HOLDS, 0.6, Hit.VOICE)
	return clock > WAITS and not has_struck


func leave() -> void:
	_lunge.stop()
