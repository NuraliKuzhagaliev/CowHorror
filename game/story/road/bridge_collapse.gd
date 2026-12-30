class_name BridgeCollapse
extends Node
## The broken bridge of map set v23 (the artist's `event_bridge_sag`: 42 m of deck on a pier, hinged on the station's side).
## STANDING  whole; its far end hangs 2 m over the rest of the bridge
## CREAKING  somebody has walked onto it: it creaks and crumbs fall
## FALLING   somebody is near its end and all of them are on it: the pier gives way and the end comes down on the far part; now one can run on
## GONE      the players are on the far part and Arman comes behind them: the near end slips off its support, and the narrow
##           edge they came over falls into the river piece by piece, the piece under his feet first (BridgeHand). When the last piece at the deck is gone it is
##           quiet for a breath; then the pier gives way, the deck breaks in two and all of it goes down into the river.
##           Forty metres of nothing are left: there is no way back (the owner, 2026-12-29).
## The collapse itself kills nobody; stepping off the bridge does (FallWatch). The host decides when; every peer moves
## the same deck, its collision included, by the seconds since then, and whoever joins later is told both.

## The end of the deck is coming down.
signal collapsed
## Nobody can go back any more.
signal way_back_gone
## Host: the end has struck: the whole team is frightened out of its wits.
signal frightened

enum State { STANDING, CREAKING, FALLING, GONE }

