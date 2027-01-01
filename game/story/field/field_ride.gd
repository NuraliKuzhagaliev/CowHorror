class_name FieldRide
extends Node
## Chapter 1, the ride through the field to the farm, some 540 m: the cow hunts them by ear (`FieldHunt`, the four acts of
## docs/story/STORY_BIBLE.md, 5.6). The host thinks and moves her body, asks who is loud, who shines and who stands still,
## and tells everybody what happens; every peer sets her claws down (`FieldClaws`), hears and sees it (`FieldPresence`) and
## steers its own bike. Whoever strays from the track or turns back feels the handlebar pull towards it.
##
## The steppe's level and the farm's each have one; the hunt itself goes over from the one to the other (`hand_over`).

signal caught(player: Player)
## Host: somebody says one of the lines of the scene (`FieldHunt.Line`); `peer` 0: anybody.
signal said(line: FieldHunt.Line, peer: int)

const NODE_NAME: String = "FieldRide"
## The pace of a rider is what they really got on, over about so long (s); more than this in a moment is no riding.
const PACE_OVER: float = 0.3
const NO_RIDING: float = 12.0
## From this metre on the corn is behind them: stubble and low crops as far as the farm.
const LOW_FROM: float = FieldHunt.CORN_ENDS
const TALL_ASIDE: float = 40.0
const COMES_BEHIND: float = 22.0
## How often the others are told how close she is (s).
const TELLS_EVERY: float = 0.2
## Noises of theirs that she hears, by kind: from which radius on, and how much each draws her.
const VOICE_FROM: float = 4.2
const VOICE_DRAWS: Vector2 = Vector2(0.03, 0.12)
const VOICE_MOST: float = 12.0
const BELL_DRAWS: float = 0.35
const THING_FROM: float = 2.5
const THING_DRAWS: float = 0.25
## A beam finds her when it points at her this nearly (radians) from no farther than this (metres).
const BEAM: float = 0.3
const BEAM_REACH: float = 24.0
const PHONE_REACH: float = 7.0
## What a blow leaves of a bike's speed.
const LEFT_BY_A_BLOW: float = 0.2
## After a blow in the chase the claw is out of the ground again so soon (s).
const STAYS_IN: float = 0.3
const OUT_IN: float = 0.35
## One of the four claws hangs over its place so long before it comes down (s).
const HANGS_FOR: float = 0.3
## The handlebar: from so far off the track it pulls, from so far it turns the bike whatever one does; the same for riding
## back past the farthest one has been. Towards a point of the track so far ahead.
const PULLS_FROM: float = 12.0
const PULLS_FIRMLY: float = 20.0
const BACK_FROM: float = 10.0
const BACK_FIRMLY: float = 20.0
const PULL_RATE: float = 2.7
const AIMS_AHEAD: float = 16.0
## A claw across the track: the wheel stops so far before it.
const STOPS_BEFORE: float = 1.6
## The bike that a claw has stopped, or thrown aside, is wrenched round at this rate (rad/s) for so long.
const WRENCH: float = 1.5
const WRENCH_FOR: float = 0.3
## And by each of her steps near by: hardly, for a blink.
const JOLT: float = 1.1
const JOLT_FOR: float = 0.07
## On legs of five metres no bank is steep for her: where the two maps meet there is one (radians).
const STEEPEST: float = 1.3
## Things of the fields and the walls at their edges that do not hold her up.
const PASSES: Array[String] = ["Walls", "env_field_haystacks", "env_field_landmarks", "lamp_*", "loc03_bounds*", "env_farm_bounds*", "env_loc03_guardrail*"]
## The events every peer is told; the others are the host's own business.
const TOLD: Array[FieldHunt.Kind] = [
	FieldHunt.Kind.CRACK, FieldHunt.Kind.RAISE, FieldHunt.Kind.STAB, FieldHunt.Kind.HALT, FieldHunt.Kind.PULL, FieldHunt.Kind.BAR,
	FieldHunt.Kind.UNBAR, FieldHunt.Kind.CLAW, FieldHunt.Kind.OVER_THEM, FieldHunt.Kind.NOTE, FieldHunt.Kind.NOTE_AGAIN,
	FieldHunt.Kind.BEEP, FieldHunt.Kind.BURST, FieldHunt.Kind.MARK, FieldHunt.Kind.DOWN, FieldHunt.Kind.NEAR,
]

