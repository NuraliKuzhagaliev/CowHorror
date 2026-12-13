class_name FarmYard
extends Node
## The compound: ground (with the cellar pit and the coal-chute mouth cut out), fence, the electric
## gate, and the plain shells chapter 5 builds on: PoliceCar, KremenTruck, GeneratorShed, MachineryShed,
## Gatehouse, Gate, plus the feeding bell, water tower and silo. Also the yard lights, the sky and the
## patrol and backstage points of both monsters.

const NAV_GROUP: StringName = &"farm_nav"
const FENCE_HEIGHT: float = 3.0
const CELLAR_RECT: Rect2 = Rect2(24.0, -54.0, 20.0, 24.0)
const CHUTE_RECT: Rect2 = Rect2(16.0, -51.0, 8.0, 2.0)

var floodlights: Array[OmniLight3D] = []
var hay_stack: WeakBarrier
var crate_blockade: WeakBarrier
var bell: FeedingBell
var gate: StaticBody3D
var car_note: NoteSheet

var _b: GrayBuilder


func build(builder: GrayBuilder) -> void:
	_b = builder
	_build_ground_and_fence()
	_build_gate()
	_build_sheds()
	_build_yard_things()
	_build_lights()
	_build_barriers()
	_build_points()
	_build_sky()


func apply_flag(flag: StringName, value: bool) -> void:
	if flag != &"power":
		return
	for lamp: OmniLight3D in floodlights:
		lamp.visible = value


func _build_ground_and_fence() -> void:
	_b.floor_with_holes(Rect2(-60.0, -60.0, 120.0, 110.0), [CELLAR_RECT, CHUTE_RECT] as Array[Rect2], 0.0, 1.0, Color(0.3, 0.32, 0.26))
	var no_gaps: Array[Vector2] = []
	_b.wall_x(-60.0, 60.0, FarmLayout.FENCE_Z_NORTH, no_gaps, 0.0, FENCE_HEIGHT)
	_b.wall_z(FarmLayout.FENCE_Z_NORTH, FarmLayout.FENCE_Z_SOUTH, -FarmLayout.FENCE_X, no_gaps, 0.0, FENCE_HEIGHT)
	_b.wall_z(FarmLayout.FENCE_Z_NORTH, FarmLayout.FENCE_Z_SOUTH, FarmLayout.FENCE_X, no_gaps, 0.0, FENCE_HEIGHT)
	var half: float = FarmLayout.GATE_WIDTH / 2.0
	_b.wall_x(-60.0, 60.0, FarmLayout.FENCE_Z_SOUTH, [Vector2(-half, half)] as Array[Vector2], 0.0, FENCE_HEIGHT)


func _build_gate() -> void:
	gate = StaticBody3D.new()
	gate.name = "Gate"
	gate.collision_layer = 1
	gate.position = FarmLayout.GATE_CENTRE + Vector3(0.0, FENCE_HEIGHT / 2.0, 0.0)
	_b.add_parts(gate, Vector3(FarmLayout.GATE_WIDTH, FENCE_HEIGHT, 0.4), Color(0.35, 0.35, 0.38))
	_b.root.add_child(gate)
	var house: Node3D = _shell("Gatehouse", FarmLayout.GATEHOUSE_CENTRE)
	_walls_of(house, Vector2(2.5, 2.5), 3.0, "west", Vector2(-0.5, 0.5))


## An empty building: four walls and one gap, in a node of its own at the layout position.
func _shell(node_name: String, at: Vector3) -> Node3D:
	var shell: Node3D = Node3D.new()
	shell.name = node_name
	shell.position = at
	shell.add_to_group(NAV_GROUP)
	_b.root.add_child(shell)
	return shell


## Walls around a rectangle (half sizes in x and z) with a gap on one side: north, south, west or east.
func _walls_of(shell: Node3D, half: Vector2, height: float, gap_side: String, gap: Vector2) -> void:
	var saved: Node3D = _b.statics
	_b.statics = shell
	var none: Array[Vector2] = []
	var gaps: Array[Vector2] = [gap]
	_b.wall_x(-half.x, half.x, -half.y, gaps if gap_side == "north" else none, 0.0, height)
	_b.wall_x(-half.x, half.x, half.y, gaps if gap_side == "south" else none, 0.0, height)
	_b.wall_z(-half.y, half.y, -half.x, gaps if gap_side == "west" else none, 0.0, height)
	_b.wall_z(-half.y, half.y, half.x, gaps if gap_side == "east" else none, 0.0, height)
	_b.statics = saved


