class_name FarmPlaces
extends RefCounted
## What people call the places of the farm, for the lines of the notebook ("Fan belt: by the cowshed"). Pure: a point in, the
## key of its name out.

## Room (`RoomPlans.FARM`) -> its name. Two rooms of one building may have one name.
const ROOMS: Dictionary[StringName, String] = {
	&"cellar": "FST_AT_CELLAR", &"house_ground": "FST_AT_DOWNSTAIRS", &"house_up": "FST_AT_UPSTAIRS", &"barn": "FST_AT_BARN",
	&"hayloft": "FST_AT_HAY_BARN", &"cowshed": "FST_AT_COWSHED", &"cowshed_loft": "FST_AT_COWSHED", &"garage": "FST_AT_GARAGE",
	&"hangar": "FST_AT_HANGAR", &"slaughterhouse": "FST_AT_SLAUGHTER",
}
## Under the ground: the basement of the slaughterhouse (x, z); all the rest are the tunnels.
const BASEMENT: Rect2 = Rect2(77.5, -99.0, 17.0, 13.0)
const UNDER: float = -1.0
## Out in the yard a thing lies by whatever is nearest (x, z).
const BESIDE: Dictionary[String, Rect2] = {
	"FST_BY_HOUSE": Rect2(47.0, -58.0, 25.0, 26.0), "FST_BY_BARN": Rect2(9.0, -72.5, 14.0, 9.0),
	"FST_BY_HAY_BARN": Rect2(10.0, -34.5, 14.2, 9.0), "FST_BY_COWSHED": Rect2(32.1, -38.0, 11.8, 33.9),
	"FST_BY_GARAGE": Rect2(89.0, -72.9, 10.0, 6.4), "FST_BY_HANGAR": Rect2(99.9, -29.9, 34.1, 23.8),
	"FST_BY_SLAUGHTER": Rect2(80.0, -96.9, 12.0, 8.9), "FST_BY_SILO": Rect2(110.0, -94.5, 5.0, 5.0),
	"FST_BY_COMBINE": Rect2(32.7, -93.7, 10.0, 6.8), "FST_BY_GATE": Rect2(138.0, -74.0, 2.0, 8.0),
	"FST_BY_FENCE_HOLE": Rect2(75.0, -1.5, 2.0, 1.5),
}
const BY_THE_BOARD: String = "FST_BY_BOARD"


## The name of the place this point is in or by. Never "".
static func name_at(point: Vector3) -> String:
	if point.y < UNDER and not _room("cellar").has_point(point):
		return "FST_AT_BASEMENT" if BASEMENT.has_point(Vector2(point.x, point.z)) else "FST_AT_TUNNELS"
	for plan: Array in RoomPlans.FARM:
		if ROOMS.has(StringName(plan[0] as String)) and AABB(plan[1] as Vector3, (plan[2] as Vector3) - (plan[1] as Vector3)).has_point(point):
			return ROOMS[StringName(plan[0] as String)]
	var nearest: String = ""
	for called: String in BESIDE:
		if nearest == "" or gap_to(BESIDE[called], point) < gap_to(BESIDE[nearest], point):
			nearest = called
	return nearest


static func gap_to(ground: Rect2, point: Vector3) -> float:
	var at: Vector2 = Vector2(point.x, point.z)
	return at.distance_to(at.clamp(ground.position, ground.end))


static func _room(called: String) -> AABB:
	for plan: Array in RoomPlans.FARM:
		if plan[0] == called:
			return AABB(plan[1] as Vector3, (plan[2] as Vector3) - (plan[1] as Vector3))
	return AABB()


## Every name there is, for the tests of the texts.
static func names() -> Array[String]:
	var found: Array[String] = [BY_THE_BOARD, "FST_AT_BASEMENT", "FST_AT_TUNNELS"]
	for called: String in ROOMS.values() + BESIDE.keys():
		if not found.has(called):
			found.append(called)
	return found
