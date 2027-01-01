class_name CarPeople
extends RefCounted
## Somebody drives every car that drives: a few triangles behind the glass with their hands on the wheel, and now and then
## somebody beside them (tools/riverside/build_drivers.py). Parked cars stay empty. Scenery: every peer has its own.

const PEOPLE: PackedScene = preload("res://assets/vehicles/models/veh_people.glb")
const DRIVERS: Array[String] = ["driver_grey", "driver_cap", "driver_bob"]
const BESIDE: Array[String] = ["beside_scarf", "beside_young"]
## The middle of the steering wheel in each of the artist's cars (model coordinates). The seat is 0.45 m under it in all of them.
const WHEELS: Dictionary[String, Vector3] = {
	"hatch": Vector3(0.405, 0.97, -0.345), "sedan_classic": Vector3(0.58, 0.97, -0.345), "taxi": Vector3(0.58, 0.97, -0.345),
	"sedan_90s": Vector3(0.605, 0.97, -0.365), "police": Vector3(0.605, 0.97, -0.365), "suv_boxy": Vector3(0.32, 1.3, -0.385),
	"van": Vector3(1.28, 1.4, -0.44), "bus": Vector3(4.48, 1.4, -0.565), "truck": Vector3(3.13, 1.95, -0.565),
	"tanker": Vector3(3.13, 1.95, -0.565),
}
## Nobody sits beside the driver of a bus; else one car in so many has somebody there.
const ALONE: Array[String] = ["bus"]
const BESIDE_ONE_IN: int = 3
## The passengers of a bus: the rows of its seats (x), how far to either side and how high they sit; one seat in so many is taken.
const ROWS: PackedFloat32Array = [3.02, 2.02, 1.02, -1.28, -2.28, -3.28, -4.18]
const ROW_SEAT: Vector2 = Vector2(0.86, 1.4)
const SEATS_ONE_IN: int = 3
const SIGHT: float = 90.0


## Puts them into a car that is not in the world yet. `chance`: whose dice.
static func add_to(car: Node3D, model_name: String, chance: RandomNumberGenerator) -> void:
	if not WHEELS.has(model_name):
		return
	var all: Node = PEOPLE.instantiate()
	var wheel: Vector3 = WHEELS[model_name]
	_seat(car, all, DRIVERS[chance.randi_range(0, DRIVERS.size() - 1)], wheel, "Driver")
	if chance.randi_range(1, BESIDE_ONE_IN) == 1 and model_name not in ALONE:
		_seat(car, all, BESIDE[chance.randi_range(0, BESIDE.size() - 1)], Vector3(wheel.x, wheel.y, -wheel.z), "Beside")
	if model_name == "bus":
		for row: float in ROWS:
			for side: float in [-1.0, 1.0]:
				if chance.randi_range(1, SEATS_ONE_IN) == 1:
					_seat(car, all, BESIDE[chance.randi_range(0, BESIDE.size() - 1)], Vector3(row, ROW_SEAT.y, side * ROW_SEAT.x), "Seat")
	all.free()


static func _seat(car: Node3D, all: Node, who: String, at: Vector3, called: String) -> void:
	var person: MeshInstance3D = MeshInstance3D.new()
	person.name = called
	person.mesh = (all.find_child("veh_people_" + who, true, false) as MeshInstance3D).mesh
	(person.mesh.surface_get_material(0) as StandardMaterial3D).vertex_color_use_as_albedo = true
	person.position = at
	person.visibility_range_end = SIGHT
	person.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(person, true)
