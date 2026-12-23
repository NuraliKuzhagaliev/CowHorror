class_name FreeSpot
extends RefCounted
## The nearest place where a body can stand. Every way of putting a player somewhere (a spawn, a checkpoint, a cut,
## getting off a bike, "I am stuck") goes through here, so nobody ends up inside a pillar or a wall (the owner's note of
## 2026-12-23: somebody stood in a pillar of the petrol station). The world only: other players step aside by themselves,
## and at a cut their bodies are still on the way.

## Fixed geometry, vehicles and props.
const SOLID: int = 1
## Rings around the wished place, nearest first.
const RINGS: Array[float] = [0.0, 0.4, 0.8, 1.2, 1.6, 2.2, 3.0, 4.0, 5.5]
const DIRECTIONS: int = 12
## The ground is looked for so far above and below the wished place.
const LOOK_UP: float = 1.2
const LOOK_DOWN: float = 3.0
const MIN_FLOOR_NORMAL: float = 0.7
const CLEARANCE: float = 0.05
## Ground goes on at least so far past a place beside somebody.
const EDGE: float = 0.5
const STEP: float = 0.9
const BODY_RADIUS: float = 0.3
## A body inside a hollow model touches nothing: its walls stand all around, this near.
const HOLLOW: float = 1.5


## `wished` itself when a body fits there (also in the air: whoever put it there meant it), else the nearest free
## ground, first of all on the same side of the walls. `wished` again when there is none within reach.
## `leaving`: the vehicle they get off: nobody gets off through a wall.
static func near(player: Player, wished: Vector3, leaving: CollisionObject3D = null) -> Vector3:
	if not wished.is_finite():
		return wished
	if is_free(player, wished) and (leaving == null or _is_in_sight(player, leaving.global_position, wished, leaving)):
		return wished
	return _search(player, wished, 0.0, wished, leaving)


## The nearest free ground at least `away` metres off (for somebody who cannot move where they stand), `otherwise` when
## there is none. Never behind a wall, unless they are in one.
static func beside(player: Player, from: Vector3, away: float, otherwise: Vector3) -> Vector3:
	return _search(player, from, away, otherwise, null, not is_free(player, from))


## The first of the places that is free and has ground under it, a step past it too (nobody is put on the very edge of a
## bridge), else `otherwise`. `from`: whom they are put beside.
static func first_on_ground(player: Player, from: Vector3, places: Array[Vector3], otherwise: Vector3) -> Vector3:
	for place: Vector3 in places:
		var past: Vector3 = place + (place - from).normalized() * EDGE
		if _is_level(player, place) and _is_level(player, past) and is_free(player, place) and _is_in_sight(player, from, place):
			return place
	return otherwise


## Ground at about this height, no bank or bed far below.
static func _is_level(player: Player, place: Vector3) -> bool:
	var ground: Vector3 = _ground(player, place)
	return ground.is_finite() and absf(ground.y - place.y) <= STEP


static func is_free(player: Player, feet: Vector3) -> bool:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = BODY_RADIUS
	body.height = Stance.STAND_HEIGHT
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = SOLID
	query.transform = Transform3D(Basis(), feet + Vector3.UP * (Stance.STAND_HEIGHT / 2.0 + CLEARANCE))
	return _space(player).intersect_shape(query, 1).is_empty() and not is_inside_a_model(player, feet)


static func _search(player: Player, wished: Vector3, away: float, otherwise: Vector3, leaving: CollisionObject3D = null, or_behind: bool = true) -> Vector3:
	var eye: Vector3 = leaving.global_position if leaving != null else wished
	var bounds: MapBounds = MapBounds.of(player)
	var behind_a_wall: Vector3 = Vector3.INF
	for ring: float in RINGS:
		if ring < away:
			continue
		for index: int in (DIRECTIONS if ring > 0.0 else 1):
			var spot: Vector3 = _ground(player, wished + Vector3.FORWARD.rotated(Vector3.UP, TAU * index / DIRECTIONS) * ring)
			if not spot.is_finite() or not is_free(player, spot) or (bounds != null and not bounds.is_safe_place(spot)):
				continue
			if _is_in_sight(player, eye, spot, leaving):
				return spot
			if or_behind and not behind_a_wall.is_finite():
				behind_a_wall = spot
	return behind_a_wall if behind_a_wall.is_finite() else otherwise


static func _ground(player: Player, at: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * LOOK_UP, at + Vector3.DOWN * LOOK_DOWN, SOLID)
	ray.hit_back_faces = false
	var hit: Dictionary = _space(player).intersect_ray(ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y < MIN_FLOOR_NORMAL or hit["collider"] is Vehicle:
		return Vector3.INF
	return (hit["position"] as Vector3) + Vector3.UP * CLEARANCE


## Nothing solid between the two at the height of the chest (the way out of the thing one is stuck in is free).
static func _is_in_sight(player: Player, from: Vector3, to: Vector3, but: CollisionObject3D = null) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from + Vector3.UP, to + Vector3.UP, SOLID)
	ray.hit_back_faces = false
	if but != null:
		ray.exclude = [but.get_rid()]
	return _space(player).intersect_ray(ray).is_empty()


## Every wall around is seen from its back: looking out from the chest nothing is met, looking in from outside it is.
static func is_inside_a_model(player: Player, feet: Vector3) -> bool:
	var chest: Vector3 = feet + Vector3.UP
	for index: int in 4:
		var outside: Vector3 = chest + Vector3.FORWARD.rotated(Vector3.UP, TAU * index / 4.0) * HOLLOW
		if not _is_open(player, chest, outside) or _is_open(player, outside, chest):
			return false
	return true


static func _is_open(player: Player, from: Vector3, to: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, SOLID)
	ray.hit_back_faces = false
	return _space(player).intersect_ray(ray).is_empty()


static func _space(player: Player) -> PhysicsDirectSpaceState3D:
	return player.get_world_3d().direct_space_state
