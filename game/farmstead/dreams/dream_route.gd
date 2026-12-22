class_name DreamRoute
extends RefCounted
## The way one of the friends takes at the start of a dream, and where they are lost from sight.

var points: PackedVector3Array = PackedVector3Array()
var delay: float = 0.0
var speed: float = 1.9
## They end behind this thing (a pillar, a trunk), on the side away from the sleeper; radius 0 = nothing to hide behind.
var behind: Vector3 = Vector3.ZERO
var behind_radius: float = 0.0
## They end by walking into the corn.
var into_corn: bool = false


static func create(way: Array[Vector3], wait: float, pace: float) -> DreamRoute:
	var route: DreamRoute = DreamRoute.new()
	route.points = PackedVector3Array(way)
	route.delay = wait
	route.speed = pace
	return route


func hidden_behind(what: Vector3, radius: float) -> DreamRoute:
	behind = what
	behind_radius = radius
	return self


func lost_in_corn() -> DreamRoute:
	into_corn = true
	return self


## The same way for one who follows a little later.
func followed(later: float, aside: Vector3) -> DreamRoute:
	var route: DreamRoute = DreamRoute.new()
	route.points = points.duplicate()
	route.points[0] += aside
	route.delay = delay + later
	route.speed = speed
	route.behind = behind
	route.behind_radius = behind_radius
	route.into_corn = into_corn
	return route
