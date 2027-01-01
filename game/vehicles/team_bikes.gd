class_name TeamBikes
extends Node
## As many bikes as there are players, never one more (the owner, 2027-01-01): a level builds all of its bikes, so that every peer
## has them under the same names, and those nobody needs are put away: not seen, not solid, not among the vehicles. Arman's own is
## his (RoadFriend).
##
## The host decides which: one for each of the living, and it stays that one. Somebody who gets up, or comes in later, finds one
## beside the others' or beside them; the bike of somebody who has left or fallen goes when nobody looks. Each peer begins with as
## many as there are people in the session; what the host has decided is said again now and then, and to whoever joins.

const NODE_NAME: String = "TeamBikes"
const NAME: String = "Bike%d"
const LOOK_EVERY: float = 0.5
const SAY_EVERY: float = 5.0
## Nothing is decided in the first moments of a level: not all of them are there yet (seconds).
const SETTLES_FOR: float = 1.0
## A bike nobody needs goes out of sight, or from so far off (metres).
const UNSEEN_FROM: float = 45.0
## After a checkpoint a bike further off than this is not at hand (metres); it is looked at so long after (seconds).
const AT_HAND: float = 60.0
## A bike this far from everybody is left behind for good; it turns up this far at the back of whoever has none (metres).
const LEFT_BEHIND: float = 120.0
const BEHIND_THEM: float = 4.0
const AFTER_A_SAVE: float = 0.4
## Places beside a bike or a player, in their own space (metres).
const BESIDE: PackedVector3Array = [
	Vector3(1.1, 0.0, 0.3), Vector3(-1.1, 0.0, 0.3), Vector3(2.2, 0.0, 0.0), Vector3(-2.2, 0.0, 0.0), Vector3(0.0, 0.0, 2.3), Vector3(1.1, 0.0, 2.5),
	Vector3(-1.1, 0.0, 2.5), Vector3(0.0, 0.0, -2.3), Vector3(3.3, 0.0, 0.0), Vector3(-3.3, 0.0, 0.0), Vector3(2.2, 0.0, 2.5), Vector3(-2.2, 0.0, 2.5),
]
const ROOM: Vector3 = Vector3(0.45, 0.9, 1.7)
const ROOM_OVER: float = 0.65
const SLOPE: float = 1.2
const LIFT: float = 0.1

## Whether bikes are brought after the team when a checkpoint is loaded; the farm behind its fence has no use for them.
var follows_the_team: bool = true

var _level: Node3D
var _bikes: Array[Vehicle] = []
## Where the level has put them.
var _homes: Array[Transform3D] = []
var _look_in: float = SETTLES_FOR
var _say_in: float = SAY_EVERY
var _fetch_in: float = 0.0


## After the level's bikes are there (Bike0, Bike1...).
static func create(level: Node3D) -> TeamBikes:
	var made: TeamBikes = TeamBikes.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._level = level
	while level.has_node(NAME % made._bikes.size()):
		made._bikes.append(level.get_node(NAME % made._bikes.size()) as Vehicle)
	for bike: Vehicle in made._bikes:
		made._homes.append(bike.global_transform if bike.is_inside_tree() else bike.transform)
	level.add_child(made)
	return made


static func of(level: Node) -> TeamBikes:
	return level.get_node_or_null(NODE_NAME) as TeamBikes


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)
	_apply_used(_first(multiplayer.get_peers().size() + 1))


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_used.rpc_id(peer, _mask())


## The bikes that are in the game now.
func used() -> Array[Vehicle]:
	return _bikes.filter(func(bike: Vehicle) -> bool: return not bike.is_put_away)


func _first(count: int) -> int:
	return (1 << clampi(count, 1, _bikes.size())) - 1 if not _bikes.is_empty() else 0


func _mask() -> int:
	var mask: int = 0
	for index: int in _bikes.size():
		if not _bikes[index].is_put_away:
			mask |= 1 << index
	return mask