const SAG: String = "event_bridge_sag"
const PIER: String = "event_bridge_sag_pier*"
## The narrow edge: `bridge_strip_01` at the deck to the last one at the far part.
const STRIPS: String = "bridge_strip_*"
## The artist's invisible wall behind the team is not used: whoever steps off the edge falls, as everywhere here.
const BACK_WALL: String = "bridge_back_wall"
const CHUNKS: String = "bridge_fall_chunk_*"
const CREAK_SOUND: String = "res://assets/audio/map_v15/bridge_creak.wav"
const CRASH_SOUND: String = "res://assets/audio/map_v15/bridge_crash.wav"
const STRIP_SOUND: String = "bridge_strip"
const CLOUD: Texture2D = preload("res://assets/weather/textures/tex_dust_cloud.png")
## The deck in its own space: from the hinge along +Z to its end, and to the pier (metres); half its width.
const LENGTH: float = 42.0
const PIER_AT: float = 24.0
const HALF_WIDTH: float = 5.3
## Along the deck (its own Z): the artist's trigger_bridge_warn, _collapse and _settle.
const WARN_AT: float = 4.2
const COLLAPSE_AT: float = 32.2
const OVER_AT: float = 51.0
## Past the end of what falls, on the far part. Arman comes last: it goes when he is no further back than this.
const PAST_EDGE: float = 43.2
const HE_FROM: float = 33.0
## How far to the sides and up or down of the deck's line somebody still counts as on the bridge.
const REACH: Vector2 = Vector2(9.0, 8.0)
## The fall: the seconds of creaking before it, of the fall itself and of the two halves of the bounce; how far the end
## comes down (metres).
const DREAD: float = 0.7
const FALL: float = 0.95
const BOUNCE: Vector2 = Vector2(0.12, 0.14)
const BOUNCE_BACK: float = 0.93
const TIP_DROP: float = 2.0
## The settling: the near end slips down so far in so many seconds (the far end lies where it lies), and hangs so crooked.
const SETTLE: float = 0.75
const SETTLE_DROP: float = 1.7
const ROLL: float = deg_to_rad(2.6)
## Then the narrow edge: the pause before it, between one piece and the next, how far and how long each gives way before
## it lets go, and how it sinks (seconds, metres). By the first piece the eyes of everybody are on it (`RiversideStory`).
const STRIP_PAUSE: float = 1.1
const STRIP_STEP: float = 0.17
const STRIPS_IN_ALL: int = 11
const STRIP_GIVES: Vector2 = Vector2(0.12, 0.12)
const STRIP_SINKS: Vector2 = Vector2(1.3, 4.5)
const STRIP_REACH: float = 140.0
## Then the whole span: the breath before it breaks (seconds), where (along the deck), how long its two halves still hang
## on their outer ends while the middle goes down and how far the near one turns meanwhile, how they turn on in the air
## (radians a second, the near half and the far one) and how fast they are by then; and how they go under.
const BREAK_BREATH: float = 0.5
const BREAKS_AT: float = 13.0
const FOLD: float = 0.8
const FOLD_TURN: float = 0.42
const TUMBLE: Vector2 = Vector2(0.55, -0.3)
const LET_GO_SPEED: float = 2.2
const HALF_SINKS: Vector2 = Vector2(2.4, 9.0)
const PIER_LEANS: float = 0.3
const PIER_SINKS: float = 14.0
const BREAK_SOUND: String = "bridge_break"
const WATER_SOUND: String = "bridge_water"
const BREAK_REACH: float = 260.0
## All of them over for this long before it goes. A bike somebody left on the other bank is waited for a little longer,
## then it is found on the embankment beyond the bridge (model coordinates).
const OVER_SECONDS: float = 0.25
const BIKE_SECONDS: float = 5.0
## From the far part one sees it go, up to here (z of the model); further on the hill is before it. When the first of them
## gets this far (y) and the last is over, nothing is waited for any more.
const SEEN_FROM: Vector2 = Vector2(23.0, 15.0)
## Somebody stands at the end of the deck: the others are waited for so long, then it comes down (whoever is behind can still
## go over it).
const STRAGGLER_LIMIT: float = 30.0
## A bike past this line of the deck is not on what goes down (its own Z).
const BIKE_OVER_AT: float = 43.5
const HILL_FOOT: Vector3 = Vector3(1494.0, 3.6, 49.5)
## A bike left behind stands here afterwards, at the side of the road behind their backs while they look at the bridge: down
## the hill it is ridden, not walked. The others uphill of it, so far apart (metres).
const HILL_TOP: Vector3 = Vector3(1499.3, 6.1, 17.0)
const BIKES_APART: float = 1.3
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
const FILL_SECONDS: float = 10.5
## It goes along to where the deck breaks (its place along the deck by then).
const FILL_BREAK_Z: float = 15.0
const FILL_BREAK_ENERGY: float = 16.0
## Which pieces of the edge throw the water up (counted from the far part), the height of the river (model), its colour
## and speed.
const SPLASHES_OF: Array[int] = [0, 3, 6, 9]
## And where the halves of the deck strike it (along the deck).
const DECK_SPLASHES: Array[float] = [7.0, 14.0, 24.0]
## The water stands higher than the edge they look over from.
const DECK_SPLASH_SPEED: float = 19.0
const BIG: float = 2.2
const WATER_Y: float = -3.6
## The halves fall about so far to it (metres).
const DECK_HEIGHT: float = 9.0
const DUST_COLOUR: Color = Color(0.31, 0.275, 0.26)
const SPLASH_COLOUR: Color = Color(0.22, 0.25, 0.36)
const SPLASH_SPEED: float = 7.0

var state: State = State.STANDING
## Seconds in the state.
var clock: float = 0.0

