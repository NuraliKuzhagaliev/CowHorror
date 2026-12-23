class_name DreamGoalBell
extends DreamGoal
## In the corn: a cow bell on a scarecrow, and a thin light over it that is seen above the rows. Nobody may run: running
## rustles, the thing in the corn hears it and comes, and the bell rings somewhere else.

const HEARD_AFTER: float = 2.6
const FORGOTTEN: float = 0.6
const RUNNING: float = 4.1

var _rustled: float = 0.0
var _was: Vector3 = Vector3.INF


func hint_key() -> String:
	return "F2_DREAM_HINT_FIELD"


func _colour() -> Color:
	return Color(0.75, 0.86, 1.0)


func _call() -> StringName:
	return &"goal_bell"


func _call_every() -> float:
	return 1.9


## The bell rings somewhere else, but no step is lost.
func _back() -> int:
	return 0


func _build(build: DreamBuilder, node: Node3D, is_last_one: bool) -> void:
	DreamScenery.scarecrow(build, Vector3.ZERO)
	build.box(Vector3(0.62, 1.3, -0.12), Vector3(0.86, 1.6, 0.12), &"mat_metal_rust", 1.0, false)
	build.box(Vector3(0.73, 1.6, -0.01), Vector3(0.75, 1.78, 0.01), &"mat_hay", 1.0, false)
	if not is_last_one:
		node.add_child(DreamGlow.shaft(_colour(), 0.45, 30.0))


func _on_placed() -> void:
	_rustled = 0.0
	_was = Vector3.INF


func _is_broken(delta: float) -> bool:
	var feet: Vector3 = world.walker.position
	var speed: float = _flat(feet - _was).length() / delta if _was.is_finite() else 0.0
	_was = feet
	var before: float = _rustled
	_rustled = maxf(_rustled + (delta if speed > RUNNING else -FORGOTTEN * delta), 0.0)
	# Half-way it answers: there is time to stop.
	if before < HEARD_AFTER / 2.0 and _rustled >= HEARD_AFTER / 2.0:
		happened.emit(&"corn", feet - world.walker.forward() * 6.0)
	return _rustled > HEARD_AFTER
