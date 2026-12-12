class_name ArmanNpc
extends Node3D
## Arman, the fifth friend. A story character, not a player: the opening cutscene plays him
## (idle, walking) and then he is lost. Uses the same rig and animation names as the players.

const MODEL: PackedScene = preload("res://assets/models/characters/arman.glb")

signal died

const FALL_SECONDS: float = 0.7

var is_dead: bool = false

var _player: AnimationPlayer
var _model: Node3D


func _ready() -> void:
	_model = MODEL.instantiate()
	add_child(_model)
	PsxMaterial.apply_to(_model)
	_player = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	play(&"idle")


## Plays one of the shared animations (idle, walk, run, crouch_idle, crouch_walk, jump).
func play(animation: StringName) -> bool:
	if _player == null or not _player.has_animation(animation):
		return false
	_player.play(animation)
	return true


## The cutscene kills him: he stops and drops backwards onto the ground. (No dedicated death
## clip yet; this turns the standing pose into a fall until one is animated.)
func die() -> void:
	if is_dead:
		return
	is_dead = true
	if _player != null:
		_player.stop()
	var fall: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_model, "rotation:x", -PI / 2.0, FALL_SECONDS)
	fall.parallel().tween_property(_model, "position:y", 0.12, FALL_SECONDS)
	fall.tween_callback(died.emit)
