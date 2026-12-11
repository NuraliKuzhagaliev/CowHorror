extends Node
## The connection and the lobby (docs/TECH_ARCHITECTURE.md sections 5.2 and 5.4).
## Direct IP (ENet) for development; Steam joins in Stage 3. Solo uses Godot's offline peer.

signal registry_changed
## The host pressed Start; emitted on every peer.
signal started
## Someone else left; emitted on everyone who stays.
signal player_left(character: int)

const DEFAULT_PORT: int = 24680
## The host plus three clients: four players.
const MAX_CLIENTS: int = 3

var registry: PlayerRegistry = PlayerRegistry.new()
var is_started: bool = false


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


func host(port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_server(port, MAX_CLIENTS)
	if error == OK:
		_reset()
		multiplayer.multiplayer_peer = peer
		registry.add(1)
		registry_changed.emit()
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
	_reset()


## Asks the host for a character.
func choose_character(character: int) -> void:
	_request_character.rpc_id(1, character)


func set_ready(is_ready: bool) -> void:
	_request_ready.rpc_id(1, is_ready)


## Host only. Starts the game if everyone is ready and closes the door to newcomers.
func start_game() -> bool:
	if not multiplayer.is_server() or is_started or not registry.can_start():
		return false
	multiplayer.multiplayer_peer.refuse_new_connections = true
	_apply_start.rpc()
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
func _apply_start() -> void:
	is_started = true
	started.emit()


@rpc("authority", "call_local", "reliable")
func _apply_player_left(character: int) -> void:
	player_left.emit(character)


## The caller of the current RPC; the host's own calls count as peer 1.
func _sender() -> int:
	var sender: int = multiplayer.get_remote_sender_id()
	return 1 if sender == 0 else sender


func _publish() -> void:
	_apply_registry.rpc(registry.entries)
	registry_changed.emit()


func _reset() -> void:
	registry = PlayerRegistry.new()
	is_started = false


func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	if is_started or not registry.add(peer_id):
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return
	_publish()


func _on_peer_disconnected(peer_id: int) -> void:
	if not multiplayer.is_server() or not registry.entries.has(peer_id):
		return
	var character: int = registry.entries[peer_id]["character"]
	registry.remove(peer_id)
	_publish()
	_apply_player_left.rpc(character)
