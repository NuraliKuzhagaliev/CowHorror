extends Node3D
## Development harness for chapter 5: a stand-in for builder C's farm shell with the shared
## nodes under their agreed names (PoliceCar, KremenTruck, GeneratorShed, MachineryShed,
## Gatehouse, Gate, Barn) at their FarmLayout places, then FarmEscape.attach(). Used by the tests
## and screenshots; the real farm does the same through farm.gd.

var spawn_point: Vector3 = FarmLayout.SPAWN_CH5
var escape_attached: bool = true


func _ready() -> void:
	_build_shells()
	# Like the real farm.gd, the shell places the start kit; the escape code must not add a second one.
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), 5)
	if escape_attached:
		FarmEscape.attach(self)


func _build_shells() -> void:
	var ground: Node3D = Ch5World.box(self, Vector3(200.0, 1.0, 140.0), Vector3(0.0, -0.5, -5.0), Color(0.3, 0.32, 0.22))
	ground.name = "Ground"
	_named("PoliceCar", Vector3(1.9, 1.4, 4.0), FarmLayout.POLICE_CAR)
	_named("KremenTruck", Vector3(2.4, 2.4, 6.0), FarmLayout.KREMEN_TRUCK)
	_building("GeneratorShed", FarmLayout.GENERATOR_SHED, Vector2(8.0, 6.0))
	_building("MachineryShed", FarmLayout.MACHINERY_SHED, Vector2(12.0, 10.0))
	_named("Gatehouse", Vector3(4.0, 3.0, 4.0), FarmLayout.GATEHOUSE_CENTRE)
	_named("Gate", Vector3(FarmLayout.GATE_WIDTH, 3.0, 0.3), FarmLayout.GATE_CENTRE)
	var barn: Node3D = Node3D.new()
	barn.name = "Barn"
	add_child(barn)
	var size: Vector3 = FarmLayout.BARN_MAX - FarmLayout.BARN_MIN
	Ch5World.box(barn, Vector3(0.4, size.y, size.z), Vector3(FarmLayout.BARN_MIN.x, size.y / 2.0, -15.0), Color(0.4, 0.3, 0.25))
	Ch5World.box(barn, Vector3(0.4, size.y, size.z), Vector3(FarmLayout.BARN_MAX.x, size.y / 2.0, -15.0), Color(0.4, 0.3, 0.25))
	Ch5World.box(barn, Vector3(size.x, size.y, 0.4), Vector3(0.0, size.y / 2.0, FarmLayout.BARN_MIN.z), Color(0.4, 0.3, 0.25))
	Ch5World.box(barn, Vector3(size.x, 0.4, size.z), Vector3(0.0, size.y, -15.0), Color(0.3, 0.22, 0.18))
	for fence_z: float in [FarmLayout.FENCE_Z_SOUTH]:
		for side: float in [-1.0, 1.0]:
			var width: float = FarmLayout.FENCE_X - FarmLayout.GATE_WIDTH / 2.0
			Ch5World.box(self, Vector3(width, 2.0, 0.3), Vector3(side * (FarmLayout.GATE_WIDTH / 2.0 + width / 2.0), 1.0, fence_z), Color(0.35, 0.3, 0.25))


func _named(shell_name: String, size: Vector3, at: Vector3) -> Node3D:
	var body: Node3D = Ch5World.box(self, size, at + Vector3(0.0, size.y / 2.0, 0.0), Color(0.45, 0.45, 0.5))
	body.name = shell_name
	return body


## Walls on four sides with a door gap on the south, roof on top.
func _building(shell_name: String, at: Vector3, footprint: Vector2) -> void:
	var root: Node3D = Node3D.new()
	root.name = shell_name
	add_child(root)
	var colour: Color = Color(0.4, 0.38, 0.35)
	Ch5World.box(root, Vector3(footprint.x, 3.0, 0.3), at + Vector3(0.0, 1.5, -footprint.y / 2.0), colour)
	for side: float in [-1.0, 1.0]:
		Ch5World.box(root, Vector3(0.3, 3.0, footprint.y), at + Vector3(side * footprint.x / 2.0, 1.5, 0.0), colour)
		Ch5World.box(root, Vector3(footprint.x / 2.0 - 1.2, 3.0, 0.3), at + Vector3(side * (footprint.x / 4.0 + 0.6), 1.5, footprint.y / 2.0), colour)
	Ch5World.box(root, Vector3(footprint.x, 0.3, footprint.y), at + Vector3(0.0, 3.1, 0.0), Color(0.3, 0.28, 0.26))
