class_name N2Rules
extends RefCounted
## The pure rules and numbers of chapter 2 "The Farm" (docs/story/NEW_STORY_SPEC.md section 2, NEW_MECHANICS.md M11, M13).
## No nodes: the tests read these directly. Metres, level space, x east, z south (the FarmLayout frame).

const CHAPTER: int = 2

# ---- places -------------------------------------------------------------------------------------
const SPAWN: Vector3 = Vector3(40.0, 0.5, -84.0)
## The gap in the north fence the team walks through (x range at z = FENCE_Z_NORTH).
const FENCE_GAP: Vector2 = Vector2(36.0, 42.0)
const SHED_SPAWN: Vector3 = Vector3(-40.0, 0.5, -24.0)
## The UAZ stands at the middle of the machinery shed, nose to the open east front.
const CAR_AT: Vector3 = Vector3(-46.0, 0.0, -30.0)
const CAR_YAW: float = -PI / 2.0
## Where Zorka is killed the farmer: north-west of the barn, 18 m east of the shed mouth.
const KILL_POINT: Vector3 = Vector3(-22.0, 0.0, -38.0)
## She enters through the north fence here.
const COW_ENTRY: Vector3 = Vector3(-20.0, 0.0, -61.0)
const WHEEL_SPOTS: Array[Vector3] = [Vector3(-10.0, 0.3, -12.0), Vector3(-24.0, 0.3, 26.0)]
const PETROL_SPOTS: Array[Vector3] = [Vector3(10.0, 0.9, -12.0), Vector3(34.0, 0.9, -48.0)]
const GATE_AT: Vector3 = Vector3(0.0, 0.0, 50.0)
## The stubble field, the fence across it, the irrigation ditch and the district road.
const FIELD_Z: Vector2 = Vector2(56.0, 800.0)
const FIELD_X: Vector2 = Vector2(-60.0, 300.0)
const FIELD_FENCE_Z: float = 300.0
const FIELD_FENCE_GAP_X: Vector2 = Vector2(34.0, 46.0)
const DITCH_Z: Vector2 = Vector2(515.0, 525.0)
const DITCH_CROSSING_X: Vector2 = Vector2(114.0, 126.0)
## Speed cap in the ditch crossing (Ch5Rules.CHASE["ditch_speed_cap"]).
const DITCH_CAP: float = 9.0
const ROAD_Z: float = 820.0
const ROAD_X: Vector2 = Vector2(-200.0, 2000.0)
const ROAD_HALF_WIDTH: float = 4.0
const JUNCTION_X: float = 200.0
const SIGN_AT: Vector3 = Vector3(1700.0, 0.0, 826.0)
const SIGN_ZONE_SIZE: Vector3 = Vector3(20.0, 6.0, 20.0)
const VILLAGE_X: Vector2 = Vector2(1850.0, 2000.0)
## The car passes this x on the road: cp2_4.
const ROAD_CHECKPOINT_X: float = 600.0

# ---- repair (M11) -------------------------------------------------------------------------------
enum Step { JACK_UP, PULL_BLOCK, WHEEL_ON, NUTS, JACK_DOWN, BATTERY, ROTOR, PETROL }

## The four parts the car needs; each is complete when its last step is done.
const PARTS: Array[StringName] = [&"wheel", &"battery", &"rotor", &"petrol"]
const WHEEL_STEPS: Array[Step] = [Step.JACK_UP, Step.PULL_BLOCK, Step.WHEEL_ON, Step.NUTS, Step.JACK_DOWN]
## Hold seconds of every step (a tap is 0).
const HOLD_SECONDS: Dictionary[Step, float] = {
	Step.JACK_UP: 3.0, Step.PULL_BLOCK: 0.0, Step.WHEEL_ON: 3.0, Step.NUTS: 6.0, Step.JACK_DOWN: 3.0,
	Step.BATTERY: 5.0, Step.ROTOR: 2.0, Step.PETROL: 3.0,
}
## Noise of a step in metres (jack creak 6, ratchet 8, clank 8, glug 4).
const STEP_NOISE: Dictionary[Step, float] = {
	Step.JACK_UP: 6.0, Step.PULL_BLOCK: 6.0, Step.WHEEL_ON: 6.0, Step.NUTS: 8.0, Step.JACK_DOWN: 6.0,
	Step.BATTERY: 8.0, Step.ROTOR: 0.0, Step.PETROL: 4.0,
}
## A second player holding the same step at the same time halves the nuts.
const ASSISTED_FACTOR: float = 0.5
## Litres in the small can and what the tank is given.
const PETROL_LITRES: float = 0.55
const FARMER_SENT_AFTER_PART: float = 15.0
## After this many installed parts cp2_2 is armed.
const PARTS_FOR_CP2: int = 2