@rpc("authority", "call_local", "reliable")
func _apply_used(mask: int) -> void:
	for index: int in _bikes.size():
		_bikes[index].put_away((mask >> index) & 1 == 0)


func _say() -> void:
	_say_in = SAY_EVERY
	_apply_used.rpc(_mask())


# ---- the host ---------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or SeamlessCut.is_crossing:
		return
	_say_in -= delta
	if _say_in <= 0.0:
		_say()
	if _fetch_in > 0.0:
		_fetch_in -= delta
		if _fetch_in <= 0.0:
			_fetch_after_a_save()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		settle()


func _team() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool: return not player.is_dead and player.multiplayer == multiplayer)


## Host: as many as the living. `at_once`: nobody sees it (a cut, a loading): those too many go now and not when nobody looks.
func settle(at_once: bool = false) -> void:
	var team: Array[Player] = _team()
	if team.is_empty() or not multiplayer.is_server():
		return
	var wanted: int = mini(team.size(), _bikes.size())
	var here: Array[Vehicle] = used()
	if here.size() > wanted:
		_put_away(here, here.size() - wanted, team, at_once)
	while used().size() < wanted:
		_bring_out(team)
	_bring_after(team)


func _is_free(bike: Vehicle) -> bool:
	return bike.driver() == 0 and not bike.is_pushed()


func _put_away(here: Array[Vehicle], count: int, team: Array[Player], at_once: bool) -> void:
	var free: Array[Vehicle] = here.filter(_is_free)
	free.sort_custom(func(one: Vehicle, other: Vehicle) -> bool: return _nearest_way(one, team) > _nearest_way(other, team))
	var has_gone: bool = false
	for bike: Vehicle in free:
		if count <= 0:
			break
		if at_once or _nearest_way(bike, team) >= UNSEEN_FROM or not ScareCard.is_in_view(team, bike.global_position):
			bike.put_away(true)
			has_gone = true
			count -= 1
	if has_gone:
		_say()


static func _nearest_way(bike: Vehicle, team: Array[Player]) -> float:
	return team.reduce(func(least: float, player: Player) -> float: return minf(least, player.global_position.distance_to(bike.global_position)), INF)


## One more, whole and standing, for whoever has the longest way to one.
func _bring_out(team: Array[Player]) -> void:
	var index: int = _bikes.find_custom(func(bike: Vehicle) -> bool: return bike.is_put_away)
	var bike: Vehicle = _bikes[index]
	bike.put_away(false)
	_say()
	if bike.tyres != null and bike.tyres.is_flat() and not used().any(func(other: Vehicle) -> bool: return other != bike and other.tyres.is_flat()):
		bike.tyres.set_to(BikeTyres.State.MENDED)
	if follows_the_team:
		_place_for(bike, _neediest(team))
	else:
		# On the farm people are in rooms: a bike beside one of them would stand in the house and bar the farmer's way.
		_stand(bike, _homes[index].origin, _homes[index].basis.get_euler().y)


func _neediest(team: Array[Player]) -> Player:
	var on_foot: Array[Player] = team.filter(func(player: Player) -> bool:
		return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) == null and not player.is_pushing())
	var best: Player = team[0]
	var most: float = -1.0
	for player: Player in on_foot:
		var far: float = INF
		for bike: Vehicle in used():
			if _is_free(bike):
				far = minf(far, bike.global_position.distance_to(player.global_position))
		if far > most:
			most = far
			best = player
	return best


## Beside the bikes the others have left standing, when those are at hand; else beside this player.
func _place_for(bike: Vehicle, whom: Player) -> void:
	var by: Node3D = whom
	var nearest: float = AT_HAND
	for other: Vehicle in used():
		var far: float = other.global_position.distance_to(whom.global_position)
		if other != bike and _is_free(other) and far < nearest:
			nearest = far
			by = other
	var spot: Vector3 = _free_place(bike, _upright(by))
	if not spot.is_finite() and by != whom:
		by = whom
		spot = _free_place(bike, _upright(whom))
	_stand(bike, spot if spot.is_finite() else by.global_position, by.global_rotation.y)


