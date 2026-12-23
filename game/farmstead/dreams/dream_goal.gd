@abstract
class_name DreamGoal
extends Node3D
## The way out of a dream: one thing that calls the sleeper by light and sound. They go to it, it goes out and calls again
## from further on, and the last time it is the way out itself (`reached_end`). Each world has its own thing and one rule;
## who breaks the rule is thrown a step back, at most `DreamRules.MAX_SLIPS` times: whoever keeps at it wakes.
## On the sleeper's machine only, like the dream; the host is asked at the end (DreamDirector).

signal reached_end
## A sound or a shake of the picture (the names of DreamScares.happened).
signal happened(what: StringName, at: Vector3)
## The rule was broken: a step back.
signal slipped
## Nobody seems to know what to do.
signal hint_wanted(key: String)

const RADIUS: float = 1.9
## Further from it than this the ground there is taken away again: it calls from nearer.
const TOO_FAR: float = 44.0
const FADE_IN: float = 0.5
const HALO: float = 1.9

var world: DreamWorld
## How many of the marks have been reached.
var index: int = 0
var slips: int = 0
var is_over: bool = false
## The thing that calls now (null while its place is looked for) and the way to it.
var mark: Node3D
var way: PackedVector3Array = PackedVector3Array()
## Ticks its place has been looked for.
var looked_for: int = 0
## Since it began to call.
var age: float = 0.0
## The rule of the world counts (not yet while one walks behind the friends), and for how long it has for this mark.
var is_armed: bool = false
var rule_age: float = 0.0

var _path: DreamPath
var _slim: float = 1.0
var _light: OmniLight3D
var _halo: MeshInstance3D
var _energy: float = 1.0
var _heading: Vector3 = Vector3.FORWARD
var _call_in: float = 0.0
var _hint_in: float = DreamRules.HINT_AFTER
var _nearest: float = INF
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(in_world: DreamWorld, theme: StringName) -> DreamGoal:
	var goal: DreamGoal
	match theme:
		&"bridge":
			goal = DreamGoalFire.new()
		&"house":
			goal = DreamGoalDoor.new()
		&"field":
			goal = DreamGoalBell.new()
		_:
			goal = DreamGoalCamera.new()
	goal.name = "Goal"
	goal.world = in_world
	goal._rng.seed = in_world.scenery.seed_value
	return goal


# ---- what the worlds fill in ---------------------------------------------------------------------------------

## The key of the line that helps.
@abstract func hint_key() -> String


## The thing itself round the origin of `node`; the sleeper comes from +Z.
@abstract func _build(build: DreamBuilder, node: Node3D, is_last: bool) -> void


@abstract func _colour() -> Color


## The sound it calls with and the seconds between two calls.
@abstract func _call() -> StringName


@abstract func _call_every() -> float


## One tick of the world's own danger; true when the rule was broken.
@abstract func _is_broken(delta: float) -> bool


## How bright it burns now, 0 to 1.
func _burning() -> float:
	return 1.0


## How finely the ground is walked for its places.
func _cell() -> float:
	return DreamPath.CELL


## A step back leads to the mark before (not everywhere).
func _back() -> int:
	return 1


func _on_placed() -> void:
	pass


func _on_left() -> void:
	pass


# ---- the way -------------------------------------------------------------------------------------------------

func is_last() -> bool:
	return index >= DreamRules.GOAL_MARKS - 1


## The first one stands ahead of the sleeper's eyes.
func begin() -> void:
	_heading = world.walker.forward()
	_look_for_place()


## How far the sleeper is from it, or INF.
func distance() -> float:
	return _flat(mark.position - world.walker.position).length() if mark != null else INF


func _physics_process(delta: float) -> void:
	if is_over or world.walker == null or world.walker.frozen:
		return
	if _path != null:
		looked_for += 1
		if _path.advance():
			_take_place()
		return
	if mark == null:
		return
	age += delta
	_shine()
	if is_armed:
		_help(delta)
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = _call_every()
		happened.emit(_call(), mark.position + Vector3.UP * 1.4)
	var gap: float = distance()
	if gap < RADIUS:
		_reached()
	elif gap > TOO_FAR:
		_heading = _flat(mark.position - world.walker.position).normalized()
		_look_for_place()
	elif is_armed and slips < DreamRules.MAX_SLIPS:
		rule_age += delta
		if _is_broken(delta):
			_slip()