## What the card says when she has had the last of them.
const CARDS: Dictionary[FieldHunt.Cause, String] = {
	FieldHunt.Cause.HEARD: "FIELD_DIED_HEARD", FieldHunt.Cause.LIGHT: "FIELD_DIED_LIGHT",
	FieldHunt.Cause.MOVED: "FIELD_DIED_MOVED", FieldHunt.Cause.CHASED: "FIELD_DIED_CHASED",
}

## The hunt on its way from the old level to the new one (host).
static var _on_the_way: FieldHunt

var route: FieldRoute
var cow: N1Zorka
var stage: CowStage
var hunt: FieldHunt
var is_on: bool = false
## Host: she has one of them, and stands over the body.
var is_held: bool = false
## For the tests: the side she walks on (0: either).
var side_of_ride: float = 0.0
## Every peer: her claws and body, once she has been here, and what is seen and heard of it all.
var claws: FieldClaws
var presence: FieldPresence
## Every peer: what the host has said last.
var act: FieldHunt.Act = FieldHunt.Act.DONE
var closeness: float = 0.0
var watched: int = 0
## Every peer: metres along the track where a claw stands across it, INF: nowhere.
var bar: float = INF

var _paces: Dictionary[int, Vector2] = {}
var _places: Dictionary[int, Vector3] = {}
var _farthest: float = 0.0
var _tell_in: float = 0.0
var _told_act: FieldHunt.Act = FieldHunt.Act.DONE
var _told_stands: bool = true
var _striker: int = 0
var _wrench_left: float = 0.0
var _wrench: float = 0.0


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
	multiplayer.peer_connected.connect(_send_state)
	presence = FieldPresence.create(self)
	if multiplayer.is_server():
		_listen_to_the_noise.call_deferred()


func _exit_tree() -> void:
	WindSway.bend(Vector3.ZERO, 0.0)
	WindSway.wake([])


# ---- the host ---------------------------------------------------------------------------------------------------------

## Host: she runs behind them already (the chase down the road) and is lost in the corn with a roar that is cut off. When
## she is not here at all she comes in it, behind them. `again`: they know it.
func begin(team: Array[Player], again: bool = false) -> void:
	if not stage.is_there():
		var last: float = spread(team).y
		stage.cut_to(ground(Vector2(last - COMES_BEHIND, FieldHunt.FIRST_BESIDE)), ground(Vector2(last, 0.0)))
	hunt = FieldHunt.new(side_of_ride if side_of_ride != 0.0 else [1.0, -1.0].pick_random(), again)
	cow.voice.speak(&"cow_roar")
	_start()


## Host: the level is about to change into the next one: the hunt goes along.
func hand_over() -> void:
	if hunt == null:
		return
	_on_the_way = hunt
	is_on = false


## Host, in the new level: the ride goes on, if one was under way. She has gone to the farm, they think.
func take_up() -> bool:
	var coming: FieldHunt = _on_the_way
	_on_the_way = null
	if coming == null or not SeamlessCut.is_crossing:
		return false
	hunt = coming
	hunt.cross()
	_start()
	return true


## Host: the last act alone (a retry on the farm's side).
func begin_in_the_lull() -> void:
	hunt = FieldHunt.new(side_of_ride if side_of_ride != 0.0 else [1.0, -1.0].pick_random())
	hunt.begin_in_the_lull()
	if stage.is_there():
		stage.cut()
	_start()


func _start() -> void:
	is_on = true
	is_held = false
	_paces.clear()
	_places.clear()
	if stage.is_there():
		stage.let_go()
	cow.x_limit = INF
	cow.shrugs_off_bikes = true
	cow.floor_max_angle = STEEPEST
	_nothing_stops_her()
	_told_act = FieldHunt.Act.DONE
	wear(true)
	_tell_what_changed()


## Host: the ride is over, for good or for a retry.
func stop() -> void:
	if not is_on:
		return
	is_on = false
	cow.hold()
	cow.shrugs_off_bikes = false
	_apply_act.rpc(FieldHunt.Act.DONE, false, 0)
	wear(false)


