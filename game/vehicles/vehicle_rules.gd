class_name VehicleRules
extends RefCounted
## The pure rules of vehicles, fuel and seat actions (docs/story/NEW_MECHANICS.md M9, M10, M13). No nodes: tests read these.

# ---- M9: bike caps per surface -------------------------------------------------------------------
const BIKE_CAPS: Dictionary[StringName, float] = {&"ruts": 9.0, &"corn": 3.5, &"grass": 8.0, &"dirt": 12.0}
## Where a friend leads the way the players' bikes are this much faster than theirs, so nobody is left behind.
const FRIEND_LEAD: float = 1.08
## A rider held back by the story (`Vehicle.hold_back`) can always turn round: this fast with the handlebar over (m/s).
const HELD_TURN_SPEED: float = 1.4
## Steering strength on a surface (the corn is thick).
const BIKE_STEER: Dictionary[StringName, float] = {&"corn": 0.6}
## Corn rustle: heard this far, no more often than this, only above this speed.
const CORN_NOISE_RADIUS: float = 10.0
const CORN_NOISE_MIN_SPEED: float = 2.0

# ---- a bike on a slope ----------------------------------------------------------------------------
## What pulls a bike back down a slope (m/s², real gravity: `Vehicle.GRAVITY` is a stronger arcade fall).
const SLOPE_GRAVITY: float = 9.8
## The rider's legs: the steepest climb is still ridden at this pace or more (m/s), and how much a climb costs: a rise of
## 10 % keeps about 60 % of the flat pace, 20 % about 35 % (a rider who works hard, not a wall).
const CLIMB_FLOOR: float = 1.8
const CLIMB_POWER: float = 3.8
## Rolling down a slope the bike may go this much faster than on the flat (at a fall of FAST_DOWN or more).
const DOWNHILL_TOP: float = 1.35
const FAST_DOWN: float = 0.12
## Speed above what the slope allows fades this fast when the rider can only coast (m/s²), less than a brake.
const COAST_FADE: float = 1.5
## Not pedalling, a bike begins to roll by itself on a slope of this sine and does so fully from the second on; there it
## loses only so much (m/s per second) against the slope's pull.
const COASTS_FROM: float = 0.015
const COASTS_AT: float = 0.045
const COAST_DRAG: float = 0.2

# ---- M13: fuel -----------------------------------------------------------------------------------
const BURN_ROAD_PER_KM: float = 0.18
const BURN_OFFROAD_PER_KM: float = 0.25
const BURN_IDLE_PER_HOUR: float = 0.8
const IDLE_SPEED: float = 1.0
const SPUTTER_SECONDS: float = 2.0
const ROAD_SURFACES: Array[StringName] = [&"road", &"asphalt", &"concrete"]
## Pouring speed of a can into a tank.
const POUR_LITRES_PER_SECOND: float = 2.0
const POUR_MIN_SECONDS: float = 1.5
const RESERVE_LITRES: float = 5.0

# ---- M10: seat actions ---------------------------------------------------------------------------
## Holding E shorter than this is a tap (get off); longer is the seat's action.
const TAP_MAX: float = 0.3
const CRANK_HOLD: float = 1.5
const CRANK_SECONDS: float = 1.2
const COUGH_ATTEMPTS: int = 2
const GLOVEBOX_HOLD: float = 0.6
const SEARCH_HOLD: float = 2.0
const GLOVEBOX_MAX_SPEED: float = 2.0
const CRANK_NOISE: float = 20.0
const HEADLIGHT_RANGE: float = 35.0
const HEADLIGHT_CONE_DEG: float = 40.0

enum SeatAction { NONE, CRANK, GLOVEBOX, SEARCH }


static func is_road(surface: StringName) -> bool:
	return ROAD_SURFACES.has(surface)


## Litres burnt in `delta` seconds by a running engine at `speed` on `surface`.
static func burn(surface: StringName, speed: float, delta: float) -> float:
	if absf(speed) < IDLE_SPEED:
		return BURN_IDLE_PER_HOUR / 3600.0 * delta
	var per_km: float = BURN_ROAD_PER_KM if is_road(surface) else BURN_OFFROAD_PER_KM
	return per_km / 1000.0 * absf(speed) * delta


## The bike's top speed on a surface (a faster top speed than the cap is cut down, a slower one is kept).
static func bike_cap(surface: StringName, top: float) -> float:
	return minf(top, BIKE_CAPS.get(surface, top))