func _build_sheds() -> void:
	# The generator shed: 8 x 6, the door in the east wall is locked until the key is used.
	var gen_shed: Node3D = _shell("GeneratorShed", FarmLayout.GENERATOR_SHED)
	_walls_of(gen_shed, Vector2(4.0, 3.0), 3.2, "east", Vector2(-0.5, 0.5))
	_b.door("GeneratorShedDoor", FarmLayout.GENERATOR_SHED + Vector3(4.0, 0.0, 0.5), true)
	# The machinery shed: 14 x 10, the whole front is open (4 m).
	var machinery: Node3D = _shell("MachineryShed", FarmLayout.MACHINERY_SHED)
	_walls_of(machinery, Vector2(7.0, 5.0), 4.0, "east", Vector2(-2.0, 2.0))


func _build_yard_things() -> void:
	var tower: Node3D = _shell("WaterTower", FarmLayout.WATER_TOWER)
	for corner: Vector2 in [Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(-1.5, 1.5), Vector2(1.5, 1.5)]:
		_b.box(tower, Vector3(0.4, 6.0, 0.4), Vector3(corner.x, 3.0, corner.y), Color(0.4, 0.4, 0.42))
	_b.box(tower, Vector3(4.0, 3.0, 4.0), Vector3(0.0, 7.5, 0.0), Color(0.35, 0.4, 0.45))
	var silo: Node3D = _shell("Silo", FarmLayout.SILO)
	_b.box(silo, Vector3(6.0, 12.0, 6.0), Vector3(0.0, 6.0, 0.0), Color(0.5, 0.5, 0.52))
	bell = FeedingBell.new()
	bell.name = "FeedingBell"
	bell.collision_layer = 1
	bell.position = FarmLayout.FEEDING_BELL + Vector3(0.0, 1.3, 0.0)
	_b.add_parts(bell, Vector3(0.3, 2.6, 0.3), Color(0.35, 0.25, 0.15))
	_b.decor(bell, Vector3(0.6, 0.5, 0.6), Vector3(0.0, 1.0, 0.0), Color(0.75, 0.6, 0.2), "Bell")
	_b.make_interactable(bell)
	_b.root.add_child(bell)
	var car: Node3D = _shell("PoliceCar", FarmLayout.POLICE_CAR)
	_b.box(car, Vector3(4.4, 0.9, 1.9), Vector3(0.0, 0.65, 0.0), Color(0.85, 0.85, 0.9), "CarBody")
	_b.box(car, Vector3(2.2, 0.7, 1.7), Vector3(-0.2, 1.4, 0.0), Color(0.2, 0.3, 0.6), "CarCabin")
	car_note = _b.note("CarNote", FarmLayout.POLICE_CAR + Vector3(0.0, 1.9, -1.2), "C4_D8_TITLE", "C4_D8_TEXT")
	var truck: Node3D = _shell("KremenTruck", FarmLayout.KREMEN_TRUCK)
	_b.box(truck, Vector3(5.5, 1.2, 2.2), Vector3(0.0, 1.0, 0.0), Color(0.45, 0.28, 0.2), "TruckBody")
	_b.box(truck, Vector3(1.6, 1.0, 2.0), Vector3(-2.0, 2.0, 0.0), Color(0.4, 0.25, 0.18), "TruckCab")
	for corner: Vector2 in [Vector2(-2.0, -0.8), Vector2(2.0, -0.8), Vector2(-2.0, 0.8), Vector2(2.0, 0.8)]:
		_b.box(truck, Vector3(0.5, 0.4, 0.5), Vector3(corner.x, 0.2, corner.y), Color(0.3, 0.3, 0.3))