var _sag: Node3D
var _pier: Node3D
var _chunks: Array[Node3D] = []
var _chunk_from: Array[Vector3] = []
## Which second (of `clock`) each crumb lets go at; INF: not yet.
var _chunk_at: Array[float] = []
var _narrator: StoryNarrator
var _friend: Node3D
## Where the deck and the pier stand whole (in their parent's space), and the deck in the world.
var _sag_from: Transform3D
var _pier_from: Vector3
var _pier_turn: float = 0.0
var _whole: Transform3D
## The pieces of the narrow edge from the far part to the deck, and where they are whole (in the space of the deck).
var _strips: Array[Node3D] = []
var _strip_from: Array[Transform3D] = []
## The deck as two halves (near, far), made from its meshes with the level; the meshes themselves until it breaks.
var _halves: Array[Node3D] = []
var _whole_meshes: Array[MeshInstance3D] = []
var _is_broken: bool = false
## Of the break: heard and seen to go, struck the water.
var _break_moments: int = 0
var _dust: Array[CPUParticles3D] = []
var _splash: Array[CPUParticles3D] = []
var _sparks: CPUParticles3D
var _break_sparks: CPUParticles3D
var _fill: OmniLight3D
var _over_for: float = 0.0
var _waits: float = 0.0
var _shiver_left: float = 0.0
var _has_hit: bool = false
## How many of the pieces' moments (the first lets go, then each splash) have been seen and heard.
var _strip_moments: int = 0


static func create(level: Node3D, narrator: StoryNarrator, friend: Node3D) -> BridgeCollapse:
	var made: BridgeCollapse = BridgeCollapse.new()
	made.name = "BridgeCollapse"
	made._narrator = narrator
	made._friend = friend
	var far: Node3D = level.get_node(^"RiversideFar") as Node3D
	made._sag = far.find_child(SAG, true, false) as Node3D
	made._pier = far.find_children(PIER, "Node3D", true, false)[0] as Node3D
	for shape: Node in far.find_child(BACK_WALL, true, false).find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred(&"disabled", true)
	for node: Node in far.find_children(CHUNKS, "", true, false):
		made._chunks.append(node as Node3D)
	made._chunks.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) < String(b.name))
	for node: Node in made._sag.find_children(STRIPS, "MeshInstance3D", true, false):
		made._strips.append(node as Node3D)
	made._strips.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) > String(b.name))
	level.add_child(made)
	return made


func _ready() -> void:
	_sag_from = _sag.transform
	_pier_from = _pier.position
	_whole = _sag.global_transform
	for chunk: Node3D in _chunks:
		_chunk_from.append(chunk.position)
		_chunk_at.append(INF)
	for strip: Node3D in _strips:
		_strip_from.append(_sag.global_transform.affine_inverse() * strip.global_transform)
	_halve_the_deck()
	for spot: Vector3 in [Vector3(0.0, 0.5, LENGTH), Vector3(0.0, 0.0, PIER_AT), Vector3(0.0, 0.5, 0.0)]:
		_dust.append(_make_dust(spot))
	_dust.append(_make_dust(Vector3(0.0, 0.5, BREAKS_AT), BIG))
	for index: int in SPLASHES_OF:
		var at: Vector3 = _strips[index].global_position
		_splash.append(_make_splash(Vector3(at.x, RiversideKit.OFFSET.y + WATER_Y, at.z), SPLASH_SPEED))
	for along: float in DECK_SPLASHES:
		var under: Vector3 = _whole * Vector3(0.0, 0.0, along)
		_splash.append(_make_splash(Vector3(under.x, RiversideKit.OFFSET.y + WATER_Y, under.z), DECK_SPLASH_SPEED, BIG))
	_sparks = _make_sparks(Vector3(0.0, 0.5, LENGTH))
	_break_sparks = _make_sparks(Vector3(0.0, 0.3, BREAKS_AT), 0.09)
	_build_fill()
	multiplayer.peer_connected.connect(_on_peer)


# ---- questions ----------------------------------------------------------------------------

## Whether the end of the deck lies on the far part, so that one can walk on over it.
func is_down() -> bool:
	return state == State.GONE or state == State.FALLING and clock >= DREAD + FALL


func is_way_back_gone() -> bool:
	return state == State.GONE


func is_moving() -> bool:
	return state == State.FALLING and clock <= fall_seconds() + 0.1 or state == State.GONE and clock <= gone_seconds() + 0.1


