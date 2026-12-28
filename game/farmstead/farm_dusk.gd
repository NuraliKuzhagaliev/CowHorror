class_name FarmDusk
extends Node
## With every part that goes into his truck the farm loses lamps: first the lanterns by the fence that led the team here,
## then the cowshed, the yard, and at last the kitchen and the high lamp over the gate, until the only light that moves in
## the yard is his own. "Only when the light is on. So the light stays ON", he wrote: he does not wait for anybody else.
##
## Every peer reads the parts of the truck, which are replicated and saved, and puts the lamps out itself, one after the
## other, as soon as somebody is out of the garage to see it. After a checkpoint they are simply as they have to be.

## The lamps of a step have begun to go out (every peer), with so many parts in the truck.
signal went_out(step: int)

## Lamp (a mesh of the map, its light under it) after lamp, for the first part, the second...
const STEPS: Array[Array] = [
	["farm_lantern_fence_01", "farm_lantern_fence_02", "farm_lantern_fence_03", "farm_lantern_fence_04", "farm_house_bulb_porch"],
	["farm_cowshed_bulb_14", "farm_cowshed_bulb_30"],
	["farm_yard_lamp"],
	["farm_house_bulb_kitchen", "farm_house_windows_lit", "farm_beacon_lamp"],
]
const LOOK_EVERY: float = 0.5
const BETWEEN: float = 0.7
## From the moment somebody is outside.
const SEEN_FOR: float = 2.0
## Nobody comes out for so long: they go out anyway.
const WAITS: float = 45.0
const HEARD: float = 45.0
const LAMP_DB: float = 2.0
const DARK: Color = Color(0.03, 0.03, 0.035)

## So many steps are dark now.
var step: int = 0

var _farm: Node3D
var _pickup: FarmPickup
var _known: int = -1
var _look_in: float = 0.0
var _waited: float = 0.0
var _outside: float = 0.0
## Lamps of the step that is going out now, still burning.
var _going: Array = []
var _next_in: float = 0.0


static func create(level: Node3D, farm: Node3D, pickup: FarmPickup) -> FarmDusk:
	var dusk: FarmDusk = FarmDusk.new()
	dusk.name = "FarmDusk"
	dusk._farm = farm
	dusk._pickup = pickup
	level.add_child(dusk)
	return dusk


func _process(delta: float) -> void:
	if not _going.is_empty():
		_next_in -= delta
		if _next_in <= 0.0:
			_next_in = BETWEEN
			_put_out(str(_going.pop_front()), true)
		return
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	var parts: int = mini(_pickup.parts(), STEPS.size())
	var jumped: bool = _known < 0 or parts < _known or parts > _known + 1
	_known = parts
	if jumped or parts < step:
		_show(parts)
		return
	if parts <= step:
		_waited = 0.0
		_outside = 0.0
		return
	_waited += LOOK_EVERY
	_outside = _outside + LOOK_EVERY if _is_somebody_outside() else 0.0
	if _outside >= SEEN_FOR or _waited >= WAITS:
		_waited = 0.0
		_outside = 0.0
		step += 1
		_going = STEPS[step - 1].duplicate()
		_next_in = 0.0
		went_out.emit(step)


## All at once, without a sound: a checkpoint, somebody who has just come.
func _show(parts: int) -> void:
	step = parts
	_going.clear()
	for index: int in STEPS.size():
		for lamp: String in STEPS[index]:
			if index < step:
				_put_out(lamp, false)
			else:
				_light_up(lamp)


func is_out(lamp: String) -> bool:
	var mesh: MeshInstance3D = _lamp(lamp)
	return mesh != null and mesh.has_meta(&"was_lit")


func _is_somebody_outside() -> bool:
	return Graybox.players(get_tree()).any(func(player: Player) -> bool:
		return not player.is_asleep and player.carrier == null and not FarmUnderground.GARAGE.grow(0.6).has_point(player.global_position))


func _put_out(lamp: String, is_heard: bool) -> void:
	var mesh: MeshInstance3D = _lamp(lamp)
	if mesh == null or mesh.has_meta(&"was_lit"):
		return
	# What of it shone goes dark, and is kept to be lit again.
	var kept: Dictionary = {}
	for surface: int in mesh.mesh.get_surface_count():
		var glows: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
		if glows != null and glows.emission_enabled:
			kept[surface] = mesh.get_surface_override_material(surface)
			mesh.set_surface_override_material(surface, FarmThings.paint(DARK, 0.4))
	mesh.set_meta(&"was_lit", kept)
	for part: Node3D in _lights_of(lamp, mesh):
		_set_shown(part, false)
	if is_heard:
		var at: Vector3 = mesh.global_transform * mesh.get_aabb().get_center()
		var is_flame: bool = lamp.contains("lantern") or lamp.contains("beacon")
		WorldSfx.play_at(self, "lamp_out" if is_flame else "lib:switch", at, LAMP_DB + (0.0 if is_flame else 4.0), 1.0 if is_flame else 0.7, HEARD)


func _light_up(lamp: String) -> void:
	var mesh: MeshInstance3D = _lamp(lamp)
	if mesh == null or not mesh.has_meta(&"was_lit"):
		return
	var kept: Dictionary = mesh.get_meta(&"was_lit")
	for surface: int in kept:
		mesh.set_surface_override_material(surface, kept[surface] as Material)
	mesh.remove_meta(&"was_lit")
	for part: Node3D in _lights_of(lamp, mesh):
		_set_shown(part, true)


## Its light with the cone under it, and the halos the artist hung round it.
func _lights_of(lamp: String, mesh: MeshInstance3D) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for child: Node in mesh.get_children():
		if String(child.name).begins_with("light_"):
			found.append(child as Node3D)
	for halo: String in ["_halo", "_halo_far"]:
		var round: Node3D = _farm.find_child(lamp.trim_suffix("_lamp") + halo, true, false) as Node3D
		if round != null:
			found.append(round)
	return found


## The far halos are shown and hidden by `FarmLights` every frame: a halo loses its card instead.
func _set_shown(part: Node3D, shown: bool) -> void:
	var halo: MeshInstance3D = part as MeshInstance3D
	if halo == null:
		part.visible = shown
	elif shown:
		halo.mesh = halo.get_meta(&"card") as Mesh
	else:
		halo.set_meta(&"card", halo.mesh)
		halo.mesh = null


func _lamp(lamp: String) -> MeshInstance3D:
	return _farm.find_child(lamp, true, false) as MeshInstance3D
