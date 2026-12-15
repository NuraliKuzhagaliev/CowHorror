class_name N2Roadside
extends RefCounted
## What stands on the stubble field and along the district road of chapter 2 (the drive after the farm, ~2.5 km at night with
## headlights): furrows on the field, a row of poplars along its west edge, a ruined shed, poplars, bushes and power poles along
## the road, a bus stop, a burnt car, a roadside cross. Models of the riverside kit, boxes otherwise. Built on every peer.

const SEED: int = 20061215
const ROAD: PackedVector3Array = [Vector3(-200.0, 0.0, 820.0), Vector3(2000.0, 0.0, 820.0)]
const BUS_STOP_X: float = 900.0
const WRECK_X: float = 1300.0
const CROSS_X: float = 1120.0
const FURROW_COLOUR: Color = Color(0.2, 0.22, 0.14)
const WOOD: Color = Color(0.3, 0.2, 0.12)
const RUST: Color = Color(0.32, 0.17, 0.1)


static func build(level: Node3D) -> void:
	var holder: Node3D = Node3D.new()
	holder.name = "Roadside"
	level.add_child(holder)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var half: float = N2Rules.ROAD_HALF_WIDTH
	var length: float = PathWalker.length(ROAD)
	var clear: Callable = _is_clear
	RoadDressing.trees(holder, ROAD, 40.0, length - 360.0, rng, half, clear, 30.0, 0.25)
	RoadDressing.poles(holder, ROAD, 30.0, length - 330.0, half, clear, 60.0)
	_furrows(holder)
	_field_edge(holder, rng)
	_ruined_shed(holder)
	_bus_stop(holder)
	_wreck(holder)
	_cross(holder)


## Nothing grows on the stubble field and the farm side, at the turn-off to the village or in the village.
static func _is_clear(at: Vector3) -> bool:
	if at.x < 340.0 and at.z < 835.0:
		return true
	if absf(at.x - N2Rules.SIGN_AT.x) < 14.0 and at.z < 835.0:
		return true
	return at.x > N2Rules.VILLAGE_X.x - 40.0


## Dark stripes along the field, 20 m apart, so that a driver feels the speed and the direction.
static func _furrows(holder: Node3D) -> void:
	var x: float = -50.0
	while x < 290.0:
		var strip: MeshInstance3D = Graybox.strip(holder, Vector2(x, N2Rules.FIELD_Z.x + 20.0), Vector2(x, N2Rules.FIELD_Z.y - 10.0), 0.6, FURROW_COLOUR, 0.04)
		strip.name = "Furrow%d" % int(x)
		x += 20.0


## A row of poplars along the west edge of the field.
static func _field_edge(holder: Node3D, rng: RandomNumberGenerator) -> void:
	var z: float = N2Rules.FIELD_Z.x + 30.0
	while z < N2Rules.FIELD_Z.y - 20.0:
		RoadDressing.tree(holder, Vector3(N2Rules.FIELD_X.x - 6.0 + rng.randf_range(-1.5, 1.5), 0.0, z), rng)
		z += rng.randf_range(14.0, 22.0)


static func _ruined_shed(holder: Node3D) -> void:
	var at: Vector3 = Vector3(230.0, 0.0, 650.0)
	Graybox.box(holder, Vector3(8.0, 2.6, 0.2), at + Vector3(0.0, 1.3, -3.0), WOOD).name = "ShedBack"
	Graybox.box(holder, Vector3(0.2, 2.6, 6.0), at + Vector3(-4.0, 1.3, 0.0), WOOD).name = "ShedWest"
	Graybox.box(holder, Vector3(4.0, 0.15, 3.5), at + Vector3(2.0, 2.4, -1.4), RUST).rotation.z = 0.25


static func _bus_stop(holder: Node3D) -> void:
	var at: Vector3 = Vector3(BUS_STOP_X, 0.0, 820.0 + N2Rules.ROAD_HALF_WIDTH + 3.5)
	Graybox.box(holder, Vector3(4.0, 2.3, 0.15), at + Vector3(0.0, 1.15, 2.0), Color(0.25, 0.3, 0.3)).name = "BusStopWall"
	Graybox.box(holder, Vector3(4.4, 0.15, 2.4), at + Vector3(0.0, 2.4, 1.0), Color(0.3, 0.14, 0.1)).name = "BusStopRoof"
	Graybox.box(holder, Vector3(3.0, 0.5, 0.8), at + Vector3(0.0, 0.25, 1.5), WOOD).name = "BusStopBench"
	Graybox.label(holder, "КАРААГАШ", at + Vector3(2.6, 1.5, 0.0), 28).rotation.y = PI


static func _wreck(holder: Node3D) -> void:
	var at: Vector3 = Vector3(WRECK_X, 0.0, 820.0 - N2Rules.ROAD_HALF_WIDTH - 6.0)
	var body: StaticBody3D = Graybox.box(holder, Vector3(4.2, 0.9, 1.8), at + Vector3(0.0, 0.7, 0.0), RUST)
	body.name = "Wreck"
	body.rotation.y = 0.4
	var cabin: MeshInstance3D = Graybox.visual(holder, Vector3(2.0, 0.8, 1.6), at + Vector3(-0.2, 1.5, 0.0), Color(0.1, 0.09, 0.09))
	cabin.rotation.y = 0.4
	cabin.name = "WreckCabin"


## A wooden cross with a wreath on the verge: somebody died here.
static func _cross(holder: Node3D) -> void:
	var at: Vector3 = Vector3(CROSS_X, 0.0, 820.0 + N2Rules.ROAD_HALF_WIDTH + 2.5)
	Graybox.box(holder, Vector3(0.12, 1.6, 0.12), at + Vector3(0.0, 0.8, 0.0), WOOD).name = "CrossPost"
	Graybox.box(holder, Vector3(0.12, 0.12, 0.8), at + Vector3(0.0, 1.25, 0.0), WOOD).name = "CrossArm"
	Graybox.visual(holder, Vector3(0.5, 0.05, 0.5), at + Vector3(0.0, 0.03, 0.0), Color(0.5, 0.1, 0.1)).name = "Wreath"