func _reached() -> void:
	if is_last():
		is_over = true
		reached_end.emit()
		return
	index += 1
	_hint_in = DreamRules.HINT_AFTER
	happened.emit(&"dark", mark.position)
	world.go_dark(0.8)
	# On, not back: but every time a little to a side, or it would be a walk along a line.
	_heading = _flat(mark.position - way[0]).normalized().rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7))
	_look_for_place()


func _slip() -> void:
	slips += 1
	index = maxi(index - _back(), 0)
	world.go_dark(1.4)
	happened.emit(&"jump", world.walker.position + world.walker.forward())
	slipped.emit()
	_heading = world.walker.forward()
	_look_for_place()


## The host did not let the sleeper go yet: the last one calls again.
func go_on() -> void:
	is_over = false
	if mark != null and distance() < RADIUS:
		_heading = world.walker.forward()
		_look_for_place()


func _take_place() -> void:
	if _path.leads_somewhere() or _slim < 0.5:
		_slim = 1.0
		_place(_path.way())
		_path = null
		return
	# Wedged between two things: again from where the feet are now, with a thinner body.
	_slim *= 0.8
	_path = DreamPath.create(world, world.walker.position, _heading, DreamRules.GOAL_STEP, _cell(), _slim)


func _look_for_place() -> void:
	_remove_mark()
	looked_for = 0
	_path = DreamPath.create(world, world.walker.position, _heading, DreamRules.GOAL_STEP, _cell())


func _remove_mark() -> void:
	if mark != null:
		_on_left()
		mark.queue_free()
	mark = null


func _place(found: PackedVector3Array) -> void:
	way = found
	age = 0.0
	rule_age = 0.0
	_nearest = INF
	_call_in = 0.0
	mark = Node3D.new()
	mark.name = "Mark%d" % index
	mark.position = way[-1]
	var from: Vector3 = _flat(way[maxi(way.size() - 2, 0)] - way[-1])
	mark.rotation.y = atan2(from.x, from.z)
	var build: DreamBuilder = DreamBuilder.new()
	_build(build, mark, is_last())
	build.commit(mark, DreamKit.materials())
	# Things of a dream that appear must not push anybody.
	for body: Node in mark.find_children("*", "StaticBody3D", true, false):
		body.free()
	_add_light()
	add_child(mark)
	_on_placed()


func _add_light() -> void:
	_energy = 5.0 if is_last() else 3.2
	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.7, 0.4)
	_light.light_color = _colour()
	_light.omni_range = 15.0
	_light.light_cull_mask = DreamBuilder.LAYER
	_light.layers = DreamBuilder.LAYER
	_light.light_energy = 0.0
	mark.add_child(_light)
	_halo = DreamGlow.halo(_colour(), HALO * (1.7 if is_last() else 1.0))
	_halo.position = Vector3(0.0, 1.5, 0.0)
	mark.add_child(_halo)
	if is_last():
		mark.add_child(DreamGlow.shaft(_colour().lerp(Color.WHITE, 0.6), 1.5, 16.0))


func _shine() -> void:
	var share: float = _burning() * clampf(age / FADE_IN, 0.0, 1.0)
	_light.light_energy = _energy * share
	_halo.scale = Vector3.ONE * maxf(share, 0.01)


## So long without coming nearer: the line that helps, and again after a while.
func _help(delta: float) -> void:
	var gap: float = distance()
	if gap < _nearest - 2.0:
		_nearest = gap
		_hint_in = maxf(_hint_in, DreamRules.HINT_AFTER * 0.5)
	_hint_in -= delta
	if _hint_in <= 0.0:
		_hint_in = DreamRules.HINT_AGAIN
		hint_wanted.emit(hint_key())


static func _flat(to: Vector3) -> Vector3:
	return Vector3(to.x, 0.0, to.z)
