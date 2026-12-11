class_name Interactor
extends RayCast3D
## Finds what the player is looking at and uses it with E.

## Empty string when there is nothing to use.
signal prompt_changed(prompt_key: String)

## The ray length plus the size of the largest object, with some slack for lag.
const MAX_REQUEST_DISTANCE: float = 3.5

@export var player: Player

var focus: Interactable

var _prompt_key: String = ""


func _physics_process(_delta: float) -> void:
	focus = _find_interactable()
	var key: String = focus.prompt_key if focus != null else ""
	if key != _prompt_key:
		_prompt_key = key
		prompt_changed.emit(key)
	if focus != null and not player.is_climbing and Input.is_action_just_pressed(&"interact"):
		_use(focus)


func _use(target: Interactable) -> void:
	if target.is_local or multiplayer.is_server():
		target.interact(player)
	else:
		_request_interact.rpc_id(1, target.get_path())


## Host side. Never trusts the request (docs/TECH_ARCHITECTURE.md section 5.4).
@rpc("any_peer", "call_remote", "reliable")
func _request_interact(path: NodePath) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != player.get_multiplayer_authority():
		return
	var target: Interactable = get_node_or_null(path) as Interactable
	if target == null or target.is_local:
		return
	var body: Node3D = target.get_parent() as Node3D
	if player.global_position.distance_to(body.global_position) <= MAX_REQUEST_DISTANCE:
		target.interact(player)


func _find_interactable() -> Interactable:
	var body: Node = get_collider() as Node
	if body == null:
		return null
	return body.get_node_or_null(^"Interactable") as Interactable
