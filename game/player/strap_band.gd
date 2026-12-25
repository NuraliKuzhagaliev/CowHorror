class_name StrapBand
extends Node3D
## The strap of the camcorder: from the neck of whoever carries it, over the chest, down to the camera. Drawn for the
## others only; pure looks.

const WIDTH: float = 0.016
const THICK: float = 0.004
const COLOUR: Color = Color(0.07, 0.07, 0.08)

var _parts: Array[MeshInstance3D] = []


func _init() -> void:
	name = "Band"
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var cloth: StandardMaterial3D = StandardMaterial3D.new()
	cloth.albedo_color = COLOUR
	cloth.roughness = 1.0
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(WIDTH, THICK, 1.0)
	box.material = cloth
	for index: int in 2:
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = box
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		_parts.append(part)


## Laid through these points of the world (the neck, the chest, the camera).
func lay(points: PackedVector3Array) -> void:
	visible = points.size() == _parts.size() + 1
	if not visible:
		return
	for index: int in _parts.size():
		var along: Vector3 = points[index + 1] - points[index]
		if along.length() < 0.01:
			continue
		var side: Vector3 = Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT
		var turn: Basis = Basis.looking_at(along, side)
		_parts[index].global_transform = Transform3D(turn.scaled_local(Vector3(1.0, 1.0, along.length())), points[index] + along * 0.5)
