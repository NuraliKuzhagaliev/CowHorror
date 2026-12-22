class_name BridgeCollapse
extends Node
## The broken bridge of map set v15 (the artist's `event_bridge_sag`: 42 m of deck on a pier, hinged on the station's side).
## STANDING  whole; its far end hangs 2 m over the rest of the bridge
## CREAKING  somebody has walked onto it: it creaks and crumbs fall
## FALLING   somebody is near its end: the pier gives way and the end comes down on the far part; now one can run on
## SETTLED   everybody is on the far part: the near end slides off its support as well. The bridge stays standing,
##           crooked, with a step of 1.7 m and a wall behind them: there is no way back.
## The collapse itself kills nobody; stepping off the bridge does (FallWatch). The host decides when; every peer moves
## the same deck, its collision included, by the seconds since then, and whoever joins later is told both.

## The end of the deck is coming down.
signal collapsed
## Nobody can go back any more.
signal way_back_gone
## Host: the end has struck: the whole team is frightened out of its wits.
signal frightened

enum State { STANDING, CREAKING, FALLING, SETTLED }

const SAG: String = "event_bridge_sag"
const PIER: String = "event_bridge_sag_pier*"
const BACK_WALL: String = "bridge_back_wall"
const CHUNKS: String = "bridge_fall_chunk_*"
## The lamp that stands on the falling deck goes down with it.
const DECK_LAMP: String = "lamp_bridge_deck_broken"
const CREAK_SOUND: String = "res://assets/audio/map_v15/bridge_creak.wav"
const CRASH_SOUND: String = "res://assets/audio/map_v15/bridge_crash.wav"
const PUFF: Texture2D = preload("res://assets/weather/textures/tex_fog_puff.png")
## The deck in its own space: from the hinge along +Z to its end, and to the pier (metres); half its width.
const LENGTH: float = 42.0
const PIER_AT: float = 24.0
const HALF_WIDTH: float = 5.3
## Along the deck (its own Z): the artist's trigger_bridge_warn, _collapse and _settle.
const WARN_AT: float = 4.2
const COLLAPSE_AT: float = 32.2
const SETTLE_AT: float = 51.0
## How far to the sides and up or down of the deck's line somebody still counts as on the bridge.
const REACH: Vector2 = Vector2(9.0, 8.0)
## The fall: the seconds of creaking before it, of the fall itself and of the two halves of the bounce; how far the end
## comes down (metres).
const DREAD: float = 0.7
const FALL: float = 0.95
const BOUNCE: Vector2 = Vector2(0.12, 0.14)
const BOUNCE_BACK: float = 0.93
const TIP_DROP: float = 2.0
## The last slide of the near end: metres, seconds, and how crooked it stands after it.
const SETTLE_DROP: float = 1.7
const SETTLE: float = 0.75
const ROLL: float = deg_to_rad(2.6)
## All of them over for this long before it slides. A bike somebody left on the other bank is waited for a little longer,
## then it is found at the foot of the hill (model coordinates).
const OVER_SECONDS: float = 1.0
const BIKE_SECONDS: float = 25.0
const HILL_FOOT: Vector3 = Vector3(1494.5, 0.1, 50.0)
const CRUMBS_AT_WARN: int = 2
const CRUMB_STAGGER: float = 0.12
const CRUMB_SECONDS: float = 1.7
const GRAVITY: float = 9.8
const SHAKE_REACH: float = 60.0
## While it creaks it shivers this often.
const SHIVER_EVERY: float = 2.4
## The night is too dark to see it go: a weak moonlight reaches the falling deck only (its own space).
const FILL_AT: Vector3 = Vector3(-7.0, 6.0, 30.0)
const FILL_RANGE: float = 30.0
const FILL_ENERGY: float = 6.0
const FILL_FADE: float = 0.4
const FILL_SECONDS: float = 4.0

var state: State = State.STANDING
## Seconds in the state.
var clock: float = 0.0

var _sag: Node3D
var _pier: Node3D
var _wall: Array[CollisionShape3D] = []
var _chunks: Array[Node3D] = []
var _chunk_from: Array[Vector3] = []
## Which second (of `clock`) each crumb lets go at; INF: not yet.
var _chunk_at: Array[float] = []
var _narrator: StoryNarrator
var _friend: Node3D
## Where the deck and the pier stand whole (in their parent's space), and the deck in the world.
var _sag_from: Transform3D
var _pier_from: Vector3
var _whole: Transform3D
var _dust: Array[CPUParticles3D] = []
var _sparks: CPUParticles3D
var _fill: OmniLight3D
var _over_for: float = 0.0
var _shiver_left: float = 0.0
var _has_hit: bool = false