## Whether whoever stands here has the falling bridge before them, not the hill they have run down.
func is_seen_from(world: Vector3) -> bool:
	return is_over(world, PAST_EDGE) and RiversideKit.to_model(world).z <= SEEN_FROM.x


## Every peer: a place of the whole deck in the world, turned as the deck is (+Z on to the far bank).
func edge_at(place: Vector3) -> Transform3D:
	return Transform3D(_whole.basis.orthonormalized(), _whole * place)


static func fall_seconds() -> float:
	return DREAD + FALL + BOUNCE.x + BOUNCE.y


## Until the last of the deck is under water.
static func gone_seconds() -> float:
	return strikes_at() + HALF_SINKS.x


## When the piece at this place in the row (0 at the far part) gives way, in seconds of GONE.
static func strip_falls_at(index: int) -> float:
	return SETTLE + STRIP_PAUSE + STRIP_STEP * index


## When the deck breaks, and when its halves strike the water, in seconds of GONE.
static func breaks_at() -> float:
	return strip_falls_at(STRIPS_IN_ALL - 1) + BREAK_BREATH


static func strikes_at() -> float:
	return breaks_at() + FOLD + _air_seconds()


## From letting go to the water: from so high, already so fast.
static func _air_seconds() -> float:
	return (sqrt(LET_GO_SPEED * LET_GO_SPEED + 2.0 * GRAVITY * DECK_HEIGHT) - LET_GO_SPEED) / GRAVITY


## How long it takes from there to the water.
func strip_seconds(index: int) -> float:
	return STRIP_GIVES.x + sqrt(2.0 * _strip_height(index) / GRAVITY)


func _strip_height(index: int) -> float:
	var hangs: Vector3 = _whole * (_strip_from[index].origin)
	return maxf(hangs.y - TIP_DROP - RiversideKit.OFFSET.y - WATER_Y, 1.0)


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
		State.GONE:
			var share: float = pow(minf(seconds / SETTLE, 1.0), 2.0)
			var lies: float = asin((TIP_DROP - SETTLE_DROP) / LENGTH)
			return Vector3(lerpf(full, lies, share), SETTLE_DROP * share, ROLL * share)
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
			if team.any(_has_passed.bind(COLLAPSE_AT)):
				_waits += delta
				if team.all(_has_passed.bind(WARN_AT)) or _waits >= STRAGGLER_LIMIT:
					_enter(State.FALLING, CREAK_SOUND, _pier.global_position, 4.0)
		State.FALLING:
			_watch_the_run(team, delta)


func _enter(next: State, sound: String, at: Vector3, volume: float) -> void:
	_narrator.cue(sound, at, volume, 1.0, 250.0)
	_apply_state.rpc(int(next), 0.0)


## Host: is this player on the bridge and past `along` (metres of the deck from its hinge)?
func _is_past(player: Player, along: float) -> bool:
	var at: Vector3 = _whole.affine_inverse() * player.global_position
	return at.z > along and at.z < along + LENGTH and absf(at.x) < REACH.x and absf(at.y) < REACH.y


## Host: past it on the bridge, or already far down the hill: who has run on ahead must not keep it from falling.
func _has_passed(player: Player, along: float) -> bool:
	return _is_past(player, along) or is_over(player.global_position, PAST_EDGE)


## Over it: on the far part, or anywhere on down the hill.
func is_over(world: Vector3, along: float = OVER_AT) -> bool:
	return (_whole.affine_inverse() * world).z > along


