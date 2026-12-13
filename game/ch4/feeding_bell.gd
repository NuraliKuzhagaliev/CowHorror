class_name FeedingBell
extends StaticBody3D
## The feeding bell in the yard (docs/GDD.md section 10): ringing it calls Zorka to it. A lure that
## is risky because the ringer must get away in time.

const NOISE_RADIUS: float = 50.0
const COOLDOWN: float = 8.0

var rings: int = 0

var _next_ring: float = 0.0


func _ready() -> void:
	(get_node(^"Interactable") as Interactable).prompt_key = "C4_PROMPT_RING_BELL"
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)


func _on_interacted(player: Player) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if not multiplayer.is_server() or now < _next_ring:
		return
	_next_ring = now + COOLDOWN
	_apply_ring.rpc()
	NoiseSystem.report(global_position, NOISE_RADIUS, NoiseSystem.Kind.ENGINE, player.get_multiplayer_authority())


@rpc("authority", "call_local", "reliable")
func _apply_ring() -> void:
	rings += 1
	Sfx.play_at(self, "hit_metal", global_position, 3.0, 0.45, 80.0)
