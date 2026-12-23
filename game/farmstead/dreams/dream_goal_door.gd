class_name DreamGoalDoor
extends DreamGoal
## In the endless flat: a door that stands by itself, light round its edges, and bulbs that light the rooms on the way to
## it. Steps follow. Whoever turns round to them loses the door: it slams, and is a room further back.

const BULB_EVERY: float = 4.5
const STEP_EVERY: float = 0.85
## The first moments nobody is blamed for looking about.
const GRACE: float = 4.0
const LOOKING: float = 0.55
## Looking so straight back to where one came from, and along the way.
const BACK: float = -0.55
const NEAR_WAY: float = 2.5
const LEARNT_OVER: float = 1.2
const BEHIND: float = 3.2

var _looked_back: float = 0.0
var _step_in: float = 0.0
var _trail: Array[Node3D] = []
var _was: Vector3 = Vector3.INF
## Where the feet were going lately.
var _going: Vector3 = Vector3.ZERO


func hint_key() -> String:
	return "F2_DREAM_HINT_HOUSE"


func _colour() -> Color:
	return Color(1.0, 0.86, 0.6)


func _call() -> StringName:
	return &"door"


func _call_every() -> float:
	return 5.0


func _cell() -> float:
	return DreamPath.FINE


func _build(build: DreamBuilder, _node: Node3D, is_last_one: bool) -> void:
	for side: float in [-1.0, 1.0]:
		build.box(Vector3(side * 0.5, 0.0, -0.1), Vector3(side * 0.62, 2.2, 0.1), &"mat_wood_planks", 1.0, false)
		build.box(Vector3(side * 0.45, 0.0, -0.03), Vector3(side * 0.5, 2.1, 0.03), &"dream_bulb", 1.0, false)
	build.box(Vector3(-0.62, 2.12, -0.1), Vector3(0.62, 2.28, 0.1), &"mat_wood_planks", 1.0, false)
	build.box(Vector3(-0.5, 2.05, -0.03), Vector3(0.5, 2.12, 0.03), &"dream_bulb", 1.0, false)
	build.box(Vector3(-0.5, 0.0, -0.03), Vector3(0.5, 0.05, 0.03), &"dream_bulb", 1.0, false)
	if is_last_one:
		# It stands open, and there is only light in it.
		build.box(Vector3(-0.46, 0.04, -0.02), Vector3(0.46, 2.06, 0.02), &"dream_bulb", 1.0, false)
		build.box(Vector3(-0.5, 0.05, 0.05), Vector3(-0.45, 2.05, 0.95), &"mat_bloody_clothes", 1.0, false)
	else:
		build.box(Vector3(-0.45, 0.05, -0.04), Vector3(0.45, 2.05, 0.04), &"mat_bloody_clothes", 1.0, false)


## Bulbs on the way: whoever goes from light to light comes to the door.
func _on_placed() -> void:
	_looked_back = 0.0
	_going = Vector3.ZERO
	_was = Vector3.INF
	var since: float = 0.0
	for leg: int in way.size() - 1:
		var to: Vector3 = way[leg + 1] - way[leg]
		var along: float = BULB_EVERY - since
		while along < to.length():
			_bulb(way[leg] + to.normalized() * along)
			along += BULB_EVERY
		since = to.length() - (along - BULB_EVERY)


func _bulb(at: Vector3) -> void:
	var bulb: Node3D = Node3D.new()
	bulb.position = at
	var build: DreamBuilder = DreamBuilder.new()
	build.box(Vector3(-0.05, 2.2, -0.05), Vector3(0.05, 2.32, 0.05), &"dream_bulb", 1.0, false)
	build.box(Vector3(-0.01, 2.32, -0.01), Vector3(0.01, DreamHouse.HEIGHT, 0.01), &"mat_metal_rust", 1.0, false)
	build.commit(bulb, DreamKit.materials())
	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3.UP * 2.1
	light.light_color = _colour()
	light.light_energy = 0.9
	light.omni_range = 5.5
	light.light_cull_mask = DreamBuilder.LAYER
	light.layers = DreamBuilder.LAYER
	bulb.add_child(light)
	add_child(bulb)
	_trail.append(bulb)


func _on_left() -> void:
	for bulb: Node3D in _trail:
		bulb.queue_free()
	_trail.clear()


func _is_broken(delta: float) -> bool:
	var feet: Vector3 = world.walker.position
	if _was.is_finite():
		var moved: Vector3 = _flat(feet - _was)
		_going = _going.lerp(moved / delta, clampf(delta * 2.0, 0.0, 1.0))
		_follow_with_steps(delta, moved.length() / delta)
	_was = feet
	if rule_age < GRACE or distance() < 4.0 or not _is_looking_back(feet):
		_looked_back = maxf(_looked_back - delta, 0.0)
		return false
	_looked_back += delta
	return _looked_back > LOOKING


func _follow_with_steps(delta: float, speed: float) -> void:
	if speed < 0.5:
		return
	_step_in -= delta
	if _step_in <= 0.0:
		_step_in = STEP_EVERY
		happened.emit(&"steps", world.walker.position - world.walker.forward() * (BEHIND - 0.4 * index))


## Away from the door on the very way that leads to it, and back to where one was coming from. Who turns round because the
## way they took was wrong is not looking back.
func _is_looking_back(feet: Vector3) -> bool:
	var look: Vector3 = world.walker.forward()
	if _going.length() > LEARNT_OVER and look.dot(_going.normalized()) > 0.0:
		# Walking there, not looking: this way leads away, but it is walked with open eyes.
		return false
	var best: float = INF
	var onward: Vector3 = Vector3.ZERO
	for leg: int in way.size() - 1:
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(feet * Vector3(1.0, 0.0, 1.0), way[leg], way[leg + 1])
		var gap: float = _flat(near - feet).length()
		if gap < best:
			best = gap
			onward = (way[leg + 1] - way[leg]).normalized()
	return best < NEAR_WAY and look.dot(onward) < BACK
