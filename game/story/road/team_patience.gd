class_name TeamPatience
extends RefCounted
## Waiting for the whole team, but not for ever: when part of it is there and the rest does not come (somebody went to
## answer the door), the missing ones are brought to the others, so one idle player never stops the chapter for all.
## Whoever was brought and has not moved since is away from the keyboard: nobody waits for them again, they are only
## brought along at the next stop. Somebody who walks or looks about is exploring, and is left to it: now and then they are
## told that the team waits, and only a very long wait brings them too. Host only.

## Without a step or a look for this long somebody is away from the keyboard, and is brought.
const SECONDS: float = 45.0
## Somebody active is brought only after the others have waited this long, and is told of it no more often than this.
const ACTIVE_SECONDS: float = 240.0
const HINT_SECONDS: float = 60.0
const MSG_TEAM_WAITS: String = "MSG_TEAM_WAITS"
const HINTED_META: StringName = &"team_waits_told_at"
## A step (metres) or a turn of the head (radians) of at least this much is a sign of life.
const STEP: float = 0.4
const LOOK: float = 0.04
const APART: float = 1.2
## Somebody who was brought is back in the game once they are this far from where they were put.
const MOVED: float = 3.0
## Somebody this little behind the point on the way (metres) is level with it, not behind.
const AHEAD_SLACK: float = 2.0

## Seconds of this wait. Whoever uses this puts it back to 0 when nobody is waited for any more.
var waited: float = 0.0
## Is called with whoever is about to be brought (a story may put them in a saddle first).
var before_bringing: Callable = Callable()

## Peer -> what they were last seen doing (x, y, z, yaw, pitch), and how far into this wait that was.
var _seen: Dictionary[int, PackedFloat32Array] = {}
var _active_at: Dictionary[int, float] = {}
## Peer -> where they were put.
var _carried: Dictionary[int, Vector3] = {}


## The team without those who were brought and have not moved since: the ones worth waiting for.
func awake(team: Array[Player]) -> Array[Player]:
	return team.filter(func(player: Player) -> bool: return not _is_carried(player))


## True when everybody is within `reach` of `at`. With somebody there the missing ones are brought over when their time is
## up (`due`), and it is true when nobody is missing any more. With nobody there it waits as long as it takes.
func is_ready(team: Array[Player], at: Vector3, reach: float, delta: float) -> bool:
	var late: Array[Player] = team.filter(func(player: Player) -> bool: return player.global_position.distance_to(at) >= reach)
	return wait_for(team, late, delta)


## The same at a stop on a way: he is `along` metres down `route`, standing at `at`. Only those behind him are waited
## for; whoever went on ahead is already where the team is going, and is never brought back for it.
func is_ready_on(team: Array[Player], route: PackedVector3Array, along: float, at: Vector3, reach: float, delta: float) -> bool:
	return wait_for(team, behind_on(team, route, along, at, reach), delta, at)


## Everybody neither within `reach` of `at` nor level with or ahead of the point `along` metres down `route`.
static func behind_on(team: Array[Player], route: PackedVector3Array, along: float, at: Vector3, reach: float) -> Array[Player]:
	return team.filter(func(player: Player) -> bool:
		return player.global_position.distance_to(at) >= reach and PathWalker.project(route, player.global_position) < along - AHEAD_SLACK)


## The same for a caller that knows who is late. True when nobody is late any more. The late are brought to whoever
## stands nearest to `to` (when given), so nobody is put beside a player who ran on far ahead.
func wait_for(team: Array[Player], late: Array[Player], delta: float, to: Vector3 = Vector3.INF) -> bool:
	if late.is_empty():
		waited = 0.0
		return true
	var brought: Array[Player] = due(team, late, delta)
	if brought.is_empty():
		return false
	var here: Array[Player] = _here(team, late)
	var host: Player = here[0]
	if to.is_finite():
		for player: Player in here:
			if player.global_position.distance_to(to) < host.global_position.distance_to(to):
				host = player
	var number: int = 1
	for player: Player in brought:
		if before_bringing.is_valid():
			before_bringing.call(player)
		var spot: Vector3 = _beside(player, host, APART * number)
		bring(player, spot, host.global_rotation.y)
		_carried[player.get_multiplayer_authority()] = spot
		number += 1
	if brought.size() < late.size():
		return false
	waited = 0.0
	return true


