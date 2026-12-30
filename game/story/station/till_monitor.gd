class_name TillMonitor
extends Node3D
## The little black and white monitor in the corner over the till: the shop from its ceiling, and one sees oneself in it. While
## nobody is at the till, whoever looks at it for more than a second sees a man standing behind the last row; there is
## nobody when they turn round, and the next time they look he is a row nearer. The third time he stands behind them. When the
## cashier takes their money, there is no cashier on it. The man is only on this screen, and only for the one who looks: each
## player's machine has its own. The camera runs at a few frames a second and only while somebody looks its way.

enum Shows { HALL, TILL, DARK }

const LOOK: Shader = preload("res://game/story/station/till_monitor.gdshader")
const AT: Vector3 = Vector3(1582.75, 11.42, -98.75)
const SCREEN: Vector2 = Vector2(0.8, 0.6)
const BOX: Vector3 = Vector3(0.92, 0.72, 0.5)
const FACES: Vector3 = Vector3(1579.6, 10.7, -101.4)
const SIZE: Vector2i = Vector2i(192, 144)
const FRAMES_A_SECOND: float = 4.0
## From here on nobody can make out what is on it (metres), and this near the line of sight it is being looked at (radians).
const REACH: float = 9.0
const GAZE: float = deg_to_rad(13.0)
## The hall as the lens has it: from, to; then the till.
const EYES: Dictionary[Shows, Array] = {
	Shows.HALL: [Vector3(1582.4, 12.0, -98.5), Vector3(1577.3, 9.9, -102.0), 66.0],
	Shows.TILL: [Vector3(1579.6, 11.95, -98.9), Vector3(1582.5, 10.0, -100.2), 74.0],
}
## Seconds of looking until he is seen; he has been seen when he was there this long.
const SEEN_AFTER: float = 1.0
const HELD_FOR: float = 0.5
## Where he stands: behind the last row, a row nearer. The third time he is behind whoever looks, this far.
const PLACES: PackedVector3Array = [Vector3(1574.0, 9.19, -103.6), Vector3(1577.3, 9.19, -102.6)]
const BEHIND: float = 0.75
## Only this camera draws him.
const MAN_LAYER: int = 1 << 21
## What the cashier is drawn on while the monitor must not have him: every other camera has it.
const HIS_LAYER: int = 1 << 15

var shows: Shows = Shows.HALL
## How often the man has been seen here (0 to 3).
var seen: int = 0

var _station: Node3D
var _view: SubViewport
var _camera: Camera3D
var _paint: ShaderMaterial
var _man: Node3D
var _since_frame: float = 1.0
var _gazed: float = 0.0
var _stood: float = 0.0


static func create(station: Node3D) -> TillMonitor:
	var made: TillMonitor = TillMonitor.new()
	made.name = "TillMonitor"
	made._station = station
	station.add_child(made)
	return made


func _ready() -> void:
	position = AT
	look_at(_station.to_global(FACES), Vector3.UP, true)
	var case: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = BOX
	var plastic: StandardMaterial3D = StandardMaterial3D.new()
	plastic.albedo_color = Color(0.13, 0.125, 0.12)
	plastic.roughness = 1.0
	box.material = plastic
	case.mesh = box
	case.position.z = -BOX.z * 0.5
	add_child(case)
	var arm: MeshInstance3D = MeshInstance3D.new()
	var rod: BoxMesh = BoxMesh.new()
	rod.size = Vector3(0.05, 0.4, 0.05)
	rod.material = plastic
	arm.mesh = rod
	arm.position = Vector3(0.0, 0.52, -BOX.z * 0.6)
	add_child(arm)
	var glass: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = SCREEN
	_paint = ShaderMaterial.new()
	_paint.shader = LOOK
	quad.material = _paint
	glass.mesh = quad
	glass.position.z = 0.006
	add_child(glass)
	_view = StationView.make(self, SIZE, StationView.plain_air(Color(0.8, 0.85, 0.9), 0.28), 1048575 & ~HIS_LAYER | OwnBodyLook.WHOLE_BODY_LAYER | MAN_LAYER)
	_camera = _view.get_node(^"Camera") as Camera3D
	_camera.far = 22.0
	_paint.set_shader_parameter(&"view", _view.get_texture())
	_make_man()
	show_as(Shows.HALL)


