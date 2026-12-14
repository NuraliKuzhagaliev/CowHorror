class_name ShotgunRules
extends RefCounted
## The pure rules of the shotgun (docs/story/NEW_MECHANICS.md M12): pellet cone, spread modifiers, hit rule, immunity.

const CAPACITY: int = 2
const BARREL_COOLDOWN: float = 0.35
const RELOAD_SECONDS: float = 1.2
const RECOIL_DEGREES: float = 5.0
const RECOVER_SECONDS: float = 0.3
## Spread multipliers.
const MOVING_SPREAD: float = 1.5
const VEHICLE_SPREAD: float = 1.3
const SOLO_DRIVER_SPREAD: float = 2.0
## After a hit the monster shrugs the next one off for this long (seconds).
const IMMUNE_ON_FOOT: float = 8.0
const FARMER_STAGGER: float = 1.5
## The ray of a shot from a vehicle starts this far out of the car's side.
const WINDOW_OFFSET: float = 1.2


## The spread multiplier for how the shooter is placed.
static func spread_multiplier(moving: bool, in_vehicle: bool, solo_driver: bool) -> float:
	var factor: float = 1.0
	if moving:
		factor *= MOVING_SPREAD
	if in_vehicle:
		factor *= VEHICLE_SPREAD
	if solo_driver:
		factor *= SOLO_DRIVER_SPREAD
	return factor


## `ShotgunTool.PELLETS` directions inside a cone of `SPREAD_DEG * spread` degrees around `forward` (uniform on the disc).
static func pellet_directions(forward: Vector3, spread: float, rng: RandomNumberGenerator) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var axis: Vector3 = forward.normalized()
	var side: Vector3 = axis.cross(Vector3.UP)
	if side.length() < 0.001:
		side = axis.cross(Vector3.RIGHT)
	side = side.normalized()
	var up: Vector3 = side.cross(axis).normalized()
	var half: float = deg_to_rad(ShotgunTool.SPREAD_DEG * clampf(spread, 1.0, 4.0))
	for pellet: int in ShotgunTool.PELLETS:
		var angle: float = rng.randf() * TAU
		var radius: float = sqrt(rng.randf()) * tan(half)
		result.append((axis + (side * cos(angle) + up * sin(angle)) * radius).normalized())
	return result


## A shot hurts a monster when this many pellets hit it.
static func counts_as_hit(pellets_on_monster: int) -> bool:
	return pellets_on_monster >= ShotgunTool.HITS_NEEDED


## Where a ray of a shot from a seat starts: out of the window on the seat's side.
static func muzzle_from_vehicle(eye: Vector3, vehicle_right: Vector3, seat_side: float) -> Vector3:
	return eye + vehicle_right * seat_side * WINDOW_OFFSET


## The pitch left of a recoil kick after `elapsed` seconds (linear recovery).
static func recoil_left(elapsed: float) -> float:
	return deg_to_rad(RECOIL_DEGREES) * clampf(1.0 - elapsed / RECOVER_SECONDS, 0.0, 1.0)
