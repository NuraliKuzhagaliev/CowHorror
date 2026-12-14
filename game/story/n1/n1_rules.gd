class_name N1Rules
extends RefCounted
## The numbers and the pure rules of chapter 1 "The Station" (docs/story/NEW_STORY_SPEC.md section 1, docs/chapters/n1_mechanics.md).
## No nodes here: positions in, decisions out. x east, z south (the road runs to -z), y up.

# ---- the map ------------------------------------------------------------------------------

## The steppe road R1 (8 m wide asphalt). The riverside bike path ends at its first point.
const ROAD: PackedVector3Array = [
	Vector3(0.0, 0.0, -9.0), Vector3(0.0, 0.0, -400.0), Vector3(30.0, 0.0, -700.0), Vector3(30.0, 0.0, -1330.0),
]
const ROAD_WIDTH: float = 8.0
const GROUND_MIN: Vector2 = Vector2(-400.0, -1700.0)
const GROUND_MAX: Vector2 = Vector2(600.0, 0.0)

const FORECOURT_CENTRE: Vector3 = Vector3(51.0, 0.0, -950.0)
const FORECOURT_SIZE: Vector2 = Vector2(30.0, 40.0)
const CANOPY_CENTRE: Vector3 = Vector3(46.0, 0.0, -950.0)
## Where Arman stops his bike and the team's bikes stand in a row (the rack).
const RIDE_END: Vector3 = Vector3(38.0, 0.0, -941.0)
const CHECKPOINT_SPAWN: Vector3 = Vector3(40.0, 0.5, -945.0)
const RACK_START: Vector3 = Vector3(40.0, 0.1, -935.0)
const RACK_STEP: float = 1.5
const ARMAN_BIKE_SPOT: Vector3 = Vector3(41.0, 0.35, -941.0)

const SHOP_MIN: Vector2 = Vector2(54.0, -954.0)
const SHOP_MAX: Vector2 = Vector2(66.0, -946.0)
const SHOP_HEIGHT: float = 3.0
const SHOP_DOOR: Vector3 = Vector3(54.0, 0.0, -950.0)
const STOREROOM_X: float = 62.0
const MOSKVICH: Vector3 = Vector3(62.0, 0.0, -966.0)

const OUTHOUSE: Vector3 = Vector3(74.0, 0.0, -944.0)
const OUTHOUSE_SIZE: Vector3 = Vector3(1.3, 2.2, 1.3)
## Where Arman stands to enter, and where he runs to when he is scared.
const OUTHOUSE_FRONT: Vector3 = Vector3(71.5, 0.0, -944.0)
const SCARED_SPOT: Vector3 = Vector3(60.0, 0.0, -938.0)

const ELM: Vector3 = Vector3(96.0, 0.0, -982.0)
const MOUND_RADIUS: float = 8.0
## The abduction point behind the elm and the bushes, and the spot further on.
const ABDUCTION: Vector3 = Vector3(101.0, 0.0, -988.0)
const ABDUCTION_2: Vector3 = Vector3(125.0, 0.0, -995.0)
const BUSH_AREA_X: Vector2 = Vector2(100.0, 112.0)
const BUSH_AREA_Z: Vector2 = Vector2(-995.0, -985.0)
const BLOOD_TRAIL_END: Vector3 = Vector3(107.0, 0.0, -990.0)

## Where the cow first shows on the road, 180 m north of the forecourt.
const COW_START: Vector3 = Vector3(30.0, 0.0, -770.0)

const BARRIER: Vector3 = Vector3(30.0, 0.0, -1288.0)
const CULVERT_Z: Vector2 = Vector2(-1336.0, -1330.0)

## The ruts through the corn (3 m wide), with the three junctions.
const CORN_TRACK: PackedVector3Array = [
	Vector3(36.0, 0.0, -1290.0), Vector3(80.0, 0.0, -1300.0), Vector3(130.0, 0.0, -1350.0),
	Vector3(150.0, 0.0, -1410.0), Vector3(200.0, 0.0, -1440.0), Vector3(240.0, 0.0, -1490.0),
	Vector3(290.0, 0.0, -1510.0), Vector3(330.0, 0.0, -1560.0), Vector3(365.0, 0.0, -1590.0),
]
const DEAD_END_1: PackedVector3Array = [Vector3(150.0, 0.0, -1410.0), Vector3(134.0, 0.0, -1422.0)]
const DEAD_END_2: PackedVector3Array = [Vector3(240.0, 0.0, -1490.0), Vector3(258.0, 0.0, -1500.0)]
const LOOP_3: PackedVector3Array = [
	Vector3(330.0, 0.0, -1560.0), Vector3(352.0, 0.0, -1543.0), Vector3(376.0, 0.0, -1562.0), Vector3(365.0, 0.0, -1590.0),
]
const RUT_WIDTH: float = 3.0
const CORN_MIN: Vector2 = Vector2(34.0, -1620.0)
const CORN_MAX: Vector2 = Vector2(380.0, -1270.0)
const CORN_HEIGHT: float = 2.6
## The cow cannot go past this x; the first player over it ends the corn chase.
const EDGE_X: float = 372.0
const FARM_ZONE_CENTRE: Vector3 = Vector3(410.0, 0.0, -1600.0)
const FARM_ZONE_SIZE: Vector3 = Vector3(60.0, 4.0, 80.0)
const FARM_FENCE_X: float = 470.0
const WATER_TOWER: Vector3 = Vector3(520.0, 0.0, -1640.0)

