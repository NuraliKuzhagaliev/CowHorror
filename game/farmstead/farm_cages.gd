class_name FarmCages
extends Node
## The cages in the barn (docs/story/SCRIPT_2026-12-16.md): whoever the farmer gets the first time wakes up in one. A
## friend opens it from outside quickly; from inside the bolt is worked loose slowly and loudly. The second time he
## kills. The dreams of the script are not built yet: there is only the dark between the blow and the cage.

signal woke(player: Player)

const COUNT: int = 3
const DARK_SECONDS: float = 4.0
const OPEN_SECONDS: float = 3.0
const PRY_SECONDS: float = 12.0
const PRY_NOISE: float = 12.0
const STAND: Vector3 = Vector3(0.0, 0.15, 0.0)

## Peers that were in a cage once: there is no second time.
var taken: Dictionary[int, bool] = {}
## Peer -> cage, while the cage is shut.
var inside: Dictionary[int, int] = {}
## Peers in the dark between the blow and the cage: they cannot move yet, so nobody hunts them and no bolt works for them.
var asleep: Dictionary[int, bool] = {}

var _level: Node3D
var _doors: Array[Door] = []
var _at: PackedVector3Array = []
## Two for each cage: the bolt from outside, the bolt from inside.
var _bolts: Array[RepairPoint] = []
var _run: int = 0


static func create(level: Node3D, farm: Node3D) -> FarmCages:
	var cages: FarmCages = FarmCages.new()
	cages.name = "Cages"
	cages._level = level
	level.add_child(cages)
	for index: int in COUNT:
		cages._build(farm, index)
	return cages


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.peer_connected.connect(_send_state)


func _build(farm: Node3D, index: int) -> void:
	var door: Door = farm.get_node("BarnCage%d" % (index + 1)) as Door
	# He does not break his own cages: the prisoner would be free and still count as held.
	door.breakable_by_monsters = false
	_doors.append(door)
	_at.append(SteppeKit.marker(farm, "cage_barn_%02d" % (index + 1)))
	# The cages lie north of their doors.
	for from_inside: bool in [false, true]:
		var bolt: RepairPoint = RepairPoint.new()
		bolt.name = "Bolt%d%s" % [index + 1, "In" if from_inside else "Out"]
		bolt.prompt_key = "F2_PROMPT_PRY" if from_inside else "F2_PROMPT_UNBOLT"
		bolt.seconds = PRY_SECONDS if from_inside else OPEN_SECONDS
		bolt.assisted = true
		bolt.noise_radius = PRY_NOISE if from_inside else 5.0
		bolt.size = Vector3(1.0, 1.6, 0.15)
		bolt.position = door.global_position + Vector3(0.5, 1.1, -0.16 if from_inside else 0.26)
		_level.add_child(bolt)
		bolt.collision_layer = 0
		bolt.completed.connect(func(_player: Player) -> void: open(index))
		_bolts.append(bolt)


func is_held(peer: int) -> bool:
	return inside.has(peer) or asleep.has(peer)


## Host: the farmer has this player. False when it was their second time (then he kills).
func imprison(player: Player) -> bool:
	var peer: int = player.get_multiplayer_authority()
	if not multiplayer.is_server() or taken.has(peer):
		return is_held(peer)
	var cage: int = _emptiest()
	player.inventory.drop_all()
	var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
	if ride != null:
		ride.release_rider(peer)
	taken[peer] = true
	_apply_taken.rpc(peer, cage)
	_wake_later(peer, cage, _run)
	return true


func _emptiest() -> int:
	var held: Array = inside.values()
	var best: int = 0
	for cage: int in COUNT:
		if held.count(cage) < held.count(best):
			best = cage
	return best


func _wake_later(peer: int, cage: int, run: int) -> void:
	await get_tree().create_timer(DARK_SECONDS).timeout
	if not is_inside_tree() or run != _run:
		return
	var player: Player = _player_of(peer)
	_apply_awake.rpc(peer)
	if player == null or player.is_dead:
		return
	# Also when a friend has opened the cage meanwhile: then they wake behind an open door.
	var beside: float = 0.9 * maxi(inside.values().count(cage) - 1, 0)
	player.respawn.rpc_id(peer, _at[cage] + STAND + Vector3(beside, 0.0, 0.0))
	woke.emit(player)


@rpc("authority", "call_local", "reliable")
func _apply_taken(peer: int, cage: int) -> void:
	inside[peer] = cage
	asleep[peer] = true
	_show_bolts()
	if multiplayer.is_server():
		_doors[cage].shut()
	var player: Player = _player_of(peer)
	if player == null:
		return
	Sfx.play_at(self, "hurt", player.global_position + Vector3.UP, 2.0, 0.9, 25.0)
	# On every peer: the host asks its own copy whether somebody is hidden.
	player.hiding.reset()
	if player.is_multiplayer_authority():
		player.input_locked = true
		_level.call(&"blackout", "F2_CARD_TAKEN", DARK_SECONDS)


@rpc("authority", "call_local", "reliable")
func _apply_awake(peer: int) -> void:
	asleep.erase(peer)
	_show_bolts()


## Host: the cage is open and whoever was in it is free.
func open(cage: int) -> void:
	if multiplayer.is_server():
		_apply_opened.rpc(cage)
		_doors[cage].unbolt()


@rpc("authority", "call_local", "reliable")
func _apply_opened(cage: int) -> void:
	for peer: int in inside.keys():
		if inside[peer] == cage:
			inside.erase(peer)
	_show_bolts()


func _show_bolts() -> void:
	var held: Array = []
	for peer: int in inside:
		if not asleep.has(peer):
			held.append(inside[peer])
	for index: int in _bolts.size():
		_bolts[index].collision_layer = VehicleParts.LAYER if held.has(floori(index / 2.0)) else 0


## Host: a checkpoint was loaded: nobody is held and nobody was caught yet.
func reset() -> void:
	_run += 1
	taken.clear()
	for peer: int in asleep.keys():
		_apply_awake.rpc(peer)
	# All of them: the save may have been made while one was shut.
	for cage: int in COUNT:
		if inside.values().has(cage) or _doors[cage].is_locked:
			open(cage)


func _on_peer_left(peer: int) -> void:
	var cage: int = inside.get(peer, -1)
	inside.erase(peer)
	asleep.erase(peer)
	taken.erase(peer)
	_show_bolts()
	# Nobody is left in it to work the bolt; a friend may stand inside.
	if cage >= 0 and not inside.values().has(cage):
		open(cage)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_all.rpc_id(peer, inside, asleep)


@rpc("authority", "reliable")
func _apply_all(held: Dictionary, sleeping: Dictionary) -> void:
	inside.assign(held)
	asleep.assign(sleeping)
	_show_bolts()


func _player_of(peer: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer:
			return node as Player
	return null
