class_name Ch1Rules
extends RefCounted
## The numbers and the pure rules of chapter 1 (docs/chapters/ch1_mechanics.md). No nodes here.

## Arman's road: the polyline he rides (x, y, z). Its length divided by his speed is the 3 minutes of GDD 8.
const ROAD_1: PackedVector3Array = [
	Vector3(0.0, 0.0, -9.0), Vector3(0.0, 0.0, -400.0), Vector3(30.0, 0.0, -700.0),
	Vector3(30.0, 0.0, -1000.0), Vector3(0.0, 0.0, -1300.0), Vector3(0.0, 0.0, -1440.0),
]
const ROAD_2_START: Vector3 = Vector3(6.0, 0.0, -1440.0)
const ROAD_2_LENGTH: float = 1200.0
const ARMAN_SPEED: float = 8.0
const ARMAN_FLOOR_SPEED: float = 3.0
## Bike speeds from game/vehicles/vehicle.gd (Vehicle.max_speed) and the pace the ride-out is sized for.
const BIKE_TOP_SPEED: float = 14.0
const RIDE_OUT_CRUISE: float = 10.0
## The leader slows when the player furthest behind is this far back, to the floor speed 60 m later.
const SLOW_FROM_LAG: float = 40.0
const SLOW_SPAN: float = 60.0

const CAMP: Vector3 = Vector3(0.0, 0.0, -1440.0)
const FIRE_PIT: Vector3 = Vector3(3.0, 0.0, -1440.0)
const BLANKET: Vector3 = Vector3(-4.0, 0.0, -1437.0)
const BACKPACK: Vector3 = Vector3(-5.6, 0.0, -1435.4)
const WELL: Vector3 = Vector3(14.0, 0.0, -1425.0)
const KURGAN: Vector3 = Vector3(-180.0, 0.0, -1360.0)
const KURGAN_HEIGHT: float = 9.0
const KURGAN_TOP_RADIUS: float = 7.0
const RIDGE_COW: Vector3 = Vector3(-300.0, 10.0, -1500.0)
const TREE_LINE_Z: float = -1468.0
const TREE_GAPS: Array[Vector2] = [Vector2(-12.0, -8.0), Vector2(20.0, 24.0)]
const FIND_SPOT: Vector3 = Vector3(-10.0, 0.0, -1486.0)
const END_ZONE_X: float = 1190.0
const HALFWAY_X: float = 600.0

## The six places a dry branch can lie; the seed picks 3 of them.
const BRANCH_SPOTS: Array[Vector3] = [
	Vector3(-24.0, 0.05, -1428.0), Vector3(-34.0, 0.05, -1450.0), Vector3(23.0, 0.05, -1420.0),
	Vector3(38.0, 0.05, -1432.0), Vector3(9.0, 0.05, -1458.0), Vector3(-8.0, 0.05, -1410.0),
]
const BRANCHES_NEEDED: int = 3

## Seconds. Beats of GDD 8 / SCRIPT 3, with the decisions of docs/chapters/ch1_mechanics.md.
const ARRIVE_LINE_DELAY: float = 15.0
const ARRIVE_LINE_DISTANCE: float = 30.0
const CALM_SECONDS: float = 20.0
const SEARCH_WAIT: float = 45.0
const SEARCH_LIMIT: float = 120.0
const CALL_FALLBACK: float = 420.0
const HIGHER_GROUND_HINT: float = 45.0
const RIDE_LIMIT: float = 330.0
const END_COUNTDOWN: float = 12.0
const SILHOUETTE_DELAY: float = 3.0
const SILHOUETTE_SECONDS: float = 4.0
const TORCH_AIM_DEGREES: float = 8.0
const BIKE_REPAIR_SECONDS: float = 6.0

## Ride lines: distance Arman has covered (m) -> line id. Line 003 needs Danil.
const RIDE_LINES: Array[Dictionary] = [
	{"at": 0.0, "after": 2.0, "id": "C1_ARM_001"}, {"at": 150.0, "id": "C1_ARM_002"},
	{"at": 420.0, "id": "C1_ARM_003"}, {"at": 780.0, "id": "C1_ARM_004"}, {"at": 1100.0, "id": "C1_ARM_005"},
]
## The beats of the watch, in seconds after Arman's goodbye (SCRIPT 1.3).
const WATCH_STEPS: Array = [
	[0.0, &"goodbye"], [10.0, &"meteor"], [12.0, &"gone"], [16.0, &"meteor"], [23.0, &"meteor"],
	[29.0, &"meteor"], [36.0, &"meteor"], [41.0, &"meteor"], [48.0, &"meteor"], [54.0, &"meteor"],
	[60.0, &"line_16"], [66.0, &"line_17"], [72.0, &"bell"],
]
const SKIP_TARGET: float = 60.0
## The skip-ahead only works once Arman is out of sight.
const SKIP_FROM: float = 12.0
const ARMAN_WALK_SPEED: float = 3.4
const CHARACTER_DANIL: int = 2
const CHARACTER_ALINA: int = 1


## The 3 branch spots (indexes into BRANCH_SPOTS) the seed puts branches on.
static func branch_spots(seed_value: int) -> Array[int]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 7919 + "c1_branches".hash()
	var pool: Array[int] = []
	for index: int in BRANCH_SPOTS.size():
		pool.append(index)
	var picked: Array[int] = []
	for i: int in BRANCHES_NEEDED:
		picked.append(pool.pop_at(random.randi_range(0, pool.size() - 1)))
	picked.sort()
	return picked


## Arman's whole first ride: the riverside bike path from the bridge, then the steppe road.
static func arman_route() -> PackedVector3Array:
	var route: PackedVector3Array = RiversideKit.ROUTE.duplicate()
	route.append_array(ROAD_1)
	return route


static func ride_1_length() -> float:
	return PathWalker.length(arman_route())


## Seconds Arman needs for the first road at full speed.
static func ride_1_seconds() -> float:
	return ride_1_length() / ARMAN_SPEED


static func ride_2_seconds_at(speed: float) -> float:
	return ROAD_2_LENGTH / speed


## Who answers the sneakers: Danil, else Alina, else anybody (the order of SCRIPT 1.4).
static func sneaker_speakers() -> Array[int]:
	return [CHARACTER_DANIL, CHARACTER_ALINA]


## Does a ride line play for this team? Line 003 is the joke about Danil.
static func ride_line_applies(id: String, characters: Array[int]) -> bool:
	return id != "C1_ARM_003" or characters.has(CHARACTER_DANIL)


## Arman's speed for the player furthest behind (`lag` metres).
static func arman_speed(lag: float) -> float:
	return PathWalker.follow_speed(lag, ARMAN_SPEED, ARMAN_FLOOR_SPEED, SLOW_FROM_LAG, SLOW_SPAN)


## True if a world point is on the kurgan's top, where one bar of signal flickers.
static func kurgan_top_has(point: Vector3) -> bool:
	var flat: Vector2 = Vector2(point.x - KURGAN.x, point.z - KURGAN.z)
	return flat.length() <= KURGAN_TOP_RADIUS and point.y >= KURGAN_HEIGHT - 2.5
