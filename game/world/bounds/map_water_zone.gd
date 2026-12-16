class_name MapWaterZone
extends Resource
## Deep water (or any pit nobody can walk out of) seen from above. Whoever goes deeper than `wade_depth` below the
## surface is brought back to the shore by `MapBounds`. There is no swimming in the game.

## World x/z rectangle (position = min corner, y of the Rect2 is world z).
@export var area: Rect2
## World height of the water surface.
@export var surface_y: float = 0.0
## How deep the feet may go before the body is brought back.
@export var wade_depth: float = 0.3
## True: always return to `return_to`. False: return to the last dry spot the body stood on.
@export var has_return_point: bool = false
@export var return_to: Vector3 = Vector3.ZERO


func covers(point: Vector3) -> bool:
	return area.has_point(Vector2(point.x, point.z))


## Feet deeper than the wading depth.
func is_too_deep(point: Vector3) -> bool:
	return covers(point) and point.y < surface_y - wade_depth


## Low enough to be in or right by the water: such a place is never remembered as a safe one.
func is_wet(point: Vector3) -> bool:
	return covers(point) and point.y < surface_y + wade_depth
