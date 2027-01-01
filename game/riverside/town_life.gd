class_name TownLife
extends Node3D
## The town by the river is lived in: behind some of the windows a lamp or a television is on, and in the yards something is heard,
## now here, now there: a dog, a ball, a door, somebody who is called home. Every peer for itself; nothing of it matters.
## The people by the river are `RiverFolk`.

const LIGHT: Shader = preload("res://assets/shaders/tv_window.gdshader")
const TV_LOOP: String = "tv_window_loop"
## The walls with painted windows, and where the glass is in a quarter of the picture (each has two by two windows).
const WALLS: Dictionary[String, Rect2] = {
	"mat_building_panel": Rect2(0.127, 0.112, 0.246, 0.23), "mat_building_khrush": Rect2(0.142, 0.127, 0.216, 0.2),
}
const WINDOW: float = 0.5
## Somebody is at home behind so many of them, and so many of those sit before the television. Not on the ground floor.
const AT_HOME: float = 0.075
const TELEVISIONS: float = 0.55
const LOWEST: float = 3.0
## So far before the wall (metres).
const OFF: float = 0.05
## The nearest of them is heard, softly (dB, metres).
const TV_DB: float = -8.0
const TV_NEAR: float = 7.0
const TV_REACH: float = 48.0
const LOOK_EVERY: float = 0.5
const YARD: String = "yard"
## A sound of a yard comes every so often, from between the houses: so far from the road, so far ahead or behind; the next
## one from another yard further on (seconds, metres).
const EVERY: Vector2 = Vector2(5.0, 11.0)
const ASIDE: Vector2 = Vector2(38.0, 70.0)
const APART: float = 45.0
const YARD_DB: float = 3.0
const YARD_NEAR: float = 14.0
const YARD_REACH: float = 170.0

## World places of the windows with a television, and of the last sound.
var windows: PackedVector3Array = []
var last_yard: Vector3 = Vector3.INF
var heard: int = 0

var _tv: AudioStreamPlayer3D
var _look_in: float = 0.0
var _yard_in: float = 4.0
var _side: float = 1.0


static func create(level: Node3D, map: Node3D) -> TownLife:
	var made: TownLife = TownLife.new()
	made.name = "TownLife"
	level.add_child(made)
	made._light_the_windows(map)
	return made


## Off with the map it belongs to.
func set_shown(on: bool) -> void:
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if not on and _tv != null:
		_tv.stop()


## The windows of the houses are painted on their walls: before one in a few of them a pane of light is hung, where the
## picture has its glass.
func _light_the_windows(map: Node3D) -> void:
	var chosen: Array[Transform3D] = []
	for node: Node in map.find_children("*city_buildings*", "MeshInstance3D", true, false):
		for place: Transform3D in panes_of(node as MeshInstance3D):
			if is_lit(place.origin):
				chosen.append(place)
	if chosen.is_empty():
		push_warning("TownLife: no windows in the map")
		return
	var pane: QuadMesh = QuadMesh.new()
	pane.size = Vector2.ONE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = LIGHT
	pane.material = paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = pane
	many.instance_count = chosen.size()
	for index: int in chosen.size():
		var is_tv: bool = _dice(chosen[index].origin, 7.0) < TELEVISIONS
		if is_tv:
			windows.append(chosen[index].origin)
		many.set_instance_transform(index, chosen[index])
		many.set_instance_custom_data(index, Color(_dice(chosen[index].origin, 1.0), _dice(chosen[index].origin, 2.0), 1.0 if is_tv else 0.0, 0.0))
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.name = "Windows"
	shown.multimesh = many
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
	_tv = AudioStreamPlayer3D.new()
	_tv.stream = AiSfx.loop(TV_LOOP)
	_tv.bus = AudioMix.HUM
	_tv.volume_db = TV_DB
	_tv.unit_size = TV_NEAR
	_tv.max_distance = TV_REACH
	_tv.area_mask = 1
	add_child(_tv)


## Somebody is at home behind this one: the same windows every evening, on every peer.
static func is_lit(at: Vector3) -> bool:
	return at.y > LOWEST and _dice(at, 0.0) < AT_HOME


