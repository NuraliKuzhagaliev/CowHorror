extends StaticBody3D
## Test interactable: a wall switch that turns a lamp on and off.

@export var lamp: Light3D


func _ready() -> void:
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)


func _on_interacted(_player: Player) -> void:
	lamp.visible = not lamp.visible
