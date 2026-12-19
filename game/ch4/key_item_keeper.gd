class_name KeyItemKeeper
extends Node
## Key items cannot be lost (docs/GDD.md section 11): one that lies out of reach for 30 s goes back to
## its home spot. Out of reach is under the world, or outside the fence.

const RETURN_SECONDS: float = 30.0
const CHECK_EVERY: float = 1.0
const BELOW: float = -8.0
## The cellar pit is below the ground on purpose.
const CELLAR: AABB = AABB(Vector3(23.0, -6.0, -55.0), Vector3(22.0, 8.0, 26.0))
const CHUTE: AABB = AABB(Vector3(15.0, -6.0, -52.0), Vector3(10.0, 8.0, 4.0))

## Set by a level with another map: func(at: Vector3) -> bool in place of `is_out_of_reach`.
var out_of_reach: Callable = Callable()

## item -> [home position, seconds out of reach]
var _homes: Dictionary[WorldItem, Array] = {}
var _clock: float = 0.0


## Host only: keep this item safe.
func guard(item: WorldItem) -> void:
	_homes[item] = [item.global_position, 0.0]


## Where an item is when it has been somewhere unreachable.
static func is_out_of_reach(at: Vector3) -> bool:
	if CELLAR.has_point(at) or CHUTE.has_point(at):
		return false
	var beyond: bool = absf(at.x) > FarmLayout.FENCE_X + 2.0 or at.z < FarmLayout.FENCE_Z_NORTH - 2.0 or at.z > FarmLayout.FENCE_Z_SOUTH + 40.0
	return at.y < BELOW or beyond


func _is_lost(at: Vector3) -> bool:
	return bool(out_of_reach.call(at)) if out_of_reach.is_valid() else is_out_of_reach(at)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = CHECK_EVERY
	for item: WorldItem in _homes.keys():
		_check(item, CHECK_EVERY)


## A guarded item's home is where it was first guarded (its seeded spot is set before the first check).
func home_of(item: WorldItem) -> Vector3:
	return _homes[item][0]


func _check(item: WorldItem, seconds: float) -> void:
	if not is_instance_valid(item) or item.state != WorldItem.State.IN_WORLD or not _is_lost(item.global_position):
		if _homes.has(item):
			_homes[item][1] = 0.0
		return
	_homes[item][1] += seconds
	if _homes[item][1] >= RETURN_SECONDS:
		_homes[item][1] = 0.0
		item.release(_homes[item][0], Vector3.ZERO)
