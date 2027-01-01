class_name BikeSpill
extends Node
## A fall off the bike by the river that costs nothing: whoever throws it about on the grass (the brake with the handlebar
## over, or full speed with it over) skids, goes over and lies there laughing; so does whoever rides at full speed into a
## wall. Nothing breaks, no health is lost, E and they ride on. The rider's peer feels the skid, the host decides the fall,
## every peer sees it. Only while the bikes are whole and the evening is easy (`Vehicle.is_easy`).

## Every peer: this one lies in the grass.
signal fell(peer: int)

const LUNGS: GDScript = preload("res://game/player/breathing.gd")
const NODE_NAME: String = "Spill"
const LOOSE: Array[StringName] = [&"grass", &"gravel"]
## With the brake it begins at this speed, without it only at full speed (m/s); it goes on until it is this slow.
const FROM: float = 5.4
const RECKLESS: float = 7.2
const UNTIL: float = 2.0
## The handlebar has to be this far over.
const OVER: float = 0.6
## Wheels that lock do not hold: this is left of the brake. It comes round so much faster, and leans so far.
const LOCKED: float = 0.28
const COMES_ROUND: float = 1.1
const LEANS: float = 2.6
## So long until it is over, and until it has caught itself when they let go (seconds).
const GOES: float = 0.55
const CATCHES: float = 0.35
## Into something solid at this speed (m/s): no usual pace is as fast.
const INTO_A_WALL: float = 7.0

## The host: the slowest it believes, and not twice within so long (m/s, seconds).
const LEAST: float = 3.0
const AGAIN_AFTER: float = 1.5
## Nor is the same bike heard to skid again so soon after the last time.
const SKIDS_AGAIN_AFTER: float = 0.45
## The body goes on with this share of the speed, no faster than this, a little up, and lies so long.
const ON: float = 0.5
const ON_MOST: float = 4.0
const UP: float = 1.6
const LIES: float = 1.15

const DOWN_SECONDS: float = 0.22
## Laughing: the one in the grass, then somebody who saw it from no further than this (seconds, metres).
const LAUGHS_AFTER: float = 0.9
const OTHERS_AFTER: float = 1.7
const SEEN_FROM: float = 22.0
const LAUGH_DB: float = -3.0
const GRASS: Color = Color(0.42, 0.4, 0.2)

## The rider's peer: 0 the wheels hold, 1 it is over.
var slip: float = 0.0
var falls: int = 0

var _bike: Vehicle
var _way: float = 0.0
## What the wheels stood on last.
var _ground: StringName = &""
var _is_told: bool = false
var _last_ms: int = -100000
var _skid_ms: int = -100000
var _stood: Transform3D
var _lies: bool = false
var _going_down: Tween


static func add_to(bike: Vehicle) -> BikeSpill:
	var made: BikeSpill = BikeSpill.new()
	# Named before it is added: it has RPCs. Whoever drives the bike, this node stays the host's.
	made.name = NODE_NAME
	made._bike = bike
	bike.spill = made
	bike.add_child(made)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server() and _lies:
			_apply_lies.rpc_id(peer))


# ---- the rider's peer -----------------------------------------------------------------------------------------------

## One step in the saddle.
func slide(steer: float, brakes: bool, delta: float) -> void:
	var ground: StringName = _bike.floor_kind()
	if ground != &"":
		_ground = ground
	var goes: bool = _bike.is_easy() and skids(_ground, _bike.speed, steer, brakes, slip > 0.0)
	if goes and slip <= 0.0:
		_way = signf(steer)
		_is_told = false
		_tell_skid()
	slip = move_toward(slip, 1.0 if goes else 0.0, delta / (GOES if goes else CATCHES))
	if slip >= 1.0:
		go_down()


## Whether the wheels go from under them. `already`: they are on their way.
static func skids(ground: StringName, speed: float, steer: float, brakes: bool, already: bool) -> bool:
	if not LOOSE.has(ground) or absf(steer) < OVER:
		return false
	if already:
		return speed >= UNTIL and (brakes or speed >= RECKLESS)
	return speed >= (FROM if brakes else RECKLESS)


func lean() -> float:
	return -_way * slip * LEANS


func is_a_fall(at_speed: float) -> bool:
	return _bike.is_easy() and at_speed >= INTO_A_WALL


func go_down() -> void:
	slip = 0.0
	if _is_told or _bike.driver() == 0:
		return
	_is_told = true
	if multiplayer.is_server():
		_fall(_bike.driver())
	else:
		_request_fall.rpc_id(1)
	# A refusal is no end of it.
	get_tree().create_timer(AGAIN_AFTER, false).timeout.connect(func() -> void: _is_told = false)


func _tell_skid() -> void:
	if multiplayer.is_server():
		_skid(_bike.driver())
	else:
		_request_skid.rpc_id(1)


