class_name DreamFrightFilm
extends DreamFright
## By the trees: Arman's cameras are running. When they walk on from a right one they are seen for a second as it films them,
## from behind, and they are not alone in the picture. Every second right camera, and the one behind them is nearer each time;
## at the third he turns round to the lens.

const EVERY: int = 2
## So soon after the mark, and no later.
const AFTER: Vector2 = Vector2(2.2, 8.0)
const FAR: Vector2 = Vector2(3.4, 16.0)
const LASTS: float = 1.15
const LAST_LASTS: float = 1.5
## How far behind them he stands in each picture (below 0: out there before them), and how far aside.
const STANDS: Array[Vector2] = [Vector2(-7.0, 1.7), Vector2(2.0, 0.75), Vector2(0.85, 0.3)]
const TURNS_AT: float = 0.8
const HOLDS: float = 0.55
const VIEW: float = 34.0
## So far from the lens his skull is: it looks through a longer glass than an eye.
const FACE_AT: float = 1.15
const HIGH: float = 1.5

var _stage: int = 0
var _reached: int = 0
var _since: float = -1.0
var _mark: DreamMark
var _self: DreamFigure
var _one: DreamCreature
var _camera: Camera3D
var _lamp: OmniLight3D
var _lunge: DreamLunge


func prepare() -> void:
	_self = hide_away(DreamFigure.friend(own)) as DreamFigure
	_self.show_on(DOUBLES)
	_self.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_one = hide_away(DreamCreature.new()) as DreamCreature
	for mesh: Node in _one.find_children("*", "VisualInstance3D", true, false):
		(mesh as VisualInstance3D).layers = DOUBLES
	_camera = Camera3D.new()
	_camera.fov = VIEW
	_camera.cull_mask = DreamBuilder.LAYER | DOUBLES
	_camera.environment = world.walker.camera.environment
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(0.9, 0.96, 1.0)
	_lamp.light_energy = 1.6
	_lamp.omni_range = 16.0
	_lamp.light_cull_mask = DreamBuilder.LAYER | DOUBLES
	_lamp.layers = DreamBuilder.LAYER | DOUBLES
	_lamp.visible = false
	_camera.add_child(_lamp)
	_lunge = DreamLunge.create(world, _one, FACE_AT)
	_lunge.camera = _camera
	add_child(_lunge)


func on_reached(is_right: bool) -> void:
	if _mark != null and is_instance_valid(_mark):
		_mark.is_kept = false
	_mark = null
	if not is_right:
		return
	_reached += 1
	if _reached % EVERY == 0:
		_mark = (way as DreamWayOpen).last_right
		if _mark == null:
			return
		_mark.is_kept = true
		_since = 0.0


func is_urgent() -> bool:
	return _mark != null


func is_done() -> bool:
	return _stage >= STANDS.size()


func _physics_process(delta: float) -> void:
	if _since >= 0.0:
		_since += delta


func may_begin() -> bool:
	if _mark == null or not is_instance_valid(_mark) or _since < AFTER.x:
		return false
	if _since > AFTER.y:
		_mark.is_kept = false
		_mark = null
		return false
	var far: float = gap(_mark.position)
	return far > FAR.x and far < FAR.y and facing(_mark.position) < 0.2 and world.is_clear(_lens(), eyes())


func _lens() -> Vector3:
	return _mark.position + Vector3.UP * HIGH + (feet() - _mark.position).normalized() * 0.45


func begin() -> void:
	ears.silence(LASTS + 0.6)
	ears.play(&"servo", eyes())
	var to: Vector3 = (_mark.position - feet()).normalized()
	var stands: Vector2 = STANDS[_stage]
	_camera.position = _lens()
	show_at(_self, feet(), world.walker.forward())
	var at: Vector3 = feet() + to * minf(stands.x, gap(_mark.position) - 1.8) + Vector3(to.z, 0.0, -to.x) * stands.y
	show_at(_one, at, feet() - at)
	_film()
	_lamp.visible = true
	_camera.make_current()
	screen.set_shader_parameter(&"tape", 1.0)


func _film() -> void:
	_self.position = feet()
	_self.rotation.y = world.walker.rotation.y
	_self.pace(DreamWay.flat(world.walker.velocity).length())
	_camera.look_at(world.to_global(feet() + Vector3.UP * 1.15))


func advance(_delta: float) -> bool:
	_film()
	if _stage < STANDS.size() - 1:
		return clock >= LASTS
	if clock >= TURNS_AT and not has_struck:
		strike(_lunge, _one.position + Vector3.UP * 1.8, HOLDS, 1.2, Hit.IRON)
	return clock >= LAST_LASTS


func leave() -> void:
	_stage += 1
	_lunge.stop()
	put_away(_self)
	put_away(_one)
	_lamp.visible = false
	screen.set_shader_parameter(&"tape", 0.0)
	world.walker.camera.make_current()
	if _mark != null and is_instance_valid(_mark):
		_mark.is_kept = false
	_mark = null
