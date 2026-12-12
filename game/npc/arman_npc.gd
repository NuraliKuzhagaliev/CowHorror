class_name ArmanNpc
extends Node3D
## Arman, the fifth friend. A story character, not a player: the opening cutscene plays him
## (idle, walking) and then he is lost. Uses the same rig and animation names as the players.

const MODEL: PackedScene = preload("res://assets/models/characters/arman.glb")

var _player: AnimationPlayer


func _ready() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	PsxMaterial.apply_to(model)
	_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	play(&"idle")


## Plays one of the shared animations (idle, walk, run, crouch_idle, crouch_walk, jump).
func play(animation: StringName) -> bool:
	if _player == null or not _player.has_animation(animation):
		return false
	_player.play(animation)
	return true
