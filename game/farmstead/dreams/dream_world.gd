class_name DreamWorld
extends Node3D
## The endless ground of one dream, made round the sleeper piece by piece from the seed (DreamScenery) and taken away
## behind them. It also keeps the lamps (they die away, tremble, burn) and the last solid spot under the sleeper's feet.

class Rotting:
	extends RefCounted
	var mesh: MeshInstance3D
	var middle: Vector3
	var rot: float = 0.0

	func show_rot(share: float) -> void:
		rot = share
		mesh.set_instance_shader_parameter(&"rot", share)


signal fell
## Something of the world is heard: a name of DreamEars.NOISES, where.
signal sound(what: StringName, at: Vector3)

## Pieces kept round the sleeper. Far ones are begun so many ticks apart, and made for so many microseconds a tick: a whole
## piece costs 5 to 20 milliseconds.
const REACH: int = 3
const BUILD_EVERY: int = 3
const BUILD_FOR: int = 1500
const NEAR_LAMPS: float = 26.0
const FALL_DEPTH: float = -14.0
## The rot is looked after so often (seconds). What the sleeper looks at, or stands on, rots no faster than this (per second);
## what lies behind their back further off than this jumps to where it should be at once.
const ROT_EVERY: float = 0.25
const ROT_IN_SIGHT: float = 0.045
const ROT_BEHIND_FROM: float = 9.0
## Meshes that look alike and must rot alike, or one would see that they are not one and the same (a group).
const ROTS_ALIKE: StringName = &"dream_rots_alike"
## In the corn without end one does not see further than so many pieces.
const REACH_SWALLOWED: int = 2
const GLOOM_IN: float = 12.0
## A lamp that somebody has put out (`put_out`).
const OUT: StringName = &"out"
const START_AT: Vector3 = Vector3(0.0, 0.05, 8.5)
## Bodies of the dream's things are on the layer of the world.
const SOLID: int = 1

var scenery: DreamScenery
var walker: DreamWalker
var pressure: float = 0.0
## How much of the place should have rotted by now (0..1, DreamScale.rot).
var rot: float = 0.0
## Below this the sleeper has fallen out of the world.
var falls_from: float = FALL_DEPTH

## All lamps are out until this is taken back, and how far the dark is there (0..1): the air has no light either then.
var is_black: bool = false
var gloom: float = 0.0
var least_gloom: float = 0.0

## Made while the game goes on: at first only what is under the sleeper's feet, then a piece each tick (`stands`).
var is_gentle: bool = false

var _materials: Dictionary[StringName, Material] = {}
var _pieces: Dictionary[Vector2i, Node3D] = {}
var _grounds: Dictionary[Vector2i, DreamGround] = {}
var _safe: Vector3 = START_AT
var _look_in: float = 0.0
var _dark_for: float = 0.0
var _clock: float = 0.0
var _intro: Node3D
var _glow: float = 1.0
var _rotting: Array[Rotting] = []
var _rot_for: float = 0.0
var _rot_alike: float = 0.0
var _end: Node3D
## Pieces that stand, but are to be another thing now.
var _stale: Dictionary[Vector2i, bool] = {}
var _builds_in: int = 0
## The piece in work (null: none).
var _work: DreamPiece


static func create(theme: StringName, seed_value: int) -> DreamWorld:
	var world: DreamWorld = DreamWorld.new()
	world.name = "World"
	world.scenery = DreamScenery.create(theme, seed_value)
	return world


func _exit_tree() -> void:
	_leave_work()
	DreamKit.light_lamps(1.0)


func _ready() -> void:
	_materials = DreamKit.materials()
	_intro = Node3D.new()
	_intro.name = "Intro"
	add_child(_intro)
	var build: DreamBuilder = DreamBuilder.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = scenery.seed_value * 31 + 7
	scenery.build_intro(build, _intro, rng)
	show_built(build, _intro)
	if is_gentle:
		_build(piece_of(START_AT))
	else:
		for z: int in range(-1, 2):
			for x: int in range(-1, 2):
				_build(Vector2i(x, z))
	if scenery.theme == &"house":
		_end = _build_end()
		add_child(_end)