# ---- the escape and the chase -------------------------------------------------------------------
const REVEAL_FALLBACK_SECONDS: float = 150.0
const FARMER_KILL_WALK_SPEED: float = 3.6
const COW_APPEAR_MAX_AFTER_RUNNING: float = 20.0
const COW_APPEAR_FARMER_RANGE: float = 12.0
const COW_CHARGE_SPEED: float = 8.5
const KILL_ACTION_SECONDS: float = 6.0
const KILL_STAND_SECONDS: float = 2.0
const CHASE_AFTER_KILL: float = 2.0
## A passenger must be at most this far from the car (and not seated) to count as "outside".
const GATE_MIN_SPEED: float = 5.0
## The pursuer's top speed on asphalt, the car's road speed, the gap that ends the chase.
const COW_ROAD_TOP: float = 15.0
const GIVE_UP_GAP: float = 60.0
## Petrol burn (M13.1): litres per km off-road and on the road, litres per hour idling.
const BURN_OFFROAD_PER_KM: float = 0.25
const BURN_ROAD_PER_KM: float = 0.18
const BURN_IDLE_PER_HOUR: float = 0.8


## 1 to 4: the team size every count of the chapter follows (the registry, or the players in the tree).
static func team_size(tree: SceneTree) -> int:
	return clampi(maxi(Net.registry.entries.size(), tree.get_nodes_in_group(&"players").size()), 1, 4)


## Which of two spots the seed picks.
static func pick_spot(seed_value: int, spots: Array[Vector3], salt: int) -> Vector3:
	return spots[absi(seed_value + salt * 7919) % spots.size()]


## The step that comes before `step` in its own chain (-1 for the first), the wheel steps being strictly ordered.
static func step_before(step: Step) -> int:
	var index: int = WHEEL_STEPS.find(step)
	return WHEEL_STEPS[index - 1] if index > 0 else -1


## Why a step may not be done now, as a message key; "" when it may. `done` maps Step -> bool, `hood_open` is the bonnet.
static func refusal(step: Step, done: Dictionary, hood_open: bool) -> String:
	if bool(done.get(step, false)):
		return "N2_MSG_ALREADY_DONE"
	var before: int = step_before(step)
	if before >= 0 and not bool(done.get(before, false)):
		return ["", "N2_MSG_NEED_JACK", "N2_MSG_NEED_BLOCK", "N2_MSG_NEED_WHEEL_FIRST", "N2_MSG_NEED_NUTS_FIRST"][WHEEL_STEPS.find(step)]
	if step in [Step.BATTERY, Step.ROTOR] and not hood_open:
		return "N2_MSG_HOOD_CLOSED"
	return ""


## True once every step of a part is done.
static func part_done(part: StringName, done: Dictionary) -> bool:
	match part:
		&"wheel":
			return bool(done.get(Step.JACK_DOWN, false))
		&"battery":
			return bool(done.get(Step.BATTERY, false))
		&"rotor":
			return bool(done.get(Step.ROTOR, false))
		&"petrol":
			return bool(done.get(Step.PETROL, false))
	return false


static func parts_installed(done: Dictionary) -> Array[StringName]:
	var found: Array[StringName] = []
	for part: StringName in PARTS:
		if part_done(part, done):
			found.append(part)
	return found


