class_name HintNudge
extends RefCounted
## The default "nudge in the world" of the hint ladder (docs/GDD.md section 12, rung 3): a short
## knock and a light that stutters at the puzzle. Cosmetic: every peer plays it on its own.

const FLICKER_SECONDS: float = 3.0
const STEPS: int = 6
const LIGHT_ENERGY: float = 1.6
const HEIGHT: float = 1.2


## Where the nudge happens: the puzzle's own spot, or null when it has none (then only a sound).
static func spot(puzzle: Node) -> Variant:
	if puzzle is Node3D:
		return (puzzle as Node3D).global_position
	var own: Variant = puzzle.get(&"nudge_position")
	if own is Vector3:
		return own
	return null


static func play_default(puzzle: Node) -> void:
	var where: Variant = spot(puzzle)
	if where == null:
		Sfx.play_flat(puzzle, "click", -6.0)
		return
	var point: Vector3 = (where as Vector3) + Vector3(0.0, HEIGHT, 0.0)
	Sfx.play_at(puzzle, "hit_wood", point, 0.0, 1.0, 25.0)
	flicker_at(puzzle, point)


## A light that stutters for a moment and goes out. The reduced-motion choice (no shake, no head
## bob) gets two slow pulses instead.
static func flicker_at(anchor: Node, point: Vector3) -> OmniLight3D:
	if anchor == null or not anchor.is_inside_tree():
		return null
	var light: OmniLight3D = OmniLight3D.new()
	light.omni_range = 6.0
	light.light_color = Color(1.0, 0.85, 0.6)
	light.light_energy = 0.0
	light.shadow_enabled = false
	anchor.get_tree().root.add_child(light)
	light.global_position = point
	var tween: Tween = light.create_tween()
	var calm: bool = Settings.camera_shake <= 0.0 and not Settings.head_bob
	for step: int in (2 if calm else STEPS):
		var length: float = FLICKER_SECONDS / float(2 if calm else STEPS)
		var level: float = LIGHT_ENERGY if (step % 2 == 0 or calm) else LIGHT_ENERGY * 0.15
		tween.tween_property(light, "light_energy", level, length * (0.5 if calm else 0.15))
		tween.tween_property(light, "light_energy", 0.0 if calm else LIGHT_ENERGY * 0.3, length * (0.5 if calm else 0.85))
	tween.tween_callback(light.queue_free)
	return light