static func _upright(body: Node3D) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, body.global_rotation.y), body.global_position)


static func _stand(bike: Vehicle, at: Vector3, yaw: float) -> void:
	bike.rotation.y = yaw
	bike.return_to(at + Vector3.UP * LIFT)


## Ground at about this height beside a place, with room for a bike on it; Vector3.INF where there is none.
func _free_place(bike: Vehicle, by: Transform3D) -> Vector3:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var box: BoxShape3D = BoxShape3D.new()
	box.size = ROOM
	for off: Vector3 in BESIDE:
		var at: Vector3 = by * off
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * SLOPE, at + Vector3.DOWN * SLOPE, 1, [bike.get_rid()])
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty() or hit["collider"] is Vehicle:
			continue
		var ground: Vector3 = hit["position"]
		var room: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		room.shape = box
		room.transform = Transform3D(by.basis, ground + Vector3.UP * (ROOM_OVER + LIFT))
		room.collision_mask = 1 | Player.BODY_LAYER
		room.exclude = [bike.get_rid()]
		var wall: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(by.origin + Vector3.UP, ground + Vector3.UP, 1, [bike.get_rid()])
		if space.intersect_shape(room, 1).is_empty() and not _is_wall(space.intersect_ray(wall)):
			return ground
	return Vector3.INF


static func _is_wall(hit: Dictionary) -> bool:
	return not hit.is_empty() and not hit["collider"] is CharacterBody3D


## Host: somebody on foot whose bike was left so far behind that they would not go back for it finds it behind them, unseen.
func _bring_after(team: Array[Player]) -> void:
	var free: Array[Vehicle] = used().filter(_is_free)
	if free.is_empty() or not follows_the_team:
		return
	var whom: Player = _neediest(team)
	if Vehicle.of_peer(whom.get_multiplayer_authority(), get_tree()) != null or whom.is_pushing() or not whom.is_on_floor():
		return
	for bike: Vehicle in free:
		if _nearest_way(bike, [whom] as Array[Player]) < LEFT_BEHIND:
			return
	var left: Vehicle = free[0]
	for bike: Vehicle in free:
		if _nearest_way(bike, team) > _nearest_way(left, team):
			left = bike
	if _nearest_way(left, team) < LEFT_BEHIND:
		return
	var back: Transform3D = Transform3D(Basis(Vector3.UP, whom.global_rotation.y), whom.global_position).translated_local(Vector3(0.0, 0.0, BEHIND_THEM))
	var spot: Vector3 = _free_place(left, back)
	if spot.is_finite() and not ScareCard.is_in_view(team, spot):
		_stand(left, spot, whom.global_rotation.y)


# ---- a saved game -----------------------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"used": _mask()}


## Host: the same bikes stand where they stood, as many as there are players now; the others are put away or brought.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved: Variant = state.get("used")
	var mask: int = (int(saved) if saved is int or saved is float else 0) & _first(_bikes.size())
	if mask != 0:
		_apply_used.rpc(mask)
	# The vehicles are put back by their own part of the save, the players a moment later.
	_fetch_in = AFTER_A_SAVE


func _fetch_after_a_save() -> void:
	settle(true)
	if not follows_the_team:
		return
	# One for each of them: the nearest that is nobody's yet.
	var free: Array[Vehicle] = used().filter(_is_free)
	for player: Player in _team():
		if Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null or player.is_pushing() or free.is_empty():
			continue
		var at: Vector3 = player.global_position
		free.sort_custom(func(one: Vehicle, other: Vehicle) -> bool: return one.global_position.distance_to(at) < other.global_position.distance_to(at))
		var theirs: Vehicle = free.pop_front()
		if theirs.global_position.distance_to(at) > AT_HAND:
			_place_for(theirs, player)