## Host: another one runs her from here, as she runs (`ArrivalChase`).
func give_her_away() -> void:
	if not is_on:
		return
	is_on = false
	hunt.finish()
	_apply_act.rpc(FieldHunt.Act.DONE, true, 0)


## Host: after a kill the team survives she goes on.
func resume() -> void:
	if not is_on:
		return
	is_held = false
	# How they rode before the kill says nothing about now.
	_paces.clear()
	_places.clear()
	stage.let_go()
	hunt.go_on()
	_told_act = FieldHunt.Act.DONE
	_tell_what_changed()


## Host: she gets the body of the field, or gives it back: her own.
func wear(on: bool) -> void:
	if on:
		cow.set_combat(true, false)
		cow.set_leg_length(Zorka.GIANT_LEGS, 0.05)
	_apply_claws.rpc(on)
	if not on:
		cow.set_leg_length(0.0, 0.05)
		if not stage.is_there():
			cow.set_combat(false, false)


## Host: at the fence, once, near by.
func whistle_near() -> void:
	_apply_whistle.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_whistle() -> void:
	presence.whistle(1, FieldPresence.WHISTLE_NEAR_THE_FENCE)


## Host, every tick while the ride is on.
func tick(delta: float, team: Array[Player]) -> void:
	if not is_on or is_held:
		return
	var living: Array[Player] = team.filter(func(player: Player) -> bool: return not player.is_dead)
	var riders: Array[FieldHunt.Rider] = riders_of(living, delta)
	if riders.is_empty():
		return
	hunt.step(delta, route.project(cow.global_position), riders)
	for event: FieldHunt.Event in hunt.events:
		_happen(event)
	_move_her()
	_tell_what_changed()
	_tell_in -= delta
	if _tell_in <= 0.0:
		_tell_in = TELLS_EVERY
		_apply_closeness.rpc(hunt.closeness)
	if hunt.taken != 0:
		for player: Player in living:
			if player.get_multiplayer_authority() == hunt.taken:
				_take(player)
				return


## Her body goes where the hunt wants it: with her face along the track while they are among her legs, else where she runs.
func _move_her() -> void:
	if hunt.is_away or not stage.is_there():
		return
	cow.is_calm = hunt.act != FieldHunt.Act.CHASE
	var at: Vector3 = route.at(hunt.goal)
	if hunt.act in [FieldHunt.Act.TAKE, FieldHunt.Act.GOES, FieldHunt.Act.CHASE]:
		cow.drive_to(at, hunt.speed)
	else:
		var way: Vector3 = route.way_at(route.project(cow.global_position).x)
		cow.slide_to(at, hunt.speed, atan2(-way.x, -way.z))


## Host: what the hunt says has happened: some of it is done here, the rest is told.
func _happen(event: FieldHunt.Event) -> void:
	match event.kind:
		FieldHunt.Kind.SAY:
			said.emit(event.index as FieldHunt.Line, event.peer)
			return
		FieldHunt.Kind.GONE:
			stage.cut()
			return
		FieldHunt.Kind.HALT, FieldHunt.Kind.DOWN:
			var bike: Vehicle = Vehicle.of_peer(event.peer, get_tree())
			if bike != null:
				bike.shed_speed(0.0 if event.kind == FieldHunt.Kind.HALT else LEFT_BY_A_BLOW)
		FieldHunt.Kind.BURST:
			var at: Vector3 = ground(event.at)
			stage.cut_to(at, at + route.way_at(event.at.x) * 10.0)
			stage.let_go()
			wear(true)
			cow.voice.speak(&"cow_roar")
		FieldHunt.Kind.NEAR:
			cow.voice.speak(&"cow_roar")
	if event.kind in TOLD:
		_apply_event.rpc(event.kind, ground(event.at), event.peer, event.index)


func _tell_what_changed() -> void:
	var is_up: bool = hunt.stands > 0.5
	if hunt.act == _told_act and is_up == _told_stands and hunt.watches == watched:
		return
	_told_act = hunt.act
	_told_stands = is_up
	_apply_act.rpc(hunt.act, is_up, hunt.watches)


