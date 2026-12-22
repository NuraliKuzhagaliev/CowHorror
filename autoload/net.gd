extends Node
## The connection and the lobby (docs/TECH_ARCHITECTURE.md sections 5.2 and 5.4).
## Direct IP (ENet) for development, Steam lobbies for real play. Solo uses Godot's offline peer.

signal registry_changed
## The host pressed Start; emitted on every peer.
signal started
## Someone else left; emitted on everyone who stays.
signal player_left(character: int)
## The host refused or removed us; the argument is a translation key.
signal rejected(reason_key: String)
## Somebody came into the running game; emitted on everyone.
signal player_joined(character: int)
## Host: somebody came into the running game; the level already stands on their side.
signal joined_late(peer_id: int)

const DEFAULT_PORT: int = 24680
## The host plus three clients: four players.
const MAX_CLIENTS: int = 3
## Extra connections, so that a refused joiner can be told why.
const SPARE_SLOTS: int = 4
## A refused peer that has not hung up by itself after this long is cut off.
const REJECT_GRACE_SECONDS: float = 3.0
## A silent connection counts as lost after this long, instead of ENet's default 30 s.
const TIMEOUT_MIN_MSEC: int = 5000
const TIMEOUT_MAX_MSEC: int = 10000

var registry: PlayerRegistry = PlayerRegistry.new()
var is_started: bool = false
## Host: the puzzle seed of a saved game that is waiting for Start; -1 means a fresh random seed.
var next_seed: int = -1
var steam: SteamService = SteamService.new()
## Host: the characters of those who left the running game, the last one first: whoever comes back gets theirs.
var _left: Array[int] = []
## How a newcomer gets in, also into a running game (Main tells it about the game).
var handshake: JoinHandshake = JoinHandshake.new()


func _ready() -> void:
	steam.name = "Steam"
	add_child(steam)
	handshake.name = "Handshake"
	handshake.may_join = _why_not
	handshake.is_game_running = func() -> bool: return is_started
	handshake.refused.connect(_on_refused)
	handshake.game_offered.connect(func(_game: Dictionary) -> void: is_started = true)
	add_child(handshake)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


