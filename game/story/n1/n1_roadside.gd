class_name N1Roadside
extends RefCounted
## What stands along the road of chapter 1 between the bridge and the petrol station (about 1.3 km, the stretch Arman leads the
## team along): poplars and bushes in clusters, km posts, power poles, guardrails in the bends, a field fence, a bus stop, a wreck,
## hay bales, a farm turn-off and the sign "АЗС 1 км". Every peer builds the same layout (fixed seed). Models of the riverside
## kit where there is one, raw boxes otherwise; nothing here moves or can be picked up.

const GUARDRAIL: PackedScene = preload("res://assets/riverside/models/env_guardrail_4m.glb")
const CHAINLINK: PackedScene = preload("res://assets/riverside/models/env_fence_chainlink_2_5m.glb")
const SEED: int = 20061214
## The first and last metres of the road that are left alone (the bridge end and the barrier with the corn).
const FROM_ALONG: float = 30.0
const TREE_STEP: float = 28.0
const POLE_STEP: float = 60.0
const KM_STEP: float = 100.0
const ROAD_HALF: float = N1Rules.ROAD_WIDTH / 2.0
const POLE_COLOUR: Color = RoadDressing.POLE_COLOUR
const RUST: Color = Color(0.32, 0.17, 0.1)
const HAY: Color = Color(0.5, 0.42, 0.2)
## Distances along the road of the set pieces.
const FENCE_ALONG: Vector2 = Vector2(140.0, 330.0)
const FARM_TURN_ALONG: float = 260.0
const BUS_STOP_ALONG: float = 330.0
const WRECK_ALONG: float = 520.0
const HAY_ALONG: float = 600.0
const BEND_ALONG: Vector2 = Vector2(380.0, 470.0)
const SIGN_ALONG: float = 640.0


static func build(level: Node3D) -> void:
	var holder: Node3D = Node3D.new()
	holder.name = "Roadside"
	level.add_child(holder)
	var points: PackedVector3Array = N1Rules.ROAD
	var length: float = PathWalker.length(points)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var clear: Callable = _is_kept_clear
	RoadDressing.trees(holder, points, FROM_ALONG + 20.0, length - 40.0, rng, ROAD_HALF, clear, TREE_STEP)
	RoadDressing.poles(holder, points, 40.0, length - 30.0, ROAD_HALF, clear, POLE_STEP)
	RoadDressing.km_posts(holder, points, KM_STEP, length - 20.0, ROAD_HALF, clear, KM_STEP)
	_guardrails(holder, points)
	_fence(holder, points)
	_farm_turn(holder, points)
	_bus_stop(holder, points)
	_wreck(holder, points)
	_hay(holder, points, rng)
	_sign(holder, points)


## True where the station's yard, the elm or the corn edge are (nothing grows there).
static func _is_kept_clear(at: Vector3) -> bool:
	if absf(at.z - N1Rules.FORECOURT_CENTRE.z) < 45.0 and at.x > 20.0 and at.x < 160.0:
		return true
	return at.z < N1Rules.BARRIER.z + 25.0 and at.x > 20.0


static func _guardrails(holder: Node3D, points: PackedVector3Array) -> void:
	var along: float = BEND_ALONG.x
	while along < BEND_ALONG.y:
		for side: float in [-1.0, 1.0]:
			var heading: Vector3 = PathWalker.heading_at(points, along + 2.0)
			var yaw: float = atan2(heading.x, heading.z) + PI / 2.0
			RoadDressing.place(holder, GUARDRAIL, RoadDressing.side_point(points, along + 2.0, side * (ROAD_HALF + 0.9)), yaw)
		along += 4.0


## A chain-link fence along the left of the road: the edge of a field.
static func _fence(holder: Node3D, points: PackedVector3Array) -> void:
	var along: float = FENCE_ALONG.x
	while along < FENCE_ALONG.y:
		var heading: Vector3 = PathWalker.heading_at(points, along + 1.25)
		RoadDressing.place(holder, CHAINLINK, RoadDressing.side_point(points, along + 1.25, -(ROAD_HALF + 14.0)), atan2(heading.x, heading.z) + PI / 2.0)
		along += 2.5


