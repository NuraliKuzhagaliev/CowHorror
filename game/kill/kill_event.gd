class_name KillEvent
extends RefCounted
## Everything a peer needs to play one kill scene on its own and see what everybody else sees: sent once by the host
## (one reliable call), then each peer runs `KillScene` from these numbers alone. Plain values only, checked on arrival.

## How many values `to_array` makes.
const SIZE: int = 15
## A kill id is short text the host makes; anything longer did not come from it.
const MAX_ID_LENGTH: int = 32
## Positions farther from the origin than this are not trusted (no level is this large).
const MAX_COORD: float = 100000.0

## The host's name for this kill ("k3"); the remains it leaves are named after it.
var id: String = ""
## Peer that owns the victim's body.
var victim_peer: int = 0
## Character index of the victim (`PlayerRegistry.CHARACTERS`), which body the scene draws.
var character: int = 0
## Path from the kill director to the cow (the same on every peer).
var cow_path: String = ""
## Where the victim stood (feet) and looked (yaw), as the host saw it; out of a vehicle seat already.
var victim_at: Vector3 = Vector3.ZERO
var victim_yaw: float = 0.0
## Where the cow stood and looked.
var cow_at: Vector3 = Vector3.ZERO
var cow_yaw: float = 0.0
## One number every peer seeds its random choices with (spurts, which way the camera stands, the corpse's lie).
var seed_value: int = 0
## Seconds of the CATCH stage (longer when her legs are not out yet).
var catch_seconds: float = KillTimeline.CATCH_MIN
## Which arm is torn off: 0 right, 1 left.
var arm_side: int = 0


## The victim's yaw turned to face the cow (what TURN ends at), and the flat direction to her.
func to_cow() -> Vector3:
	return Vector3(cow_at.x - victim_at.x, 0.0, cow_at.z - victim_at.z)


func needs_turn() -> bool:
	return KillTimeline.needs_turn(victim_yaw, to_cow())


func timeline() -> KillTimeline:
	return KillTimeline.make(catch_seconds, needs_turn())


func to_array() -> Array:
	return [id, victim_peer, character, cow_path, victim_at.x, victim_at.y, victim_at.z, victim_yaw,
		cow_at.x, cow_at.y, cow_at.z, cow_yaw, seed_value, catch_seconds, arm_side]


## The event from `to_array`, or null when anything is missing, of the wrong type or out of range.
static func from_array(data: Array) -> KillEvent:
	if data.size() != SIZE:
		return null
	if not (data[0] is String and data[1] is int and data[2] is int and data[3] is String and data[12] is int and data[14] is int):
		return null
	for index: int in [4, 5, 6, 7, 8, 9, 10, 11, 13]:
		if not (data[index] is float or data[index] is int) or not is_finite(float(data[index])) or absf(float(data[index])) > MAX_COORD:
			return null
	var event: KillEvent = KillEvent.new()
	event.id = data[0] as String
	event.victim_peer = data[1] as int
	event.character = data[2] as int
	event.cow_path = data[3] as String
	event.victim_at = Vector3(float(data[4]), float(data[5]), float(data[6]))
	event.victim_yaw = float(data[7])
	event.cow_at = Vector3(float(data[8]), float(data[9]), float(data[10]))
	event.cow_yaw = float(data[11])
	event.seed_value = data[12] as int
	event.catch_seconds = clampf(float(data[13]), KillTimeline.CATCH_MIN, KillTimeline.CATCH_MAX)
	event.arm_side = data[14] as int
	if event.id.is_empty() or event.id.length() > MAX_ID_LENGTH or not event.id.is_valid_identifier():
		return null
	if event.victim_peer <= 0 or event.character < 0 or event.character >= PlayerRegistry.CHARACTERS.size():
		return null
	if event.arm_side < 0 or event.arm_side > 1 or event.cow_path.is_empty():
		return null
	return event
