class_name TruckLayout
extends RefCounted
## Where everything of the old pickup is, in the truck's own space (-Z is its nose, -X the driver's side), and how its
## eight places are got into: four in the cab, each by its own door, and four on the floor of the bed, over the tail
## gate. Pure: tests read it. The places and the clips come from art_source/pickup/seat_clips.py.

const CAB_SEATS: int = 4
const SEAT_COUNT: int = 8
## The floor under the feet of each seat. 0 drives, 1 sits beside, 2 and 3 behind; 4 and 5 sit against the cab and look
## back, 6 and 7 against the tail gate and look ahead.
const SEATS: Array[Vector3] = [
	Vector3(-0.41, 0.70, -0.19), Vector3(0.41, 0.70, -0.19), Vector3(-0.41, 0.70, 0.72), Vector3(0.41, 0.70, 0.72),
	Vector3(-0.38, 0.75, 1.26), Vector3(0.38, 0.75, 1.26), Vector3(-0.393, 0.75, 2.32), Vector3(0.393, 0.75, 2.32),
]
## What a seat is got into by: the four doors, then the tail gate.
const GATE: int = 4
const FRONT_LOOKS_BACK: Array[int] = [4, 5]

## Behind this the doors end and the bed begins; behind the next one stands the tail gate.
const BED_FROM: float = 1.45
const TAIL: float = 2.6
## The side of the body, and how far along it a look can reach.
const WALL_X: float = 0.95
const LOOK_ALONG: float = 1.2
## Between the front and the rear door.
const DOOR_SPLIT: float = 0.2
## The hinges of the doors, along the truck, and how far out a door reaches when it swings.
const HINGE_Z: Array[float] = [-0.741, -0.741, 0.163, 0.163]
const DOOR_REACH: float = 0.83
const HINGE_X: float = 0.837

## Half the width of the body with room for a person beside it, and the way round its corners.
const SIDE_X: float = 1.3
const DETOUR_X: float = 1.95
const CORNER_Z: float = 3.2
## Its nose, and whatever is higher than this over its footprint stands on it (in the bed, on the bonnet).
const NOSE_Z: float = -2.75
const ON_TOP: float = 0.3
## Behind the swing of a door (along the truck, from its hinge) and behind the lowered tail gate.
const BEHIND_HINGE: float = 1.17
const BEHIND_GATE: float = 3.75

const WALK_SPEED: float = 2.6
const WALK_MIN: float = 0.4
const WALK_MAX: float = 1.3
## Somebody further from the first spot than this does not walk there: the seat is theirs at once.
const WALK_FAR: float = 6.0
## The door opens this long before somebody gets out.
const DOOR_LEAD: float = 0.35
const STEP_BACK: float = 0.35
const CAB_SECONDS: float = 1.5
const BED_SECONDS: float = 2.6


static func is_bed(seat: int) -> bool:
	return seat >= CAB_SEATS


## Which of the doors (0 to 3) or the tail gate (4) a seat is got into by.
static func door_of(seat: int) -> int:
	return GATE if is_bed(seat) else seat


## Which way somebody in this seat looks, against the truck's own nose (radians).
static func seat_yaw(seat: int) -> float:
	return PI if seat in FRONT_LOOKS_BACK else 0.0


static func clip_name(seat: int) -> StringName:
	return StringName("seat_%d" % seat)


static func clip_seconds(seat: int) -> float:
	return BED_SECONDS if is_bed(seat) else CAB_SECONDS


## Which part of the truck somebody beside it means: where their look meets its side, not far from where they stand.
static func meant(at: Vector3, facing: Vector3) -> Vector3:
	var out: float = absf(at.x) - WALL_X
	if out <= 0.0 or facing.x * signf(at.x) > -0.25:
		return at
	var along: float = facing.z / absf(facing.x) * out
	return Vector3(at.x, at.y, at.z + clampf(along, -LOOK_ALONG, LOOK_ALONG))


## The seat somebody standing at `at` (the truck's space) means: that of the door they are at, or a place in the bed,
## first by the cab, first on their own side. -1: the seat by this door is taken, or the bed is full.
static func seat_for(at: Vector3, occupants: Array[int]) -> int:
	if at.z > BED_FROM:
		var left: bool = at.x <= 0.0
		for seat: int in ([4, 5, 6, 7] if left else [5, 4, 7, 6]):
			if seat < occupants.size() and occupants[seat] == 0:
				return seat
		return -1
	var by_door: int = (0 if at.z < DOOR_SPLIT else 2) + (0 if at.x <= 0.0 else 1)
	return by_door if occupants[by_door] == 0 else -1


## Where one stands clear of the door's swing, or behind the lowered gate.
static func clear_spot(seat: int) -> Vector3:
	if is_bed(seat):
		return Vector3(0.0, 0.0, BEHIND_GATE)
	return Vector3(SIDE_X * signf(SEATS[seat].x), 0.0, HINGE_Z[seat] + BEHIND_HINGE)


## Whether somebody stands on the truck already: there is no way on foot from there to a door.
static func is_on_it(from: Vector3) -> bool:
	return from.y > ON_TOP and absf(from.x) < WALL_X and absf(from.z) < absf(NOSE_Z)


## The way on foot from `from` to the spot where the clip of this seat starts: round the corner of the truck or the open
## door, behind the door, then up to the sill. On the ground (y = 0).
static func way_in(from: Vector3, seat: int, spot: Vector3) -> PackedVector3Array:
	var flat: Vector3 = Vector3(from.x, 0.0, from.z)
	var way: PackedVector3Array = [flat]
	var clear: Vector3 = clear_spot(seat)
	if is_bed(seat):
		if flat.z < CORNER_Z - 0.2 and absf(flat.x) > 0.7:
			way.append(Vector3(maxf(absf(flat.x), SIDE_X) * signf(flat.x), 0.0, CORNER_Z))
		way.append(clear)
	elif flat.z < clear.z - 0.35:
		if flat.z < NOSE_Z and absf(flat.x) < SIDE_X:
			# From before the bonnet: round the corner of the nose.
			way.append(Vector3(SIDE_X * signf(clear.x), 0.0, minf(flat.z, -CORNER_Z)))
		# In front of the door's edge: out of its way first.
		way.append(Vector3(DETOUR_X * signf(clear.x), 0.0, maxf(flat.z, HINGE_Z[seat] + 0.2)))
		way.append(clear)
	elif flat.distance_to(clear) > 0.15:
		way.append(clear)
	way.append(spot)
	return way


static func length_of(way: PackedVector3Array) -> float:
	var total: float = 0.0
	for index: int in way.size() - 1:
		total += way[index].distance_to(way[index + 1])
	return total


static func along(way: PackedVector3Array, share: float) -> Vector3:
	var left: float = length_of(way) * clampf(share, 0.0, 1.0)
	for index: int in way.size() - 1:
		var leg: float = way[index].distance_to(way[index + 1])
		if left <= leg and leg > 0.0001:
			return way[index].lerp(way[index + 1], left / leg)
		left -= leg
	return way[way.size() - 1]


static func walk_seconds(way: PackedVector3Array) -> float:
	return clampf(length_of(way) / WALK_SPEED, WALK_MIN, WALK_MAX)
