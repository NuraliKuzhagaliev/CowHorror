class_name CashierStare
extends Node
## The cashier never blinks, and his head comes round half a second after it should. He looks at `at`, or, with nothing to
## look at, at whoever stands nearest before him. Every peer for itself.

const LATE: float = 0.5
const TWIST_MOST: float = deg_to_rad(72.0)
const PITCH_MOST: float = deg_to_rad(28.0)
## The turn itself is quick (radians a second).
const RATE: float = 5.0
const REACH: float = 5.5
const EYES: float = 1.62

## World; INF: whoever is nearest, when `follows`.
var at: Vector3 = Vector3.INF
var follows: bool = false

var _figure: Node3D
var _look: HeadLook
## [when, twist, pitch] still to come.
var _to_come: Array[Vector3] = []
var _clock: float = 0.0
var _goal: Vector2 = Vector2.ZERO


static func add_to(figure: Node3D, skeleton: Skeleton3D) -> CashierStare:
	var made: CashierStare = CashierStare.new()
	made.name = "Stare"
	made._figure = figure
	made._look = HeadLook.new()
	made._look.name = "HeadLook"
	# He is modelled with his face to +Z.
	made._look.flip_pitch = true
	skeleton.add_child(made._look)
	figure.add_child(made)
	return made


## At once, without the half second (he was put somewhere).
func settle() -> void:
	_to_come.clear()
	_goal = _wanted()
	_look.twist = _goal.x
	_look.pitch = _goal.y


func _process(delta: float) -> void:
	_clock += delta
	if not _figure.is_visible_in_tree():
		return
	var wanted: Vector2 = _wanted()
	_to_come.append(Vector3(_clock, wanted.x, wanted.y))
	while not _to_come.is_empty() and _clock - _to_come[0].x >= LATE:
		var due: Vector3 = _to_come.pop_front()
		_goal = Vector2(due.y, due.z)
	_look.twist = move_toward(_look.twist, _goal.x, RATE * delta)
	_look.pitch = move_toward(_look.pitch, _goal.y, RATE * delta)


func _wanted() -> Vector2:
	var goal: Vector3 = at if at.is_finite() or not follows else _nearest_eyes()
	if not goal.is_finite():
		return Vector2.ZERO
	var way: Vector3 = _figure.to_local(goal) - Vector3.UP * EYES
	var pitch: float = atan2(way.y, Vector2(way.x, way.z).length())
	return Vector2(clampf(atan2(way.x, way.z), -TWIST_MOST, TWIST_MOST), clampf(pitch, -PITCH_MOST, PITCH_MOST))


func _nearest_eyes() -> Vector3:
	var best: Vector3 = Vector3.INF
	for player: Player in Graybox.players(get_tree()):
		var eyes: Vector3 = player.view_transform().origin
		if eyes.distance_to(_figure.global_position) < minf(REACH, best.distance_to(_figure.global_position) if best.is_finite() else INF):
			best = eyes
	return best
