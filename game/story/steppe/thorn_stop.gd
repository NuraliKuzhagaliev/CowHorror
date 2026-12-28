class_name ThornStop
extends Node
## Chapter 1, the thorns across the steppe road (docs/story/SCRIPT_2026-12-22.md): nobody sees them in the fog, every
## bike that rolls over them has two flat tyres and rolls out by the lone tree. Then the tyres are mended with tape,
## a lighter and the pump from the frame (`BikeTyres`), and the tape is used up; Arman leaves his own as it is. Without tape in the
## team nobody is stuck: Arman has a roll in his bag, and there is always another when that one is lost.
## The story asks (`is_mended`) and moves on; every decision is the host's.

const NODE_NAME: String = "ThornStop"
const TAPE: ItemData = preload("res://game/items/data/tape.tres")
const SPARE: String = "SpareTape"
## Along the road (world x) where the branches lie, and how far to the sides of the mark.
const THORNS_LENGTH: float = 12.0
const THORNS_WIDTH: float = 8.0
## A bike farther than this from the parking place is not here.
const HERE: float = 18.0
## Tape lying within this of the parking place can be fetched: no spare yet.
const TAPE_NEAR: float = 25.0
const LOOK_EVERY: float = 1.0
## Host: a roll of Arman's lies there now (the story lets him say so).
signal spare_given
## Host: the first thorn with a curl of wire on it is in the fingers of this peer.
signal wire_found(peer: int)

var spare: WorldItem
var friend: RoadFriend

var _level: Node3D
var _thorns: Vector3
var _parking: Vector3
var _spots: PackedVector3Array
var _armed: bool = true
## Everybody has stopped: the tyres can be mended.
var _begun: bool = false
var _look_in: float = 0.0
var _is_wire_found: bool = false


static func create(level: Node3D, steppe: Node3D, of_friend: RoadFriend) -> ThornStop:
	var made: ThornStop = ThornStop.new()
	# Named before it is added: it has RPCs (docs/PROJECT_CONTEXT.md, language session).
	made.name = NODE_NAME
	made._level = level
	made.friend = of_friend
	made._thorns = SteppeKit.marker(steppe, "trigger_thorns")
	made._parking = SteppeKit.marker(steppe, "marker_bikes_parked")
	made._spots = SteppeKit.markers(steppe, "marker_bike_")
	level.add_child(made)
	return made


func _ready() -> void:
	for bike: Vehicle in bikes():
		bike.tyres.thorn_pulled.connect(_on_thorn)
	spare = Graybox.item(_level, SPARE, TAPE, _parking + Vector3(3.2, 0.3, 0.6))
	spare.set_dormant(true)


## Whether a point on the road is over the branches.
func is_over(point: Vector3) -> bool:
	return point.x >= _thorns.x and point.x <= _thorns.x + THORNS_LENGTH and absf(point.z - _thorns.z) <= THORNS_WIDTH


## Host, every tick of the ride: whoever rolls over the branches has flat tyres.
func watch() -> void:
	if not _armed:
		return
	for bike: Vehicle in bikes():
		if is_over(bike.global_position):
			bike.tyres.may_start = may_mend.bind(bike.tyres)
			bike.tyres.puncture()
	if friend.is_riding and is_over(friend.global_position):
		friend.set_tyres(HeroBike.Tyres.FLAT)


## Host: everybody has stopped. One bike for each of the team is here, and each is flat, whichever way it came.
func begin(team_size: int) -> void:
	_armed = false
	_begun = true
	_look_in = 0.0
	bring_bikes(team_size)
	for bike: Vehicle in bikes_here():
		bike.tyres.puncture()
		bike.tyres.may_start = may_mend.bind(bike.tyres)
	friend.set_tyres(HeroBike.Tyres.FLAT)


## The second thorn of a wheel has the wire: once for the whole team.
func _on_thorn(out: int, peer: int) -> void:
	if multiplayer.is_server() and _begun and out == TyreFeel.THORNS and not _is_wire_found:
		_is_wire_found = true
		wire_found.emit(peer)


## Host: the edge of the tape on one of the bikes here has been under the flame for this share of its time.
func is_melting(share: float) -> bool:
	return bikes_here().any(func(bike: Vehicle) -> bool:
		return bike.tyres.state == BikeTyres.State.TAPED and bike.tyres.interactable().progress >= share)


