class_name LampGlass
extends Node
## The tubes and bulbs of the map's lamps that hang apart from their light in the model: they burn as brightly as the light
## itself does now, whoever dims it (a broken lamp, the blackout of the station, a lamp that bursts). Every peer does it
## for itself. `RiversideKit.build_lights_and_led` makes one for a map that has such lamps.

## The glass (a mesh with one glowing surface) -> its lights: the brightest of them counts.
const GLASS: Dictionary[String, Array] = {
	"azs_lights_panels": ["light_u_azs_00_canopy", "light_u_azs_01_canopy", "light_u_azs_02_canopy", "light_u_azs_03_canopy"],
	"azs_interior_light_panels": ["light_u_azs_04", "light_u_azs_05", "light_u_azs_06", "light_u_azs_07", "light_u_azs_08"],
	"sign_directions_lamps": ["light_d_sign_directions_1"],
	"env_loc03_busstop_lamp": ["light_d_busstop_flicker"],
	"sign_farm_ahead_lamp": ["light_d_sign_farm_flicker"],
	"farm_house_nightlight": ["light_d_house_nursery_flicker"],
}
## What is left of a glass that does not burn.
const DEAD: float = 0.05
const DEAD_COLOUR: Color = Color(0.32, 0.33, 0.34)
## Smaller changes are not seen.
const STEP: float = 0.03


class Glass:
	extends RefCounted
	var paint: StandardMaterial3D
	var lights: Array[Light3D] = []
	var full: Array[float] = []
	var share: float = 1.0

	func burns() -> float:
		var most: float = 0.0
		for index: int in lights.size():
			var light: Light3D = lights[index]
			if is_instance_valid(light) and light.visible and full[index] > 0.0:
				most = maxf(most, light.light_energy / full[index])
		return minf(most, 1.0)

	func show(new_share: float) -> void:
		share = new_share
		paint.emission_energy_multiplier = maxf(share, DEAD)
		paint.albedo_color = DEAD_COLOUR.lerp(Color.WHITE, share)


var glasses: Array[Glass] = []


static func create(holder: Node3D) -> LampGlass:
	var made: LampGlass = LampGlass.new()
	made.name = "LampGlass"
	for called: String in GLASS:
		var mesh: MeshInstance3D = holder.find_child(called, true, false) as MeshInstance3D
		var glass: Glass = _glass_of(holder, mesh, GLASS[called]) if mesh != null else null
		if glass != null:
			made.glasses.append(glass)
	if made.glasses.is_empty():
		made.free()
		return null
	holder.add_child(made)
	return made


static func _glass_of(holder: Node3D, mesh: MeshInstance3D, lamps: Array) -> Glass:
	var glass: Glass = Glass.new()
	for lamp: String in lamps:
		var anchor: Node = holder.find_child(lamp, true, false)
		var light: Light3D = anchor.get_node_or_null(^"Light") as Light3D if anchor != null else null
		if light != null:
			glass.lights.append(light)
			glass.full.append(light.light_energy)
	for surface: int in mesh.mesh.get_surface_count():
		var source: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
		if source != null and source.emission_enabled:
			# Its own: the other lamps of the map share the artist's.
			glass.paint = source.duplicate() as StandardMaterial3D
			mesh.set_surface_override_material(surface, glass.paint)
			break
	return glass if glass.paint != null and not glass.lights.is_empty() else null


func _process(_delta: float) -> void:
	for glass: Glass in glasses:
		var now: float = glass.burns()
		if absf(now - glass.share) > STEP or (is_zero_approx(now) and glass.share > 0.0):
			glass.show(now)
