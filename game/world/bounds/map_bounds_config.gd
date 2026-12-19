class_name MapBoundsConfig
extends Resource
## The numbers of one level's map bounds (docs/MAP_RULES.md). A new map only needs a new file of these.

## The drawn map seen from above, as (world x, world z) corners in order (either way round). A loose outline.
@export var outline: PackedVector2Array = PackedVector2Array()
## Further playable areas with no ground between them and the first (a level with a cut from one place to another).
@export var extra_outlines: Array[PackedVector2Array] = []
## Extra room added around the outline (metres).
@export var margin: float = 0.0
## Anything below this height has left the map (the lowest floor of the game is the riverbed at -6 m).
@export var kill_y: float = -12.0
## Thick enough that nothing at 20 m/s (0.33 m per physics tick) gets through.
@export var wall_thickness: float = 4.0
## The invisible wall runs from `kill_y` up to this height.
@export var wall_top: float = 60.0
## The screen starts to darken this close to the wall (0 = no hint).
@export var edge_warning: float = 8.0
## Pushing a movement key this long without getting anywhere, while boxed in, counts as stuck.
@export var stuck_seconds: float = 4.0
## Used when the level has no `spawn_point` and nothing safe is remembered yet.
@export var fallback_spawn: Vector3 = Vector3(0.0, 0.5, 9.0)
@export var water: Array[MapWaterZone] = []
## A landing after a fall of more than this many metres kills (0 = falls are harmless on this map).
@export var lethal_fall: float = 0.0
## Places one only gets to by falling and never gets out of (under a bridge): who is in one is dead at once, a bicycle
## or an item in one comes back to where it last stood.
@export var deadly: Array[AABB] = []


func is_deadly(point: Vector3) -> bool:
	return deadly.any(func(place: AABB) -> bool: return place.has_point(point))


## The line the invisible walls stand on.
func ring() -> PackedVector2Array:
	if is_zero_approx(margin) or outline.size() < 3:
		return outline
	var best: PackedVector2Array = outline
	var best_size: float = 0.0
	for polygon: PackedVector2Array in Geometry2D.offset_polygon(outline, margin, Geometry2D.JOIN_MITER):
		var box: Rect2 = _box_of(polygon)
		if box.get_area() > best_size:
			best_size = box.get_area()
			best = polygon
	return best


static func _box_of(polygon: PackedVector2Array) -> Rect2:
	var box: Rect2 = Rect2(polygon[0], Vector2.ZERO)
	for corner: Vector2 in polygon:
		box = box.expand(corner)
	return box