# ---- seconds and distances ------------------------------------------------------------------

const RIDE_LIMIT: float = 330.0
const TOILET_SECONDS: float = 20.0
const SCARED_NUDGE: float = 45.0
const CHECK_FALLBACK: float = 120.0
const CHECK_LINE_DELAY: float = 4.0
const OCCUPIED_COOLDOWN: float = 8.0
const ARMAN_WALK_SPEED: float = 2.5
const ARMAN_RUN_SPEED: float = 3.4
## Abduction rule (NEW_MECHANICS M1.3).
const ABDUCTION_WAIT: float = 20.0
const ABDUCTION_WATCH_RADIUS: float = 15.0
const ABDUCTION_MOVE_ON: float = 90.0
const ABDUCTION_HARD_LIMIT: float = 150.0
const HOVER_LINE_EVERY: float = 15.0
const SCREAM_DRAG_SECONDS: float = 4.0
const FIND_HINT_AFTER: float = 60.0
const TAPE_AUTOPLAY: float = 8.0
const COW_DELAY: float = 3.0
const COW_STAND: float = 4.0
const COW_WALK: float = 6.0
const COW_WALK_SPEED: float = 1.8
const COW_TROT_SPEED: float = 4.0
const COW_TRIGGER_DISTANCE: float = 50.0
const COW_TRIGGER_SPEED: float = 2.0
const COW_WINDUP: float = 1.0
const COW_HINT_AFTER: float = 8.0
const COW_STUCK_HINT: float = 60.0
const COW_PACE_DISTANCE: float = 20.0
const COW_BELLOW_EVERY: float = 20.0
const EDGE_BACK_OFF: float = 10.0
const EDGE_HIDE_AFTER: float = 6.0
const END_COUNTDOWN: float = 12.0
const KILL_REACH_RIDER: float = 3.8
const KILL_REACH_FOOT: float = 1.5
const BIKE_REPAIR_SECONDS: float = 6.0
const KEEP_EVERY: float = 1.0
const BARRIER_HINT_DISTANCE: float = 70.0
## A rider slower than this in the chase has "stopped" (the keep-moving hint).
const STOPPED_SPEED: float = 1.0

## Ride lines: distance Arman has covered (m) -> line id. Line 003 needs Danil.
const RIDE_LINES: Array[Dictionary] = [
	{"at": 0.0, "after": 2.0, "id": "N1_ARM_001"}, {"at": 150.0, "id": "N1_ARM_002"},
	{"at": 420.0, "id": "N1_ARM_003"}, {"at": 780.0, "id": "N1_ARM_004"},
]
const CHARACTER_DANIL: int = 2

# ---- the pursuit tables (NEW_MECHANICS M8.3) --------------------------------------------------

enum Stretch { ROAD, CORN }
const RUBBER: Array[Dictionary] = [
	{"gap": 16.0, "gain": 0.5, "boost": 3.0, "ease": 4.0, "floor": 6.0, "top": 16.0},
	{"gap": 12.0, "gain": 0.5, "boost": 2.5, "ease": 4.0, "floor": 4.5, "top": 12.0},
]


## Arman's whole ride: the riverside bike path, then the road up to the petrol station.
static func arman_route() -> PackedVector3Array:
	var route: PackedVector3Array = RiversideKit.ROUTE.duplicate()
	route.append(ROAD[0])
	route.append(ROAD[1])
	route.append(ROAD[2])
	route.append(Vector3(ROAD[2].x, 0.0, RIDE_END.z))
	route.append(RIDE_END)
	return route


static func ride_length() -> float:
	return PathWalker.length(arman_route())


## Does a ride line play for this team? Line 003 is the joke about Danil.
static func ride_line_applies(id: String, characters: Array[int]) -> bool:
	return id != "N1_ARM_003" or characters.has(CHARACTER_DANIL)


## The rubber band of a stretch: the gap it holds, how it follows the rider, the floor and the top speed.
static func make_rubber(stretch: Stretch) -> ChaseRubber:
	var row: Dictionary = RUBBER[stretch]
	var made: ChaseRubber = ChaseRubber.new()
	made.desired_gap = float(row["gap"])
	made.gain = float(row["gain"])
	made.max_boost = float(row["boost"])
	made.max_ease = float(row["ease"])
	made.min_speed = float(row["floor"])
	made.top_speed = float(row["top"])
	return made


