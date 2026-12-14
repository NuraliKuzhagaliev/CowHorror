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
const PEDAL_GAS: StringName = &"PedalGas"
const PEDAL_BRAKE: StringName = &"PedalBrake"

## Measured from assets/models/vehicles/bicycle.glb (tools/anim/dump_mesh.gd): the bar ends are at
## x = +-0.25, 0.955 m high, 0.466 m in front of the frame's origin; the steering pivot is `Front`'s origin.
const BIKE_GRIP: Vector3 = Vector3(0.25, 0.155, -0.026)
const BIKE_SADDLE: Vector3 = Vector3(0.0, 0.925, 0.235)
const BIKE_CRANK: Vector3 = Vector3(0.0, 0.31, 0.05)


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


## The car's steering wheel (the model has none): in front of the driver's seat, tilted like a real one.
## `seat_offsets[0]` of Vehicle.create is (-0.4, 0.1, -0.2); the dashboard is at 0.97 m.
const CAR_WHEEL: Vector3 = Vector3(-0.4, 1.03, -0.62)
const CAR_WHEEL_TILT: float = -30.0


static func add_car(model: Node3D) -> bool:
	if model.has_node(NodePath(WHEEL)):
		return true
	var marker: Marker3D = Marker3D.new()
	marker.name = WHEEL
	marker.position = CAR_WHEEL
	marker.rotation_degrees.x = CAR_WHEEL_TILT
	model.add_child(marker)
	return true


static func find(model: Node3D, marker_name: StringName) -> Node3D:
	return model.find_child(marker_name, true, false) as Node3D


static func _put(parent: Node3D, marker_name: StringName, at: Vector3) -> void:
	if parent.has_node(NodePath(marker_name)):
		return
	var marker: Marker3D = Marker3D.new()
	marker.name = marker_name
	marker.position = at
	parent.add_child(marker)
