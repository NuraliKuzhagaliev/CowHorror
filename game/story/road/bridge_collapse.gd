class_name BridgeCollapse
extends Node
## The narrow edge of the broken bridge. As the first one walks along it, a few crumbs of it break off and fall into
## the river, with dust, a crash and a jolt of the camera for whoever is close. When the whole team has jumped down to
## the sunken far span, the edge itself falls piece by piece, from the jump back to their own bank: there is no way back.
## Nobody can die of it: the crumbs carry nothing, and the edge waits until nobody is on it. The host decides; all show it.

signal collapsed
## The narrow edge is falling: nobody can go back.
signal way_back_gone

## Model coordinates: whoever is on the deck past this line, between these X, sets it off.
const TRIGGER_X: Vector2 = Vector2(1498.0, 1508.0)
const TRIGGER_Z: Vector2 = Vector2(-11.5, 5.0)
const DECK_Y: float = 8.0
const CHUNKS: String = "bridge_fall_chunk_*"
## Seconds between one piece letting go and the next.
const STAGGER: float = 0.18
const PIECES: String = "event_bridge_collapse_*"
const PIECE_STAGGER: float = 0.22
## Model coordinates: past this Z, below this height, one has jumped down to the far span.
const LANDED_Z: float = 0.4
const LANDED_Y: float = 8.6
## The sunken span reaches a little further back beside the edge: there only its height tells it from the river bed.
const SPAN_Z: float = -2.4
const SPAN_Y: float = 6.0
## Model coordinates: a bike past this line and not across stands on what is going to fall.
const EDGE_Z: float = -19.5
const OVER_X: Vector2 = Vector2(1400.0, 1990.0)
## All of them down there for this long before it falls. A bike somebody left behind is waited for a little longer.
const LANDED_SECONDS: float = 1.2
const BIKE_SECONDS: float = 25.0
## Where the edge was, once it is gone: an invisible stop for whoever would step back off the far span (model coordinates).
const GATE: AABB = AABB(Vector3(1502.3, 6.6, -1.75), Vector3(2.6, 4.0, 0.2))
## The bikes they are still short of then are found at the foot of the hill (model coordinates).
const HILL_FOOT: Vector3 = Vector3(1494.5, 0.1, 50.0)
## The night is too dark to see the edge go: while it falls a weak moonlight reaches its pieces only (model coordinates).
const FILL_AT: Vector3 = Vector3(1497.5, 14.5, 3.0)
const FILL_RANGE: float = 34.0
const FILL_ENERGY: float = 2.6
const FILL_FADE: float = 0.4
const FALL_SECONDS: float = 2.2
const GRAVITY: float = 9.8
const SHAKE_REACH: float = 12.0
const SHAKE: float = 0.7

var has_fallen: bool = false
var is_way_back_gone: bool = false

var _chunks: Array[Node3D] = []
var _pieces: Array[Node3D] = []
## The middle of each piece in its own coordinates: their origins are all at the model's origin.
var _middles: Array[Vector3] = []
var _dust: Array[CPUParticles3D] = []
var _narrator: StoryNarrator
var _friend: Node3D
var _gate: CollisionShape3D
var _fill: OmniLight3D
var _clock: float = 0.0
var _piece_clock: float = INF
var _over_for: float = 0.0


static func create(level: Node3D, narrator: StoryNarrator, friend: Node3D) -> BridgeCollapse:
	var made: BridgeCollapse = BridgeCollapse.new()
	made.name = "BridgeCollapse"
	made._narrator = narrator
	made._friend = friend
	var far: Node3D = level.get_node(^"RiversideFar") as Node3D
	for node: Node in far.find_children(CHUNKS, "", true, false):
		made._chunks.append(node as Node3D)
	for node: Node in far.find_children(PIECES, "MeshInstance3D", true, false):
		made._pieces.append(node as Node3D)
	# From the jump back to the team's own bank.
	made._pieces.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) > String(b.name))
	for piece: Node3D in made._pieces:
		made._middles.append((piece as MeshInstance3D).get_aabb().get_center())
	# In walking order, so the break runs along ahead of the walker.
	made._chunks.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) < String(b.name))
	level.add_child(made)
	return made


func _ready() -> void:
	set_process(false)
	for number: int in maxi(_chunks.size(), _pieces.size()):
		_dust.append(_make_dust())
	_build_gate()
	_build_fill()
	set_physics_process(multiplayer.is_server())
	multiplayer.peer_connected.connect(_on_peer)