static func missing_parts(done: Dictionary) -> Array[StringName]:
	var found: Array[StringName] = []
	for part: StringName in PARTS:
		if not part_done(part, done):
			found.append(part)
	return found


## Seconds a hold takes: the nuts halve while a second player holds too.
static func hold_seconds(step: Step, holders: int) -> float:
	var base: float = HOLD_SECONDS[step]
	return base * ASSISTED_FACTOR if step == Step.NUTS and holders >= 2 else base


## The key of the first hint of a missing part, by the ladder rung (0 spoken, 1 notebook, 2 nudge).
static func hint_key(part: StringName, rung: int) -> String:
	return "N2_HINT_%s_%d" % [String(part).to_upper(), rung]


## Which rung the waiting time has reached (-1 none), per the 180 / 360 / 600 s ladder of the HintDirector.
static func hint_rung(waited: float) -> int:
	var rung: int = -1
	for index: int in HintDirector.DELAYS.size():
		if waited >= HintDirector.DELAYS[index]:
			rung = index
	return rung


# ---- fuel (M13) ---------------------------------------------------------------------------------

## Litres burned over a stretch: `offroad_m` and `road_m` metres and `idle_seconds` of idling.
static func burned(offroad_m: float, road_m: float, idle_seconds: float) -> float:
	return offroad_m / 1000.0 * BURN_OFFROAD_PER_KM + road_m / 1000.0 * BURN_ROAD_PER_KM + idle_seconds / 3600.0 * BURN_IDLE_PER_HOUR


## Road distance from the junction the petrol lasts after an off-road leg and some idling; negative means it ran dry earlier.
static func road_range_after(litres: float, offroad_m: float, idle_seconds: float) -> float:
	var left: float = litres - burned(offroad_m, 0.0, idle_seconds)
	return left / BURN_ROAD_PER_KM * 1000.0


## The x on the district road where the tank runs dry (the village sign at SIGN_AT.x ends the chapter first).
static func run_out_x(litres: float, offroad_m: float, idle_seconds: float) -> float:
	return JUNCTION_X + road_range_after(litres, offroad_m, idle_seconds)


## Where the chapter ends: the stall at the sign if the petrol outlasts it, else where it runs dry.
static func stall_x(litres: float, offroad_m: float, idle_seconds: float) -> float:
	return minf(run_out_x(litres, offroad_m, idle_seconds), SIGN_AT.x)


# ---- the surface --------------------------------------------------------------------------------

## `road` on the asphalt strip of the district road, `grass` everywhere else (the car's 40 km/h cap).
static func surface_at(point: Vector3) -> StringName:
	if absf(point.z - ROAD_Z) <= ROAD_HALF_WIDTH and point.x >= ROAD_X.x and point.x <= ROAD_X.y:
		return &"road"
	return &"grass"


## The cow's gap to the car ends the chase on the road only.
static func gives_up(surface: StringName, gap: float) -> bool:
	return surface == &"road" and gap >= GIVE_UP_GAP


## The cow's top speed on a surface.
static func cow_top_speed(surface: StringName, off_road_top: float) -> float:
	return minf(off_road_top, COW_ROAD_TOP) if surface == &"road" else off_road_top


# ---- the kill timeline (seconds after the engine runs) --------------------------------------------

## Whether the cow should appear now: the farmer is near the kill point, or the car left the shed, or time is up.
static func cow_should_appear(since_running: float, farmer_to_kill: float, car_left_shed: bool) -> bool:
	return since_running >= COW_APPEAR_MAX_AFTER_RUNNING or car_left_shed or farmer_to_kill <= COW_APPEAR_FARMER_RANGE


## True while the car is inside the shed's footprint (it has not left yet).
static func car_in_shed(point: Vector3) -> bool:
	return absf(point.x - FarmLayout.MACHINERY_SHED.x) <= 7.5 and absf(point.z - FarmLayout.MACHINERY_SHED.z) <= 5.5


## Is every living player in the car (seated), or the chase waits.
static func everyone_aboard(living: int, seated: int) -> bool:
	return living > 0 and seated >= living