func _watch_the_run(team: Array[Player], delta: float) -> void:
	if not is_down() or clock < fall_seconds():
		return
	if team.is_empty() or not is_over(_friend.global_position, HE_FROM) or not team.all(
			func(player: Player) -> bool: return is_over(player.global_position, PAST_EDGE)):
		_over_for = 0.0
		return
	_over_for += delta
	var left: Array[Vehicle] = []
	var across: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and is_over(bike.global_position, BIKE_OVER_AT):
			across += 1
		elif bike != null:
			left.append(bike)
	var missing: int = mini(team.size() - across, left.size())
	var goes_out_of_sight: bool = team.any(func(player: Player) -> bool: return RiversideKit.to_model(player.global_position).z >= SEEN_FROM.y)
	if not goes_out_of_sight and _over_for < (OVER_SECONDS if missing <= 0 else BIKE_SECONDS):
		return
	# One for each of them, and every other one that stands on what goes down.
	for index: int in range(left.size() - 1, -1, -1):
		if is_over(left[index].global_position, 0.0):
			left.push_front(left.pop_at(index))
	missing = maxi(missing, left.filter(func(bike: Vehicle) -> bool: return is_over(bike.global_position, 0.0)).size())
	for number: int in missing:
		var down: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_OVER[10]) - RiversideKit.to_world(RiversideStory.ROUTE_OVER[9])
		left[number].rotation = Vector3(0.0, PathWalker.yaw_of(down), 0.0)
		left[number].return_to(RiversideKit.to_world(HILL_TOP - Vector3(0.0, 0.0, BIKES_APART * number)) + Vector3.UP * 0.4)
	_enter(State.GONE, CREAK_SOUND, _sag.global_position, 5.0)


# ---- every peer -----------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(next: int, seconds: float) -> void:
	state = next as State
	clock = seconds
	_has_hit = seconds > _hit_at()
	_strip_moments = 0 if state != State.GONE or seconds < strip_falls_at(0) else SPLASHES_OF.size() + 1
	_break_moments = 0 if state != State.GONE or seconds < breaks_at() else 2
	match state:
		State.CREAKING:
			_shiver_left = SHIVER_EVERY
			_shake(0.12, _sag.global_position)
			_crumble(CRUMBS_AT_WARN)
		State.FALLING:
			_crumble(_chunks.size())
			_shake(0.3, _pier.global_position)
			collapsed.emit()
		State.GONE:
			_crumble(_chunks.size())
			PhoneMemory.it_is_past(PhoneMemory.BRIDGE_FALLS)
			way_back_gone.emit()
	_show()


## The deck, its pier, the crumbs and the light as they are `clock` seconds into the state.
func _show() -> void:
	var pose: Vector3 = pose_at(state, clock)
	# At rest nothing moves the bodies any more.
	if is_moving() or not _sag.transform.is_equal_approx(_posed(pose)):
		_sag.transform = _posed(pose)
		_pier.position = _pier_from + Vector3.DOWN * (pose.y + sin(pose.x) * PIER_AT)
	_show_strips()
	_show_the_break()
	if state in [State.FALLING, State.GONE] and not _has_hit and clock >= _hit_at():
		_has_hit = true
		_hit()
	if state == State.CREAKING:
		_shiver_left -= get_physics_process_delta_time()
		if _shiver_left <= 0.0:
			_shiver_left = SHIVER_EVERY
			_shake(0.08, _sag.to_global(Vector3(0.0, 0.0, PIER_AT)))
	_drop_crumbs()
	var bright: float = 0.0
	if state in [State.FALLING, State.GONE]:
		bright = minf(clampf(clock / FILL_FADE, 0.0, 1.0), clampf((FILL_SECONDS - clock) / FILL_FADE, 0.0, 1.0))
		_fill.global_position = _whole * Vector3(FILL_AT.x, FILL_AT.y, lerpf(FILL_AT.z, FILL_BREAK_Z, smoothstep(strip_falls_at(3), breaks_at(), clock) if state == State.GONE else 0.0))
	_fill.light_energy = (FILL_BREAK_ENERGY if _is_broken else FILL_ENERGY) * bright
	_fill.visible = bright > 0.0


func _posed(pose: Vector3) -> Transform3D:
	return Transform3D(
		_sag_from.basis * Basis(Vector3.RIGHT, pose.x) * Basis(Vector3.BACK, pose.z), _sag_from.origin + Vector3.DOWN * pose.y)