## Host, every tick of a wait: those of the `late` whom the others need not wait for any longer. The clock runs only while
## somebody who is awake waits for them.
func due(team: Array[Player], late: Array[Player], delta: float) -> Array[Player]:
	if _here(team, late).is_empty():
		waited = 0.0
		return []
	if waited <= 0.0:
		_seen.clear()
		_active_at.clear()
	waited += delta
	var out: Array[Player] = []
	for player: Player in late:
		if _is_carried(player) or _idle_seconds(player) >= SECONDS or waited >= ACTIVE_SECONDS:
			out.append(player)
		elif waited >= HINT_SECONDS:
			_hint(player)
	return out


func _here(team: Array[Player], late: Array[Player]) -> Array[Player]:
	return awake(team).filter(func(player: Player) -> bool: return not late.has(player))


## How long this wait has seen no sign of life of them.
func _idle_seconds(player: Player) -> float:
	var peer: int = player.get_multiplayer_authority()
	var at: Vector3 = player.global_position
	# Another machine's player holds up or down only in what it has sent.
	var pitch: float = player.get_pitch() if player.is_multiplayer_authority() else (player.get_node(^"Sync") as PlayerSync).net_pitch
	var now: PackedFloat32Array = [at.x, at.y, at.z, player.global_rotation.y, pitch]
	if not _seen.has(peer):
		_seen[peer] = now
	var was: PackedFloat32Array = _seen[peer]
	if (Vector3(was[0], was[1], was[2]).distance_to(at) > STEP or absf(angle_difference(was[3], now[3])) > LOOK
			or absf(was[4] - now[4]) > LOOK):
		_seen[peer] = now
		_active_at[peer] = waited
	return waited - float(_active_at.get(peer, 0.0))


## Behind the host of the wait, or before or beside them where the ground ends there (they may look over the side of the
## bridge), or where they stand themselves.
static func _beside(player: Player, host: Player, away: float) -> Vector3:
	var at: Vector3 = host.global_position
	var back: Vector3 = host.global_basis.z * away
	var side: Vector3 = host.global_basis.x * away
	return FreeSpot.first_on_ground(player, at, [at + back, at - back, at + side, at - side], at)


## Several of these may wait for the same player (the level and its story): the last time is kept with the player.
static func _hint(player: Player) -> void:
	var now: int = Time.get_ticks_msec()
	if player.has_meta(HINTED_META) and now - int(player.get_meta(HINTED_META)) < int(HINT_SECONDS * 1000.0):
		return
	player.set_meta(HINTED_META, now)
	if player.is_multiplayer_authority() or player.multiplayer.get_peers().has(player.get_multiplayer_authority()):
		player.show_message(MSG_TEAM_WAITS)


func _is_carried(player: Player) -> bool:
	var peer: int = player.get_multiplayer_authority()
	if not _carried.has(peer):
		return false
	var from: Vector3 = _carried[peer]
	if Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length() > MOVED:
		_carried.erase(peer)
		return false
	return true


## The player, still in the saddle of the bike they ride, is put at a place on the ground.
static func bring(player: Player, at: Vector3, facing: float) -> void:
	var peer: int = player.get_multiplayer_authority()
	var ride: Vehicle = Vehicle.of_peer(peer, player.get_tree())
	if ride != null:
		Arrivals.moved(player, at)
		ride.rotation.y = facing
		ride.return_to(at + Vector3.UP * 0.3)
		ride.seat(player)
	else:
		Arrivals.send(player, at + Vector3.UP * 0.3)
