class_name EscalationTracker
extends RefCounted
## Escalation (docs/GDD.md 9.1 rule 5, 9.2, 9.3, docs/MECHANICS_AUDIT.md MA-10). It follows ESCAPES
## (a chase that ended by give-up while the target is alive), never deaths, per zone:
##   - after 2 escapes in the same zone the cow headbutts a hiding spot she SAW a player enter;
##   - after 2 escapes the farmer checks one spot per search even on a weak (stale) cue;
##   - weak barriers break only in chapter 3 (the village), rams of the car happen only in chapter 2 (the chase).
## Everything is capped per chapter and reset when the chapter changes. Pure data, host only.

const ESCAPES_FOR_ESCALATION: int = 2
const MAX_HEADBUTTS_PER_CHAPTER: int = 3
const MAX_WEAK_CHECKS_PER_CHAPTER: int = 3
const FIRST_ESCALATION_CHAPTER: int = 3
const BARRIER_CHAPTER: int = 3
const RAM_CHAPTER: int = 2
## Zones of the default grid when a level gives no patrol points (metres).
const GRID_SIZE: float = 30.0

## The chapter being played (MonsterDirector keeps it from ChapterDirector).
var chapter: int = FIRST_ESCALATION_CHAPTER
## A level may set its own zone naming: func(position: Vector3) -> String. Empty = default.
var zone_resolver: Callable = Callable()
var headbutts_used: int = 0
var weak_checks_used: int = 0

var _escapes: Dictionary[String, int] = {}


## The zone name of a world position: the level's resolver, else the nearest patrol point, else a grid cell.
func zone_of(tree: SceneTree, position: Vector3) -> String:
	if zone_resolver.is_valid():
		return str(zone_resolver.call(position))
	var best: String = ""
	var best_gap: float = INF
	var points: Array[Node] = tree.get_nodes_in_group(&"patrol_points")
	points.append_array(tree.get_nodes_in_group(&"zorka_points"))
	for node: Node in points:
		var at: Vector3 = (node as Node3D).global_position
		var gap: float = Vector2(at.x - position.x, at.z - position.z).length()
		if gap < best_gap:
			best_gap = gap
			best = "p%d_%d" % [roundi(at.x), roundi(at.z)]
	if best != "":
		return best
	return "g%d_%d" % [floori(position.x / GRID_SIZE), floori(position.z / GRID_SIZE)]


## An escape happened in this zone. Returns how many there are now.
func record_escape(zone: String) -> int:
	_escapes[zone] = _escapes.get(zone, 0) + 1
	return _escapes[zone]


func escapes_in(zone: String) -> int:
	return _escapes.get(zone, 0)


func is_escalated(zone: String) -> bool:
	return chapter >= FIRST_ESCALATION_CHAPTER and escapes_in(zone) >= ESCAPES_FOR_ESCALATION


func can_headbutt(zone: String) -> bool:
	return is_escalated(zone) and headbutts_used < MAX_HEADBUTTS_PER_CHAPTER


## Call after the cow really went for the spot.
func commit_headbutt() -> void:
	headbutts_used += 1


func weak_cue_checks_left() -> int:
	return maxi(MAX_WEAK_CHECKS_PER_CHAPTER - weak_checks_used, 0)


func can_weak_check(zone: String) -> bool:
	return is_escalated(zone) and weak_cue_checks_left() > 0


func commit_weak_check() -> void:
	weak_checks_used += 1


## Level hook: whether a marked weak barrier gives way to the cow now (chapter 3 only).
func can_break_weak_barriers() -> bool:
	return chapter == BARRIER_CHAPTER


## Level hook: whether the cow rams the car (chapter 2 only).
func can_ram() -> bool:
	return chapter == RAM_CHAPTER


## A new chapter: every counter starts again.
func reset(new_chapter: int) -> void:
	chapter = new_chapter
	_escapes.clear()
	headbutts_used = 0
	weak_checks_used = 0