## The living as the hunt sees them.
func riders_of(living: Array[Player], delta: float) -> Array[FieldHunt.Rider]:
	var riders: Array[FieldHunt.Rider] = []
	for player: Player in living:
		var peer: int = player.get_multiplayer_authority()
		var here: Vector3 = player.global_position
		var moved: Vector3 = (here - _places.get(peer, here)) * Vector3(1.0, 0.0, 1.0) / maxf(delta, 0.001)
		_places[peer] = here
		var place: Vector2 = route.project(here)
		var now: Vector2 = Vector2(moved.dot(route.way_at(place.x)), moved.length())
		if now.y < NO_RIDING:
			_paces[peer] = (_paces.get(peer, now) as Vector2).lerp(now, 1.0 - exp(-delta / PACE_OVER))
		var pace: Vector2 = _paces.get(peer, Vector2.ZERO)
		var rider: FieldHunt.Rider = FieldHunt.Rider.new(peer, place, pace.x, pace.y)
		rider.is_lit = is_lit(player)
		rider.finds_her = finds_her(player)
		rider.is_on_foot = Vehicle.of_peer(peer, get_tree()) == null
		riders.append(rider)
	return riders


## Any light of theirs: the torch, the phone, the lamp of the bike they sit on.
func is_lit(player: Player) -> bool:
	var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	return player.flashlight.is_on or player.pocket_light.is_shining() or bike != null and bike.lamp != null and bike.lamp.is_lit


## A light in their hand points at her body or at one of her claws.
func finds_her(player: Player) -> bool:
	var reach: float = BEAM_REACH if player.flashlight.is_on else PHONE_REACH if player.pocket_light.is_shining() else 0.0
	if reach <= 0.0 or not cow.visible or hunt == null or hunt.is_away:
		return false
	var eyes: Transform3D = player.view_transform()
	var way: Vector2 = Vector2(-eyes.basis.z.x, -eyes.basis.z.z)
	var to: Vector2 = Vector2(cow.global_position.x - eyes.origin.x, cow.global_position.z - eyes.origin.z)
	return to.length() < reach and way.length() > 0.2 and absf(way.angle_to(to)) < BEAM


## How far the first and the last of them are along the track (metres).
func spread(living: Array[Player]) -> Vector2:
	var least: float = INF
	var most: float = -INF
	for player: Player in living:
		var metre: float = route.project(player.global_position).x
		least = minf(least, metre)
		most = maxf(most, metre)
	return Vector2(most, least)


## The ground at a place of the field, not the bike that stands on it.
func ground(place: Vector2) -> Vector3:
	var at: Vector3 = route.at(place)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 25.0, at + Vector3.DOWN * 25.0, 1, not_ground())
	var hit: Dictionary = cow.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] as Vector3 if not hit.is_empty() else at


## What a ray for the ground passes through: she and the bikes.
func not_ground() -> Array[RID]:
	var bodies: Array[RID] = [cow.get_rid()]
	for vehicle: Node in get_tree().get_nodes_in_group(&"vehicles"):
		if vehicle is CollisionObject3D:
			bodies.append((vehicle as CollisionObject3D).get_rid())
	return bodies


func _take(player: Player) -> void:
	is_held = true
	cow.hold()
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null:
		ride.dismount_to_walk(player.get_multiplayer_authority())
	caught.emit(player)


func _listen_to_the_noise() -> void:
	if NoiseSystem.current != null and not NoiseSystem.current.noise_made.is_connected(_on_noise):
		NoiseSystem.current.noise_made.connect(_on_noise)


## Host: a bell, a loud voice in the microphone, a thing thrown or shaken.
func _on_noise(_at: Vector3, radius: float, kind: NoiseSystem.Kind, source_peer: int) -> void:
	if is_on and hunt != null and source_peer != 0:
		hunt.hear(source_peer, loudness_of(kind, radius))


static func loudness_of(kind: NoiseSystem.Kind, radius: float) -> float:
	match kind:
		NoiseSystem.Kind.VOICE:
			return lerpf(VOICE_DRAWS.x, VOICE_DRAWS.y, inverse_lerp(VOICE_FROM, VOICE_MOST, minf(radius, VOICE_MOST))) if radius >= VOICE_FROM else 0.0
		NoiseSystem.Kind.ENGINE:
			return BELL_DRAWS
		NoiseSystem.Kind.ITEM:
			return THING_DRAWS if radius >= THING_FROM else 0.0
	return 0.0


