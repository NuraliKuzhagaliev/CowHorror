class_name SteppeDog
extends RefCounted
## The fed dog on the river road at night: it starts beside the last bike, goes with them to the tree and back, and when
## she runs them down the road it runs ahead of everybody to the edge of the corn. It does not go in: it sits beside the
## way in, whines, and they pass it. That is where its way ends.

## Where it starts: behind the last of them and beside the road's middle; how far beside the way it runs and waits.
const START: Vector3 = Vector3(-3.0, 0.0, 1.2)
const BESIDE_ROAD: float = 2.2
const BESIDE_ENTRY: float = 5.0
const BEFORE_CORN: float = 2.0


static func create(level: Node3D, steppe: Node3D, story: SteppeStory) -> StrayDog:
	var start: Vector3 = SteppeKit.marker(steppe, "spawn_loc03") + START
	var dog: StrayDog = StrayDog.join(level, start, PI / 2.0)
	dog.escape = way_out(steppe, start)
	dog.danger = func() -> bool: return story.chase != null and story.chase.phase != SteppeChase.Phase.READY
	return dog


## Along the road to the turn, down to the corn and to the side of the way in.
static func way_out(steppe: Node3D, start: Vector3) -> PackedVector3Array:
	var turn: Vector3 = SteppeKit.marker(steppe, "trigger_turn_right_field")
	var entry: Vector3 = SteppeKit.marker(steppe, "trigger_field_enter")
	var into: Vector3 = ((entry - turn) * Vector3(1.0, 0.0, 1.0)).normalized()
	var aside: Vector3 = into.cross(Vector3.UP)
	return [
		Vector3(start.x, start.y, turn.z + BESIDE_ROAD), turn + Vector3(-BESIDE_ROAD, 0.0, BESIDE_ROAD),
		entry - into * BEFORE_CORN * 2.0 + aside * BESIDE_ENTRY * 0.5, entry - into * BEFORE_CORN + aside * BESIDE_ENTRY,
	]
