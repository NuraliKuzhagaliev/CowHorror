class_name Spectator
extends Node
## A dead player sees through a living teammate's eyes; the mouse buttons switch between them.

@export var player: Player

var _index: int = 0


func _unhandled_input(event: InputEvent) -> void:
	if not player.is_dead or not player.is_multiplayer_authority() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed:
		if click.button_index == MOUSE_BUTTON_LEFT:
			_index += 1
		elif click.button_index == MOUSE_BUTTON_RIGHT:
			_index -= 1


## The living teammate being watched, or null if nobody is alive.
func target() -> Player:
	var living: Array[Player] = []
	for node: Node in player.get_tree().get_nodes_in_group(&"players"):
		var other: Player = node as Player
		if other != player and not other.is_dead:
			living.append(other)
	if living.is_empty():
		return null
	living.sort_custom(func(a: Player, b: Player) -> bool: return a.get_multiplayer_authority() < b.get_multiplayer_authority())
	return living[posmod(_index, living.size())]