func chunks() -> Array[Node3D]:
	return _chunks


func pieces() -> Array[Node3D]:
	return _pieces


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server() and has_fallen:
		_apply_gone.rpc_id(peer_id, is_way_back_gone)


func _physics_process(delta: float) -> void:
	if has_fallen:
		_watch_the_jump(delta)
		return
	var model: Transform3D = Transform3D(Basis(Vector3.UP, RiversideKit.TURN), RiversideKit.OFFSET).affine_inverse()
	for player: Player in Graybox.players(get_tree()):
		var at: Vector3 = model * player.global_position
		if at.y > DECK_Y and at.x > TRIGGER_X.x and at.x < TRIGGER_X.y and at.z > TRIGGER_Z.x and at.z < TRIGGER_Z.y:
			var edge: Vector3 = _chunks[_chunks.size() / 2].global_position
			_apply_fall.rpc()
			_narrator.cue(AiSfx.file("bridge_break"), edge + Vector3.DOWN * 3.0, 6.0, 1.0, 100.0)
			_narrator.player_line("FR_BRIDGE", player.global_position)
			return


@rpc("authority", "call_local", "reliable")
func _apply_fall() -> void:
	has_fallen = true
	_clock = 0.0
	set_process(true)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority() and player.global_position.distance_to(_chunks[0].global_position) < SHAKE_REACH:
			player.shake(SHAKE)
	collapsed.emit()


## Host: when everybody (and a bike for each) is down on the far span or beyond, the edge falls.
func _watch_the_jump(delta: float) -> void:
	if is_way_back_gone or _pieces.is_empty():
		return
	var team: Array[Player] = Graybox.players(get_tree())
	if team.is_empty() or not _has_landed(_friend.global_position) or not team.all(
			func(player: Player) -> bool: return _has_landed(player.global_position)):
		_over_for = 0.0
		return
	_over_for += delta
	# First those that stand on the edge: they cannot be left in the air.
	var left: Array[Vehicle] = []
	var on_edge: int = 0
	var across: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike == null:
			continue
		if _has_landed(bike.global_position):
			across += 1
		elif _is_on_edge(bike.global_position):
			left.push_front(bike)
			on_edge += 1
		else:
			left.append(bike)
	var missing: int = mini(team.size() - across, left.size())
	if _over_for < (LANDED_SECONDS if missing <= 0 else BIKE_SECONDS):
		return
	for number: int in maxi(missing, on_edge):
		left[number].return_to(RiversideKit.to_world(HILL_FOOT) + Vector3(-1.2 * number, 0.4, 0.0))
	_apply_way_back_gone.rpc()
	_narrator.cue(AiSfx.file("bridge_break"), _pieces[0].to_global(_middles[0]), 8.0, 0.8, 140.0)


static func _has_landed(world: Vector3) -> bool:
	var at: Vector3 = RiversideKit.to_model(world)
	var is_past: bool = at.z > LANDED_Z or at.z > SPAN_Z and at.y > SPAN_Y
	return is_past and at.y < LANDED_Y and at.x > OVER_X.x and at.x < OVER_X.y


static func _is_on_edge(world: Vector3) -> bool:
	var at: Vector3 = RiversideKit.to_model(world)
	return at.z > EDGE_Z and at.y > DECK_Y and at.x > OVER_X.x and at.x < OVER_X.y


@rpc("authority", "call_local", "reliable")
func _apply_way_back_gone() -> void:
	is_way_back_gone = true
	_piece_clock = 0.0
	_set_edge_solid(false)
	set_process(true)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority() and player.global_position.distance_to(_pieces[0].to_global(_middles[0])) < SHAKE_REACH * 2.0:
			player.shake(SHAKE)
	way_back_gone.emit()


func _build_gate() -> void:
	_gate = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = GATE.size
	_gate.shape = box
	_gate.disabled = true
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Gate"
	body.add_child(_gate)
	add_child(body)
	body.global_transform = Transform3D(Basis(Vector3.UP, RiversideKit.TURN), RiversideKit.to_world(GATE.get_center()))


