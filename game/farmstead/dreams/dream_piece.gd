class_name DreamPiece
extends RefCounted
## One piece of a dream's ground that is being made, in small steps: a whole one costs more than a frame has, so far ones are
## made over a few ticks (DreamWorld). The steps run in their order whatever the pace: the dice fall alike.

var place: Vector2i
## Stands in the world from the start, but is not seen before all is done.
var node: Node3D
var build: DreamBuilder
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var ground: DreamGround = DreamGround.whole()

var _steps: Array[Callable] = []
var _next: int = 0


static func create(at: Vector2i) -> DreamPiece:
	var piece: DreamPiece = DreamPiece.new()
	piece.place = at
	piece.node = Node3D.new()
	piece.node.name = "Piece_%d_%d" % [at.x, at.y]
	piece.node.position = Vector3(at.x, 0.0, at.y) * DreamScenery.PIECE
	piece.node.visible = false
	piece.build = DreamBuilder.new(piece.node.position)
	return piece


## The next step of the work: something of a few milliseconds at most.
func then(step: Callable) -> void:
	_steps.append(step)


## Goes on for so many microseconds, one step at least. Returns whether all is done.
func work(microseconds: int) -> bool:
	var until: int = Time.get_ticks_usec() + microseconds
	while _next < _steps.size():
		_steps[_next].call()
		_next += 1
		if Time.get_ticks_usec() >= until:
			break
	return _next >= _steps.size()


func finish() -> void:
	while _next < _steps.size():
		_steps[_next].call()
		_next += 1
	# The steps hold this piece, and it holds them.
	_steps.clear()
	node.visible = true


## It is not wanted any more.
func drop() -> void:
	_steps.clear()
	node.queue_free()
