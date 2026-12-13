class_name FarmZorka
extends Zorka
## Zorka on the farm: the same cow, but her patrol and backstage points follow the zones the story
## allows (only the yard at first, never the house) and she walks on her own navigation map.

const POINTS: StringName = &"zorka_points"
const BACKSTAGE: StringName = &"zorka_backstage"

var zones: Array[StringName] = Ch4Rules.ZORKA_ZONES_EARLY
var nav_map: RID


func _ready() -> void:
	saves_in_checkpoint = false
	super._ready()
	if nav_map.is_valid():
		_agent.set_navigation_map(nav_map)


func _pick_patrol_goal() -> void:
	var candidates: Array[Node3D] = ZoneRoute.points(get_tree(), POINTS, zones)
	if candidates.is_empty():
		_goal = global_position
		return
	_goal = candidates[_rng.randi() % candidates.size()].global_position


func patrol_towards(position_hint: Vector3) -> void:
	if state != State.PATROL:
		return
	_goal = ZoneRoute.nearest(ZoneRoute.points(get_tree(), POINTS, zones), position_hint, _goal)
	_patrol_until = 0.0


func _farthest_patrol_point() -> Vector3:
	return ZoneRoute.farthest_from_players(get_tree(), ZoneRoute.points(get_tree(), POINTS, zones), global_position)


func _backstage_point() -> Vector3:
	return ZoneRoute.hidden_point(self, BACKSTAGE, global_position)