func _hit_at() -> float:
	return DREAD + FALL if state == State.FALLING else SETTLE


## The moment it strikes: the end on the far part, or the near end below its support.
func _hit() -> void:
	if clock > FILL_SECONDS:
		return
	if state == State.GONE:
		_shake(0.6, _sag.global_position)
		_dust[2].restart()
		_dust[1].restart()
		return
	_shake(1.0, _dust[0].global_position)
	_dust[0].restart()
	_dust[1].restart()
	_sparks.restart()
	if multiplayer.is_server():
		_narrator.cue(CRASH_SOUND, _pier.global_position, 6.0, 1.0, 250.0)
		frightened.emit()


## The pieces of the narrow edge where they are `clock` seconds into the state. Nobody is held by one that has let go.
func _show_strips() -> void:
	for index: int in _strips.size():
		var strip: Node3D = _strips[index]
		var falls: float = clock - strip_falls_at(index) if state == State.GONE else -1.0
		if falls < 0.0 and strip.visible and not _is_loose(strip):
			continue
		_set_loose(strip, falls >= 0.0)
		strip.visible = falls < strip_seconds(index) + STRIP_SINKS.x
		if falls < 0.0:
			strip.transform = _strip_from[index]
		elif strip.visible:
			strip.global_transform = _strip_pose(index, falls)
	if state == State.GONE:
		_hear_the_strips()


## The deck and the pier from the moment it breaks. The meshes are those of the map until then.
func _show_the_break() -> void:
	var since: float = clock - breaks_at() if state == State.GONE else -1.0
	_set_broken(since >= 0.0)
	if since < 0.0:
		return
	for index: int in _halves.size():
		_halves[index].visible = clock < gone_seconds()
		if _halves[index].visible:
			_halves[index].global_transform = _half_pose(index, since)
	_pier.visible = clock < gone_seconds()
	var sunk: float = minf(0.5 * GRAVITY * since * since, PIER_SINKS)
	_pier.position = _pier_from + Vector3.DOWN * (SETTLE_DROP + sunk)
	_pier.rotation.x = _pier_turn + PIER_LEANS * sunk / PIER_SINKS
	if _break_moments == 0:
		_break_moments = 1
		_shake(1.4, _sag.to_global(Vector3(0.0, 0.0, PIER_AT)))
		_dust[3].restart()
		_break_sparks.restart()
		_dust[2].restart()
		AiSfx.play_at(self, BREAK_SOUND, _sag.to_global(Vector3(0.0, 0.0, BREAKS_AT)), 6.0, BREAK_REACH)
	elif _break_moments == 1 and clock >= strikes_at():
		_break_moments = 2
		_shake(0.7, _sag.to_global(Vector3(0.0, 0.0, PIER_AT)))
		AiSfx.play_at(self, WATER_SOUND, _splash[-2].global_position, 6.0, BREAK_REACH)
		for index: int in DECK_SPLASHES.size():
			_splash[SPLASHES_OF.size() + index].restart()


## A half `since` seconds after the break: first it turns about its outer end, which still holds, then it falls, turning on
## about its own middle, and goes under. The inner ends of both go down together.
func _half_pose(index: int, since: float) -> Transform3D:
	var holds: Vector3 = Vector3.ZERO if index == 0 else Vector3(0.0, 0.0, LENGTH)
	var folded: float = FOLD_TURN * pow(minf(since / FOLD, 1.0), 2.0)
	var hangs: Transform3D = _turned_about(holds, folded if index == 0 else -asin(BREAKS_AT * sin(folded) / (LENGTH - BREAKS_AT)))
	var air: float = clampf(since - FOLD, 0.0, _air_seconds())
	var under: float = clampf((since - FOLD - _air_seconds()) / HALF_SINKS.x, 0.0, 1.0)
	var down: float = LET_GO_SPEED * air + 0.5 * GRAVITY * air * air + HALF_SINKS.y * (1.0 - pow(1.0 - under, 2.0))
	var middle: Vector3 = hangs * Vector3(0.0, 0.0, (holds.z + BREAKS_AT) / 2.0)
	return Transform3D(Basis.IDENTITY, Vector3.DOWN * down) * _sag.global_transform * _turned_about(middle, TUMBLE[index] * (air + 0.4 * under)) * hangs


