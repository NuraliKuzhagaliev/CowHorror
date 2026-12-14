class_name LightFearZone
extends Node3D
## A circle of light the cow will not enter (docs/story/NEW_MECHANICS.md M17). Active while the tower's floodlights are on.
## The geometry (`blocks`, `project`) is done; WP-D makes Zorka's goal picking and fleeing use it.

const GROUP: StringName = &"light_fear_zones"
## A goal that would be inside the zone is moved this far beyond the edge (M17: the cow's reach is 1.5 m).
const MARGIN: float = 2.0
## A cow caught inside when the light comes on runs this far from its centre (M17).
const FLEE_DISTANCE: float = 40.0

@export var radius: float = 26.0
## Set by the power code: the zone only counts while true.
var active: bool = false


func _ready() -> void:
	add_to_group(GROUP)


## True when `point` is inside an active zone (height is ignored).
static func blocks(tree: SceneTree, point: Vector3) -> bool:
	return _zone_around(tree, point) != null


## `point` if it is free, else the nearest point `MARGIN` metres outside the zone it is in.
static func project(tree: SceneTree, point: Vector3) -> Vector3:
	var zone: LightFearZone = _zone_around(tree, point)
	if zone == null:
		return point
	var from: Vector3 = zone.global_position
	var away: Vector3 = Vector3(point.x - from.x, 0.0, point.z - from.z)
	if away.length() < 0.01:
		away = Vector3.RIGHT
	var edge: Vector3 = from + away.normalized() * (zone.radius + MARGIN)
	return Vector3(edge.x, point.y, edge.z)


## The active zone `point` is inside, or null.
static func zone_at(tree: SceneTree, point: Vector3) -> LightFearZone:
	return _zone_around(tree, point)


## Where a cow standing at `point` inside a zone runs to: `FLEE_DISTANCE` from the centre, straight away from it.
static func flee_point(tree: SceneTree, point: Vector3) -> Vector3:
	var zone: LightFearZone = _zone_around(tree, point)
	if zone == null:
		return point
	var from: Vector3 = zone.global_position
	var away: Vector3 = Vector3(point.x - from.x, 0.0, point.z - from.z)
	if away.length() < 0.01:
		away = Vector3.RIGHT
	var out: Vector3 = from + away.normalized() * maxf(FLEE_DISTANCE, zone.radius + MARGIN)
	return Vector3(out.x, point.y, out.z)


static func _zone_around(tree: SceneTree, point: Vector3) -> LightFearZone:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var zone: LightFearZone = node as LightFearZone
		if zone != null and zone.active:
			var from: Vector3 = zone.global_position
			if Vector2(point.x - from.x, point.z - from.z).length() < zone.radius:
				return zone
	return null
