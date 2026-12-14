class_name TapeDock
extends Node3D
## A desk cradle that charges the camcorder lying on it while the power is on (the tower desk of chapter 4,
## docs/story/NEW_MECHANICS.md M2.1). The level places one and sets `powered` from its `TowerPower`.

const GROUP: StringName = &"tape_docks"

@export var powered: bool = true
## The camcorder counts as docked within this distance of the node, in metres.
@export var radius: float = 0.8


func _ready() -> void:
	add_to_group(GROUP)


func charges(point: Vector3) -> bool:
	return powered and global_position.distance_to(point) <= radius