## The same man, standing with his arms down.
func _make_man() -> void:
	_man = CashierFace.model().instantiate() as Node3D
	_man.name = "ManOnTheScreen"
	_man.visible = false
	_station.add_child.call_deferred(_man)
	for node: Node in _man.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.layers = MAN_LAYER
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if CashierFace.SCREAM_PARTS.has(String(mesh.name)):
			mesh.visible = false
	var clips: AnimationPlayer = _man.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	clips.play(CashierNpc.CLIP_IDLE)
	clips.advance(0.0)
	clips.pause()


func show_as(what: Shows) -> void:
	shows = what
	_paint.set_shader_parameter(&"power", 0.0 if what == Shows.DARK else 1.0)
	if what != Shows.HALL:
		_forget_him()
	if what == Shows.DARK:
		return
	var eye: Array = EYES[what]
	_camera.global_position = _station.to_global(eye[0])
	_camera.look_at(_station.to_global(eye[1]))
	_camera.fov = eye[2]
	_since_frame = 1.0


func is_him_shown() -> bool:
	return _man.visible


func _process(delta: float) -> void:
	if shows == Shows.DARK:
		return
	var eyes: Camera3D = get_viewport().get_camera_3d()
	if eyes == null or not is_visible_in_tree():
		return
	var way: Vector3 = global_position - eyes.global_position
	var angle: float = (-eyes.global_basis.z).angle_to(way)
	if way.length() > REACH or angle > deg_to_rad(62.0):
		_look_away()
		return
	if shows == Shows.HALL:
		_haunt(eyes, angle < GAZE, delta)
	_since_frame += delta
	if _since_frame >= 1.0 / FRAMES_A_SECOND:
		_since_frame = 0.0
		var heads: Dictionary[MeshInstance3D, Array] = OwnHead.show(get_tree())
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		if not heads.is_empty():
			RenderingServer.frame_post_draw.connect(OwnHead.hide.bind(heads), CONNECT_ONE_SHOT)


func _haunt(eyes: Camera3D, looks: bool, delta: float) -> void:
	if not looks:
		_look_away()
		return
	_gazed += delta
	if _man.visible:
		_stood += delta
		if seen == PLACES.size():
			_put_behind(eyes)
		return
	if seen > PLACES.size() or _gazed < SEEN_AFTER or not _man.is_inside_tree():
		return
	if seen < PLACES.size():
		_man.position = PLACES[seen]
		_face(eyes.global_position)
	else:
		_put_behind(eyes)
	_man.visible = true
	_since_frame = 1.0


## Behind them as the lens sees it: on the far side of them from it.
func _put_behind(eyes: Camera3D) -> void:
	var from_lens: Vector3 = eyes.global_position - _camera.global_position
	var flat: Vector3 = Vector3(from_lens.x, 0.0, from_lens.z).normalized()
	_man.global_position = Vector3(eyes.global_position.x, _station.to_global(PLACES[0]).y, eyes.global_position.z) + flat * BEHIND
	_face(eyes.global_position)


func _face(at: Vector3) -> void:
	var way: Vector3 = at - _man.global_position
	_man.global_rotation = Vector3(0.0, atan2(way.x, way.z), 0.0)


func _look_away() -> void:
	_gazed = 0.0
	if _man.visible:
		_man.visible = false
		if _stood >= HELD_FOR:
			seen += 1
	_stood = 0.0


func _forget_him() -> void:
	_gazed = 0.0
	_stood = 0.0
	_man.visible = false
