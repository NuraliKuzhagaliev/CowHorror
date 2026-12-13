class_name GatedCheckpoint
extends Checkpoint
## A checkpoint that only counts once the story has reached it (for example "outside the house" is
## saved only after the farmer woke up). While armed, a player already standing inside also counts.

const POLL_SECONDS: float = 0.5

var armed: bool = true
## A fact set when somebody reaches it, before the snapshot is taken, so the save contains it.
var flag_on_reach: StringName = &""
var progress: Ch4Progress

var _poll: float = 0.0


func arm(is_armed: bool = true) -> void:
	armed = is_armed


func _physics_process(delta: float) -> void:
	if not armed or not multiplayer.is_server():
		return
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = POLL_SECONDS
	for body: Node3D in get_overlapping_bodies():
		if body is Player:
			_on_body_entered(body)
			return


func _on_body_entered(body: Node3D) -> void:
	if not armed:
		return
	if multiplayer.is_server() and body is Player and progress != null and flag_on_reach != &"":
		progress.set_flag(flag_on_reach)
	super._on_body_entered(body)