static func create(level: Node3D, narrator: StoryNarrator, friend: Node3D) -> BridgeCollapse:
	var made: BridgeCollapse = BridgeCollapse.new()
	made.name = "BridgeCollapse"
	made._narrator = narrator
	made._friend = friend
	var far: Node3D = level.get_node(^"RiversideFar") as Node3D
	made._sag = far.find_child(SAG, true, false) as Node3D
	made._pier = far.find_children(PIER, "Node3D", true, false)[0] as Node3D
	for shape: Node in far.find_child(BACK_WALL, true, false).find_children("*", "CollisionShape3D", true, false):
		made._wall.append(shape as CollisionShape3D)
	for node: Node in far.find_children(CHUNKS, "", true, false):
		made._chunks.append(node as Node3D)
	made._chunks.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) < String(b.name))
	level.add_child(made)
	return made


func _ready() -> void:
	_sag_from = _sag.transform
	_pier_from = _pier.position
	_whole = _sag.global_transform
	for chunk: Node3D in _chunks:
		_chunk_from.append(chunk.position)
		_chunk_at.append(INF)
	var lamp: Node3D = _sag.get_parent().find_child(DECK_LAMP, true, false) as Node3D
	if lamp != null:
		lamp.reparent(_sag)
	_set_wall(false)
	for spot: Vector3 in [Vector3(0.0, 0.5, LENGTH), Vector3(0.0, 0.0, PIER_AT), Vector3(0.0, 0.5, 0.0)]:
		_dust.append(_make_dust(spot))
	_sparks = _make_sparks(Vector3(0.0, 0.5, LENGTH))
	_build_fill()
	multiplayer.peer_connected.connect(_on_peer)


# ---- questions ----------------------------------------------------------------------------

## Whether the end of the deck lies on the far part, so that one can walk on over it.
func is_down() -> bool:
	return state == State.SETTLED or state == State.FALLING and clock >= DREAD + FALL


func is_way_back_gone() -> bool:
	return state == State.SETTLED


## True while the deck moves: whoever goes along it by a path has to be moved with it (`lowered`).
func is_moving() -> bool:
	return state == State.FALLING and clock <= fall_seconds() + 0.1 or state == State.SETTLED and clock <= SETTLE + 0.1


static func fall_seconds() -> float:
	return DREAD + FALL + BOUNCE.x + BOUNCE.y


## A point of the whole bridge (world) where it is now: on the deck it has gone down with it.
func lowered(point: Vector3) -> Vector3:
	var on_deck: Vector3 = _whole.affine_inverse() * point
	if on_deck.z < 0.0 or on_deck.z > LENGTH + 0.5 or absf(on_deck.x) > HALF_WIDTH or absf(on_deck.y) > 3.0:
		return point
	return _sag.global_transform * on_deck


## How the deck lies `seconds` into a state: x the angle about its hinge, y how far the hinge has slid down, z the roll.
static func pose_at(in_state: State, seconds: float) -> Vector3:
	var full: float = asin(TIP_DROP / LENGTH)
	match in_state:
		State.FALLING:
			var t: float = seconds - DREAD
			if t <= 0.0:
				return Vector3.ZERO
			if t < FALL:
				return Vector3(full * pow(t / FALL, 2.0), 0.0, 0.0)
			t -= FALL
			if t < BOUNCE.x:
				return Vector3(full * lerpf(1.0, BOUNCE_BACK, 1.0 - pow(1.0 - t / BOUNCE.x, 2.0)), 0.0, 0.0)
			t -= BOUNCE.x
			return Vector3(full * lerpf(BOUNCE_BACK, 1.0, pow(minf(t / BOUNCE.y, 1.0), 2.0)), 0.0, 0.0)
		State.SETTLED:
			var share: float = pow(clampf(seconds / SETTLE, 0.0, 1.0), 2.0)
			return Vector3(lerpf(full, asin((TIP_DROP - SETTLE_DROP) / LENGTH), share), SETTLE_DROP * share, ROLL * share)
	return Vector3.ZERO


