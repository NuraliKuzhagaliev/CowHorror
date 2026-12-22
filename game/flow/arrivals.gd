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

static var current: Arrivals

var _sent: Dictionary[int, Vector3] = {}
var _clock: float = 0.0
var _next: int = LOOKS.size()
## How many times somebody had to be sent again (for the tests and the log).
var repeats: int = 0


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
	_clock = 0.0
	_next = 0


## Another level is coming, or the session is over: nobody belongs anywhere yet.
func forget() -> void:
	_sent.clear()
	_next = LOOKS.size()


func _physics_process(delta: float) -> void:
	if _next >= LOOKS.size():
		return
	_clock += delta
	if _clock < LOOKS[_next]:
		return
	_next += 1
	_look()
	if _next >= LOOKS.size():
		_sent.clear()


func _look() -> void:
	if CutscenePlayer.is_any_running():
		return
	var bodies: Dictionary[int, Player] = {}
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node is Player and node.multiplayer == multiplayer:
			bodies[node.get_multiplayer_authority()] = node as Player
	for peer: int in _sent.keys():
		if peer != multiplayer.get_unique_id() and not multiplayer.get_peers().has(peer):
			_sent.erase(peer)
		elif not bodies.has(peer):
			body_missing.emit(peer)
		elif not is_there(bodies[peer], _sent[peer], _clock):
			_send_again(bodies[peer], _sent[peer])


## The dead are nowhere, and whoever is carried is where their carrier is.
static func is_there(player: Player, belongs: Vector3, seconds: float) -> bool:
	if player.is_dead or player.carrier != null or player.is_asleep:
		return true
	return player.global_position.distance_to(belongs) <= NEAR + FASTEST * seconds


func _send_again(player: Player, to: Vector3) -> void:
	repeats += 1
	push_warning("Player %d is at %s and not at %s: sent again" % [player.get_multiplayer_authority(), player.global_position, to])
	TeamPatience.bring(player, to, player.global_rotation.y)
