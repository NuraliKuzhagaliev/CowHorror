class_name HeldPose
extends RefCounted
## Where a hand holds an item up in front of the eyes. It is held in front of the body, not glued to the camera:
## looking down only tilts it a little, so it never sinks into the legs, and a wall or a steep look down lowers the
## hand. The same numbers serve the carrier (from the camera) and everyone watching (from the replicated head), so
## an item and the arm holding it look the same on every screen. Pure functions of the view: no scene reads here
## except the wall probe.

## How much of the look-up/down angle the hands follow.
const PITCH_FOLLOW: float = 0.3
## Where a lowered hand rests, seen from the eyes along the body's heading: low in front of the hip.
const LOWERED: Vector3 = Vector3(0.16, -0.78, -0.2)
## A lowered hand hangs from the forearm: what it holds tips this far forward and down with it (radians).
const LOWERED_TILT: float = deg_to_rad(60.0)
## Where a pocketed item is drawn from, seen the same way: by the hip.
const POCKET: Vector3 = Vector3(0.24, -0.8, 0.02)
## Looking down further than this (radians) lowers the hands.
const LOWER_FROM_PITCH: float = 0.35
const LOWER_RANGE: float = 0.5
## A wall nearer than this (metres) pushes the hands back down out of the way.
const WALL_NEAR: float = 0.45
const WALL_FAR: float = 1.0


## The view turned the way the hands follow it: all of the turning, a part of the tilt.
static func steady_basis(view: Transform3D) -> Basis:
	var angles: Vector3 = view.basis.get_euler(EULER_ORDER_YXZ)
	return Basis.from_euler(Vector3(angles.x * PITCH_FOLLOW, angles.y, 0.0), EULER_ORDER_YXZ)


## The view's heading and all of its tilt, without roll: where a torch or a gun points.
static func aim_basis(view: Transform3D) -> Basis:
	var angles: Vector3 = view.basis.get_euler(EULER_ORDER_YXZ)
	return Basis.from_euler(Vector3(angles.x, angles.y, 0.0), EULER_ORDER_YXZ)


static func heading_basis(view: Transform3D) -> Basis:
	return Basis(Vector3.UP, view.basis.get_euler(EULER_ORDER_YXZ).y)


## 0 hands fully up, 1 fully lowered: from looking steeply down, or a wall right ahead.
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


## A point seen from the eyes for one hand: the right hand's numbers, mirrored for the left one.
static func side_point(point: Vector3, side: int) -> Vector3:
	return point if side == RigMeasure.RIGHT else Vector3(-point.x, point.y, point.z)


## Where the palm is and how the item in it is turned, in the world. `tuck` lowers the hand (0 up, 1 down).
static func palm_frame(view: Transform3D, grip: ItemGrip, side: int, tuck_amount: float) -> Transform3D:
	var steady: Basis = steady_basis(view)
	var up: Vector3 = view.origin + steady * side_point(grip.hold, side)
	var down: Vector3 = view.origin + heading_basis(view) * side_point(LOWERED, side)
	var lowered: float = smoothstep(0.0, 1.0, tuck_amount)
	var turned: Basis = (aim_basis(view) if grip.aims else steady) * grip.turn
	var hanging: Basis = heading_basis(view) * Basis(Vector3.RIGHT, -LOWERED_TILT) * grip.turn
	return Transform3D(turned.slerp(hanging, lowered), up.lerp(down, lowered))


## The item's transform when its palm point is at the palm frame's origin.
static func item_from_palm(palm: Transform3D, grip: ItemGrip, point: Vector3 = Vector3.INF) -> Transform3D:
	var at: Vector3 = grip.palm if not point.is_finite() else point
	return Transform3D(palm.basis, palm.origin - palm.basis * at)


## Where an item rests in the pocket, for the draw from it.
static func pocket_transform(view: Transform3D) -> Transform3D:
	var heading: Basis = heading_basis(view)
	return Transform3D(heading, view.origin + heading * POCKET)
