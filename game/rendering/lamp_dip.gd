class_name LampDip
extends RefCounted
## A lamp gives up for a moment: it browns out, stays nearly dark, comes back with one stutter. One dip, never a flicker:
## nothing here changes more often than three times a second is safe for the eyes. Halo, cone and pool go with the light.

const DOWN: float = 0.08
const HELD: float = 0.4
const BACK: float = 0.26
## What is left of its light meanwhile.
const LEFT: float = 0.08
const DIES: AudioStream = preload("res://assets/audio/sfx/synth/lamp/lamp_die.tres")
const DIES_PITCH: float = 0.8
const DIES_REACH: float = 50.0
const BASE: StringName = &"dip_base"
## A broken lamp burns steady for so long after it, unless it has burst by then (SteppeChase marks those).
const STEADY: float = 2.5
const BURST: StringName = &"lit_energy"


## Every peer plays its own. `held` is how long it stays down (seconds).
static func play(light: Light3D, held: float = HELD, volume_db: float = -4.0) -> void:
	if light == null or not light.is_inside_tree() or not light.visible or light.has_meta(BASE):
		return
	# A broken lamp forgets its flicker meanwhile: whoever looks sees one thing happen, not two.
	var broken: LampFlicker = light as LampFlicker
	var base: float = broken.full() if broken != null else light.light_energy
	if base <= 0.0:
		return
	if broken != null:
		broken.set_process(false)
	light.set_meta(BASE, base)
	_give_up_sound(light, volume_db)
	_show_glow(light, false)
	var tween: Tween = light.create_tween()
	tween.tween_property(light, ^"light_energy", base * LEFT, DOWN)
	tween.tween_interval(held)
	tween.tween_property(light, ^"light_energy", base * 0.7, BACK * 0.35)
	tween.tween_property(light, ^"light_energy", base * 0.45, BACK * 0.2)
	tween.tween_callback(_show_glow.bind(light, true))
	tween.tween_property(light, ^"light_energy", base, BACK * 0.45)
	tween.tween_callback(light.remove_meta.bind(BASE))
	if broken != null:
		tween.tween_interval(STEADY)
		tween.tween_callback(func() -> void: broken.set_process(not broken.has_meta(BURST)))


static func _give_up_sound(light: Light3D, volume_db: float) -> void:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.name = "Dies"
	speaker.stream = DIES
	speaker.volume_db = volume_db
	speaker.pitch_scale = DIES_PITCH
	speaker.max_distance = DIES_REACH
	speaker.unit_size = 4.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	light.add_child(speaker, true)
	speaker.play()


## Whether it is in the middle of it.
static func is_down(light: Light3D) -> bool:
	return light.has_meta(BASE)


static func _show_glow(light: Light3D, on: bool) -> void:
	for node: Node in light.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).visible = on


## The lamp of the map that hangs nearest over a place, or null when none is within `reach` metres.
static func lamp_over(tree: SceneTree, at: Vector3, reach: float) -> Light3D:
	var found: Light3D = null
	var best: float = reach
	for node: Node in tree.get_nodes_in_group(LampTable.CASTS):
		var lamp: SpotLight3D = node as SpotLight3D
		if lamp == null:
			continue
		var far: float = Vector2(lamp.global_position.x - at.x, lamp.global_position.z - at.z).length()
		if far < best and lamp.is_visible_in_tree():
			best = far
			found = lamp
	return found
