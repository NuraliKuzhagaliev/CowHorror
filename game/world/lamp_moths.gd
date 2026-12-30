class_name LampMoths
extends Node3D
## Moths round one lamp: a dozen pale specks that circle it, dart off and come back. One mesh with one shader that moves
## them, seen only from near. They are there while the lamp burns. When she is near they are gone at once, before anybody
## has heard her; when the night of the level is silent (`insect_share`) there are none. Every peer has its own.

const SHADER: Shader = preload("res://assets/shaders/lamp_moths.gdshader")
const COUNT: int = 12
## So wide they fly round it, so far under it, how big one is (metres), and from how far off they are drawn.
const REACH: float = 0.75
const BELOW: float = 0.25
const SIZE: float = 0.075
const SEEN_FROM: float = 26.0
## She drives them off from here (metres); they come back after a while, few at a time.
const FEAR: float = 45.0
const FLEE_SECONDS: float = 0.7
const BACK_SECONDS: float = 14.0
const LOOK_EVERY: float = 0.4

var lamp: Light3D
## 0 none is there, 1 all.
var there: float = 1.0

var _level: Node
var _moths: MultiMeshInstance3D
var _look_in: float = 0.0
var _may_be: bool = true


## At the lamps of these names in the map.
static func create(level: Node3D, holder: Node3D, names: Array[String]) -> Array[LampMoths]:
	var made: Array[LampMoths] = []
	for called: String in names:
		var anchor: Node = holder.find_child(called, true, false)
		var light: Light3D = anchor.get_node_or_null(^"Light") as Light3D if anchor != null else null
		if light == null:
			push_warning("LampMoths: no lamp '%s' in the map" % called)
			continue
		var moths: LampMoths = LampMoths.new()
		moths.name = "LampMoths%d" % made.size()
		moths.lamp = light
		moths._level = level
		level.add_child(moths)
		moths.global_position = light.global_position + Vector3.DOWN * BELOW
		made.append(moths)
	return made


func _ready() -> void:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(SIZE, SIZE * 0.7)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"reach", REACH)
	mesh.material = paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = COUNT
	for index: int in COUNT:
		many.set_instance_transform(index, Transform3D.IDENTITY)
		many.set_instance_custom_data(index, Color(randf(), randf(), randf(), float(index) / COUNT))
	_moths = MultiMeshInstance3D.new()
	_moths.multimesh = many
	_moths.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moths.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	_moths.visibility_range_end = SEEN_FROM
	add_child(_moths)


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_may_be = not _is_silent() and not _is_she_near()
	there = move_toward(there, 1.0 if _may_be else 0.0, delta / (BACK_SECONDS if _may_be else FLEE_SECONDS))
	_moths.visible = there > 0.0 and is_instance_valid(lamp) and lamp.is_visible_in_tree() and lamp.light_energy > 0.05
	if _moths.visible:
		(_moths.multimesh.mesh as QuadMesh).material.set(&"shader_parameter/there", there)
		(_moths.multimesh.mesh as QuadMesh).material.set(&"shader_parameter/fleeing", not _may_be)


func _is_silent() -> bool:
	return _level.has_method(&"insect_share") and float(_level.call(&"insect_share")) <= 0.05


func _is_she_near() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var cow: Zorka = node as Zorka
		if cow != null and not cow is Farmer and cow.is_visible_in_tree() and cow.global_position.distance_to(global_position) < FEAR:
			return true
	return false
