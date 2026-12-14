class_name N4Rules
extends RefCounted
## The numbers and pure rules of chapter 4 "The Forest" (docs/story/NEW_STORY_SPEC.md section 4, NEW_MECHANICS M14-M17,
## docs/chapters/n4_mechanics.md). No nodes: the level, the station and the story read everything from here.

const CHAPTER: int = 4

# ---- the map (level space: x east, z south, y up) ----------------------------------------------
const SPAWN: Vector3 = Vector3(0.0, 0.5, 0.0)
const TOWER: Vector3 = Vector3(0.0, 0.0, -260.0)
const CLEARING_RADIUS: float = 40.0
const FOREST_X: Vector2 = Vector2(-320.0, 320.0)
const FOREST_Z: Vector2 = Vector2(-620.0, 60.0)
## The cabin: x -6..6, z -266..-258, 3 m high; the 1 m door is in the south wall at x = 0.
const CABIN_MIN: Vector2 = Vector2(-6.0, -266.0)
const CABIN_MAX: Vector2 = Vector2(6.0, -258.0)
const CABIN_HEIGHT: float = 3.0
const DOOR_AT: Vector3 = Vector3(0.0, 0.0, -258.0)
const OUTHOUSE: Vector3 = Vector3(16.0, 0.0, -250.0)
const LOOKOUT_BASE: Vector3 = Vector3(10.0, 0.0, -268.0)
const LOOKOUT_HEIGHT: float = 25.0
## The three fuse panels, in node-name order A, B, C.
const PANELS: Array[Vector3] = [Vector3(150.0, 0.0, -380.0), Vector3(-170.0, 0.0, -230.0), Vector3(120.0, 0.0, -150.0)]
const PANEL_NAMES: Array[String] = ["PanelA", "PanelB", "PanelC"]
## Where Stepanych lies: beside panel A, his torch still on.
const BODY_OFFSET: Vector3 = Vector3(2.8, 0.0, 2.0)
const BODY_FIND_RANGE: float = 8.0
## The four floodlight poles stand at the corners of a square around the tower; the light pool (LitArea) is 72 x 72.
const FLOOD_OFFSET: float = 16.0
const POOL_SIZE: float = 72.0
const ZONE_RADIUS: float = 26.0
const EDGE_RING: float = 31.0

# ---- the beat machine -----------------------------------------------------------------------------
const NEAR_TOWER: float = 30.0
## CCTV, seconds after the first player is inside: motor whirr, silhouette on the monitor, the door opens.
const CCTV_WHIRR: float = 12.0
const CCTV_SILHOUETTE: float = 16.0
const CCTV_DOOR: float = 19.0
const CCTV_GREETING: float = 19.5
const WORKER_SCARED: float = 22.0
const WORKER_TEA: float = 26.0
const WORKER_RADIO: float = 31.0
## Stepanych tries the radio himself if nobody has after this long.
const RADIO_NUDGE_SECONDS: float = 60.0
const POWER_CUT_DELAY: float = 20.0
const WORKER_WALK_SPEED: float = 1.8
const WAIT_SECONDS: float = 50.0
const WAIT_FAR_DISTANCE: float = 40.0
const COFFEE_STAMINA: float = 30.0
## The sync hints: seconds without a throw after the panels open.
const SYNC_HINT_SECONDS: Array[float] = [180.0, 360.0, 600.0]
const ZOOM_HINT_SECONDS: float = 120.0
const PROGRESS_RADIUS_RETURN: float = 20.0

# ---- the forest ---------------------------------------------------------------------------------
const TREE_CELL: float = 11.0
const TREE_JITTER: float = 4.0
const TREE_SEED: int = 4_006
const TRAIL_WIDTH: float = 3.0
const SPOKE_WIDTH: float = 8.0
const FALLEN_TRUNKS: int = 6
const THICKETS: int = 8
const HIGH_SEATS: Array[Vector3] = [Vector3(70.0, 0.0, -330.0), Vector3(-90.0, 0.0, -170.0), Vector3(40.0, 0.0, -140.0)]
const PATROL_RING: Vector2 = Vector2(60.0, 150.0)
const PANEL_PATROL_RADIUS: float = 20.0
const BACKSTAGE_CORNERS: Array[Vector2] = [Vector2(-280.0, -560.0), Vector2(280.0, -560.0), Vector2(-280.0, 20.0), Vector2(280.0, 20.0)]

