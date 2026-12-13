class_name TractorHorn
extends StaticBody3D
## The old tractor's horn (docs/chapters/ch3_mechanics.md 4.1): a 60 m noise that pulls Zorka to the
## tractor. 45 s between honks. Whoever honks should be far from the tractor when she comes.

var cooldown_left: float = 0.0


func _ready() -> void:
	var use: Interactable = Interactable.new()
	use.name = "Interactable"
	use.prompt_key = "C3_PROMPT_HORN"
	add_child(use)
	use.interacted.connect(_on_used)


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)


func _on_used(player: Player) -> void:
	if not multiplayer.is_server():
		return
	if not Ch3Rules.horn_ready(cooldown_left):
		player.show_message("C3_MSG_HORN_COOLDOWN")
		return
	cooldown_left = Ch3Rules.HORN_COOLDOWN
	NoiseSystem.report(global_position, Ch3Rules.HORN_RADIUS, NoiseSystem.Kind.ENGINE, player.get_multiplayer_authority())
	_honk.rpc()


## STUB: a metal slam played low stands in for a horn recording.
@rpc("authority", "call_local", "reliable")
func _honk() -> void:
	Sfx.play_at(self, "slam_metal", global_position + Vector3.UP * 1.5, 6.0, 0.45, 90.0)