# ---- the host -------------------------------------------------------------------------------

func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server() and state != State.STANDING:
		_apply_state.rpc_id(peer_id, int(state), clock)


func _physics_process(delta: float) -> void:
	clock += delta
	if state != State.STANDING:
		_show()
	if not multiplayer.is_server():
		return
	var team: Array[Player] = Graybox.players(get_tree())
	match state:
		State.STANDING:
			if team.any(_is_past.bind(WARN_AT)):
				_enter(State.CREAKING, CREAK_SOUND, _sag.global_position, 2.0)
		State.CREAKING:
			if team.any(_is_past.bind(COLLAPSE_AT)):
				_enter(State.FALLING, CREAK_SOUND, _pier.global_position, 4.0)
				_narrator.player_line("FR_BRIDGE", _sag.to_global(Vector3(0.0, 0.0, COLLAPSE_AT)))
		State.FALLING:
			_watch_the_run(team, delta)


func _enter(next: State, sound: String, at: Vector3, volume: float) -> void:
	_narrator.cue(sound, at, volume, 1.0, 250.0)
	_apply_state.rpc(int(next), 0.0)


## Host: is this player on the bridge and past `along` (metres of the deck from its hinge)?
func _is_past(player: Player, along: float) -> bool:
	var at: Vector3 = _whole.affine_inverse() * player.global_position
	return at.z > along and at.z < along + LENGTH and absf(at.x) < REACH.x and absf(at.y) < REACH.y


## Over it: on the far part, or anywhere on down the hill.
func _is_over(world: Vector3, along: float = SETTLE_AT) -> bool:
	return (_whole.affine_inverse() * world).z > along


func _watch_the_run(team: Array[Player], delta: float) -> void:
	if not is_down() or clock < fall_seconds():
		return
	if team.is_empty() or not _is_over(_friend.global_position) or not team.all(
			func(player: Player) -> bool: return _is_over(player.global_position)):
		_over_for = 0.0
		return
	_over_for += delta
	# The deck stays and can be reached from the far side: only a bike before it would be lost.
	var left: Array[Vehicle] = []
	var across: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and _is_over(bike.global_position, 2.0):
			across += 1
		elif bike != null:
			left.append(bike)
	var missing: int = mini(team.size() - across, left.size())
	if _over_for < (OVER_SECONDS if missing <= 0 else BIKE_SECONDS):
		return
	for number: int in missing:
		left[number].return_to(RiversideKit.to_world(HILL_FOOT) + Vector3(-1.2 * number, 0.4, 0.0))
	_enter(State.SETTLED, CRASH_SOUND, _sag.global_position, 4.0)


# ---- every peer -----------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(next: int, seconds: float) -> void:
	state = next as State
	clock = seconds
	_has_hit = seconds > DREAD + FALL
	match state:
		State.CREAKING:
			_shiver_left = SHIVER_EVERY
			_shake(0.12, _sag.global_position)
			_crumble(CRUMBS_AT_WARN)
		State.FALLING:
			_crumble(_chunks.size())
			_shake(0.3, _pier.global_position)
			collapsed.emit()
		State.SETTLED:
			_crumble(_chunks.size())
			_set_wall(true)
			way_back_gone.emit()
	_show()


## The deck, its pier, the crumbs and the light as they are `clock` seconds into the state.
func _show() -> void:
	var pose: Vector3 = pose_at(state, clock)
	# Settled for good, nothing moves the bodies any more.
	if is_moving() or not _sag.transform.is_equal_approx(_posed(pose)):
		_sag.transform = _posed(pose)
		_pier.position = _pier_from + Vector3.DOWN * (pose.y + sin(pose.x) * PIER_AT)
	var hit_at: float = DREAD + FALL if state == State.FALLING else SETTLE
	if state in [State.FALLING, State.SETTLED] and not _has_hit and clock >= hit_at:
		_has_hit = true
		_hit()
	if state == State.CREAKING:
		_shiver_left -= get_physics_process_delta_time()
		if _shiver_left <= 0.0:
			_shiver_left = SHIVER_EVERY
			_shake(0.08, _sag.to_global(Vector3(0.0, 0.0, PIER_AT)))
	_drop_crumbs()
	var bright: float = 0.0
	if state in [State.FALLING, State.SETTLED]:
		bright = minf(clampf(clock / FILL_FADE, 0.0, 1.0), clampf((FILL_SECONDS - clock) / FILL_FADE, 0.0, 1.0))
	_fill.light_energy = FILL_ENERGY * bright
	_fill.visible = bright > 0.0