## Where the pieces end the corridors must not open into the sky: a black fence as high as a room, round all that is built.
func _build_end() -> Node3D:
	const FAR: float = (REACH + 0.5) * DreamScenery.PIECE - 0.5
	var end: Node3D = Node3D.new()
	end.name = "End"
	var build: DreamBuilder = DreamBuilder.new()
	for side: float in [-FAR, FAR]:
		build.box(Vector3(side - 0.1, 0.0, -FAR), Vector3(side + 0.1, DreamHouse.HEIGHT, FAR), &"dream_dark", 1.0, false)
		build.box(Vector3(-FAR, 0.0, side - 0.1), Vector3(FAR, DreamHouse.HEIGHT, side + 0.1), &"dream_dark", 1.0, false)
	build.commit(end, _materials)
	return end


static func piece_of(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / DreamScenery.PIECE), roundi(at.z / DreamScenery.PIECE))


## All that is round the sleeper is there.
func stands() -> bool:
	return not _lacks_near(piece_of(walker.position))


func piece_count() -> int:
	return _pieces.size()


## Makes the mesh of something that stands in the world and rots with it.
func show_built(build: DreamBuilder, node: Node3D) -> void:
	build.commit(node, _materials)
	if node.is_inside_tree():
		_let_rot(node)
	else:
		node.ready.connect(_let_rot.bind(node), CONNECT_ONE_SHOT)


## Everything that is seen of a thing rots from now on, as far gone as the place is.
func _let_rot(node: Node3D) -> void:
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = found as MeshInstance3D
		if mesh.material_override != null:
			continue
		var one: Rotting = Rotting.new()
		one.mesh = mesh
		one.middle = to_local(mesh.global_transform * mesh.get_aabb().get_center())
		one.show_rot(rot)
		_rotting.append(one)


## It goes by jerks: slowly before the eyes, all at once behind the back. Who turns round finds another wall.
func _spread_rot(delta: float) -> void:
	_rot_for += delta
	if _rot_for < ROT_EVERY:
		return
	var look: Vector3 = walker.forward()
	_rot_alike = minf(rot, _rot_alike + ROT_IN_SIGHT * _rot_for)
	for index: int in range(_rotting.size() - 1, -1, -1):
		var one: Rotting = _rotting[index]
		if not is_instance_valid(one.mesh) or one.mesh.is_queued_for_deletion():
			_rotting.remove_at(index)
			continue
		if one.mesh.is_in_group(ROTS_ALIKE):
			one.show_rot(_rot_alike)
			continue
		if one.rot >= rot:
			continue
		var to: Vector3 = (one.middle - walker.position) * Vector3(1.0, 0.0, 1.0)
		var is_behind: bool = to.length() > ROT_BEHIND_FROM and look.dot(to.normalized()) < 0.0
		one.show_rot(rot if is_behind else minf(rot, one.rot + ROT_IN_SIGHT * _rot_for))
	_rot_for = 0.0


## A whole piece at once.
func _build(place: Vector2i) -> void:
	_put(_begin(place))


## A piece of which nothing is made yet.
func _begin(place: Vector2i) -> DreamPiece:
	var piece: DreamPiece = DreamPiece.create(place)
	add_child(piece.node)
	piece.rng.seed = scenery.number(place.x, place.y, 77)
	scenery.plan_piece(piece)
	piece.then(func() -> void: show_built(piece.build, piece.node))
	return piece


## What is still to be made of it, at once; from now on it is there, in the place of an older one.
func _put(piece: DreamPiece) -> void:
	var place: Vector2i = piece.place
	if _pieces.has(place):
		_pieces[place].queue_free()
		# What is there no more must not hold the feet, nor be in the way of the new one.
		for body: Node in _pieces[place].find_children("*", "StaticBody3D", true, false):
			(body as StaticBody3D).collision_layer = 0
		_pieces[place].visible = false
	_stale.erase(place)
	piece.finish()
	_pieces[place] = piece.node
	_grounds[place] = piece.ground


func _leave_work() -> void:
	if _work != null:
		_work.drop()
		_work = null


func _physics_process(delta: float) -> void:
	_clock += delta
	if walker == null:
		return
	var at: Vector3 = walker.position
	_go_on_building(piece_of(at))
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.5
		if walker.is_on_floor():
			_safe = at
		for lamp: OmniLight3D in _lamps():
			lamp.visible = lamp.global_position.distance_to(walker.global_position) < NEAR_LAMPS
	if at.y < falls_from:
		fell.emit()
	_burn(delta)
	_spread_rot(delta)


func _go_on_building(here: Vector2i) -> void:
	_builds_in -= 1
	if _lacks_near(here):
		_follow(here, true)
	elif _work != null:
		if _work.work(BUILD_FOR):
			_put(_work)
			_work = null
	elif _builds_in <= 0:
		_builds_in = BUILD_EVERY
		_follow(here, false)