func _nothing_stops_her() -> void:
	for pattern: String in PASSES:
		for piece: Node in get_parent().find_children(pattern, "", true, false):
			if piece is PhysicsBody3D:
				cow.add_collision_exception_with(piece as PhysicsBody3D)
			for body: Node in piece.find_children("*", "PhysicsBody3D", true, false):
				cow.add_collision_exception_with(body as PhysicsBody3D)
	for vehicle: Node in get_tree().get_nodes_in_group(Vehicle.EVERY_ONE):
		if vehicle is PhysicsBody3D:
			cow.add_collision_exception_with(vehicle as PhysicsBody3D)


## Host: somebody has come into the running game.
func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server() or claws == null and not is_on:
		return
	_apply_claws.rpc_id(peer_id, claws != null)
	_apply_act.rpc_id(peer_id, act, claws == null or claws.stands, watched)
	if is_finite(bar):
		_apply_event.rpc_id(peer_id, FieldHunt.Kind.BAR, ground(Vector2(bar, 0.0)), 0, 0)
	if hunt != null and act in [FieldHunt.Act.RING, FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE]:
		for index: int in hunt.ring.size():
			_apply_event.rpc_id(peer_id, FieldHunt.Kind.CLAW, ground(hunt.ring[index]), 0, index)


# ---- every peer ---------------------------------------------------------------------------------------------------------

## Everybody of this session who lives.
func everybody() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool: return player.multiplayer == multiplayer)


## The player at this machine.
func me() -> Player:
	for player: Player in everybody():
		if player.is_multiplayer_authority():
			return player
	return null


## Every peer: how much of the night is taken away now (0 to 1).
func hush_now() -> float:
	return presence.hush()


## Every peer: a hunt is under way.
func is_on_the_way() -> bool:
	return act != FieldHunt.Act.DONE


## The stalks stand high round the player at this machine.
func is_in_tall_corn() -> bool:
	var player: Player = me()
	if player == null:
		return false
	var place: Vector2 = route.project(player.global_position)
	return place.x > 0.0 and place.x < LOW_FROM and absf(place.y) < TALL_ASIDE


func _physics_process(delta: float) -> void:
	_wrench_left = maxf(_wrench_left - delta, 0.0)
	var player: Player = me()
	if player == null:
		return
	var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if bike == null or bike.kind != Vehicle.Kind.BIKE or bike.driver() != player.get_multiplayer_authority():
		return
	if _wrench_left > 0.0:
		bike.pull_handlebar(_wrench)
	else:
		_lead_home(bike)
	_mind_the_bar(bike)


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


## A claw as thick as a tree stands across the track: this peer's own wheel stops before it.
func _mind_the_bar(bike: Vehicle) -> void:
	if not is_finite(bar) or bike.speed <= 0.0:
		return
	var left: float = bar - STOPS_BEFORE - route.project(bike.global_position).x
	if (-bike.global_basis.z).dot(route.way_at(bar)) > 0.2 and left > -4.0:
		bike.speed = minf(bike.speed, maxf(left, 0.0) * 3.0)


## Whose face her head hangs before.
func _eyes_of(peer: int) -> Vector3:
	for player: Player in everybody():
		if player.get_multiplayer_authority() == peer:
			return player.view_transform().origin
	return Vector3.INF


@rpc("authority", "call_local", "reliable")
func _apply_claws(on: bool) -> void:
	if on and claws == null:
		claws = FieldClaws.take(cow)
		if claws != null:
			claws.passes_through = not_ground
		if claws != null:
			presence.follow(claws)
	elif not on and claws != null:
		claws.leave()
		claws = null
		presence.follow(null)


@rpc("authority", "call_local", "reliable")
func _apply_act(value: int, is_up: bool, watches: int) -> void:
	if value < 0 or value > FieldHunt.Act.DONE:
		return
	var before: FieldHunt.Act = act
	act = value as FieldHunt.Act
	watched = watches
	# All the sounds of a hunt are the presence's until there is a chase; nothing of her holds up a bike between her legs.
	cow.is_hushed = act not in [FieldHunt.Act.CHASE, FieldHunt.Act.DONE]
	if act != FieldHunt.Act.DONE:
		cow.collision_layer = 0
	elif cow.visible:
		cow.collision_layer = 1 << 3
	if claws != null:
		claws.stands = is_up
		claws.face_of = _eyes_of.bind(watches) if watches != 0 else Callable()
		if act in [FieldHunt.Act.LISTEN, FieldHunt.Act.TAKE, FieldHunt.Act.GOES, FieldHunt.Act.LULL, FieldHunt.Act.DONE] and act != before:
			claws.let_go()
	if act in [FieldHunt.Act.GOES, FieldHunt.Act.LULL, FieldHunt.Act.LISTEN, FieldHunt.Act.DONE]:
		bar = INF
	if act != before:
		presence.enter(act, before)


