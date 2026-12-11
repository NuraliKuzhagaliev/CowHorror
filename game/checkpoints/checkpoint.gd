class_name Checkpoint
extends Area3D
## A marked place: the first player to walk in saves the game here.
## The node's position is where everyone appears after a reload.

@export var checkpoint_id: String = "cp1_0"
@export var level_index: int = 0
@export var size: Vector3 = Vector3(2.0, 2.0, 2.0)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2.0
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not multiplayer.is_server() or not body is Player or CheckpointService.current == null:
		return
	var level: Node = owner if owner != null else get_parent()
	CheckpointService.current.reach(level, checkpoint_id, global_position, level_index)