# ---- the host -------------------------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "unreliable")
func _request_skid() -> void:
	if multiplayer.is_server():
		_skid(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func _request_fall() -> void:
	if multiplayer.is_server():
		_fall(multiplayer.get_remote_sender_id())


func _skid(peer: int) -> void:
	if peer == 0 or peer != _bike.driver() or not _bike.is_easy() or _bike.recent_speed < LEAST or not _rests(SKIDS_AGAIN_AFTER) \
			or GameClock.msec() - _skid_ms < int(SKIDS_AGAIN_AFTER * 1000.0):
		return
	_skid_ms = GameClock.msec()
	_apply_skid.rpc()


## Off the saddle and into the grass, the way the bike went.
func _fall(peer: int) -> void:
	if peer == 0 or peer != _bike.driver() or not _bike.is_easy() or _bike.recent_speed < LEAST or not _rests(AGAIN_AFTER):
		return
	_last_ms = GameClock.msec()
	var rider: Player = _player(peer)
	if rider == null or rider.is_dead:
		return
	var way: Vector3 = -_bike.global_basis.z * minf(_bike.recent_speed * ON, ON_MOST) + Vector3.UP * UP
	_bike.release_rider(peer)
	rider.knock.rpc_id(peer, way, LIES)
	_apply_fall.rpc(peer)


func _rests(seconds: float) -> bool:
	return GameClock.msec() - _last_ms >= int(seconds * 1000.0)


# ---- every peer ----------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "unreliable")
func _apply_skid() -> void:
	AiSfx.play_at(self, "bike_brake", _bike.global_position, -5.0, 22.0)
	WorldSfx.play_at(self, "body_hay", _bike.global_position, -4.0, 1.3, 18.0)
	Vfx.burst(self, _bike.global_position + Vector3.UP * 0.1, GRASS, 10, 2.2, 0.045)


@rpc("authority", "call_local", "reliable")
func _apply_fall(peer: int) -> void:
	falls += 1
	_lay_down(true)
	var at: Vector3 = _bike.global_position
	WorldSfx.play_at(self, "body_thud", at, -2.0, 1.1, 22.0)
	WorldSfx.play_at(self, "veh:bike_rattle_%d" % randi_range(1, 3), at, 0.0, 0.9, 22.0)
	Vfx.burst(self, at + Vector3.UP * 0.2, GRASS, 22, 3.4, 0.055)
	fell.emit(peer)
	var who: Player = _player(peer)
	if who != null:
		_laugh_in(LAUGHS_AFTER, who, LUNGS.voice_of(who.character))
		_somebody_laughs(who)


@rpc("authority", "call_remote", "reliable")
func _apply_lies() -> void:
	_lay_down(false)


## It lies as it fell until somebody takes it.
func lies() -> bool:
	if _lies and (_bike.driver() != 0 or _bike.is_pushed()):
		_get_up()
	return _lies


func _lay_down(is_seen: bool) -> void:
	if _lies or _bike.look() == null:
		return
	_lies = true
	var look: Node3D = _bike.look()
	look.rotation.z = 0.0
	_stood = look.transform
	(look as HeroBike).set_stand(false)
	Vehicle.lay_down(look)
	if not is_seen:
		return
	var lying: Transform3D = look.transform
	look.transform = _stood
	_going_down = create_tween()
	_going_down.tween_method(func(share: float) -> void: look.transform = _stood.interpolate_with(lying, share), 0.0, 1.0, DOWN_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _get_up() -> void:
	_lies = false
	if _going_down != null:
		_going_down.kill()
	_bike.look().transform = _stood
	var wheel: Node3D = _bike.look().find_child("WheelF*", true, false) as Node3D
	if wheel != null:
		wheel.rotation.y -= Vehicle.LYING_WHEEL


## Whoever is nearest and saw it: a friend, or Arman.
func _somebody_laughs(faller: Player) -> void:
	var best: Node3D = null
	var nearest: float = SEEN_FROM
	var voice: String = "male"
	for player: Player in Graybox.players(get_tree()):
		var far: float = player.global_position.distance_to(faller.global_position)
		if player != faller and player.multiplayer == multiplayer and far < nearest:
			nearest = far
			best = player
			voice = LUNGS.voice_of(player.character)
	for node: Node in get_tree().get_nodes_in_group(RoadFriend.GROUP):
		var friend: Node3D = node as Node3D
		if friend.multiplayer == multiplayer and friend.global_position.distance_to(faller.global_position) < nearest:
			best = friend
			voice = "male"
	if best != null:
		_laugh_in(OTHERS_AFTER, best, voice)


func _laugh_in(seconds: float, who: Node3D, voice: String) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_instance_valid(who) and is_inside_tree():
			AiSfx.play_at(self, "laugh_" + voice, who.global_position + Vector3.UP * 1.2, LAUGH_DB, 34.0))


func _player(peer: int) -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.multiplayer == multiplayer and player.get_multiplayer_authority() == peer:
			return player
	return null
