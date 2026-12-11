class_name Interactor
extends RayCast3D
## Finds what the player is looking at and uses it with E.

## Empty string when there is nothing to use.
signal prompt_changed(prompt_key: String)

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
		focus.interact(player)


func _find_interactable() -> Interactable:
	var body: Node = get_collider() as Node
	if body == null:
		return null
	return body.get_node_or_null(^"Interactable") as Interactable
