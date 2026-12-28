class_name FarmAhead
extends Node3D
## The warm lights of the farm that glimmer through the corn ahead of the riders all the way through the field
## (docs/story/SCRIPT_2026-12-22.md). They are the artist's far glows of the lanterns (`*_halo_far`), at the places they have
## on the farm's map. Near the fence `FarmLights` shows them; this shows them from farther off, in the steppe's level and in
## the farm's alike, so nothing changes when the one becomes the other. Every peer does this for itself.

const FAR: String = "_halo_far"
## Where `FarmLights` takes over (on the farm's map): the edge of its zone, a line across the way in.
const EDGE: Vector3 = Vector3(76.0, 3.0, 104.0)
## There as strong as the farm's own far glows; from farther than NEAR they are brighter and stay as big on the screen as at
## that distance, or a lit field and the blur of fear would swallow them.
const STRENGTH: float = FarmLights.HALO_FAR_STRENGTH
const FAR_STRENGTH: float = 1.0
const NEAR: float = 105.0
const FARTHEST: float = 500.0
## The far glows come up between these distances to the edge (metres): where the field begins and well inside the corn.
const FIRST_SEEN: float = 398.0
const FULL: float = 340.0
## How far to a side of the way they are still seen.
const HALF_WIDTH: float = 45.0
const TREMBLE: float = 0.18

## 0 to 1: something stands before the lights (`FieldPresence`): these glows are drawn over everything and would shine through.
var covered: float = 0.0

var _far: Array[MeshInstance3D] = []
var _looks: Array[StandardMaterial3D] = []
var _time: float = 0.0


## `farm` holds the lanterns; `to_level` takes the farm's map to the level's.
static func create(level: Node3D, farm: Node3D, to_level: Transform3D) -> FarmAhead:
	var made: FarmAhead = FarmAhead.new()
	made.name = "FarmAhead"
	made.transform = to_level
	level.add_child(made)
	for node: Node in farm.find_children("*" + FAR, "MeshInstance3D", true, false):
		made._copy(node as MeshInstance3D)
	return made


## `distance` to the edge.
static func strength_at(distance: float) -> float:
	return lerpf(STRENGTH, FAR_STRENGTH, smoothstep(0.0, NEAR, distance)) * (1.0 - smoothstep(FULL, FIRST_SEEN, distance))


static func size_at(distance: float) -> float:
	return clampf(distance, NEAR, FARTHEST) / NEAR


## How strong the far glows are to an eye at `point`: nothing outside the field, nor where the farm's own begin.
func strength_for(point: Vector3) -> float:
	var off: Vector3 = to_local(point) - EDGE
	if absf(off.x) > HALF_WIDTH or off.z <= 0.0:
		return 0.0
	return strength_at(off.z)


func _process(delta: float) -> void:
	_time += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	var strength: float = strength_for(camera.global_position) * (1.0 - covered) if camera != null else 0.0
	for index: int in _far.size():
		var mesh: MeshInstance3D = _far[index]
		mesh.visible = strength > 0.0
		if not mesh.visible:
			continue
		mesh.scale = Vector3.ONE * size_at(mesh.global_position.distance_to(camera.global_position))
		var wave: float = sin(_time * 7.3 + index * 2.1) * 0.6 + sin(_time * 17.9 + index) * 0.4
		var light: float = strength * (1.0 - TREMBLE * (0.5 + 0.5 * wave))
		_looks[index].albedo_color = Color(light, light, light)


## The same glow once more, with a look of its own (`FarmLights` keeps the first).
func _copy(source: MeshInstance3D) -> void:
	var glow: StandardMaterial3D = source.material_override as StandardMaterial3D
	if glow == null:
		return
	glow = glow.duplicate() as StandardMaterial3D
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = source.name
	mesh.mesh = source.mesh
	mesh.material_override = glow
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visible = false
	add_child(mesh)
	mesh.global_position = source.global_position
	_far.append(mesh)
	_looks.append(glow)