## Something beside the sleeper is not made yet: that cannot wait.
func _lacks_near(here: Vector2i) -> bool:
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			var piece: Vector2i = here + Vector2i(x, z)
			if not _pieces.has(piece) or _stale.has(piece):
				return true
	return false


## One new piece at a time, the nearest first, begun or made `at_once`; those left far behind go.
func _follow(here: Vector2i, at_once: bool = true) -> void:
	if _end != null:
		_end.position = Vector3(here.x, 0.0, here.y) * DreamScenery.PIECE
	var nearest: Vector2i = Vector2i.MAX
	var best: int = 1 << 30
	var reach: int = REACH_SWALLOWED if scenery.is_swallowed else REACH
	for z: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var piece: Vector2i = here + Vector2i(x, z)
			var gap: int = x * x + z * z
			if gap < best and (not _pieces.has(piece) or _stale.has(piece)):
				best = gap
				nearest = piece
	if best < 1 << 30:
		if at_once:
			_make_anew(nearest)
		else:
			_leave_work()
			_work = _begin(nearest)
	for piece: Vector2i in _pieces.keys():
		if maxi(absi(piece.x - here.x), absi(piece.y - here.y)) > REACH + 1:
			_pieces[piece].queue_free()
			_pieces.erase(piece)
			_grounds.erase(piece)
			_stale.erase(piece)


func _make_anew(place: Vector2i) -> void:
	if _work != null and _work.place == place:
		_put(_work)
		_work = null
	else:
		_build(place)


## The world has become another one (a trap, or out of it): at once round the sleeper, then outwards.
func renew() -> void:
	# What is half made belongs to the world as it was.
	_leave_work()
	for piece: Vector2i in _pieces:
		_stale[piece] = true
	# The start of the dream stands in no piece.
	_intro.visible = not scenery.is_swallowed
	_intro.process_mode = Node.PROCESS_MODE_DISABLED if scenery.is_swallowed else Node.PROCESS_MODE_INHERIT
	var here: Vector2i = piece_of(walker.position)
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			_make_anew(here + Vector2i(x, z))


## The pieces round a place are to be made anew.
func renew_near(at: Vector3) -> void:
	_leave_work()
	for x: float in [-6.0, 6.0]:
		for z: float in [-6.0, 6.0]:
			var piece: Vector2i = piece_of(at + Vector3(x, 0.0, z))
			if _pieces.has(piece):
				_stale[piece] = true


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


## One lamp goes out, or burns again, and the bulb or tube of its piece with it.
func put_out(lamp: OmniLight3D, is_out: bool) -> void:
	if not is_instance_valid(lamp):
		return
	if is_out:
		lamp.set_meta(OUT, true)
	elif lamp.has_meta(OUT):
		lamp.remove_meta(OUT)
	var piece: Node3D = _pieces.get(piece_of(to_local(lamp.global_position)))
	if piece == null:
		return
	for child: Node in piece.get_children():
		var shown: MeshInstance3D = child as MeshInstance3D
		if shown == null or shown.mesh == null:
			continue
		for surface: int in shown.mesh.get_surface_count():
			for shining: StringName in DreamKit.SHINING:
				if shown.mesh.surface_get_material(surface) == _materials[shining]:
					shown.set_surface_override_material(surface, _materials[&"lamp_tube_dead"] if is_out else null)


func _burn(delta: float) -> void:
	_dark_for = maxf(_dark_for - delta, 0.0)
	var is_dark: bool = _dark_for > 0.0 or is_black
	gloom = move_toward(gloom, 1.0 if is_dark else least_gloom, delta * GLOOM_IN)
	var glow: float = 0.0 if is_dark else 1.0
	scenery.is_dark = is_dark
	if glow != _glow:
		_glow = glow
		DreamKit.light_lamps(glow)
	for lamp: OmniLight3D in _lamps():
		if not lamp.visible:
			continue
		var full: float = lamp.get_meta(&"energy")
		var share: float = 1.0
		if is_dark or lamp.has_meta(OUT):
			share = 0.0
		elif bool(lamp.get_meta(&"fire")):
			share = 0.8 + 0.25 * sin(_clock * 9.0 + lamp.position.z) + 0.1 * sin(_clock * 23.0)
		elif pressure > 0.3:
			# Out and on again is two changes of light: never more in a second.
			share = 1.0 if fmod(_clock * lerpf(0.4, 1.0, pressure) + absf(lamp.position.z), 1.0) > 0.18 * pressure else 0.1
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