static func _turned_about(point: Vector3, angle: float) -> Transform3D:
	var turn: Basis = Basis(Vector3.RIGHT, angle)
	return Transform3D(turn, point - turn * point)


## The halves in place of the meshes of the map, or the other way round; nothing broken holds anybody.
func _set_broken(on: bool) -> void:
	if _is_broken == on:
		return
	_is_broken = on
	for mesh: MeshInstance3D in _whole_meshes:
		mesh.visible = not on
		_set_solid(mesh, not on)
	for half: Node3D in _halves:
		half.visible = on
	_pier.visible = true
	_pier.rotation.x = _pier_turn
	_set_solid(_pier, not on)


static func _set_solid(part: Node3D, on: bool) -> void:
	for shape: Node in part.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred(&"disabled", not on)


## Made with the level, so that nothing is reckoned in the moment it breaks.
func _halve_the_deck() -> void:
	_pier_turn = _pier.rotation.x
	for index: int in 2:
		var half: Node3D = Node3D.new()
		half.name = "Half%d" % index
		half.visible = false
		_sag.add_child(half)
		_halves.append(half)
	for node: Node in _sag.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if _strips.has(mesh) or _strips.any(func(strip: Node3D) -> bool: return strip.is_ancestor_of(mesh)):
			continue
		_whole_meshes.append(mesh)
		var place: Transform3D = _sag.global_transform.affine_inverse() * mesh.global_transform
		var cut: Array[ArrayMesh] = MeshCut.halves(mesh, place, BREAKS_AT)
		for index: int in 2:
			if cut[index].get_surface_count() > 0:
				var piece: MeshInstance3D = MeshInstance3D.new()
				piece.mesh = cut[index]
				piece.transform = place
				_halves[index].add_child(piece)


## A piece `falls` seconds after it began to give way: it sags, drops turning over, and sinks slowly.
func _strip_pose(index: int, falls: float) -> Transform3D:
	var hangs: Transform3D = _sag.global_transform * _strip_from[index]
	var height: float = _strip_height(index)
	var air: float = clampf(falls - STRIP_GIVES.x, 0.0, strip_seconds(index) - STRIP_GIVES.x)
	var down: float = STRIP_GIVES.y * minf(falls / STRIP_GIVES.x, 1.0) + minf(0.5 * GRAVITY * air * air, height)
	var under: float = clampf((falls - strip_seconds(index)) / STRIP_SINKS.x, 0.0, 1.0)
	down += STRIP_SINKS.y * (1.0 - pow(1.0 - under, 2.0))
	var turn: Vector3 = Vector3(0.5 - 0.23 * (index % 4), 0.12 * (index % 3 - 1), (0.5 + 0.17 * (index % 5)) * (1.0 if index % 2 == 0 else -1.0))
	return Transform3D(hangs.basis * Basis.from_euler(turn * air), hangs.origin + Vector3.DOWN * down)


func _is_loose(strip: Node3D) -> bool:
	return strip.get_meta(&"loose", false)


func _set_loose(strip: Node3D, loose: bool) -> void:
	if _is_loose(strip) == loose:
		return
	strip.set_meta(&"loose", loose)
	for shape: Node in strip.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred(&"disabled", loose)


