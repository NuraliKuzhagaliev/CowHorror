class_name KeyItemGuard
extends Node
## A key item that ends up where nobody can reach it returns to its home after 30 s
## (docs/CHAPTERS_SPEC.md section 2, rule 9). Host only.

const FLOOR_Y: float = -3.0
const MIN_BOUNDS: Vector3 = Vector3(-440.0, FLOOR_Y, -1620.0)
const MAX_BOUNDS: Vector3 = Vector3(440.0, 40.0, 80.0)

var _homes: Dictionary[WorldItem, Vector3] = {}
var _lost_for: Dictionary[WorldItem, float] = {}


## True for a point nobody can walk to: below the canal floor or outside the level.
static func is_lost(at: Vector3) -> bool:
	return at.y < FLOOR_Y or at.x < MIN_BOUNDS.x or at.x > MAX_BOUNDS.x or at.z < MIN_BOUNDS.z or at.z > MAX_BOUNDS.z or at.y > MAX_BOUNDS.y


func watch(item: WorldItem, home: Vector3) -> void:
	_homes[item] = home


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for item: WorldItem in _homes.keys():
		if not is_instance_valid(item) or item.state != WorldItem.State.IN_WORLD or not is_lost(item.global_position):
			_lost_for.erase(item)
			continue
		_lost_for[item] = _lost_for.get(item, 0.0) + delta
		if _lost_for[item] >= Ch3Rules.RECOVERY_SECONDS:
			_lost_for.erase(item)
			item.release(_homes[item], Vector3.ZERO)
