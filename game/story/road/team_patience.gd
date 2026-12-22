class_name TeamPatience
extends RefCounted
## Waiting for the whole team, but not for ever: when part of it is there and the rest does not come (somebody went to
## answer the door), the missing ones are brought to the others, so one idle player never stops the chapter for all.
## Whoever was brought and has not moved since is away from the keyboard: nobody waits for them again, they are only
## brought along at the next stop. Host only.

const SECONDS: float = 45.0
const APART: float = 1.2
## Somebody who was brought is back in the game once they are this far from where they were put.
const MOVED: float = 3.0
## Somebody this little behind the point on the way (metres) is level with it, not behind.
const AHEAD_SLACK: float = 2.0

var waited: float = 0.0

## Peer -> where they were put.
var _carried: Dictionary[int, Vector3] = {}


## The team without those who were brought and have not moved since: the ones worth waiting for.
func awake(team: Array[Player]) -> Array[Player]:
	return team.filter(func(player: Player) -> bool: return not _is_carried(player))


## True when everybody is within `reach` of `at`. With somebody there and somebody missing for SECONDS the missing ones
## are brought over, and it is true then as well. With nobody there it waits as long as it takes.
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
	var here: Array[Player] = awake(team).filter(func(player: Player) -> bool: return not late.has(player))
	if here.is_empty():
		waited = 0.0
		return false
	waited += delta
	if waited < SECONDS and not awake(late).is_empty():
		return false
	waited = 0.0
	var host: Player = here[0]
	if to.is_finite():
		for player: Player in here:
			if player.global_position.distance_to(to) < host.global_position.distance_to(to):
				host = player
	var number: int = 1
	for player: Player in late:
		var spot: Vector3 = host.global_position + host.global_basis.z * APART * number
		bring(player, spot, host.global_rotation.y)
		_carried[player.get_multiplayer_authority()] = spot
		number += 1
	return true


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
	Arrivals.moved(player, at)
	if ride != null:
		ride.rotation.y = facing
		ride.return_to(at + Vector3.UP * 0.3)
		ride.seat(player)
	elif peer == player.multiplayer.get_unique_id() or player.multiplayer.get_peers().has(peer):
		player.respawn.rpc_id(peer, at + Vector3.UP * 0.3)