# ---- the solo walk plan -------------------------------------------------------------------------
const WALK_SPEED: float = 3.74
const SPRINT_SPEED: float = 5.2
const DIAL_SECONDS: float = 4.0


## The trail's x at a given z: a gentle S that starts and ends on x = 0 (the trail head and the clearing).
static func trail_x(z: float) -> float:
	return -6.0 * sin(PI * z / 130.0)


## The trail as a polyline from the head to the clearing edge.
static func trail_points(step: float = 10.0) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var z: float = 0.0
	while z >= TOWER.z + CLEARING_RADIUS - 0.01:
		points.append(Vector2(trail_x(z), z))
		z -= step
	points.append(Vector2(0.0, TOWER.z + CLEARING_RADIUS))
	return points


## True when the point is on the forest floor and not on a path, a clearing or a building (a tree may stand there).
static func is_tree_spot(p: Vector2) -> bool:
	if p.x < FOREST_X.x or p.x > FOREST_X.y or p.y < FOREST_Z.x or p.y > FOREST_Z.y:
		return false
	var tower2: Vector2 = Vector2(TOWER.x, TOWER.z)
	if p.distance_to(tower2) < CLEARING_RADIUS + 2.0 or p.distance_to(Vector2(0.0, 0.0)) < 7.0:
		return false
	if p.y < 0.0 and p.y > TOWER.z + CLEARING_RADIUS and absf(p.x - trail_x(p.y)) < TRAIL_WIDTH + 2.0:
		return false
	for panel: Vector3 in PANELS:
		var at: Vector2 = Vector2(panel.x, panel.z)
		if p.distance_to(at) < 9.0 or _segment_distance(p, tower2, at) < SPOKE_WIDTH / 2.0 + 1.0:
			return false
	for seat: Vector3 in HIGH_SEATS:
		if p.distance_to(Vector2(seat.x, seat.z)) < 7.0:
			return false
	return true


## Deterministic tree positions: a jittered grid, about one trunk per 120 square metres.
static func tree_positions(seed_value: int = TREE_SEED) -> PackedVector2Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value
	var trees: PackedVector2Array = PackedVector2Array()
	var x: float = FOREST_X.x + TREE_CELL / 2.0
	while x < FOREST_X.y:
		var z: float = FOREST_Z.x + TREE_CELL / 2.0
		while z < FOREST_Z.y:
			var spot: Vector2 = Vector2(x + random.randf_range(-TREE_JITTER, TREE_JITTER), z + random.randf_range(-TREE_JITTER, TREE_JITTER))
			if is_tree_spot(spot):
				trees.append(spot)
			z += TREE_CELL
		x += TREE_CELL
	return trees


## `count` points in a ring around the tower where nothing else stands (hiding places, patrol points).
static func ring_points(count: int, seed_value: int, min_radius: float, max_radius: float) -> PackedVector2Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value
	var found: PackedVector2Array = PackedVector2Array()
	var guard: int = 0
	while found.size() < count and guard < 4000:
		guard += 1
		var angle: float = random.randf_range(0.0, TAU)
		var radius: float = random.randf_range(min_radius, max_radius)
		var spot: Vector2 = Vector2(TOWER.x + cos(angle) * radius, TOWER.z + sin(angle) * radius)
		if is_tree_spot(spot) and not _too_close(found, spot, 18.0):
			found.append(spot)
	return found


## Patrol goals of the cow: a ring around the tower plus a small ring around every panel.
static func patrol_points() -> PackedVector2Array:
	var points: PackedVector2Array = ring_points(14, 4_101, PATROL_RING.x, PATROL_RING.y)
	for panel: Vector3 in PANELS:
		for index: int in 3:
			var angle: float = TAU * float(index) / 3.0 + 0.4
			points.append(Vector2(panel.x + cos(angle) * PANEL_PATROL_RADIUS, panel.z + sin(angle) * PANEL_PATROL_RADIUS))
	return points


## Distance from `p` to the segment a-b.
static func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var along: Vector2 = b - a
	var t: float = clampf((p - a).dot(along) / along.length_squared(), 0.0, 1.0)
	return p.distance_to(a + along * t)


static func _too_close(points: PackedVector2Array, spot: Vector2, gap: float) -> bool:
	for other: Vector2 in points:
		if other.distance_to(spot) < gap:
			return true
	return false