static func _dice(at: Vector3, salt: float) -> float:
	return fposmod(sin(at.dot(Vector3(12.99, 78.23, 37.72)) + salt * 5.17) * 4375.85, 1.0)


## Every painted window of the houses of a mesh: a pane of one metre by one, stretched to its glass, facing the street.
static func panes_of(mesh: MeshInstance3D) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	for surface: int in mesh.mesh.get_surface_count():
		var paint: Material = mesh.mesh.surface_get_material(surface)
		if paint == null or not WALLS.has(paint.resource_name):
			continue
		var glass: Rect2 = WALLS[paint.resource_name]
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for first: int in range(0, indices.size() - 2, 3):
			var a: int = indices[first]
			_panes_on(mesh.global_transform, [points[a], points[indices[first + 1]], points[indices[first + 2]]],
				[uvs[a], uvs[indices[first + 1]], uvs[indices[first + 2]]], glass, found)
	return found


## The windows whose middle is on one triangle of a wall.
static func _panes_on(world: Transform3D, p: PackedVector3Array, uv: PackedVector2Array, glass: Rect2, found: Array[Transform3D]) -> void:
	var one: Vector2 = uv[1] - uv[0]
	var two: Vector2 = uv[2] - uv[0]
	var area: float = one.cross(two)
	var normal: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if absf(area) < 0.01 or absf(normal.normalized().y) > 0.3:
		return
	# Along the picture to its right, and down it (metres for a whole picture).
	var right: Vector3 = ((p[1] - p[0]) * two.y - (p[2] - p[0]) * one.y) / area
	var down: Vector3 = ((p[2] - p[0]) * one.x - (p[1] - p[0]) * two.x) / area
	var least: Vector2 = uv[0].min(uv[1]).min(uv[2])
	var most: Vector2 = uv[0].max(uv[1]).max(uv[2])
	for across: int in range(floori(least.x / WINDOW), ceili(most.x / WINDOW)):
		for along: int in range(floori(least.y / WINDOW), ceili(most.y / WINDOW)):
			var middle: Vector2 = Vector2(across, along) * WINDOW + glass.get_center()
			var from: Vector2 = middle - uv[0]
			var s: float = from.cross(two) / area
			var t: float = one.cross(from) / area
			if s < 0.0 or t < 0.0 or s + t > 1.0:
				continue
			var x: Vector3 = world.basis * right * glass.size.x
			var y: Vector3 = world.basis * -down * glass.size.y
			var out: Vector3 = x.cross(y).normalized()
			found.append(Transform3D(Basis(x, y, out), world * (p[0] + (p[1] - p[0]) * s + (p[2] - p[0]) * t) + out * OFF))


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_look_in -= delta
	if _look_in <= 0.0 and _tv != null:
		_look_in = LOOK_EVERY
		_go_to_the_nearest(camera.global_position)
	_yard_in -= delta
	if _yard_in <= 0.0:
		_yard_in = randf_range(EVERY.x, EVERY.y)
		_hear_a_yard(camera.global_position)


func _go_to_the_nearest(eye: Vector3) -> void:
	var best: Vector3 = Vector3.INF
	for window: Vector3 in windows:
		if window.distance_squared_to(eye) < best.distance_squared_to(eye):
			best = window
	var is_near: bool = best.is_finite() and best.distance_to(eye) < TV_REACH
	if is_near:
		_tv.global_position = best
	if is_near != _tv.playing:
		if is_near:
			_tv.play()
		else:
			_tv.stop()


## The houses stand to the left of the way (smaller x), they ride towards smaller z.
func _hear_a_yard(eye: Vector3) -> void:
	var at: Vector3 = Vector3(eye.x - randf_range(ASIDE.x, ASIDE.y), 3.0, eye.z + _side * randf_range(8.0, APART))
	_side = -_side
	last_yard = at
	heard += 1
	var speaker: AudioStreamPlayer3D = AiSfx.play_at(self, YARD, at, YARD_DB, YARD_REACH)
	if speaker != null:
		speaker.unit_size = YARD_NEAR
		speaker.bus = AudioMix.AMBIENCE
