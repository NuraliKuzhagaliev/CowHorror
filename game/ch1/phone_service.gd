class_name PhoneService
extends Node
## The button phone (Q, docs/GDD.md section 10): each peer watches its own player's key and tells the host,
## which decides what the phone shows (the story knows about signal). Calls `used` on the host only.

signal used(player: Player)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"phone"):
		return
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority() and not player.is_dead:
			if multiplayer.is_server():
				used.emit(player)
			else:
				_request.rpc_id(1)
			return


@rpc("any_peer", "call_remote", "reliable")
func _request() -> void:
	if not multiplayer.is_server():
		return
	var sender: String = str(multiplayer.get_remote_sender_id())
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if str(player.name) == sender and not player.is_dead:
			used.emit(player)
			return
