class_name Ch2Rules
extends RefCounted
## The numbers and the pure rules of chapter 2 (docs/chapters/ch2_mechanics.md): what the seed decides
## (key place, radio frequency, locker officer), and the geometry of the scripted visitor's route.

# ---- P2, P3, P4 ---------------------------------------------------------------------------

## Where the desk key can lie: Bekov's jacket on the hook, the desk tray, the shelf behind the kettle.
const KEY_SPOTS: Array[Vector3] = [Vector3(-9.3, 1.25, 5.1), Vector3(-3.5, 0.92, 3.0), Vector3(-9.2, 1.18, 1.0)]
const KEY_SPOT_NAMES: Array[String] = ["C2_SPOT_JACKET", "C2_SPOT_TRAY", "C2_SPOT_KETTLE"]
const FREQUENCIES: Array[float] = [148.250, 150.775, 152.400, 146.925]
const DIAL_MIN: float = 144.0
const DIAL_MAX: float = 154.0
const DIAL_STEP: float = 0.025
const TUNE_TOLERANCE: float = 0.0125
## Three officers; the seed picks the one whose initial is on the locker note.
const OFFICERS: Array[Dictionary] = [
	{"initial": "K", "name": "Kasymov", "birthday": "1403"},
	{"initial": "M", "name": "Mukanov", "birthday": "0907"},
	{"initial": "S", "name": "Seitkali", "birthday": "2210"},
]


static func _pick(seed_value: int, tag: String, count: int) -> int:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 7919 + tag.hash()
	return random.randi_range(0, count - 1)


static func key_spot(seed_value: int) -> int:
	return _pick(seed_value, "c2_key", KEY_SPOTS.size())


static func frequency_index(seed_value: int) -> int:
	return _pick(seed_value, "c2_radio", FREQUENCIES.size())


static func radio_frequency(seed_value: int) -> float:
	return FREQUENCIES[frequency_index(seed_value)]


static func frequency_text(frequency: float) -> String:
	return "%.3f" % frequency


static func is_tuned(frequency: float, seed_value: int) -> bool:
	return absf(frequency - radio_frequency(seed_value)) < TUNE_TOLERANCE


## A dial position put on the grid and inside the range.
static func snap_frequency(frequency: float) -> float:
	var steps: float = roundf((clampf(frequency, DIAL_MIN, DIAL_MAX) - DIAL_MIN) / DIAL_STEP)
	return DIAL_MIN + steps * DIAL_STEP


## How far the dial is from the nearest of the four channels (the static changes as it comes close).
static func channel_distance(frequency: float) -> float:
	var best: float = INF
	for channel: float in FREQUENCIES:
		best = minf(best, absf(frequency - channel))
	return best


static func officer_index(seed_value: int) -> int:
	return _pick(seed_value, "c2_officer", OFFICERS.size())


static func note_initial(seed_value: int) -> String:
	return String(OFFICERS[officer_index(seed_value)]["initial"])


## The locker code: the chosen officer's birthday as DDMM.
static func locker_code(seed_value: int) -> String:
	return String(OFFICERS[officer_index(seed_value)]["birthday"])


## "14.03" for "1403".
static func birthday_text(code: String) -> String:
	return code.substr(0, 2) + "." + code.substr(2, 2)


## The dead payphone: always for a solo player, for half of the seeds in a group (SCRIPT 2.5).
static func payphone_rings(seed_value: int, players: int) -> bool:
	return players <= 1 or _pick(seed_value, "c2_phone", 2) == 0


# ---- timings (seconds) --------------------------------------------------------------------

const TAPE_STEPS: Array = [
	[0.0, &"click"], [1.5, &"stamp_1"], [4.0, &"bek_1"], [13.0, &"stamp_2"], [15.0, &"bek_2"],
	[24.0, &"hiss"], [26.0, &"stamp_3"], [28.0, &"bek_3"], [38.0, &"moo"], [44.0, &"end"],
]
const RADIO_STEPS: Array = [
	[0.0, &"static"], [3.0, &"chew"], [9.0, &"bell"], [13.0, &"breath"], [20.0, &"voice"],
	[24.0, &"hum"], [33.0, &"click"], [36.0, &"after"],
]
const HOOF_AFTER: float = 150.0
const PHONE_AFTER: float = 330.0
const PHONE_RING_SECONDS: float = 20.0
const EVENT_FALLBACK: float = 720.0
const EVENT_QUIET: float = 6.0
const EVENT_PREP: float = 4.0
const EVENT_MAX: float = 120.0
const VISITOR_SPEED: float = 1.4
const FRIDGE_DWELL: float = 6.0
const SPOT_DWELL: float = 4.0
const MERCY_SECONDS: float = 3.0
const MERCY_LIMIT: int = 2
const EXPOSE_RADIUS: float = 6.0
const LIGHTS_BACK: float = 5.0
const LEAVE_COUNTDOWN: float = 12.0
const LEAVE_Z: float = 46.0