## The roar when the first piece lets go, and the water going up under some of them.
func _hear_the_strips() -> void:
	if _strip_moments == 0 and clock >= strip_falls_at(0):
		_strip_moments = 1
		_shake(0.4, _strips[0].global_position)
		AiSfx.play_at(self, STRIP_SOUND, _strips[_strips.size() / 2].global_position, 5.0, STRIP_REACH)
	while _strip_moments in range(1, SPLASHES_OF.size() + 1):
		var index: int = mini(SPLASHES_OF[_strip_moments - 1], _strips.size() - 1)
		if clock < strip_falls_at(index) + strip_seconds(index):
			return
		_splash[_strip_moments - 1].restart()
		_strip_moments += 1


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


## Concrete dust at a place of the deck (in its space): a few wide thin sheets that roll out to the sides, hang and sink. No brighter
## than the bank behind it: no light of the scene falls on it, its colour is that of the night. Made with the level: the first one
## made in the middle of the fall froze the picture.
func _make_dust(spot: Vector3, big: float = 1.0) -> CPUParticles3D:
	var dust: CPUParticles3D = _make_cloud(4.2 * big, DUST_COLOUR, 0.5)
	dust.amount = roundi(9.0 * big)
	dust.lifetime = 5.5
	dust.emission_box_extents = Vector3(3.4, 0.4, 2.4) * big
	dust.spread = 85.0
	dust.initial_velocity_min = 0.6 * big
	dust.initial_velocity_max = 3.4 * big
	dust.damping_min = 1.0
	dust.damping_max = 2.2
	dust.gravity = Vector3(0.0, -0.55, 0.0)
	_sag.add_child(dust)
	dust.position = spot
	return dust


## Water thrown up where a piece strikes it: narrow, quickly down again.
func _make_splash(at: Vector3, upward: float, big: float = 1.0) -> CPUParticles3D:
	var splash: CPUParticles3D = _make_cloud(1.7 * big, SPLASH_COLOUR, 0.55)
	splash.amount = roundi(16.0 * big)
	splash.lifetime = 2.2
	splash.emission_box_extents = Vector3(3.0, 0.2, 1.6)
	splash.spread = 22.0
	splash.initial_velocity_min = upward * 0.3
	splash.initial_velocity_max = upward
	splash.gravity = Vector3(0.0, -7.0, 0.0)
	add_child(splash)
	splash.global_position = at
	return splash


## Flat torn clouds, each turned another way, that grow and thin out.
static func _make_cloud(size: float, colour: Color, thick: float) -> CPUParticles3D:
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_texture = CLOUD
	look.vertex_color_use_as_albedo = true
	# The colours above are as they are seen, not as light: else dust in the night is nearly white.
	look.vertex_color_is_srgb = true
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = look
	var cloud: CPUParticles3D = CPUParticles3D.new()
	cloud.mesh = quad
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(colour, 0.0))
	fade.set_color(1, Color(colour, 0.0))
	fade.add_point(0.07, Color(colour, thick))
	fade.add_point(0.45, Color(colour, thick * 0.55))
	cloud.color_ramp = fade
	var grows: Curve = Curve.new()
	grows.add_point(Vector2(0.0, 0.35))
	grows.add_point(Vector2(0.3, 0.75))
	grows.add_point(Vector2(1.0, 1.0))
	cloud.scale_amount_curve = grows
	cloud.scale_amount_min = 0.7
	cloud.scale_amount_max = 1.5
	cloud.angle_min = -180.0
	cloud.angle_max = 180.0
	cloud.angular_velocity_min = -9.0
	cloud.angular_velocity_max = 9.0
	cloud.one_shot = true
	# All at once and a step ahead: a particle has no colour in the picture it is born in, it is a black sheet there.
	cloud.explosiveness = 1.0
	cloud.preprocess = 0.1
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.direction = Vector3.UP
	cloud.emitting = false
	return cloud


## Sparks of the bent iron where the end strikes.
func _make_sparks(spot: Vector3, size: float = 0.025) -> CPUParticles3D:
	var sparks: CPUParticles3D = CPUParticles3D.new()
	var grain: BoxMesh = BoxMesh.new()
	grain.size = Vector3.ONE * size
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
