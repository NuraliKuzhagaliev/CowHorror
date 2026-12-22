class_name RideMarkers
extends RefCounted
## Marker nodes placed by code on a vehicle model, so that hands and feet have something to follow. The
## model files are not touched: the bike's grips are children of its steering `Front` node (the hands
## turn with the bars), the saddle and the crank axle sit on its body.

const GRIP_LEFT: StringName = &"GripL"
const GRIP_RIGHT: StringName = &"GripR"
const SADDLE: StringName = &"Saddle"
const CRANK: StringName = &"Crank"
const WHEEL: StringName = &"SteeringWheel"
## The baked grips (HandGrip) of the bike's bar, in its grip markers' space, and of a steering wheel's rim (`rim_frame`).
const BAR: StringName = &"bike_bar"
const RIM: StringName = &"wheel_rim"
const PEDAL_GAS: StringName = &"PedalGas"
const PEDAL_BRAKE: StringName = &"PedalBrake"

## Measured from the sockets of assets/vehicles/models/veh_bike_hero_*.glb (`HeroBike`): the grips are 0.98 m high and
## 0.31 m in front of the frame's origin, a rider sinks 3 cm into the saddle; the steering pivot is `Front`'s origin.
const BIKE_GRIP: Vector3 = Vector3(0.27, 0.26, 0.065)
const BIKE_SADDLE: Vector3 = Vector3(0.0, 0.99, 0.285)
const BIKE_CRANK: Vector3 = Vector3(0.0, 0.29, 0.1)


## Adds the markers for a bike model (idempotent). Returns false when the model has no `Front`.
static func add_bike(model: Node3D) -> bool:
	var front: Node3D = model.find_child("Front", true, false) as Node3D
	var body: Node3D = model.find_child("Body", true, false) as Node3D
	if front == null or body == null:
		return false
	_put(front, GRIP_RIGHT, BIKE_GRIP)
	_put(front, GRIP_LEFT, Vector3(-BIKE_GRIP.x, BIKE_GRIP.y, BIKE_GRIP.z))
	_put(model, SADDLE, BIKE_SADDLE)
	_put(model, CRANK, BIKE_CRANK)
	return true


## The car's steering wheel (no model has one): in front of the driver's seat, tilted like a real one.
## `seat_offsets[0]` of Vehicle.create is (-0.4, 0.1, -0.2); the dashboard is at 0.97 m.
const CAR_WHEEL: Vector3 = Vector3(-0.4, 1.03, -0.62)
const CAR_WHEEL_TILT: float = -30.0
## The part of it that turns with the steering.
const WHEEL_RIM: StringName = &"SteeringRim"
const RIM_RADIUS: float = 0.015
const RIM_CORNERS: int = 14
const SPOKES: Array[float] = [0.0, PI, -PI / 2.0]
const COLUMN_LENGTH: float = 0.34
const WHEEL_COLOR: Color = Color(0.07, 0.065, 0.06)


## A wheel to hold, at `at` in the model's space (idempotent).
static func add_car(model: Node3D, at: Vector3 = CAR_WHEEL) -> bool:
	if model.has_node(NodePath(WHEEL)):
		return true
	var marker: Marker3D = Marker3D.new()
	marker.name = WHEEL
	marker.position = at
	marker.rotation_degrees.x = CAR_WHEEL_TILT
	model.add_child(marker)
	var rim: MeshInstance3D = MeshInstance3D.new()
	rim.name = WHEEL_RIM
	rim.mesh = wheel_mesh()
	var column: MeshInstance3D = MeshInstance3D.new()
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	DoorHandle.add_bar(tool, Vector3(0.0, 0.0, -COLUMN_LENGTH), Vector3(0.0, 0.0, -0.02), RIM_RADIUS * 1.6)
	tool.generate_normals()
	column.mesh = tool.commit()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = WHEEL_COLOR
	material.roughness = 0.8
	for part: MeshInstance3D in [rim, column]:
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(part)
	return true


## A rim of straight bars, three spokes dished away from the driver and a hub. +Z is towards the driver.
static func wheel_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in RIM_CORNERS:
		DoorHandle.add_bar(tool, _on_rim(TAU * i / RIM_CORNERS), _on_rim(TAU * (i + 1) / RIM_CORNERS), RIM_RADIUS)
	var hub: Vector3 = Vector3(0.0, 0.0, -0.04)
	for angle: float in SPOKES:
		DoorHandle.add_bar(tool, hub, _on_rim(angle), RIM_RADIUS * 0.7)
	DoorHandle.add_bar(tool, hub + Vector3(0.0, 0.0, -0.02), hub + Vector3(0.0, 0.0, 0.025), RIM_RADIUS * 2.8)
	tool.generate_normals()
	return tool.commit()


static func _on_rim(angle: float) -> Vector3:
	return Vector3(cos(angle), sin(angle), 0.0) * PosePlanner.WHEEL_RADIUS


static func find(model: Node3D, marker_name: StringName) -> Node3D:
	return model.find_child(marker_name, true, false) as Node3D


static func _put(parent: Node3D, marker_name: StringName, at: Vector3) -> void:
	if parent.has_node(NodePath(marker_name)):
		return
	var marker: Marker3D = Marker3D.new()
	marker.name = marker_name
	marker.position = at
	parent.add_child(marker)