@rpc("authority", "call_local", "unreliable_ordered")
func _apply_closeness(value: float) -> void:
	if is_finite(value):
		closeness = clampf(value, 0.0, 1.0)


@rpc("authority", "call_local", "reliable")
func _apply_event(kind: int, at: Vector3, peer: int, index: int) -> void:
	if kind not in TOLD or not at.is_finite():
		return
	if claws != null:
		_move_claw(kind as FieldHunt.Kind, at, index)
	match kind:
		FieldHunt.Kind.BAR:
			bar = route.project(at).x
		FieldHunt.Kind.STAB when act == FieldHunt.Act.WARNING:
			# Nobody rides through a leg as thick as a tree: they stand until it is out of the ground.
			bar = route.project(at).x
		FieldHunt.Kind.UNBAR:
			bar = INF
		FieldHunt.Kind.BURST:
			_shake_the_lamp_out()
		FieldHunt.Kind.DOWN:
			if peer == multiplayer.get_unique_id():
				_wrench_left = WRENCH_FOR
				_wrench = WRENCH * (1.0 if randf() < 0.5 else -1.0)
	presence.happen(kind as FieldHunt.Kind, at, peer, index)


## The blow of her coming puts the lamp of this peer's own bike out: from here on only her red shows the way.
func _shake_the_lamp_out() -> void:
	var player: Player = me()
	var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) if player != null else null
	if bike != null and bike.driver() == player.get_multiplayer_authority():
		bike.set_headlights(false)


## Which of her claws does it, and what.
func _move_claw(kind: FieldHunt.Kind, at: Vector3, index: int) -> void:
	match kind:
		FieldHunt.Kind.RAISE, FieldHunt.Kind.MARK:
			_striker = claws.striker(at)
			claws.raise(_striker, at, 0.25 if kind == FieldHunt.Kind.MARK else 0.4)
		FieldHunt.Kind.STAB:
			claws.strike(_striker, at)
			if act == FieldHunt.Act.CHASE:
				_pull_soon(_striker)
		FieldHunt.Kind.PULL:
			claws.pull(_striker, FieldHunt.PULLS_FOR)
		FieldHunt.Kind.BAR:
			_striker = claws.striker(at)
			claws.stamp(_striker, at, HANGS_FOR)
		FieldHunt.Kind.UNBAR:
			# Only that one: the two behind them stand already when the ring closes.
			claws.free_claw(_striker)
		FieldHunt.Kind.CLAW:
			var is_left: bool = route.project(at).y < 0.0
			if index < 2:
				claws.stamp(FieldClaws.REAR_LEFT if is_left else FieldClaws.REAR_RIGHT, at, HANGS_FOR)
			else:
				claws.stamp(FieldClaws.FRONT_LEFT if is_left else FieldClaws.FRONT_RIGHT, at, HANGS_FOR)


## The ground has jumped under this peer's wheel: a small jerk of the handlebar and a wink of the lamp. It is felt with the
## shaking of the view switched off, too.
func jolt(amount: float) -> void:
	var player: Player = me()
	var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) if player != null else null
	if bike == null:
		return
	if bike.lamp != null:
		bike.lamp.tremble(amount)
	if _wrench_left <= 0.0 and bike.speed > 1.0:
		_wrench_left = JOLT_FOR
		_wrench = JOLT * amount * (1.0 if randf() < 0.5 else -1.0)


func _pull_soon(index: int) -> void:
	await get_tree().create_timer(STAYS_IN, false).timeout
	if is_inside_tree() and claws != null and claws.claws[index].mode == FieldClaws.Mode.STAYS:
		claws.pull(index, OUT_IN)
