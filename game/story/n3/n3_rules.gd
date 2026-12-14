class_name N3Rules
extends RefCounted
## Pure rules and numbers of chapter 3 "The Village" (docs/story/NEW_STORY_SPEC.md section 3, NEW_MECHANICS.md M5.4,
## M8.6, M13). No nodes, so every rule is unit-tested. Metres, x east, z south, y up.

enum Phase { ARRIVE, VILLAGE, SEARCH, REFUEL, DRIVE, POST, SHOW, VERDICT, WALK_OUT, ATTACK, RUN, DONE }
enum Verdict { NONE, BELIEVE, SCEPTICAL }

# ---- the map (SPEC 3.1) ----------------------------------------------------------------------
const CHAPTER: int = 3
const SPAWN_CAR: Vector3 = Vector3(0.0, 0.0, 10.0)
const SPAWN_PLAYERS: Vector3 = Vector3(-4.0, 0.5, 14.0)
const ROAD_Z: float = 10.0
const STREET_END_Z: float = -320.0
const PLOT_Z: Array[float] = [-40.0, -110.0, -180.0, -250.0]
const PLOT_SIZE: Vector2 = Vector2(36.0, 50.0)
## Where the two sides of the village stand: x of the plot centres.
const WEST_X: float = -30.0
const EAST_X: float = 30.0
const POST_CENTRE: Vector3 = Vector3(120.0, 0.0, -560.0)
const POST_ROAD: Array[Vector3] = [Vector3(0.0, 0.0, -320.0), Vector3(60.0, 0.0, -440.0), Vector3(120.0, 0.0, -540.0)]
const NIVA_AT: Vector3 = Vector3(114.0, 0.0, -540.0)
const FLOODLIGHT_AT: Vector3 = Vector3(126.0, 0.0, -540.0)
const TRAILHEAD_AT: Vector3 = Vector3(120.0, 0.0, -640.0)
const BELL_FROM: Vector3 = Vector3(120.0, 0.0, -150.0)
const ATTACK_COW_FROM: Vector3 = Vector3(60.0, 0.0, -520.0)

## Candidate sheds of the full canister (SPEC 3.1 "Fuel A"): plot name, shed position. The seed picks one.
const CANISTER_SHEDS: Array[Vector3] = [Vector3(-40.0, 0.0, -125.0), Vector3(40.0, 0.0, -195.0), Vector3(-40.0, 0.0, -265.0)]
const GARAGE_AT: Vector3 = Vector3(40.0, 0.0, -100.0)
const MOSKVICH_AT: Vector3 = Vector3(-20.0, 0.0, -185.0)
const SHOP_AT: Vector3 = Vector3(19.0, 0.0, -145.0)

# ---- fuel (M13.4, M13.5) -----------------------------------------------------------------------
const FUEL_NEEDED: float = 6.0
const CAN_FULL_LITRES: float = FuelCan.CANISTER_LITRES
const SIPHON_LITRES: float = FuelCan.SIPHONED_LITRES

# ---- the story clock ---------------------------------------------------------------------------
const ARRIVE_SECONDS: float = 45.0
const HINT_DELAYS: Array[float] = [180.0, 360.0, 600.0]
const NUDGE_SECONDS: float = 600.0
const NO_SHOW_HINT: float = 90.0
const NO_SHOW_VERDICT: float = 150.0
const WALK_OUT_SPEED: float = 1.4
const WALK_OUT_NEAR: float = 12.0
const WALK_OUT_MAX: float = 30.0
const END_COUNTDOWN: float = 12.0
const NIVA_GOAL_RADIUS: float = 3.0
const FOG_SPEED: float = 1.0

# ---- the attack (SPEC 3.2 ATTACK, M8.6) ----------------------------------------------------------
const ATTACK_SAFE_UNTIL: float = 27.0
const ATTACK_UAZ_RANGE: float = 60.0
const ATTACK_CHARGE_SPEED: float = 8.5
const PISTOL_NOISE: float = 40.0
## (time, id) of every beat of the attack; the host plays them in order.
const ATTACK_TIMELINE: Array[Dictionary] = [
	{"t": 0.0, "id": &"bell"},
	{"t": 2.0, "id": &"sad_what"},
	{"t": 3.0, "id": &"charge_uaz"},
	{"t": 3.8, "id": &"hit_uaz"},
	{"t": 5.0, "id": &"shot_sad_1"},
	{"t": 5.3, "id": &"shot_sad_2"},
	{"t": 5.6, "id": &"shot_sad_3"},
	{"t": 6.0, "id": &"charge_niva"},
	{"t": 6.6, "id": &"hit_niva"},
	{"t": 7.0, "id": &"charge_sadykov"},
	{"t": 8.0, "id": &"gore_sadykov"},
	{"t": 9.0, "id": &"bek_run"},
	{"t": 11.0, "id": &"shot_bek_1"},
	{"t": 11.5, "id": &"shot_bek_2"},
	{"t": 12.0, "id": &"charge_bekov"},
	{"t": 13.0, "id": &"gore_bekov"},
	{"t": 15.0, "id": &"feeding"},
	{"t": 27.0, "id": &"release"},
]

## What believing police put on the desk (M5.4): item data name and how many.
const REWARDS: Array[Dictionary] = [
	{"item": "flare_pistol", "count": 1},
	{"item": "flare_round", "count": 2},
	{"item": "shell", "count": 4},
]

const SCENE_TO_N4: StringName = &"n3_to_n4"
const SCENE_ATTACK: StringName = &"n3_attack"


## The shed that holds the full canister: 0..2 from the seed (same on every peer).
static func canister_shed(seed_value: int) -> int:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 7919 + "n3_canister".hash()
	return random.randi_range(0, CANISTER_SHEDS.size() - 1)


## True when the tank holds enough to leave the village.
static func fuel_ready(litres: float) -> bool:
	return litres >= FUEL_NEEDED - 0.0001


## BELIEVE or SCEPTICAL. `shown` is false when nobody showed the tape within `NO_SHOW_VERDICT` seconds.
static func verdict_for(score: int, shown: bool) -> Verdict:
	return Verdict.BELIEVE if TapeVerdict.police_believes(score, shown) else Verdict.SCEPTICAL


## What the walk-out does with the clock: true when the attack starts (everybody near the Niva, or the time ran out).
static func attack_due(living: Array[Vector3], niva: Vector3, waited: float) -> bool:
	if waited >= WALK_OUT_MAX:
		return true
	if living.is_empty():
		return false
	for at: Vector3 in living:
		if Vector2(at.x - niva.x, at.z - niva.z).length() > WALK_OUT_NEAR:
			return false
	return true


## The cow charges the UAZ when it stands within 60 m of the post, else only the Niva is hit.
static func uaz_is_target(uaz: Vector3) -> bool:
	return Vector2(uaz.x - POST_CENTRE.x, uaz.z - POST_CENTRE.z).length() <= ATTACK_UAZ_RANGE


## True while the scripted attack must not harm any player (until t27).
static func attack_is_safe(seconds: float) -> bool:
	return seconds < ATTACK_SAFE_UNTIL


## Shells the team carries into chapter 4: those found (not consumed) in the level.
static func shells_after(carried_or_lying: int) -> int:
	return maxi(carried_or_lying, 0)


## The hint ladder rung (0 = none, 1..3) after `seconds` without fuel progress.
static func hint_rung(seconds: float) -> int:
	var rung: int = 0
	for index: int in HINT_DELAYS.size():
		if seconds >= HINT_DELAYS[index]:
			rung = index + 1
	return rung