func _posed(pose: Vector3) -> Transform3D:
	return Transform3D(
		_sag_from.basis * Basis(Vector3.RIGHT, pose.x) * Basis(Vector3.BACK, pose.z), _sag_from.origin + Vector3.DOWN * pose.y)


## The moment it strikes: the end on the far part, or the near end on what is left of its support.
func _hit() -> void:
	if clock > FILL_SECONDS:
		return
	var settling: bool = state == State.SETTLED
	_shake(0.7 if settling else 1.0, _dust[2 if settling else 0].global_position)
	_dust[0].restart()
	_dust[2 if settling else 1].restart()
	if not settling:
		_sparks.restart()
		if multiplayer.is_server():
			_narrator.cue(CRASH_SOUND, _pier.global_position, 6.0, 1.0, 250.0)
			frightened.emit()


func _shake(amount: float, at: Vector3) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority():
			player.shake(amount * clampf(1.0 - player.global_position.distance_to(at) / SHAKE_REACH, 0.0, 1.0))


## The first `count` crumbs let go one after another (those that already have are left alone).
func _crumble(count: int) -> void:
	for index: int in mini(count, _chunks.size()):
		if is_inf(_chunk_at[index]):
			_chunk_at[index] = CRUMB_STAGGER * index
		elif _chunks[index].visible:
			# Its clock was that of the state before: it is on its way down already and out of sight in a moment.
			_chunks[index].visible = false


func _drop_crumbs() -> void:
	for index: int in _chunks.size():
		var chunk: Node3D = _chunks[index]
		var falls: float = clock - _chunk_at[index]
		if not chunk.visible or falls < 0.0:
			continue
		chunk.position = _chunk_from[index] + Vector3.DOWN * GRAVITY * 0.5 * falls * falls
		chunk.rotation = Vector3(1.2 + index * 0.4, 0.3, 0.8) * falls
		chunk.visible = falls < CRUMB_SECONDS


func _set_wall(solid: bool) -> void:
	for shape: CollisionShape3D in _wall:
		shape.set_deferred(&"disabled", not solid)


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
	_fill.global_position = _whole * FILL_AT
	for shown: Node in _sag.find_children("*", "VisualInstance3D", true, false):
		(shown as VisualInstance3D).layers |= FigureLight.LAYER


## Concrete dust at a place of the deck (its own space). Made with the level: the first one made in the middle of the
## fall froze the picture.
func _make_dust(spot: Vector3) -> CPUParticles3D:
	var dust: CPUParticles3D = CPUParticles3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_texture = PUFF
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	quad.material = look
	dust.mesh = quad
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(0.42, 0.4, 0.37, 0.55))
	fade.set_color(1, Color(0.42, 0.4, 0.37, 0.0))
	dust.color_ramp = fade
	dust.amount = 34
	dust.lifetime = 3.2
	dust.one_shot = true
	dust.explosiveness = 0.92
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(3.4, 0.2, 2.4)
	dust.direction = Vector3.UP
	dust.spread = 75.0
	dust.initial_velocity_min = 0.6
	dust.initial_velocity_max = 2.6
	dust.gravity = Vector3(0.0, -0.25, 0.0)
	dust.scale_amount_min = 0.8
	dust.scale_amount_max = 2.6
	dust.emitting = false
	_sag.add_child(dust)
	dust.position = spot
	return dust


## Sparks of the bent iron where the end strikes.
func _make_sparks(spot: Vector3) -> CPUParticles3D:
	var sparks: CPUParticles3D = CPUParticles3D.new()
	var grain: BoxMesh = BoxMesh.new()
	grain.size = Vector3.ONE * 0.025
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(1.0, 0.72, 0.3)
	grain.material = look
	sparks.mesh = grain
	sparks.amount = 40
	sparks.lifetime = 0.9
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.direction = Vector3.UP
	sparks.spread = 80.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 7.0
	sparks.emitting = false
	_sag.add_child(sparks)
	sparks.position = spot
	return sparks
