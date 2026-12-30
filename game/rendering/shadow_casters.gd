class_name ShadowCasters
extends RefCounted
## The artist's houses are single models of up to 34 materials, and one model may be all the walls of the whole farm. For a
## shadow only the form counts, yet each material is drawn by itself and the bulb of one room draws the whole farm, six
## times over. Here such models get stand-ins that only throw shadows, all their solid materials in one. The shadow is the
## same. The stand-in is a child of the model: moved and hidden with it.
## Models that lie all over the map are put together and cut into squares of the ground, so that a lamp draws only what stands
## around it. This is asked for by naming the part of the map where the lamps are: no wide model may be hidden or moved then.
## To be used when the materials of the models are the game's own (PsxMaterial.apply_to).

const NODE_NAME: String = "Shadow"
const SQUARES_NAME: String = "ShadowSquares"
## Models of fewer materials are not worth a stand-in of their own.
const LEAST_SURFACES: int = 4
## A model longer than this lies all over the map (metres).
const WIDE: float = 24.0
## The side of a square where the lamps are, and of one elsewhere: the ground goes on for kilometres (metres).
const SQUARE: float = 16.0
const FAR_SQUARE: float = 512.0
const FAR_FIRST: int = 100000
## So many triangles between two looks at the clock.
const BITE: int = 1500

var _waiting: Array[MeshInstance3D] = []
var _made: int = 0
var _root: Node3D
var _lamps: Rect2 = Rect2()
## The model that is being cut, its solid triangles, how far one has come, and the corners for each square.
var _source: MeshInstance3D
var _others: PackedInt32Array = []
var _points: PackedVector3Array = []
var _corners: PackedInt32Array = []
var _at: int = 0
var _is_wide_one: bool = false
var _to_root: Transform3D
var _form: PackedVector3Array = []
## Of all the wide models: which square (its place, the layers of the models) is which form.
var _squares: Dictionary[Vector3i, int] = {}
var _forms: Array[PackedVector3Array] = []
var _hung: int = 0
var _holder: Node3D


## All of it at once. Returns how many models got stand-ins.
static func join(root: Node3D, lamps: Rect2 = Rect2()) -> int:
	var worker: ShadowCasters = ShadowCasters.new()
	worker.start(root, lamps)
	worker.work(-1)
	return worker._made


func start(root: Node3D, lamps: Rect2 = Rect2()) -> void:
	_root = root
	_lamps = lamps
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		if _is_worth_it(node as MeshInstance3D):
			_waiting.append(node as MeshInstance3D)


## Goes on for so many microseconds (-1: to the end). True when nothing is left to do.
func work(budget: int) -> bool:
	var until: int = Time.get_ticks_usec() + budget
	while true:
		if _source == null:
			if not _waiting.is_empty():
				_begin(_waiting.pop_back() as MeshInstance3D)
			elif _hung < _forms.size():
				_hang_square()
			else:
				return true
		else:
			_bite()
		if budget >= 0 and Time.get_ticks_usec() >= until:
			return _source == null and _waiting.is_empty() and _hung >= _forms.size()
	return true


func _is_worth_it(source: MeshInstance3D) -> bool:
	if source.name.begins_with(NODE_NAME) or not source.mesh is ArrayMesh or source.skin != null or source.material_override != null \
			or (source.mesh as ArrayMesh).get_blend_shape_count() > 0 or source.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
		return false
	return source.mesh.get_surface_count() >= LEAST_SURFACES or _is_wide(source)


## A thing that is drawn only from near keeps a stand-in of its own.
func _is_wide(source: MeshInstance3D) -> bool:
	return _lamps.has_area() and source.visible and source.visibility_range_end == 0.0 \
		and maxf(source.mesh.get_aabb().size.x, source.mesh.get_aabb().size.z) > WIDE


## Without holes and without inner faces, like every surface of the PS1 material.
static func is_solid(material: Material) -> bool:
	var shaded: ShaderMaterial = material as ShaderMaterial
	if shaded != null:
		return shaded.shader == PsxMaterial.SHADER
	var plain: BaseMaterial3D = material as BaseMaterial3D
	return plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and plain.cull_mode == BaseMaterial3D.CULL_BACK


