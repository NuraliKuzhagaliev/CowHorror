extends Node
## Creates and closes the connection (docs/TECH_ARCHITECTURE.md section 5.2).
## Direct IP (ENet) for development; Steam joins in Stage 3. Solo uses Godot's offline peer.

const DEFAULT_PORT: int = 24680
## The host plus three clients: four players.
const MAX_CLIENTS: int = 3


func host(port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_server(port, MAX_CLIENTS)
	if error == OK:
		multiplayer.multiplayer_peer = peer
	return error


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_client(address, port)
	if error == OK:
		multiplayer.multiplayer_peer = peer
	return error


## Closes any connection and goes back to solo.
func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
