class_name VehLab
extends Node3D
## A sandbox for vehicles, fuel, repair points and the shotgun (WP-C). Not shipped; the screenshot tool and probes use it.
## `VehLab.build(parent, night)` makes a road, grass, a UAZ-style car with an ignition, a bike, a stand-in cow, items.

var car: Vehicle
var bike: Vehicle
var cow: Node3D
var can: WorldItem
var camera: Camera3D


static func build(parent: Node, night: bool) -> VehLab:
	var lab: VehLab = VehLab.new()
	lab.name = "VehLab"
	parent.add_child(lab)
	lab._make(night)
	return lab


func _floor(surface: StringName, x: float, width: float, colour: Color) -> void:
	var body: StaticBody3D = Graybox.box(self, Vector3(width, 1.0, 400.0), Vector3(x, -0.5, -150.0), colour)
	body.set_meta(&"surface", surface)


func _make(night: bool) -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.025, 0.04) if night else Color(0.55, 0.65, 0.8)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.12, 0.13, 0.2) if night else Color(0.7, 0.7, 0.75)
	env.ambient_light_energy = 0.6 if night else 0.8
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.04, 0.06) if night else Color(0.6, 0.7, 0.8)
	env.fog_density = 0.006
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	if not night:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
		add_child(sun)
	_floor(&"road", 0.0, 8.0, Color(0.18, 0.18, 0.2))
	_floor(&"grass", -30.0, 52.0, Color(0.16, 0.25, 0.12))
	_floor(&"grass", 30.0, 52.0, Color(0.16, 0.25, 0.12))
	car = Vehicle.create(Vehicle.Kind.CAR, true)
	car.name = "Uaz"
	car.fuel.litres = 6.0
	car.position = Vector3(0.0, 0.05, 0.0)
	add_child(car)
	bike = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	bike.position = Vector3(5.0, 0.05, -2.0)
	add_child(bike)
	cow = _stand_in_cow(Vector3(0.0, 0.0, -24.0))
	can = Graybox.item(self, "Canister", load("res://game/items/data/canister.tres") as ItemData, Vector3(2.6, 0.4, 5.0))
	FuelCan.attach(can, 10.0)
	camera = Camera3D.new()
	camera.name = "LabCamera"
	add_child(camera)


## Boxes in the shape of a cow: dark body, head, legs. Only for the lights to fall on.
func _stand_in_cow(at: Vector3) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "StandInCow"
	root.position = at
	root.add_to_group(&"monsters")
	add_child(root)
	var hide: Color = Color(0.85, 0.85, 0.82)
	Graybox.visual(root, Vector3(1.0, 1.1, 2.2), Vector3(0, 1.2, 0), hide)
	Graybox.visual(root, Vector3(0.6, 0.6, 0.7), Vector3(0, 1.45, -1.3), Color(0.25, 0.2, 0.2))
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.8, 0.8]:
			Graybox.visual(root, Vector3(0.18, 0.7, 0.18), Vector3(x, 0.35, z), Color(0.3, 0.3, 0.3))
	return root


## Puts the lab camera at `from` looking at `target`.
func look(from: Vector3, target: Vector3) -> void:
	camera.global_position = from
	camera.look_at(target, Vector3.UP)
	camera.make_current()
