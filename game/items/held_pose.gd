class_name HeldPose
extends RefCounted
## Where a carried item sits for the one who carries it. It is held in front of the body, not
## glued to the camera: looking down only tilts it a little, so it never sinks into the legs
## or the lap, and with nothing in the hands the arms are out of sight.

## How much of the look-up/down angle the hands follow.
const PITCH_FOLLOW: float = 0.3
## Seen from the eyes: right and low in front, for one hand.
const HAND: Vector3 = Vector3(0.34, -0.28, -0.58)
## Both hands, against the chest and lower.
const HEAVY: Vector3 = Vector3(0.0, -0.50, -0.62)
## Below the picture, where the hand is when it is empty.
const POCKET: Vector3 = Vector3(0.24, -1.0, -0.2)
## Looking down further than this (radians) lowers the hands out of the picture.
const LOWER_FROM_PITCH: float = 0.35
const LOWER_RANGE: float = 0.5
## A wall nearer than this (metres) pushes the hands back out of the way.
const WALL_NEAR: float = 0.45
const WALL_FAR: float = 1.0
## A heavy item is shown smaller to its carrier, so it does not fill the picture.
const HEAVY_SCALE: float = 0.45


## The view turned the way the hands follow it: all of the turning, a part of the tilt.
static func steady_basis(view: Transform3D) -> Basis:
	var angles: Vector3 = view.basis.get_euler(EULER_ORDER_YXZ)
	return Basis.from_euler(Vector3(angles.x * PITCH_FOLLOW, angles.y, 0.0), EULER_ORDER_YXZ)


static func hand_transform(view: Transform3D, heavy: bool) -> Transform3D:
	var basis: Basis = steady_basis(view)
	return Transform3D(basis, view.origin + basis * (HEAVY if heavy else HAND))


## 0 hands fully out, 1 fully tucked away: from looking steeply down, or a wall right ahead.
static func tuck(view: Transform3D, wall_distance: float) -> float:
	var pitch: float = -view.basis.get_euler(EULER_ORDER_YXZ).x
	var from_pitch: float = clampf((pitch - LOWER_FROM_PITCH) / LOWER_RANGE, 0.0, 1.0)
	var from_wall: float = clampf((WALL_FAR - wall_distance) / (WALL_FAR - WALL_NEAR), 0.0, 1.0)
	return maxf(from_pitch, from_wall)


## Metres to the nearest world surface straight ahead of the eyes (INF if none within a metre).
static func wall_distance(player: Player, view: Transform3D) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		view.origin, view.origin + view.basis * Vector3(0.0, 0.0, -WALL_FAR), player.collision_mask, [player.get_rid()]
	)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	return INF if hit.is_empty() else view.origin.distance_to(hit.position)


static func pocket_transform(view: Transform3D) -> Transform3D:
	var basis: Basis = steady_basis(view)
	return Transform3D(basis, view.origin + basis * POCKET)
