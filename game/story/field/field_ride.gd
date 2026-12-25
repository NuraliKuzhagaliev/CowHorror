class_name FieldRide
extends Node
## Chapter 1, the ride through the field to the farm, some 500 m (docs/story/SCRIPT_2026-12-25_V23.md): the cow comes in
## waves. Between them she runs low in the corn beside the riders and only the rustling is heard; then she rises on her long
## legs with a roar and bursts across the track, comes head-on or runs beside them (`FieldHunt`), and dives into the corn
## again. She is there all the time, on every peer: she never appears out of nothing. Whoever strays from the track or turns
## back feels the handlebar pull towards it.
##
## The steppe's level and the farm's each have one; the hunt itself goes over from the one to the other (`hand_over`). The
## host thinks and moves her, every peer hears, sees and steers its own bike.

signal caught(player: Player)

const NODE_NAME: String = "FieldRide"
## Seconds to rise out of the corn and to go down into it.
const RISES: float = 0.5
const SINKS: float = 0.7
## The pace of a rider is what they really got on, over about so long (s); more than this in a moment is no riding.
const PACE_OVER: float = 0.35
const NO_RIDING: float = 12.0
## From this metre on the corn is behind them: stubble and low crops as far as the farm.
const LOW_FROM: float = 250.0
const COMES_BEHIND: float = 25.0
## The corn rustles where she runs, this often (s), and breaks when she is up.
const RUSTLES: Vector2 = Vector2(0.9, 1.6)
const BREAKS: Vector2 = Vector2(0.5, 0.8)
const RUSH: String = "corn_rush"
const RUSTLE_DB: float = -10.0
const BREAK_DB: float = 4.0
const RUSH_REACH: float = 70.0
const THUNDER: AudioStream = preload("res://assets/audio/map_v15/cow_thunder_chase.wav")
const THUNDER_DB: float = 5.0
const THUNDER_REACH: float = 130.0
const SHAKE: float = 0.3
const SHAKE_REACH: float = 45.0
## The red of her when she is up: on her alone, so that she stands out of the night.
const GLOW_AT: Vector3 = Vector3(0.0, 4.4, -4.0)
const GLOW_RANGE: float = 17.0
const GLOW_ENERGY: float = 3.2
## The stalks bend so far round her, low and up.
const BENDS: Vector2 = Vector2(3.4, 5.0)
## The handlebar: from so far off the track it pulls, from so far it turns the bike whatever one does; the same for riding
## back past the farthest one has been. Towards a point of the track so far ahead.
const PULLS_FROM: float = 12.0
const PULLS_FIRMLY: float = 20.0
const BACK_FROM: float = 10.0
const BACK_FIRMLY: float = 20.0
const PULL_RATE: float = 2.7
const AIMS_AHEAD: float = 16.0
## Things of the fields and the walls at their edges that do not hold her up.
const PASSES: Array[String] = ["Walls", "env_field_haystacks", "env_field_landmarks", "lamp_*", "loc03_bounds*", "env_farm_bounds*", "env_loc03_guardrail*"]

## The hunt on its way from the old level to the new one (host), and where she was in it.
static var _on_the_way: FieldHunt
static var _was_at: Vector2 = Vector2.ZERO
static var _was_high: float = 0.0

var route: FieldRoute
var cow: N1Zorka
var stage: CowStage
var hunt: FieldHunt
var is_on: bool = false
## Host: she has one of them, and stands over the body.
var is_held: bool = false
## For the tests: what the ride is drawn from (0: another one every time).
var seed_of_ride: int = 0

var _paces: Dictionary[int, float] = {}
var _metres: Dictionary[int, float] = {}
var _rustle_in: float = 0.0
var _was_up: bool = false
var _farthest: float = 0.0
var _glow: OmniLight3D
var _thunder: AudioStreamPlayer3D
var _shown_up: bool = false


static func create(level: Node3D, the_cow: N1Zorka, the_stage: CowStage, the_route: FieldRoute) -> FieldRide:
	var ride: FieldRide = FieldRide.new()
	# Named before it is added: it has RPCs.
	ride.name = NODE_NAME
	ride.cow = the_cow
	ride.stage = the_stage
	ride.route = the_route
	level.add_child(ride)
	return ride


func _ready() -> void:
	multiplayer.peer_connected.connect(func(peer_id: int) -> void:
		if multiplayer.is_server() and _was_up:
			_apply_up.rpc_id(peer_id, true))
	_build_presence()


func _exit_tree() -> void:
	WindSway.bend(Vector3.ZERO, 0.0)


# ---- the host -------------------------------------------------------------------------------------------------

