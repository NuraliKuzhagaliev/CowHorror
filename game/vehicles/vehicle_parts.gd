class_name VehicleParts
extends RefCounted
## The outside parts of a car you can use with E (docs/story/NEW_MECHANICS.md M10): hood, trunk, filler cap, glovebox
## window, rear window. Each is a small box on the E-ray layer (items and interactables) that sticks out of the car's
## body box by a few centimetres, so the ray hits it first and the car itself never collides with it.

const LAYER: int = 1 << 2

## Where the parts are, in the car's own space (-Z is the front; the body box is 1.9 x 1.1 x 4.0).
const HOOD_AT: Vector3 = Vector3(0.0, 0.75, -2.0)
const HOOD_SIZE: Vector3 = Vector3(1.2, 0.5, 0.3)
const TRUNK_AT: Vector3 = Vector3(0.2, 0.8, 2.0)
const TRUNK_SIZE: Vector3 = Vector3(1.0, 0.6, 0.3)
const FILLER_AT: Vector3 = Vector3(-0.85, 0.75, 1.98)
const FILLER_SIZE: Vector3 = Vector3(0.3, 0.25, 0.3)
const GLOVEBOX_AT: Vector3 = Vector3(0.95, 0.9, -1.3)
const GLOVEBOX_SIZE: Vector3 = Vector3(0.3, 0.4, 0.6)
const SEARCH_AT: Vector3 = Vector3(-0.95, 0.9, 1.5)
const SEARCH_SIZE: Vector3 = Vector3(0.3, 0.4, 0.6)


## A tap pad: `interacted` goes to `handler(player)` (host only: the Interactor sends the request to the host).
static func tap_pad(car: Vehicle, pad_name: String, size: Vector3, at: Vector3, prompt: String, handler: Callable) -> StaticBody3D:
	var body: StaticBody3D = _body(car, pad_name, size, at)
	var interactable: Interactable = Graybox.add_interactable(body, prompt)
	interactable.interacted.connect(handler)
	return body


## A hold pad (a repair point): the hold of `seconds`, then `handler(player)`.
static func hold_pad(car: Vehicle, pad_name: String, size: Vector3, at: Vector3, prompt: String, seconds: float, handler: Callable) -> RepairPoint:
	var point: RepairPoint = RepairPoint.new()
	point.name = pad_name
	point.prompt_key = prompt
	point.seconds = seconds
	point.size = size
	point.position = at
	car.add_child(point)
	point.completed.connect(handler)
	return point


static func _body(car: Vehicle, pad_name: String, size: Vector3, at: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = pad_name
	body.collision_layer = LAYER
	body.collision_mask = 0
	body.position = at
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	car.add_child(body)
	return body
