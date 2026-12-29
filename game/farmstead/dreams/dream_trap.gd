@abstract
class_name DreamTrap
extends Node3D
## In every dream there is a place that draws one in and leads astray (the artist's sheet of 2026-12-29). It costs nothing of
## the scale, but the place goes on rotting meanwhile, and the marks of the way wait. Each world has its own.

signal entered
signal left
## Something leaps at the sleeper (DreamScares.leap): from there, or from the side (Vector3.INF).
signal leapt(from: Vector3)
## The eyes fall shut for a moment: what is around them is another place then.
signal blinked

## After one has got out, no trap takes them for so long.
const LEAVES_ALONE: float = 20.0

var world: DreamWorld
var is_in: bool = false

var _rests: float = 0.0


static func create(in_world: DreamWorld) -> DreamTrap:
	var trap: DreamTrap
	match in_world.scenery.theme:
		&"bridge":
			trap = DreamTrapStairs.new()
		&"house":
			trap = DreamTrapRoom.new()
		&"field":
			trap = DreamTrapRing.new()
		_:
			trap = DreamTrapCorn.new()
	trap.name = "Trap"
	trap.world = in_world
	return trap


## One tick inside.
@abstract func _hold(delta: float) -> void


## Whether the sleeper has just walked into it.
@abstract func _takes() -> bool


func _enter() -> void:
	pass


func _physics_process(delta: float) -> void:
	if world.walker == null or world.walker.frozen:
		return
	_rests = maxf(_rests - delta, 0.0)
	if is_in:
		_hold(delta)
	elif _rests <= 0.0 and _takes():
		is_in = true
		_enter()
		entered.emit()


func _let_go() -> void:
	is_in = false
	_rests = LEAVES_ALONE
	left.emit()


## The piece of the world the sleeper stands in, if it is a trap, and where they stand in it.
func _in_piece() -> Vector3:
	var at: Vector3 = world.walker.position
	var piece: Vector2i = DreamWorld.piece_of(at)
	if not world.scenery.is_trap_piece(piece) or world.scenery.is_swallowed:
		return Vector3.INF
	return at - Vector3(piece.x, 0.0, piece.y) * DreamScenery.PIECE