# ---- the beats ---------------------------------------------------------------------------------

## The three panels' straight distance from the tower, in A, B, C order.
static func panel_distances() -> Array[float]:
	var found: Array[float] = []
	for panel: Vector3 in PANELS:
		found.append(Vector2(panel.x, panel.z).distance_to(Vector2(TOWER.x, TOWER.z)))
	return found


## The solo plan of M15.4: visit the panels in `order` (indices into PANELS) starting at the first, setting each relay so
## that all of them run out at one host tick. `detour` stretches every walk (a forest is never a straight line).
## Returns {"feasible", "relays" (seconds to set at each visit, in visit order), "total" (seconds until the last relay is
## set), "first" (the length of the first relay)}. The first relay must be the longest; it is feasible when the whole walk
## fits in TimeRelay.MAX_SECONDS and every later relay is at least TimeRelay.MIN_SECONDS.
static func solo_plan(order: Array[int], speed: float, detour: float = 1.0) -> Dictionary:
	var elapsed: float = DIAL_SECONDS
	var relays: Array[float] = []
	var finish: float = 0.0
	for visit: int in order.size():
		if visit > 0:
			var from: Vector3 = PANELS[order[visit - 1]]
			var to: Vector3 = PANELS[order[visit]]
			elapsed += Vector2(from.x, from.z).distance_to(Vector2(to.x, to.z)) * detour / speed + DIAL_SECONDS
	# The first relay is set at time DIAL_SECONDS and must outlast the whole walk plus a safety margin.
	var first: float = snappedf(ceilf(elapsed + 10.0), TimeRelay.STEP_SECONDS)
	finish = DIAL_SECONDS + first
	var clock: float = DIAL_SECONDS
	relays.append(first)
	for visit: int in range(1, order.size()):
		var from2: Vector3 = PANELS[order[visit - 1]]
		var to2: Vector3 = PANELS[order[visit]]
		clock += Vector2(from2.x, from2.z).distance_to(Vector2(to2.x, to2.z)) * detour / speed + DIAL_SECONDS
		relays.append(finish - clock)
	var feasible: bool = first <= TimeRelay.MAX_SECONDS
	for value: float in relays:
		feasible = feasible and value >= TimeRelay.MIN_SECONDS
	return {"feasible": feasible, "relays": relays, "total": elapsed, "first": first}


## The visiting order with the shortest walk (indices into PANELS): A, C, B (or the same reversed).
static func best_order() -> Array[int]:
	var best: Array[int] = [0, 1, 2]
	var best_length: float = INF
	for first: int in 3:
		for second: int in 3:
			for third: int in 3:
				if first == second or second == third or first == third:
					continue
				var length: float = _leg(first, second) + _leg(second, third)
				if length < best_length - 0.001:
					best_length = length
					best = [first, second, third]
	return best


static func _leg(from: int, to: int) -> float:
	return Vector2(PANELS[from].x, PANELS[from].z).distance_to(Vector2(PANELS[to].x, PANELS[to].z))


## The dial only has whole 5 s steps: a remaining time is set to the nearest step.
static func relay_step(seconds: float) -> float:
	return clampf(snappedf(seconds, TimeRelay.STEP_SECONDS), TimeRelay.MIN_SECONDS, TimeRelay.MAX_SECONDS)


## Pure: how many pistol flares the locker holds for the team (ResourcePlanner).
static func locker_flares(players: int) -> int:
	return ResourcePlanner.flares(CHAPTER, players)


## The ring the cow walks while the light holds her: radius 31 m +- 3 (M17.4).
static func edge_radius(random_value: float) -> float:
	return EDGE_RING + clampf(random_value, -1.0, 1.0) * 3.0


## True when a point is inside the cabin's footprint (the cow may not be there; the story checks players with it).
static func in_cabin(p: Vector3) -> bool:
	return p.x > CABIN_MIN.x and p.x < CABIN_MAX.x and p.z > CABIN_MIN.y and p.z < CABIN_MAX.y


## Which tower-light sizes the 4 floodlight poles stand at: the corners T + (+-16, +-16).
static func flood_positions() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			spots.append(TOWER + Vector3(sx * FLOOD_OFFSET, 0.0, sz * FLOOD_OFFSET))
	return spots