func _build_fill() -> void:
	_fill = OmniLight3D.new()
	_fill.name = "MoonFill"
	_fill.light_color = Color(0.62, 0.72, 0.95)
	_fill.light_specular = 0.0
	_fill.light_volumetric_fog_energy = 0.0
	_fill.omni_range = FILL_RANGE
	_fill.visible = false
	FigureLight.limit(_fill)
	add_child(_fill)
	_fill.global_position = RiversideKit.to_world(FILL_AT)
	for shown: Node3D in _pieces + (Array(_dust, TYPE_OBJECT, &"Node3D", null) as Array[Node3D]):
		(shown as VisualInstance3D).layers |= FigureLight.LAYER


func _set_edge_solid(solid: bool) -> void:
	_gate.set_deferred(&"disabled", solid)
	for piece: Node3D in _pieces:
		for node: Node in piece.find_children("*", "CollisionShape3D", true, false):
			(node as CollisionShape3D).set_deferred(&"disabled", not solid)


@rpc("authority", "call_remote", "reliable")
func _apply_gone(way_back_too: bool) -> void:
	has_fallen = true
	for chunk: Node3D in _chunks:
		chunk.visible = false
	if way_back_too:
		is_way_back_gone = true
		_set_edge_solid(false)
		for piece: Node3D in _pieces:
			piece.visible = false
		way_back_gone.emit()


func _process(delta: float) -> void:
	var before: float = _clock
	_clock += delta
	var falling: bool = false
	for index: int in _chunks.size():
		var chunk: Node3D = _chunks[index]
		var now: float = _clock - index * STAGGER
		if now < FALL_SECONDS:
			falling = true
		if now <= 0.0 or not chunk.visible:
			continue
		if before - index * STAGGER <= 0.0:
			_dust[index].global_position = chunk.global_position
			_dust[index].emitting = true
		var step: float = now - maxf(before - index * STAGGER, 0.0)
		# Down, out over the hole (towards -X of the model) and turning over.
		chunk.global_position += (Vector3.DOWN * GRAVITY * now + Vector3.LEFT.rotated(Vector3.UP, RiversideKit.TURN) * 0.6) * step
		chunk.rotate_object_local(Vector3.BACK, 2.4 * step)
		chunk.visible = now < FALL_SECONDS
	if _drop_pieces(delta) or falling:
		return
	set_process(false)


## The edge, piece by piece: each tips over and goes down into the river. True while some of it still falls.
func _drop_pieces(delta: float) -> bool:
	if not is_way_back_gone:
		return false
	var before: float = _piece_clock
	_piece_clock += delta
	var last: float = FALL_SECONDS + (_pieces.size() - 1) * PIECE_STAGGER
	_fill.light_energy = FILL_ENERGY * minf(clampf(_piece_clock / FILL_FADE, 0.0, 1.0), clampf((last - _piece_clock) / FILL_FADE, 0.0, 1.0))
	_fill.visible = _fill.light_energy > 0.0
	var falling: bool = false
	for index: int in _pieces.size():
		var piece: Node3D = _pieces[index]
		var now: float = _piece_clock - index * PIECE_STAGGER
		falling = falling or now < FALL_SECONDS
		if now <= 0.0 or not piece.visible:
			continue
		var middle: Vector3 = piece.to_global(_middles[index])
		if before - index * PIECE_STAGGER <= 0.0:
			_dust[index].global_position = middle
			_dust[index].restart()
		var step: float = now - maxf(before - index * PIECE_STAGGER, 0.0)
		var lean: Vector3 = Vector3(sin(index * 2.4), 0.25, cos(index * 1.7)).normalized()
		# Turned about its own middle, not about the far-off origin of the model.
		var turned: Basis = Basis(lean, 0.7 * step)
		var moved: Vector3 = middle + Vector3.DOWN * GRAVITY * now * step
		piece.global_transform = Transform3D(turned, moved) * Transform3D(Basis.IDENTITY, -middle) * piece.global_transform
		piece.visible = now < FALL_SECONDS
	return falling


## A short burst of concrete dust where a piece broke off: one for each piece, made with the level (making the first one
## in the middle of the fall froze the picture).
func _make_dust() -> CPUParticles3D:
	var dust: CPUParticles3D = CPUParticles3D.new()
	var grain: QuadMesh = QuadMesh.new()
	grain.size = Vector2(0.14, 0.14)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = Color(0.42, 0.4, 0.37)
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	grain.material = look
	dust.mesh = grain
	dust.amount = 28
	dust.lifetime = 1.1
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.35
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.6
	dust.gravity = Vector3(0.0, -2.5, 0.0)
	dust.emitting = false
	add_child(dust)
	return dust
