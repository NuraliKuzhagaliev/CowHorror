extends Node3D
## Test arena for the cow: an open floor, a wall with a narrow and a wide gap, some
## pillars, patrol points, and Zorka. The navigation mesh is baked when it loads.

const SIZE: float = 40.0
const ZORKA_START: Vector3 = Vector3(0.0, 0.0, -14.0)
const FARMER_START: Vector3 = Vector3(0.0, 0.0, 14.0)

## The two-monster test: the farmer joins the cow.
var with_farmer: bool = false


func _ready() -> void:
	var region: NavigationRegion3D = NavigationRegion3D.new()
	add_child(region)
	var world: Node3D = Node3D.new()
	region.add_child(world)
	_box(world, Vector3(SIZE * 2.0, 1.0, SIZE * 2.0), Vector3(0.0, -0.5, 0.0))
	for side: float in [-1.0, 1.0]:
		_box(world, Vector3(SIZE * 2.0, 4.0, 1.0), Vector3(0.0, 2.0, side * SIZE))
		_box(world, Vector3(1.0, 4.0, SIZE * 2.0), Vector3(side * SIZE, 2.0, 0.0))
	# A wall across the middle: a wide gap on the left, x -11 to -4 (she fits), a narrow one at x 10 to 11 (she does not).
	_box(world, Vector3(29.0, 4.0, 0.6), Vector3(-25.5, 2.0, 0.0))
	_box(world, Vector3(14.0, 4.0, 0.6), Vector3(0.0 + 3.0, 2.0, 0.0))
	_box(world, Vector3(29.0, 4.0, 0.6), Vector3(25.5, 2.0, 0.0))
	for at: Vector2 in [Vector2(-8.0, -8.0), Vector2(8.0, -10.0), Vector2(-12.0, 8.0), Vector2(10.0, 12.0)]:
		_box(world, Vector3(2.0, 3.0, 2.0), Vector3(at.x, 1.5, at.y))
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = 0.7
	mesh.agent_height = 1.9
	mesh.cell_height = 0.25
	mesh.cell_size = 0.35
	mesh.agent_max_climb = 0.3
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	region.navigation_mesh = mesh
	region.bake_navigation_mesh(false)
	for at: Vector2 in [Vector2(-25.0, -25.0), Vector2(25.0, -25.0), Vector2(-25.0, 25.0), Vector2(25.0, 25.0), Vector2(0.0, -8.0)]:
		var point: Marker3D = Marker3D.new()
		point.position = Vector3(at.x, 0.0, at.y)
		point.add_to_group(&"patrol_points")
		add_child(point)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-60.0, 30.0, 0.0)
	light.light_energy = 0.25
	add_child(light)
	for at: Vector2 in [Vector2(-30.0, -30.0), Vector2(30.0, 30.0)]:
		var backstage: Marker3D = Marker3D.new()
		backstage.position = Vector3(at.x, 0.0, at.y)
		backstage.add_to_group(&"backstage_points")
		add_child(backstage)
	for i: int in 5:
		var cow: HerdCow = HerdCow.new()
		cow.ear_tag = 100 + i * 7
		cow.position = Vector3(-30.0 + i * 3.5, 0.0, 36.0)
		add_child(cow)
	var zorka: Zorka = Zorka.new()
	zorka.name = "Zorka"
	zorka.position = ZORKA_START
	add_child(zorka)
	MapBounds.add_to(self, preload("res://levels/arena/bounds.tres"))
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	bike.position = Vector3(-10.0, 0.1, 10.0)
	add_child(bike)
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	car.name = "Car"
	car.position = Vector3(8.0, 0.1, 6.0)
	add_child(car)
	if with_farmer:
		var farmer: Farmer = Farmer.new()
		farmer.name = "Farmer"
		farmer.position = FARMER_START
		add_child(farmer)


func _box(parent: Node, size: Vector3, at: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.position = at
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.45, 0.43, 0.4)
	mesh.material_override = material
	body.add_child(mesh)
	parent.add_child(body)
