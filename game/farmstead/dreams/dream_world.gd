class_name DreamWorld
extends Node3D
## The endless ground of one dream, made round the sleeper piece by piece from the seed (DreamScenery) and taken away
## behind them. It also keeps the lamps (they die away, tremble, burn) and the last solid spot under the sleeper's feet.

signal fell

## Pieces kept round the sleeper, and how many are made in one tick.
const REACH: int = 3
const NEAR_LAMPS: float = 26.0
const FALL_DEPTH: float = -14.0
const START_AT: Vector3 = Vector3(0.0, 0.05, 8.5)
## Bodies of the dream's things are on the layer of the world.
const SOLID: int = 1

var scenery: DreamScenery
var walker: DreamWalker
var pressure: float = 0.0

var _materials: Dictionary[StringName, Material] = {}
var _pieces: Dictionary[Vector2i, Node3D] = {}
var _grounds: Dictionary[Vector2i, DreamGround] = {}
var _safe: Vector3 = START_AT
var _look_in: float = 0.0
var _dark_for: float = 0.0
var _clock: float = 0.0


static func create(theme: StringName, seed_value: int) -> DreamWorld:
	var world: DreamWorld = DreamWorld.new()
	world.name = "World"
	world.scenery = DreamScenery.create(theme, seed_value)
	return world


func _ready() -> void:
	_materials = DreamKit.materials()
	var intro: Node3D = Node3D.new()
	intro.name = "Intro"
	add_child(intro)
	var build: DreamBuilder = DreamBuilder.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = scenery.seed_value * 31 + 7
	scenery.build_intro(build, intro, rng)
	build.commit(intro, _materials)
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			_build(Vector2i(x, z))


static func piece_of(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / DreamScenery.PIECE), roundi(at.z / DreamScenery.PIECE))


func piece_count() -> int:
	return _pieces.size()


func _build(piece: Vector2i) -> void:
	var node: Node3D = Node3D.new()
	node.name = "Piece_%d_%d" % [piece.x, piece.y]
	node.position = Vector3(piece.x, 0.0, piece.y) * DreamScenery.PIECE
	add_child(node)
	_pieces[piece] = node
	var build: DreamBuilder = DreamBuilder.new(node.position)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = scenery.number(piece.x, piece.y, 77)
	_grounds[piece] = scenery.build_piece(build, node, piece, rng)
	build.commit(node, _materials)


func _physics_process(delta: float) -> void:
	_clock += delta
	if walker == null:
		return
	var at: Vector3 = walker.position
	_follow(piece_of(at))
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.5
		if walker.is_on_floor():
			_safe = at
		for lamp: OmniLight3D in _lamps():
			lamp.visible = lamp.global_position.distance_to(walker.global_position) < NEAR_LAMPS
	if at.y < FALL_DEPTH:
		fell.emit()
	_burn(delta)


## One new piece a tick, the nearest first; those left far behind go.
func _follow(here: Vector2i) -> void:
	var nearest: Vector2i = Vector2i.MAX
	var best: int = 1 << 30
	for z: int in range(-REACH, REACH + 1):
		for x: int in range(-REACH, REACH + 1):
			var piece: Vector2i = here + Vector2i(x, z)
			var gap: int = x * x + z * z
			if gap < best and not _pieces.has(piece):
				best = gap
				nearest = piece
	if best < 1 << 30:
		_build(nearest)
	for piece: Vector2i in _pieces.keys():
		if maxi(absi(piece.x - here.x), absi(piece.y - here.y)) > REACH + 1:
			_pieces[piece].queue_free()
			_pieces.erase(piece)
			_grounds.erase(piece)


func _lamps() -> Array[OmniLight3D]:
	var alive: Array[OmniLight3D] = []
	for index: int in range(scenery.lamps.size() - 1, -1, -1):
		if is_instance_valid(scenery.lamps[index]):
			alive.append(scenery.lamps[index])
		else:
			scenery.lamps.remove_at(index)
	return alive


## The lamps go out for a while.
func go_dark(seconds: float) -> void:
	_dark_for = maxf(_dark_for, seconds)


func _burn(delta: float) -> void:
	_dark_for = maxf(_dark_for - delta, 0.0)
	for lamp: OmniLight3D in _lamps():
		if not lamp.visible:
			continue
		var full: float = lamp.get_meta(&"energy")
		var share: float = 1.0
		if _dark_for > 0.0:
			share = 0.0 if fmod(_clock * 13.0 + absf(lamp.position.x), 1.0) < 0.85 else 0.3
		elif bool(lamp.get_meta(&"fire")):
			share = 0.8 + 0.25 * sin(_clock * 9.0 + lamp.position.z) + 0.1 * sin(_clock * 23.0)
		elif pressure > 0.3:
			share = 1.0 if fmod(_clock * (2.0 + 6.0 * pressure) + absf(lamp.position.z), 1.0) > 0.15 * pressure else 0.1
		lamp.light_energy = full * share


## The dream spits the sleeper back onto solid ground.
func return_to_safe() -> void:
	walker.place(_safe + Vector3.UP * 0.1)


## Nothing solid between two places (both in this dream's space).
func is_clear(from: Vector3, to: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(to_global(from), to_global(to), SOLID)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func has_ground(at: Vector3) -> bool:
	return not is_clear(at + Vector3.UP, at + Vector3.DOWN * 1.5)


## Ground that is there now and no hole, `margin` metres round this place.
func is_ground(at: Vector3, margin: float) -> bool:
	var piece: Vector2i = piece_of(at)
	if not _grounds.has(piece):
		return false
	return _grounds[piece].is_solid(at.x - piece.x * DreamScenery.PIECE, at.z - piece.y * DreamScenery.PIECE, margin)


## Whether the sleeper sees somebody who stands at `at`: before their eyes and not wholly behind something.
func sees(at: Vector3) -> bool:
	var eyes: Vector3 = walker.position + Vector3.UP * DreamWalker.EYE
	var to: Vector3 = (at - walker.position) * Vector3(1.0, 0.0, 1.0)
	if to.length() > 2.5 and walker.forward().dot(to.normalized()) < 0.35:
		return false
	var side: Vector3 = Vector3(-to.z, 0.0, to.x).normalized() * 0.34
	for part: Vector3 in [Vector3.UP, side + Vector3.UP, -side + Vector3.UP, Vector3.UP * 1.7]:
		if is_clear(eyes, at + part):
			return true
	return false
