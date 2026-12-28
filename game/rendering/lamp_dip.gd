class_name LampDip
extends RefCounted
## A lamp gives up for a moment: it browns out, stays nearly dark, comes back with one stutter. One dip, never a flicker:
## nothing here changes more often than three times a second is safe for the eyes. Halo, cone and pool go with the light.

const DOWN: float = 0.08
const HELD: float = 0.4
const BACK: float = 0.26
## What is left of its light meanwhile.
const LEFT: float = 0.08
const DIES: String = "res://assets/audio/sfx/synth/lamp/lamp_die.tres"
const BASE: StringName = &"dip_base"


## Every peer plays its own. `held` is how long it stays down (seconds).
static func play(light: Light3D, held: float = HELD, volume_db: float = -4.0) -> void:
	if light == null or not light.is_inside_tree() or not light.visible or light.has_meta(BASE):
		return
	var base: float = light.light_energy
	if base <= 0.0:
		return
	light.set_meta(BASE, base)
	Sfx.play_at(light, DIES, light.global_position, volume_db, 0.8, 50.0)
	_show_glow(light, false)
	var tween: Tween = light.create_tween()
	tween.tween_property(light, ^"light_energy", base * LEFT, DOWN)
	tween.tween_interval(held)
	tween.tween_property(light, ^"light_energy", base * 0.7, BACK * 0.35)
	tween.tween_property(light, ^"light_energy", base * 0.45, BACK * 0.2)
	tween.tween_callback(_show_glow.bind(light, true))
	tween.tween_property(light, ^"light_energy", base, BACK * 0.45)
	tween.tween_callback(light.remove_meta.bind(BASE))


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
	for node: Node in tree.get_nodes_in_group(LampTable.HUMS):
		var lamp: Light3D = node as Light3D
		var far: float = Vector2(lamp.global_position.x - at.x, lamp.global_position.z - at.z).length()
		if far < best and lamp.is_visible_in_tree():
			best = far
			found = lamp
	return found