## Glass and stains: the engine draws no shadow for them.
static func is_clear(material: Material) -> bool:
	var plain: BaseMaterial3D = material as BaseMaterial3D
	return plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA


func _begin(source: MeshInstance3D) -> void:
	if not is_instance_valid(source):
		return
	var solid: PackedInt32Array = []
	_others.clear()
	for surface: int in source.mesh.get_surface_count():
		var material: Material = source.get_active_material(surface)
		if is_solid(material):
			solid.append(surface)
		elif not is_clear(material):
			_others.append(surface)
	_is_wide_one = _is_wide(source)
	if solid.is_empty() or (solid.size() < 2 and not _is_wide_one):
		return
	_source = source
	_to_root = MapDoors.in_holder(source, _root)
	_form = []
	_points = []
	_corners = []
	_at = 0
	for surface: int in solid:
		_read(source.mesh.surface_get_arrays(surface))


func _read(arrays: Array) -> void:
	var first: int = _points.size()
	_points.append_array(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	if arrays[Mesh.ARRAY_INDEX] == null:
		_corners.append_array(PackedInt32Array(range(first, _points.size())))
		return
	var own: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var at: int = _corners.size()
	_corners.resize(at + own.size())
	for index: int in own.size():
		_corners[at + index] = own[index] + first


func _bite() -> void:
	var end: int = mini(_at + BITE * 3, _corners.size())
	for index: int in range(_at, end, 3):
		var one: Vector3 = _points[_corners[index]]
		if not _is_wide_one:
			_form.append(one)
			_form.append(_points[_corners[index + 1]])
			_form.append(_points[_corners[index + 2]])
			continue
		one = _to_root * one
		var is_near: bool = _lamps.has_point(Vector2(one.x, one.z))
		var side: float = SQUARE if is_near else FAR_SQUARE
		# Those far off are counted from a number that no near one has.
		var square: Vector3i = Vector3i(floori(one.x / side) + (0 if is_near else FAR_FIRST), floori(one.z / side), _source.layers)
		var place: int = _squares.get(square, -1)
		if place < 0:
			place = _forms.size()
			_squares[square] = place
			_forms.append(PackedVector3Array())
		_forms[place].append(one)
		_forms[place].append(_to_root * _points[_corners[index + 1]])
		_forms[place].append(_to_root * _points[_corners[index + 2]])
	_at = end
	if _at >= _corners.size():
		_finish()


func _finish() -> void:
	var source: MeshInstance3D = _source
	_source = null
	if not is_instance_valid(source):
		return
	if not _is_wide_one:
		_hang(source, _form_of(_form), source)
	# Leaves and wire have holes: they are drawn with their own pictures, as before.
	if not _others.is_empty():
		var rest: ArrayMesh = ArrayMesh.new()
		for surface: int in _others:
			rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.mesh.surface_get_arrays(surface))
			rest.surface_set_material(rest.get_surface_count() - 1, source.get_active_material(surface))
		_hang(source, rest, source)
	source.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_made += 1


func _hang_square() -> void:
	if _holder == null:
		_holder = Node3D.new()
		_holder.name = SQUARES_NAME
		_root.add_child(_holder)
	_hang(_holder, _form_of(_forms[_hung]), null, (_squares.find_key(_hung) as Vector3i).z)
	_hung += 1


static func _form_of(points: PackedVector3Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var tool: SurfaceTool = SurfaceTool.new()
	tool.create_from_arrays(arrays, Mesh.PRIMITIVE_TRIANGLES)
	tool.index()
	return tool.commit()


static func _hang(parent: Node3D, form: ArrayMesh, like: MeshInstance3D, layers: int = 1) -> void:
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.name = NODE_NAME
	shadow.mesh = form
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.layers = like.layers if like != null else layers
	if like != null:
		shadow.visibility_range_begin = like.visibility_range_begin
		shadow.visibility_range_end = like.visibility_range_end
	parent.add_child(shadow, true)