## The cow's speed behind a target moving at `target_speed`, `gap` metres ahead of her.
static func pursuit_speed(stretch: Stretch, target_speed: float, gap: float) -> float:
	return make_rubber(stretch).speed_for(target_speed, gap)


## True once the cow may start the real chase: close to somebody, or somebody is riding away.
static func chase_triggered(nearest_distance: float, fastest_rider: float) -> bool:
	return nearest_distance <= COW_TRIGGER_DISTANCE or fastest_rider > COW_TRIGGER_SPEED


## How far the cow reaches a target: further for a rider (the bike body is no shelter).
static func kill_reach(on_bike: bool) -> float:
	return KILL_REACH_RIDER if on_bike else KILL_REACH_FOOT


## True if the cow, `gap` metres from a target, gets the kill (line of sight is the caller's check).
static func catches(gap: float, on_bike: bool) -> bool:
	return gap <= kill_reach(on_bike)


static func edge_reached(x: float) -> bool:
	return x >= EDGE_X


static func in_corn(point: Vector3) -> bool:
	return point.x >= CORN_MIN.x and point.x <= CORN_MAX.x and point.z >= CORN_MIN.y and point.z <= CORN_MAX.y


## The stretch the pursuer uses for a target: the corn numbers once the target is inside the field.
static func stretch_at(point: Vector3) -> Stretch:
	return Stretch.CORN if in_corn(point) else Stretch.ROAD


## Distance on the ground plane from a point to a polyline (x and z only).
static func distance_to_path(point: Vector3, path: PackedVector3Array) -> float:
	var best: float = INF
	for index: int in range(1, path.size()):
		var a: Vector2 = Vector2(path[index - 1].x, path[index - 1].z)
		var b: Vector2 = Vector2(path[index].x, path[index].z)
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(point.x, point.z), a, b)
		best = minf(best, closest.distance_to(Vector2(point.x, point.z)))
	return best


## The ruts as one list of polylines.
static func rut_paths() -> Array[PackedVector3Array]:
	return [CORN_TRACK, DEAD_END_1, DEAD_END_2, LOOP_3]


static func on_ruts(point: Vector3) -> bool:
	for path: PackedVector3Array in rut_paths():
		if distance_to_path(point, path) <= RUT_WIDTH / 2.0:
			return true
	return false


## The surface under a vehicle at a point, for `Vehicle.surface_probe` (WP-C caps bikes by it: ruts 9, corn 3.5, grass 8).
static func surface_at(point: Vector3) -> StringName:
	if in_corn(point):
		return &"ruts" if on_ruts(point) else &"corn"
	if distance_to_path(point, ROAD) <= ROAD_WIDTH / 2.0 + 1.0:
		return &"road"
	return &"grass"


## The abduction rule. `spot_seconds` is how long Arman has been at the current spot, `total_seconds` since he
## first reached the tree, `nearest` the distance of the closest living player to the spot, `moved_on` whether
## he has already walked on to the second spot. Returns one of &"wait", &"hover", &"move_on", &"fire".
static func abduction_step(spot_seconds: float, total_seconds: float, nearest: float, moved_on: bool) -> StringName:
	if total_seconds >= ABDUCTION_HARD_LIMIT:
		return &"fire"
	if spot_seconds < ABDUCTION_WAIT:
		return &"wait"
	if nearest > ABDUCTION_WATCH_RADIUS:
		return &"fire"
	if not moved_on and total_seconds >= ABDUCTION_MOVE_ON:
		return &"move_on"
	return &"hover"


## Which spot Arman waits at after the move-on.
static func abduction_spot(moved_on: bool) -> Vector3:
	return ABDUCTION_2 if moved_on else ABDUCTION


## The cow's behaviour before the chase, by seconds since she appeared: &"stand", &"walk" or &"trot".
static func cow_approach(seconds: float) -> StringName:
	if seconds < COW_STAND:
		return &"stand"
	if seconds < COW_STAND + COW_WALK:
		return &"walk"
	return &"trot"


static func approach_speed(mode: StringName) -> float:
	match mode:
		&"walk":
			return COW_WALK_SPEED
		&"trot":
			return COW_TROT_SPEED
	return 0.0


## True if the point lies inside the shop's walls (players there cannot be caught: she cannot enter, GDD door rule).
static func in_shop(point: Vector3) -> bool:
	return point.x >= SHOP_MIN.x and point.x <= SHOP_MAX.x and point.z >= SHOP_MIN.y and point.z <= SHOP_MAX.y


## The n-th bike of the rack (x, y, z).
static func rack_spot(index: int) -> Vector3:
	return RACK_START + Vector3(0.0, 0.0, -RACK_STEP * float(index))


## The seeded gap in the dusk: how far into the night the sky is after `seconds` of play (0..1).
static func night_after(seconds: float, dusk_seconds: float) -> float:
	return clampf(seconds / dusk_seconds, 0.0, 1.0)
