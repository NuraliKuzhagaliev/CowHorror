class_name ShaderClock
extends Node
## The TIME of the shaders, for scripts (Settings adds the one node that counts it). A shader that moves things by a clock of
## its own is told how that clock lies on TIME (`told_at`): the engine then finds out by itself where they were a picture
## ago, and the smooth picture (WorldPicture) carries them along instead of melting them.

## The project's rendering/limits/time/time_rollover_secs.
const ROLLOVER: float = 3600.0
## The first of a frame: whoever asks later in it gets the time of the picture that is about to be drawn.
const FIRST: int = -100000

static var now: float = 0.0


func _init() -> void:
	name = "ShaderClock"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = FIRST


func _process(delta: float) -> void:
	now = fmod(now + delta, ROLLOVER)
