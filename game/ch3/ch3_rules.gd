class_name Ch3Rules
extends RefCounted
## The numbers and decisions of chapter 3 that need no nodes (docs/chapters/ch3_mechanics.md).

enum Stage { ROAD, ENCOUNTER, CHASE, CANAL, FIELD, FINALE }
enum Fence { CLOSED, CUT, LATCHED }

const FLOOR_SPEED: float = 5.5
## 1.5 m gore reach + 2.3 m for a vehicle's body (Zorka).
const CATCH_REACH: float = 3.8
const BIKE_ROAD_SPEED: float = 6.5
const BIKE_HARD_SPEED: float = 8.0
const BIKE_SOFT_SPEED: float = 4.0
const POTHOLE_FACTOR: float = 0.55
const POST_FACTOR: float = 0.35
const HAZARD_COOLDOWN: float = 1.5

const PUSH_ALONE_SECONDS: float = 6.0
const PUSH_TOGETHER_SECONDS: float = 3.0
const SLAM_EVERY: float = 6.5
const SLAM_PENALTY: float = 0.3
const BREACH_SLAM: int = 5
const HORN_COOLDOWN: float = 45.0
const HORN_RADIUS: float = 60.0
const CUT_SECONDS: float = 3.0
const RECOVERY_SECONDS: float = 30.0
const CONCEAL_CLOSE: float = 2.5


## The chase data (docs/chapters/ch3_mechanics.md 3.2).
static func make_rubber() -> ChaseRubber:
	var rubber: ChaseRubber = ChaseRubber.new()
	rubber.desired_gap = 12.0
	rubber.gain = 0.5
	rubber.max_boost = 3.0
	rubber.max_ease = 4.0
	rubber.min_speed = 2.0
	rubber.top_speed = 18.0
	return rubber


## Zorka's speed while she chases a rider: the rubber band, never below the floor.
static func pursuit_speed(rubber: ChaseRubber, rider_speed: float, gap: float) -> float:
	return maxf(rubber.speed_for(rider_speed, gap), FLOOR_SPEED)


## The gap one tick later.
static func step_gap(rubber: ChaseRubber, gap: float, rider_speed: float, delta: float) -> float:
	return gap + (rider_speed - pursuit_speed(rubber, rider_speed, gap)) * delta


## The wire cutters' toolbox (0 or 1) for a seed.
static func toolbox_spot(seed_value: int) -> int:
	return int(SeedService.code_for(&"ch3_toolbox", 1, seed_value)) % 2


## Seconds one barn leaf needs for this many pushers.
static func push_seconds(pushers: int) -> float:
	if pushers <= 0:
		return INF
	return PUSH_ALONE_SECONDS if pushers == 1 else PUSH_TOGETHER_SECONDS


static func push_rate(pushers: int) -> float:
	return 0.0 if pushers <= 0 else 1.0 / push_seconds(pushers)


## Progress left after a slam on an unlatched leaf.
static func after_slam(progress: float) -> float:
	return maxf(progress - SLAM_PENALTY, 0.0)


static func team_size(count: int) -> int:
	return clampi(count, 1, 4)


static func bike_count(team: int) -> int:
	return team_size(team)


## Flare rounds found in this chapter: 0/1/2/3 for 1/2/3/4 players (GDD 10.1).
static func found_flares(team: int) -> int:
	return ResourcePlanner.flares(3, team)


static func spare_batteries(team: int) -> int:
	return ResourcePlanner.batteries(3, team)


static func firecrackers(team: int) -> int:
	return ResourcePlanner.firecrackers(3, team)


## The cap on a bike's speed: road, soft ground, or hard pedalling.
static func bike_cap(on_hard_ground: bool, sprint_held: bool) -> float:
	if not on_hard_ground:
		return BIKE_SOFT_SPEED
	return BIKE_HARD_SPEED if sprint_held else BIKE_ROAD_SPEED


static func hazard_factor(kind: int) -> float:
	return POTHOLE_FACTOR if kind == 0 else POST_FACTOR


## True when the fence lets players through.
static func fence_is_open(state: Fence) -> bool:
	return state != Fence.CLOSED


static func horn_ready(cooldown_left: float) -> bool:
	return cooldown_left <= 0.0


## Whether the chapter may end: both leaves latched and the phone found.
static func can_complete(has_phone: bool, leaves_latched: int) -> bool:
	return has_phone and leaves_latched >= 2


## Crouched, inside tall plants and not right next to her: hidden from her eyes.
static func is_concealed(inside_plants: bool, crouched: bool, distance: float) -> bool:
	return inside_plants and crouched and distance > CONCEAL_CLOSE


## The canal lesson as waypoints: position, speed, seconds to stand there afterwards.
static func teaching_route() -> Array[Dictionary]:
	var edge: float = Ch3Layout.CANAL_SOUTH_Z + 10.0
	var floor_y: float = Ch3Layout.CANAL_FLOOR_Y
	var mid: float = (Ch3Layout.CANAL_SOUTH_Z + Ch3Layout.CANAL_NORTH_Z) / 2.0
	return [
		{"at": Vector3(Ch3Layout.RAMP_SOUTH_X, 0.0, edge), "speed": 1.8, "wait": 0.0},
		{"at": Vector3(Ch3Layout.RAMP_SOUTH_X, floor_y, mid), "speed": 1.8, "wait": 0.0},
		{"at": Vector3(Ch3Layout.BRIDGE_X - 8.0, floor_y, mid), "speed": 1.8, "wait": 6.0},
		{"at": Vector3(Ch3Layout.RAMP_NORTH_X, floor_y, mid), "speed": 1.8, "wait": 0.0},
		{"at": Vector3(Ch3Layout.RAMP_NORTH_X, 0.0, Ch3Layout.FIELD_NORTH_Z - 4.0), "speed": 1.8, "wait": 0.0},
	]
