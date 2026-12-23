class_name Arrivals
extends Node
## Host: whoever sends a player to another place does it with `Arrivals.send`, and this node looks a few moments later
## whether everybody is where they belong, and sends them again if not (the owner's note of 2026-12-23: at the cuts
## somebody stayed behind on the first map, or did not appear at all). Main owns it. It also asks for a body for every
## player of the team that has none.

## Host: this peer plays along but has no body in the world.
signal body_missing(peer_id: int)

## Looks so many seconds after the last change of place.
const LOOKS: Array[float] = [0.8, 1.8, 3.5]
## Farther from where they were sent than this, and what they can have gone meanwhile, is not there.
const NEAR: float = 14.0
const FASTEST: float = 11.0
const MOST_TRIES: int = 8

static var current: Arrivals

## Peer -> where they belong, the seconds since they were sent and the looks taken so far. Each has a clock of their own:
## somebody whose game hangs is sent again and again, and the others have long gone on by then.
var _sent: Dictionary[int, Vector3] = {}
var _clock: Dictionary[int, float] = {}
var _looks: Dictionary[int, int] = {}
## Peer -> times sent again to the same place: one who never comes is let be (an altered copy may simply not go).
var _tries: Dictionary[int, int] = {}
## How many times somebody had to be sent again (for the tests and the log).
var repeats: int = 0
var _is_repeating: bool = false


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## Host: the player is put at a place, and it is made sure of.
static func send(player: Player, at: Vector3) -> void:
	var peer: int = player.get_multiplayer_authority()
	if peer != player.multiplayer.get_unique_id() and not player.multiplayer.get_peers().has(peer):
		return
	player.respawn.rpc_id(peer, at)
	if current != null and current.multiplayer == player.multiplayer:
		if not current._is_repeating:
			current._tries.erase(peer)
		current.expect(peer, at)


## Host: something else moved them meanwhile (back onto the map, over to the team): that is where they belong now.
static func moved(player: Player, at: Vector3) -> void:
	var peer: int = player.get_multiplayer_authority()
	if current != null and current._sent.has(peer):
		current._sent[peer] = at


## Host: this player belongs here from now on, however they get there.
func expect(peer: int, at: Vector3) -> void:
	if not multiplayer.is_server():
		return
	_sent[peer] = at
	_clock[peer] = 0.0
	_looks[peer] = 0


## Another level is coming, or the session is over: nobody belongs anywhere yet.
func forget() -> void:
	_sent.clear()
	_tries.clear()


func _physics_process(delta: float) -> void:
	var due: Array[int] = []
	for peer: int in _sent:
		_clock[peer] += delta
		if _clock[peer] >= LOOKS[_looks[peer]]:
			_looks[peer] += 1
			due.append(peer)
	if due.is_empty():
		return
	if not CutscenePlayer.is_any_running():
		_look(due)
	for peer: int in due:
		# (Whoever was sent again just now starts anew.)
		if _sent.has(peer) and _looks[peer] >= LOOKS.size():
			_sent.erase(peer)


func _look(peers: Array[int]) -> void:
	var bodies: Dictionary[int, Player] = {}
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node is Player and node.multiplayer == multiplayer:
			bodies[node.get_multiplayer_authority()] = node as Player
	for peer: int in peers:
		if peer != multiplayer.get_unique_id() and not multiplayer.get_peers().has(peer):
			_sent.erase(peer)
		elif not bodies.has(peer):
			body_missing.emit(peer)
		elif not is_there(bodies[peer], _sent[peer], _clock[peer]):
			_send_again(bodies[peer], _sent[peer])


## The dead are nowhere, and whoever is carried is where their carrier is.
static func is_there(player: Player, belongs: Vector3, seconds: float) -> bool:
	if player.is_dead or player.carrier != null or player.is_asleep:
		return true
	return player.global_position.distance_to(belongs) <= NEAR + FASTEST * seconds


func _send_again(player: Player, to: Vector3) -> void:
	var peer: int = player.get_multiplayer_authority()
	_tries[peer] = int(_tries.get(peer, 0)) + 1
	if _tries[peer] > MOST_TRIES:
		_sent.erase(peer)
		return
	repeats += 1
	push_warning("Player %d is at %s and not at %s: sent again" % [player.get_multiplayer_authority(), player.global_position, to])
	_is_repeating = true
	TeamPatience.bring(player, to, player.global_rotation.y)
	_is_repeating = false