# ---- the post -----------------------------------------------------------------------------

const SPAWN: Vector3 = Vector3(-4.5, 0.5, 24.0)
const POST_MIN: Vector2 = Vector2(-10.5, -6.5)
const POST_MAX: Vector2 = Vector2(10.5, 6.5)
const YARD_START: Vector3 = Vector3(22.0, 0.0, -1.0)
const BACK_DOOR_POINT: Vector3 = Vector3(9.4, 0.0, -1.0)
const HUB: Vector3 = Vector3(5.5, 0.0, -1.0)
const FRIDGE_POINT: Vector3 = Vector3(7.6, 0.0, -4.1)
const PAYPHONE: Vector3 = Vector3(16.0, 1.3, 3.0)
const RADIO_AT: Vector3 = Vector3(-6.5, 0.95, 0.9)

## Where the visitor goes from the hub to stand before each hiding place, by the spot's node name.
const SPOT_TAILS: Dictionary = {
	"LockerA": [Vector3(-1.0, 0.0, -1.0), Vector3(-1.0, 0.0, 1.6), Vector3(-8.1, 0.0, 2.6)],
	"LockerB": [Vector3(-1.0, 0.0, -1.0), Vector3(-1.0, 0.0, 1.6), Vector3(-8.1, 0.0, 3.9)],
	"DeskSpot": [Vector3(-1.0, 0.0, -1.0), Vector3(-1.0, 0.0, 1.6), Vector3(-1.0, 0.0, 4.6), Vector3(-3.0, 0.0, 4.6)],
	"BunkSpot": [Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, -3.2), Vector3(-0.8, 0.0, -4.4)],
	"ArchiveLocker": [Vector3(-6.5, 0.0, -1.0), Vector3(-6.5, 0.0, -3.2), Vector3(-8.1, 0.0, -4.0)],
}
## Doors the visitor opens when he comes within 2.5 m of their point.
const ROUTE_DOORS: Dictionary = {
	"BackDoor": Vector3(10.0, 0.0, -1.0), "StorageDoor": Vector3(5.5, 0.0, -2.0), "HallDoor": Vector3(-1.0, 0.0, 0.0),
	"CellDoor": Vector3(0.0, 0.0, -2.0), "ArchiveDoor": Vector3(-6.5, 0.0, -2.0),
}


## The way in: yard, back door, corridor, storage door, the fridge.
static func approach_route() -> PackedVector3Array:
	return PackedVector3Array([YARD_START, Vector3(12.0, 0.0, -1.0), BACK_DOOR_POINT, HUB, Vector3(5.5, 0.0, -3.0), FRIDGE_POINT])


## From the fridge to the hub and on to stand before a spot.
static func to_spot_route(spot_name: String) -> PackedVector3Array:
	var route: PackedVector3Array = PackedVector3Array([FRIDGE_POINT, Vector3(5.5, 0.0, -3.0), HUB])
	for point: Vector3 in SPOT_TAILS.get(spot_name, []) as Array:
		route.append(point)
	return route


## The way out from `from` (a spot's stop point or the fridge) to the end of the yard.
static func leave_route(from: Vector3, spot_name: String) -> PackedVector3Array:
	var route: PackedVector3Array = PackedVector3Array([from])
	if spot_name == "":
		route.append(Vector3(5.5, 0.0, -3.0))
	else:
		var tail: Array = SPOT_TAILS.get(spot_name, []) as Array
		for index: int in range(tail.size() - 2, -1, -1):
			route.append(tail[index] as Vector3)
	route.append(HUB)
	route.append(BACK_DOOR_POINT)
	route.append(Vector3(12.0, 0.0, -1.0))
	route.append(YARD_START)
	return route


## The point of a path where a check for exposed players happens (the back door, going in and out).
static func door_distance(route: PackedVector3Array) -> float:
	return PathWalker.project(route, BACK_DOOR_POINT)


static func inside_post(point: Vector3) -> bool:
	return point.x >= POST_MIN.x and point.x <= POST_MAX.x and point.z >= POST_MIN.y and point.z <= POST_MAX.y


## True if a player at `point` is exposed to a visitor at `visitor` (inside the post or close by) and not hidden.
static func is_exposed(point: Vector3, visitor: Vector3, hidden: bool) -> bool:
	if hidden:
		return false
	var flat: float = Vector2(point.x - visitor.x, point.z - visitor.z).length()
	return inside_post(point) or flat <= EXPOSE_RADIUS