## Host: she runs behind them already (the chase down the road) and goes on from there into the corn. When she is not here at
## all she comes in it, behind them.
func begin(team: Array[Player]) -> void:
	if not stage.is_there():
		var last: float = spread(team).y
		stage.cut_to(ground(Vector2(last - COMES_BEHIND, FieldHunt.STALK_SIDE)), ground(Vector2(last, 0.0)))
	hunt = FieldHunt.new(FieldWaveDraw.new(seed_of_ride if seed_of_ride != 0 else randi()))
	_start()


## Host: the level is about to change into the next one; her place and what is drawn go along.
func hand_over() -> void:
	if hunt == null:
		return
	_was_at = route.project(cow.global_position)
	_was_high = (FieldJoin.TO_FARM * cow.global_position).y
	_on_the_way = hunt
	is_on = false


## Host, in the new level: the ride goes on, if one was under way. Her body here takes her place in the corn.
func take_up() -> bool:
	var coming: FieldHunt = _on_the_way
	_on_the_way = null
	if coming == null or not SeamlessCut.is_crossing:
		return false
	hunt = coming
	if not hunt.is_quiet():
		hunt.begin_again()
		_was_at = Vector2(_was_at.x - FieldHunt.STALK_SIDE, FieldHunt.STALK_SIDE * (1.0 if _was_at.y >= 0.0 else -1.0))
	hunt.holds_back = false
	# The level has only begun: its ground does not answer yet, but it is the old one.
	var at: Vector3 = route.at(_was_at) + Vector3.UP * _was_high
	stage.cut_to(at, at + route.way_at(_was_at.x) * 10.0)
	_start()
	return true


func _start() -> void:
	is_on = true
	is_held = false
	_paces.clear()
	_metres.clear()
	stage.let_go()
	cow.is_calm = false
	cow.x_limit = INF
	cow.shrugs_off_bikes = true
	_nothing_stops_her()
	_was_up = true
	_set_up(false)


## Host: the ride is over, for good or for a retry.
func stop() -> void:
	if not is_on:
		return
	is_on = false
	cow.hold()
	cow.shrugs_off_bikes = false
	_apply_up.rpc(false)


## Host: after a kill the team survives she goes on.
func resume() -> void:
	if not is_on:
		return
	is_held = false
	stage.let_go()
	cow.is_calm = false
	hunt.begin_again()
	_set_up(false)


## Host, every tick while the ride is on.
func tick(delta: float, team: Array[Player]) -> void:
	if not is_on or is_held:
		return
	var living: Array[Player] = team.filter(func(player: Player) -> bool: return not player.is_dead)
	var riders: Array[FieldHunt.Rider] = riders_of(living, delta)
	if riders.is_empty():
		return
	var at: Vector2 = route.project(cow.global_position)
	hunt.is_open = spread(living).x >= LOW_FROM
	hunt.step(delta, at, riders)
	cow.drive_to(route.at(hunt.goal), hunt.speed)
	_set_up(hunt.is_up)
	if hunt.is_up and not cow.is_in_tentacle_form():
		cow.set_combat(true, false)
	if hunt.roars:
		cow.voice.speak(&"cow_roar")
		_apply_shake.rpc()
	if hunt.noise.is_finite():
		_apply_rush.rpc(ground(hunt.noise), BREAK_DB)
	_rustle(delta, at)
	var taken: int = hunt.taken(at, riders)
	if taken != 0:
		_take(living.filter(func(player: Player) -> bool: return player.get_multiplayer_authority() == taken)[0])


## The living as the hunt sees them.
func riders_of(living: Array[Player], delta: float) -> Array[FieldHunt.Rider]:
	var riders: Array[FieldHunt.Rider] = []
	for player: Player in living:
		var peer: int = player.get_multiplayer_authority()
		var place: Vector2 = route.project(player.global_position)
		var got_on: float = (place.x - _metres.get(peer, place.x)) / maxf(delta, 0.001)
		_metres[peer] = place.x
		if absf(got_on) < NO_RIDING:
			_paces[peer] = lerpf(_paces.get(peer, FieldHunt.FULL), got_on, 1.0 - exp(-delta / PACE_OVER))
		riders.append(FieldHunt.Rider.new(peer, place, _paces.get(peer, FieldHunt.FULL)))
	return riders


## How far the first and the last of them are along the track (metres).
func spread(living: Array[Player]) -> Vector2:
	var least: float = INF
	var most: float = -INF
	for player: Player in living:
		var metre: float = route.project(player.global_position).x
		least = minf(least, metre)
		most = maxf(most, metre)
	return Vector2(most, least)


## The ground at a place of the field.
func ground(place: Vector2) -> Vector3:
	var at: Vector3 = route.at(place)
	var found: Vector3 = stage.ground_at(at)
	return found if found.is_finite() else at