## The top speed of a rider the story holds back: only the part of the ride along `way` counts, so riding sideways or back
## stays free. `heading` is where the bike rolls to; both are flat and of length 1.
static func held_top(limit: float, heading: Vector3, way: Vector3, steer: float) -> float:
	var along: float = heading.dot(way)
	if along <= 0.05:
		return INF
	return maxf(limit / along, HELD_TURN_SPEED * absf(steer))


static func bike_steer_factor(surface: StringName) -> float:
	return BIKE_STEER.get(surface, 1.0)


## Between two clicks of one switch at least so long.
const SWITCH_MSEC: int = int(Flashlight.CLICK_EVERY * 1000.0)


## Host: whether a request for a light is taken: not the state it is in already, and no quicker than a thumb clicks.
static func takes_switch(wanted: bool, is_on: bool, since_msec: int) -> bool:
	return wanted != is_on and since_msec >= SWITCH_MSEC


## Which action holding E gives in a seat.
static func seat_action(seat: int, engine_off: bool, ignition_required: bool, speed: float) -> SeatAction:
	if seat == 0:
		if ignition_required and engine_off:
			return SeatAction.CRANK
		return SeatAction.GLOVEBOX if absf(speed) < GLOVEBOX_MAX_SPEED else SeatAction.NONE
	if seat == 1:
		return SeatAction.GLOVEBOX
	return SeatAction.SEARCH


static func hold_seconds(action: SeatAction) -> float:
	match action:
		SeatAction.CRANK:
			return CRANK_HOLD
		SeatAction.GLOVEBOX:
			return GLOVEBOX_HOLD
		SeatAction.SEARCH:
			return SEARCH_HOLD
	return 0.0


## The seat a rider moves to when cycling: the next free one after `from`, or -1. The driver's seat (0) is left only
## when `may_leave_driver` and is never taken by cycling from another seat unless it is empty and `may_take_driver`.
static func next_seat(occupants: Array[int], from: int, may_leave_driver: bool) -> int:
	if from == 0 and not may_leave_driver:
		return -1
	var count: int = occupants.size()
	for step: int in range(1, count):
		var seat: int = (from + step) % count
		if occupants[seat] == 0:
			return seat
	return -1


## A seat list from the network is believed only if it has one entry per seat, no negative ids and nobody twice.
static func valid_occupants(next: Array[int], seat_count: int) -> bool:
	if next.size() != seat_count:
		return false
	var seen: Array[int] = []
	for peer: int in next:
		if peer < 0 or (peer != 0 and seen.has(peer)):
			return false
		seen.append(peer)
	return true


## Seconds a pour takes: litres / 2 per second, at least 1.5 s.
static func pour_seconds(litres: float) -> float:
	return maxf(litres / POUR_LITRES_PER_SECOND, POUR_MIN_SECONDS)


## A crank outcome: &"run", &"cough" (first start after a repair) or &"fail" (no fuel or `can_start` says no).
static func crank_result(has_fuel: bool, can_start_ok: bool, coughs_left: int) -> StringName:
	if not has_fuel or not can_start_ok:
		return &"fail"
	return &"cough" if coughs_left > 0 else &"run"


## The top speed of a bike on a slope. `rise` is the sine of the slope along the way it rolls (+ uphill). Uphill the
## legs give out as a rider's do (power over the weight's pull), never below CLIMB_FLOOR; downhill it rolls faster.
static func bike_slope_top(top: float, rise: float) -> float:
	if rise <= 0.0:
		return top * lerpf(1.0, DOWNHILL_TOP, clampf(-rise / FAST_DOWN, 0.0, 1.0))
	return clampf(CLIMB_POWER / (SLOPE_GRAVITY * rise), minf(CLIMB_FLOOR, top), top)


## What slows a bike whose rider does not pedal: the usual on level ground and uphill, hardly anything going down, so that
## a hill is rolled down with the feet still. The slope's top speed (`bike_slope_top`) holds as when pedalling.
static func coast_drag(usual: float, rise: float) -> float:
	return lerpf(usual, minf(COAST_DRAG, usual), smoothstep(COASTS_FROM, COASTS_AT, -rise))


## One tick of the slope on a moving bike: gravity along it (it carries speed up a short ramp and adds some going down),
## then any speed above what the slope allows fades as a coasting bike's does.
static func bike_on_slope(speed: float, rise: float, top: float, delta: float) -> float:
	if absf(speed) < 0.3:
		return speed
	var direction: float = signf(speed)
	var along: float = maxf(absf(speed) - SLOPE_GRAVITY * rise * delta, 0.0)
	var cap: float = bike_slope_top(top, rise)
	if along > cap:
		along = maxf(cap, along - COAST_FADE * delta)
	return along * direction