func _build_lights() -> void:
	for at: Vector3 in [Vector3(-20.0, 6.0, 10.0), Vector3(20.0, 6.0, 8.0), Vector3(0.0, 6.0, 30.0), Vector3(-32.0, 6.0, -14.0), Vector3(20.0, 6.0, -22.0), Vector3(46.0, 6.0, -28.0), Vector3(-36.0, 6.0, -20.0)]:
		_b.box(_b.statics, Vector3(0.3, at.y, 0.3), Vector3(at.x, at.y / 2.0, at.z), Color(0.3, 0.3, 0.3))
		var lamp: OmniLight3D = _b.light(at, Color(1.0, 0.95, 0.8), 2.4, 24.0, false)
		floodlights.append(lamp)
		# The pool of light under the lamp: 16 m across, from below the ground to the lamp.
		var pool: Array[OmniLight3D] = [lamp]
		_b.lit_area("FloodlightPool%d" % floodlights.size(), Vector3(at.x, 2.0, at.z), Vector3(16.0, 8.0, 16.0), pool)


## Two weak barriers in the open yard (chapter 4): a hay stack between the water tower and Kremen's
## truck, a crate blockade west of the gate. Both stand in open ground away from every item, door and
## checkpoint, so walking round them is always possible.
func _build_barriers() -> void:
	hay_stack = _b.weak_barrier("YardHayStack", Vector3(-19.5, 1.0, 21.0), Vector3(4.0, 2.0, 1.6), Color(0.72, 0.6, 0.25))
	crate_blockade = _b.weak_barrier("GateCrates", Vector3(-12.0, 0.9, 43.0), Vector3(3.0, 1.8, 1.4), Color(0.45, 0.32, 0.18))


func _build_points() -> void:
	# Zorka: yard and barn, the sheds, the gate (zones are opened by the story, see Ch4Rules).
	for at: Vector3 in [Vector3(-30, 0, 10), Vector3(30, 0, 8), Vector3(0, 0, 28), Vector3(-36, 0, 32), Vector3(38, 0, 34), Vector3(18, 0, -18), Vector3(-20, 0, -14), Vector3(48, 0, -20), Vector3(0, 0, 4), Vector3(8, 0, 30)]:
		_b.marker(&"zorka_points", at, &"yard")
	for at: Vector3 in [Vector3(0, 0, -10), Vector3(0, 0, -24), Vector3(-3, 0, -16)]:
		_b.marker(&"zorka_points", at, &"barn")
	for at: Vector3 in [Vector3(-38, 0, -6), Vector3(-43, 0, -30)]:
		_b.marker(&"zorka_points", at, &"sheds")
	for at: Vector3 in [Vector3(0, 0, 42), Vector3(14, 0, 40)]:
		_b.marker(&"zorka_points", at, &"gate")
	for at: Vector3 in [Vector3(-56, 0, 46), Vector3(56, 0, 46), Vector3(0, 0, -56)]:
		_b.marker(&"zorka_backstage", at, &"yard")
	# The farmer: his house and cellar first, the whole farm once it wakes up.
	for at: Vector3 in [Vector3(31, 0, -33), Vector3(39, 0, -35), Vector3(27, 0, -48), Vector3(34, 0, -47), Vector3(41, 0, -47)]:
		_b.marker(&"farmer_points", at, &"house")
	for at: Vector3 in [Vector3(26, -4, -36), Vector3(28, -4, -50), Vector3(38, -4, -36), Vector3(36, -4, -50), Vector3(42, -4, -48)]:
		_b.marker(&"farmer_points", at, &"cellar")
	for at: Vector3 in [Vector3(34, 0, -24), Vector3(20, 0, -15), Vector3(10, 0, 8), Vector3(0, 0, 26), Vector3(-30, 0, 10)]:
		_b.marker(&"farmer_points", at, &"yard")
	_b.marker(&"farmer_points", Vector3(0, 0, -10), &"barn")
	_b.marker(&"farmer_points", Vector3(-38, 0, -6), &"sheds")
	_b.marker(&"farmer_points", Vector3(4, 0, 40), &"gate")
	for at: Vector3 in [Vector3(27, -4, -52), Vector3(36, -4, -52)]:
		_b.marker(&"farmer_backstage", at, &"cellar")


func _build_sky() -> void:
	TimeOfDay.build_night(_b.root, TimeOfDay.Preset.FARM_NIGHT, "Sky", "Moon")
