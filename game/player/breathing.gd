extends AudioStreamPlayer
## The player's own breathing: louder as stamina runs low. It replaces a stamina bar.
## PLACEHOLDER: assets/audio/sfx/breathing_placeholder.wav is generated noise.

## Breathing is silent above this share of stamina.
const AUDIBLE_BELOW: float = 0.7
const QUIETEST_DB: float = -24.0
const LOUDEST_DB: float = -4.0

@export var stamina: Stamina
@export var hiding: HideController


func _ready() -> void:
	finished.connect(play)


func _process(_delta: float) -> void:
	if hiding.holding_breath:
		stop()
		return
	var share: float = stamina.value / Stamina.MAXIMUM
	var effort: float = clampf(1.0 - share / AUDIBLE_BELOW, 0.0, 1.0)
	if stamina.is_exhausted:
		effort = 1.0
	if is_zero_approx(effort):
		stop()
		return
	volume_db = lerpf(QUIETEST_DB, LOUDEST_DB, effort)
	if not playing:
		play()