## A dirt track going off to the right, with a gate: the farm the old men speak of.
static func _farm_turn(holder: Node3D, points: PackedVector3Array) -> void:
	var from: Vector3 = RoadDressing.side_point(points, FARM_TURN_ALONG, ROAD_HALF)
	var to: Vector3 = from + Vector3(1.0, 0.0, 0.0) * 70.0
	var track: MeshInstance3D = Graybox.strip(holder, Vector2(from.x, from.z), Vector2(to.x, to.z), 4.0, Color(0.25, 0.2, 0.12))
	track.name = "FarmTrack"
	var post_a: StaticBody3D = Graybox.box(holder, Vector3(0.3, 2.0, 0.3), to + Vector3(0.0, 1.0, -2.6), POLE_COLOUR)
	post_a.name = "GatePostA"
	var post_b: StaticBody3D = Graybox.box(holder, Vector3(0.3, 2.0, 0.3), to + Vector3(0.0, 1.0, 2.6), POLE_COLOUR)
	post_b.name = "GatePostB"
	Graybox.visual(holder, Vector3(0.1, 0.9, 2.4), to + Vector3(-0.4, 1.1, -1.3), RUST).name = "GateLeaf"
	Graybox.label(holder, "ЧАСТНОЕ", to + Vector3(0.0, 2.4, 0.0), 30).rotation.y = -PI / 2.0


static func _bus_stop(holder: Node3D, points: PackedVector3Array) -> void:
	var at: Vector3 = RoadDressing.side_point(points, BUS_STOP_ALONG, ROAD_HALF + 3.5)
	var wall: StaticBody3D = Graybox.box(holder, Vector3(0.15, 2.3, 4.0), at + Vector3(2.0, 1.15, 0.0), Color(0.25, 0.3, 0.3))
	wall.name = "BusStopWall"
	Graybox.box(holder, Vector3(2.4, 0.15, 4.4), at + Vector3(1.0, 2.4, 0.0), Color(0.3, 0.14, 0.1)).name = "BusStopRoof"
	Graybox.box(holder, Vector3(0.8, 0.5, 3.0), at + Vector3(1.5, 0.25, 0.0), POLE_COLOUR).name = "BusStopBench"
	Graybox.label(holder, "ПАВЛОВКА", at + Vector3(0.0, 1.5, 2.6), 28).rotation.y = -PI / 2.0


## A burnt-out car on the verge, nobody's.
static func _wreck(holder: Node3D, points: PackedVector3Array) -> void:
	var at: Vector3 = RoadDressing.side_point(points, WRECK_ALONG, -(ROAD_HALF + 6.0))
	var body: StaticBody3D = Graybox.box(holder, Vector3(1.8, 0.9, 4.2), at + Vector3(0.0, 0.7, 0.0), RUST)
	body.name = "Wreck"
	body.rotation.y = 0.5
	var cabin: MeshInstance3D = Graybox.visual(holder, Vector3(1.6, 0.8, 2.0), at + Vector3(0.0, 1.5, -0.2), Color(0.1, 0.09, 0.09))
	cabin.rotation.y = 0.5
	cabin.name = "WreckCabin"


static func _hay(holder: Node3D, points: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	for index: int in 9:
		var at: Vector3 = RoadDressing.side_point(points, HAY_ALONG + rng.randf_range(0.0, 60.0), rng.randf_range(16.0, 28.0))
		var bale: StaticBody3D = Graybox.box(holder, Vector3(1.6, 1.4, 1.6), at + Vector3(0.0, 0.7, 0.0), HAY)
		bale.rotation.y = rng.randf() * TAU
		bale.name = "Bale%d" % index


## "Petrol station 1 km": the bait of Arman's line 004, on the right, facing the riders.
static func _sign(holder: Node3D, points: PackedVector3Array) -> void:
	var at: Vector3 = RoadDressing.side_point(points, SIGN_ALONG, ROAD_HALF + 3.0)
	Graybox.box(holder, Vector3(0.2, 3.2, 0.2), at + Vector3(0.0, 1.6, 0.0), POLE_COLOUR).name = "SignPost"
	var board: StaticBody3D = Graybox.box(holder, Vector3(0.1, 1.2, 3.0), at + Vector3(0.0, 3.3, 0.0), Color(0.1, 0.28, 0.16))
	board.name = "SignBoard"
	Graybox.label(holder, "АЗС 300 м", at + Vector3(-0.1, 3.3, 0.0), 48).rotation.y = PI / 2.0