func _take(player: Player) -> void:
	is_held = true
	cow.hold()
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null:
		ride.dismount_to_walk(player.get_multiplayer_authority())
	caught.emit(player)


func _set_up(up: bool) -> void:
	if up == _was_up:
		return
	_was_up = up
	if up:
		cow.set_combat(true, false)
	cow.set_leg_length(Zorka.GIANT_LEGS if up else 0.0, RISES if up else SINKS)
	_apply_up.rpc(up)


func _rustle(delta: float, at: Vector2) -> void:
	_rustle_in -= delta
	if _rustle_in > 0.0 or absf(at.y) < 4.0:
		return
	var every: Vector2 = BREAKS if hunt.is_up else RUSTLES
	_rustle_in = randf_range(every.x, every.y)
	_apply_rush.rpc(cow.global_position, BREAK_DB if hunt.is_up else RUSTLE_DB)


func _nothing_stops_her() -> void:
	for pattern: String in PASSES:
		for piece: Node in get_parent().find_children(pattern, "", true, false):
			if piece is PhysicsBody3D:
				cow.add_collision_exception_with(piece as PhysicsBody3D)
			for body: Node in piece.find_children("*", "PhysicsBody3D", true, false):
				cow.add_collision_exception_with(body as PhysicsBody3D)
	for vehicle: Node in get_tree().get_nodes_in_group(&"vehicles"):
		if vehicle is PhysicsBody3D:
			cow.add_collision_exception_with(vehicle as PhysicsBody3D)


# ---- every peer ---------------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if cow.visible:
		WindSway.bend(cow.global_position, BENDS.y if _shown_up else BENDS.x)
	else:
		WindSway.bend(Vector3.ZERO, 0.0)


func _physics_process(_delta: float) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
			if bike != null and bike.kind == Vehicle.Kind.BIKE and bike.driver() == player.get_multiplayer_authority():
				_lead_home(bike)


## The handlebar of this peer's own bike turns towards the track, the harder the farther it is from it.
func _lead_home(bike: Vehicle) -> void:
	var place: Vector2 = route.project(bike.global_position)
	if place.x <= 0.0 or place.x >= route.length():
		_farthest = 0.0
		return
	_farthest = maxf(_farthest, place.x)
	var pull: float = pull_at(place, _farthest)
	if pull <= 0.0:
		return
	var to: Vector3 = route.at(Vector2(place.x + AIMS_AHEAD, 0.0)) - bike.global_position
	bike.pull_handlebar(PULL_RATE * pull * clampf(angle_difference(bike.global_rotation.y, atan2(-to.x, -to.z)) * 2.0, -1.0, 1.0))


## 0 near the track, 1 where the bike turns whatever its rider does.
static func pull_at(place: Vector2, farthest: float) -> float:
	return maxf(smoothstep(PULLS_FROM, PULLS_FIRMLY, absf(place.y)), smoothstep(BACK_FROM, BACK_FIRMLY, farthest - place.x))


func _build_presence() -> void:
	_glow = OmniLight3D.new()
	_glow.name = "FieldGlow"
	_glow.position = GLOW_AT
	_glow.omni_range = GLOW_RANGE
	_glow.light_color = CowReveal.GLOW_COLOUR
	_glow.light_energy = GLOW_ENERGY
	_glow.light_specular = 0.0
	_glow.visible = false
	FigureLight.limit(_glow)
	cow.add_child(_glow)
	_thunder = AudioStreamPlayer3D.new()
	_thunder.name = "FieldThunder"
	_thunder.stream = THUNDER
	_thunder.volume_db = THUNDER_DB
	_thunder.unit_size = 9.0
	_thunder.max_distance = THUNDER_REACH
	_thunder.bus = Settings.BUS_SFX
	_thunder.finished.connect(_thunder.play)
	cow.add_child(_thunder)


## Up out of the corn, or down in it: her light and the thunder of her legs.
@rpc("authority", "call_local", "reliable")
func _apply_up(up: bool) -> void:
	_shown_up = up
	_glow.visible = up
	if up:
		FigureLight.mark(cow)
		if not _thunder.playing:
			_thunder.play()
	else:
		_thunder.stop()


@rpc("authority", "call_local", "reliable")
func _apply_rush(at: Vector3, volume_db: float) -> void:
	if at.is_finite() and is_finite(volume_db):
		AiSfx.play_at(self, RUSH, at + Vector3.UP, clampf(volume_db, -40.0, BREAK_DB), RUSH_REACH)


@rpc("authority", "call_local", "reliable")
func _apply_shake() -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.shake(SHAKE * (1.0 - clampf(player.global_position.distance_to(cow.global_position) / SHAKE_REACH, 0.0, 1.0)))