## Host: bikes that were left far behind stand at the parking place, until there is one for each of the team.
func bring_bikes(team_size: int) -> void:
	var missing: int = team_size - bikes_here().size()
	var spot: int = 0
	for bike: Vehicle in bikes():
		if missing <= 0:
			return
		if _is_here(bike) or bike.driver() != 0 or bike.is_wrecked:
			continue
		bike.return_to(_free_spot(spot) + Vector3.UP * 0.3)
		spot += 1
		missing -= 1


## The first of the artist's places for a bike, from `from_index` on, that no other bike stands on.
func _free_spot(from_index: int) -> Vector3:
	for index: int in range(from_index, _spots.size()):
		if bikes_here().all(func(bike: Vehicle) -> bool: return bike.global_position.distance_to(_spots[index]) > 1.0):
			return _spots[index]
	return _parking


## Host, every tick while they mend.
func tick(delta: float, team: Array[Player]) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		if _needs_tape() and not has_tape(team) and not _tape_lies_near():
			_give_spare()


## Host: each of the team has a bike here that rides, or none here is flat any more.
func is_mended(team_size: int) -> bool:
	var here: Array[Vehicle] = bikes_here()
	var ready: int = here.filter(func(bike: Vehicle) -> bool: return not bike.tyres.is_flat()).size()
	return ready == here.size() or ready >= team_size


## Host: how much of the work on the bikes the team needs is done (0..1).
func progress(team_size: int) -> float:
	var shares: Array[float] = []
	for bike: Vehicle in bikes_here():
		shares.append(bike.tyres.done())
	shares.sort()
	shares.reverse()
	var needed: int = mini(team_size, shares.size())
	if needed <= 0:
		return 0.0
	return shares.slice(0, needed).reduce(func(sum: float, one: float) -> float: return sum + one, 0.0) / needed


## Host: it is behind them. The tape is gone, no bike here is left flat and the branches do nothing any more.
func finish(team: Array[Player]) -> void:
	_armed = false
	for bike: Vehicle in bikes_here():
		if bike.tyres.is_flat():
			bike.tyres.set_to(BikeTyres.State.MENDED)
	for player: Player in team:
		var roll: WorldItem = player.inventory.find_item(TAPE)
		if roll != null:
			roll.use_up()
			return


## Host: past it already (a checkpoint).
func skip() -> void:
	_armed = false
	friend.set_tyres(HeroBike.Tyres.FLAT)


## The step may start while anybody of the team has the tape (it goes from hand to hand); says why not. Thorns are pulled
## without it.
func may_mend(player: Player, tyres: BikeTyres = null) -> bool:
	if not _begun:
		return false
	if (tyres != null and tyres.state == BikeTyres.State.FLAT) or has_tape(Graybox.players(get_tree())):
		return true
	player.show_message("VEH_MSG_NEED_TAPE")
	return false


static func has_tape(team: Array[Player]) -> bool:
	return team.any(func(player: Player) -> bool: return player.inventory.find_item(TAPE) != null)


## Steps with the tape itself are still to be done on some bike.
func _needs_tape() -> bool:
	return bikes_here().any(func(bike: Vehicle) -> bool: return bike.tyres.is_flat())


func _tape_lies_near() -> bool:
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if item != null and item.data == TAPE and not item.dormant and item.state == WorldItem.State.IN_WORLD \
				and item.global_position.distance_to(_parking) < TAPE_NEAR:
			return true
	return false


func _give_spare() -> void:
	if not is_instance_valid(spare):
		return
	_apply_spare.rpc()
	spare_given.emit()


@rpc("authority", "call_local", "reliable")
func _apply_spare() -> void:
	if not is_instance_valid(spare):
		return
	spare.set_dormant(true)
	spare.global_position = _parking + Vector3(3.2, 0.3, 0.6)
	spare.set_dormant(false)


func send_state(peer_id: int) -> void:
	if is_instance_valid(spare) and not spare.dormant:
		_apply_spare.rpc_id(peer_id)


func bikes() -> Array[Vehicle]:
	var out: Array[Vehicle] = []
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and bike.tyres != null and _level.is_ancestor_of(bike):
			out.append(bike)
	return out


func bikes_here() -> Array[Vehicle]:
	return bikes().filter(_is_here)


func _is_here(bike: Vehicle) -> bool:
	return bike.global_position.distance_to(_parking) <= HERE
