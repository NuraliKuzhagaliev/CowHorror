class_name CowSight
extends RefCounted
## Whether anybody sees the cow at a place: the rule for every entrance and exit (docs/COW_VOICE.md). She may only come
## into the world or leave it where no living player sees her. The host asks; it knows the view of every player, and a
## dead one looks through the eyes of a living one.

## Half the widest view: 100 degrees up and down on a 16:9 screen reaches 68 degrees into the corners, and the host knows
## a far player's view a moment late.
const VIEW_HALF_ANGLE: float = deg_to_rad(72.0)
## Beyond this the night and the fog hide her (12 % of her light is left).
const RANGE: float = 170.0
## Her body on the long legs is over the corn, but farther than this the night takes it.
const TOP_RANGE: float = 60.0
## Points of her body, from her feet: along her, up.
const BODY: Array[Vector2] = [Vector2(0.0, 0.3), Vector2(0.0, 1.1), Vector2(0.0, 2.0), Vector2(1.5, 1.2), Vector2(-1.5, 1.2)]

## No more invisible walls than this stand one behind the other.
const UNSEEN_WALLS: int = 8
## Parts of the names of solid bodies that nobody sees: the model's edges and barriers, the farm's slabs and track end.
const UNSEEN_NAMES: Array[String] = ["bounds", "barrier", "Slabs"]


## `top`: how high her body is when she stands on her long legs (0: on her own).
## `cover` (optional) is a Callable(eye, point) -> bool for what hides her and is not solid, such as corn.
static func is_watched(team: Array[Player], at: Vector3, cover: Callable = Callable(), skip: Array[RID] = [], top: float = 0.0) -> bool:
	if team.is_empty():
		return false
	var ignored: Array[RID] = skip.duplicate()
	for player: Player in team:
		ignored.append(player.get_rid())
	var space: PhysicsDirectSpaceState3D = team[0].get_world_3d().direct_space_state
	for player: Player in team:
		if is_in_sight(player.view_transform(), at, space, ignored, cover, top):
			return true
	return false


## Whether a cow at `at` shows any part of herself in this view.
static func is_in_sight(view: Transform3D, at: Vector3, space: PhysicsDirectSpaceState3D, ignored: Array[RID], cover: Callable = Callable(), top: float = 0.0) -> bool:
	var eye: Vector3 = view.origin
	var away: Vector3 = at - eye
	if away.length() > RANGE:
		return false
	var side: Vector3 = away.cross(Vector3.UP).normalized()
	var parts: Array[Vector2] = BODY.duplicate()
	if top > 0.0 and away.length() < TOP_RANGE:
		parts.append(Vector2(0.0, top))
	for part: Vector2 in parts:
		var point: Vector3 = at + side * part.x + Vector3.UP * part.y
		if (-view.basis.z).angle_to(point - eye) > VIEW_HALF_ANGLE:
			continue
		if cover.is_valid() and bool(cover.call(eye, point)):
			continue
		if is_clear(space, eye, point, ignored):
			return true
	return false


## Nothing that can be seen stands between the two. The invisible walls at the edge of a map and round the herd stop
## bodies, not eyes: they join `ignored` as they are met.
static func is_clear(space: PhysicsDirectSpaceState3D, eye: Vector3, point: Vector3, ignored: Array[RID]) -> bool:
	for _try: int in UNSEEN_WALLS:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, point, 1)
		ray.exclude = ignored
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty():
			return true
		if not is_unseen_wall(hit["collider"] as Node):
			return false
		ignored.append(hit["rid"])
	return false


static func is_unseen_wall(body: Node) -> bool:
	if body == null:
		return false
	return body.is_in_group(MapBounds.GROUP) or UNSEEN_NAMES.any(func(part: String) -> bool: return body.name.contains(part))