func host(port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_server(port, MAX_CLIENTS + SPARE_SLOTS)
	if error == OK:
		_start_hosting(peer)
	return error


## Hosts on a Steam lobby we have just created.
func host_steam(lobby_id: int) -> Error:
	var peer: SteamMultiplayerPeer = SteamMultiplayerPeer.new()
	var error: Error = peer.host_with_lobby(lobby_id) as Error
	if error == OK:
		_start_hosting(peer)
	return error


## Connects to the owner of a Steam lobby we have just joined.
func join_steam(lobby_id: int) -> Error:
	var peer: SteamMultiplayerPeer = SteamMultiplayerPeer.new()
	var error: Error = peer.connect_to_lobby(lobby_id) as Error
	if error == OK:
		_reset()
		multiplayer.multiplayer_peer = peer
	return error


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_client(address, port)
	if error == OK:
		_reset()
		multiplayer.multiplayer_peer = peer
	return error


## Closes any connection and goes back to solo.
func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	steam.leave_lobby()
	_reset()


## Round trip to a connected peer in milliseconds, or -1 if unknown.
## Clients only have a direct connection to the host (peer 1).
func ping_ms(peer_id: int) -> int:
	var connection: ENetPacketPeer = _connection_to(peer_id)
	if connection == null:
		return -1
	return roundi(connection.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


## Asks the host for a character.
func choose_character(character: int) -> void:
	if not _is_listed():
		return
	_request_character.rpc_id(1, character)


func set_ready(is_ready: bool) -> void:
	if not _is_listed():
		return
	_request_ready.rpc_id(1, is_ready)


## Host only. Tells a peer why; the peer then hangs up, or is cut off after a grace period.
## Cutting it off at once would make every packet already on its way to it an error.
func reject(peer_id: int, reason_key: String) -> void:
	if not multiplayer.get_peers().has(peer_id):
		return
	_apply_rejected.rpc_id(peer_id, reason_key)
	await get_tree().create_timer(REJECT_GRACE_SECONDS).timeout
	if not multiplayer.get_peers().has(peer_id):
		return
	var connection: ENetPacketPeer = _connection_to(peer_id)
	if connection != null:
		connection.peer_disconnect_later()
	else:
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)


## Host only. Starts the game if everyone is ready. The Steam lobby stays open: whoever drops out can come back.
func start_game() -> bool:
	if not multiplayer.is_server() or is_started or not registry.can_start():
		return false
	_apply_start.rpc(next_seed if next_seed >= 0 else randi())
	next_seed = -1
	return true


@rpc("any_peer", "call_local", "reliable")
func _request_character(character: int) -> void:
	if multiplayer.is_server() and not is_started and registry.choose(_sender(), character):
		_publish()


@rpc("any_peer", "call_local", "reliable")
func _request_ready(is_ready: bool) -> void:
	if multiplayer.is_server() and not is_started:
		registry.set_ready(_sender(), is_ready)
		_publish()


@rpc("authority", "call_remote", "reliable")
func _apply_registry(entries: Dictionary) -> void:
	registry.entries.assign(entries)
	registry_changed.emit()


@rpc("authority", "call_local", "reliable")
func _apply_start(seed_value: int) -> void:
	SeedService.seed_value = seed_value
	is_started = true
	started.emit()


@rpc("authority", "call_local", "reliable")
func _apply_player_left(character: int) -> void:
	player_left.emit(character)


@rpc("authority", "call_local", "reliable")
func _apply_player_joined(character: int) -> void:
	player_joined.emit(character)


func _connection_to(peer_id: int) -> ENetPacketPeer:
	var peer: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null or not multiplayer.get_peers().has(peer_id):
		return null
	if not multiplayer.is_server() and peer_id != 1:
		return null
	return peer.get_peer(peer_id)


@rpc("authority", "call_remote", "reliable")
func _apply_rejected(reason_key: String) -> void:
	rejected.emit(reason_key)
	# Not now: this packet is still being read.
	leave.call_deferred()


## True once the host has put us in the registry.
func _is_listed() -> bool:
	return registry.entries.has(multiplayer.get_unique_id())


## The caller of the current RPC; the host's own calls count as peer 1.
func _sender() -> int:
	var sender: int = multiplayer.get_remote_sender_id()
	return 1 if sender == 0 else sender


func _publish() -> void:
	_apply_registry.rpc(registry.entries)
	registry_changed.emit()


func _start_hosting(peer: MultiplayerPeer) -> void:
	_reset()
	multiplayer.multiplayer_peer = peer
	registry.add(1)
	registry_changed.emit()


func _reset() -> void:
	registry = PlayerRegistry.new()
	is_started = false
	next_seed = -1
	handshake.reset()
	_left.clear()


## Host: why nobody else can come in now, or "".
func _why_not() -> String:
	if is_started and not handshake.describe_game.is_valid():
		return "MSG_ALREADY_STARTED"
	return "MSG_FULL" if registry.entries.size() + handshake.pending() >= PlayerRegistry.MAX_PLAYERS else ""


func _on_refused(reason_key: String) -> void:
	rejected.emit(reason_key)
	leave.call_deferred()


func _on_peer_connected(peer_id: int) -> void:
	var connection: ENetPacketPeer = _connection_to(peer_id)
	if connection != null:
		connection.set_timeout(0, TIMEOUT_MIN_MSEC, TIMEOUT_MAX_MSEC)
	if not multiplayer.is_server():
		return
	if is_started and not handshake.is_up_to_date(peer_id):
		# The game started, or went on to another level, in the very moment of coming in.
		reject(peer_id, "MSG_JOIN_AGAIN")
		return
	if not registry.add(peer_id, _left):
		reject(peer_id, "MSG_FULL")
		return
	_publish()
	if is_started:
		joined_late.emit(peer_id)
		_apply_player_joined.rpc(int(registry.entries[peer_id]["character"]))


func _on_peer_disconnected(peer_id: int) -> void:
	if not multiplayer.is_server() or not registry.entries.has(peer_id):
		return
	var character: int = registry.entries[peer_id]["character"]
	registry.remove(peer_id)
	if is_started:
		_left.push_front(character)
	# Later in the frame: others may have left at the same moment and not be gone yet.
	_announce_left.call_deferred(character)


func _announce_left(character: int) -> void:
	if multiplayer.is_server():
		_publish()
		_apply_player_left.rpc(character)
