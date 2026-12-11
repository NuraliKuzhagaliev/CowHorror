class_name Interactable
extends Node
## Marks its parent body as usable with E (docs/TECH_ARCHITECTURE.md section 11).
## The node must be named "Interactable" and be a direct child of a physics body.

signal interacted(player: Player)

## Translation key of the prompt, for example PROMPT_OPEN.
@export var prompt_key: String = ""


func interact(player: Player) -> void:
	interacted.emit(player)
