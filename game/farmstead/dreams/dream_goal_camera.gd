class_name DreamGoalCamera
extends DreamGoal
## By the dry trees: Arman's camera on its tripod records, its red lamp blinks and it beeps. A tall shadow comes after the
## sleeper, slower than one walks and only while nobody looks at it: whoever stands about without looking round is
## reached, and is a camera further back.

const APPEARS_AFTER: float = 5.0
const APPEARS_AT: float = 15.0
const SPEED: float = 1.7
const FASTER: float = 0.2
const TOUCH: float = 1.1
## It is held by a look this near the middle of the picture.
const HELD: float = 0.55

var _shadow: DreamFigure


func hint_key() -> String:
	return "F2_DREAM_HINT_TREE"


func _colour() -> Color:
	return Color(1.0, 0.12, 0.08)


func _call() -> StringName:
	return &"beep"


func _call_every() -> float:
	return 2.4


## The lamp blinks as a recording one does.
func _burning() -> float:
	return 1.0 if fmod(age, 1.2) < 0.75 else 0.25


func _build(build: DreamBuilder, node: Node3D, is_last_one: bool) -> void:
	DreamScenery.tripod(build, Vector3.ZERO)
	build.box(Vector3(-0.05, 1.33, 0.07), Vector3(0.05, 1.43, 0.12), &"dream_bulb", 1.0, false)
	# The lamp itself is hidden by the friends and the trunks at first.
	if not is_last_one:
		var column: MeshInstance3D = DreamGlow.shaft(_colour(), 0.22, 30.0)
		column.position.y += 1.9
		node.add_child(column)


func _on_left() -> void:
	if _shadow != null:
		_shadow.queue_free()
	_shadow = null


func _is_broken(delta: float) -> bool:
	if _shadow == null:
		if rule_age > APPEARS_AFTER:
			_come()
		return false
	var to: Vector3 = _flat(world.walker.position - _shadow.position)
	var is_held: bool = world.walker.forward().dot(-to.normalized()) > HELD and world.sees(_shadow.position)
	var speed: float = 0.0 if is_held else SPEED + FASTER * index
	_shadow.pace(speed)
	if not is_held:
		_shadow.position += to.normalized() * minf(speed * delta, to.length())
		_shadow.face(to)
	return to.length() < TOUCH


func _come() -> void:
	_shadow = DreamFigure.shadow()
	_shadow.position = _flat(world.walker.position - world.walker.forward() * APPEARS_AT)
	add_child(_shadow)
	_shadow.pace(0.0)
	happened.emit(&"breath", _shadow.position + Vector3.UP * 1.6)
