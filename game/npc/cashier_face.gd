class_name CashierFace
extends Node
## The cashier's face: shut, as he always is, or open wider than a mouth opens (ScareFace changes his two heads). In the
## dark, before he screams, there are two points of light in his eyes.

const MODEL: PackedScene = preload("res://assets/models/characters/cashier/char_cashier_scream.glb")
const HEAD_BONE: StringName = &"head"
## The middle of the screaming face and an eye in the model at rest (metres).
const MIDDLE: Vector3 = Vector3(0.0, 1.59, 0.1)
const EYE: Vector3 = Vector3(0.034, 1.633, 0.096)
## Chin to crown with the mouth open.
const HEIGHT: float = 0.3
## So long the mouth takes to open (seconds).
const OPENS_IN: float = 0.08
const GLINT: Color = Color(0.75, 0.9, 0.86)
const GLINT_SIZE: float = 0.0052

## 0 shut, 1 as wide as it goes.
var open: float = 0.0

var _heads: ScareFace
var _skeleton: Skeleton3D
var _bone: int = -1
var _rest: Transform3D
var _glints: Array[MeshInstance3D] = []
var _glint: StandardMaterial3D
var _opening: Tween


static func add_to(figure: Node3D, skeleton: Skeleton3D) -> CashierFace:
	var made: CashierFace = CashierFace.new()
	made.name = "Face"
	made._skeleton = skeleton
	made._bone = skeleton.find_bone(HEAD_BONE)
	made._rest = skeleton.get_bone_global_rest(made._bone)
	made._heads = ScareFace.of(figure)
	figure.add_child(made)
	return made


func _ready() -> void:
	_glint = StandardMaterial3D.new()
	_glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var point: SphereMesh = SphereMesh.new()
	point.radius = GLINT_SIZE
	point.height = GLINT_SIZE * 2.0
	point.radial_segments = 6
	point.rings = 3
	point.material = _glint
	var head: BoneAttachment3D = BoneAttachment3D.new()
	head.bone_name = HEAD_BONE
	_skeleton.add_child(head)
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		eye.mesh = point
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.visible = false
		eye.position = _rest.affine_inverse() * Vector3(EYE.x * side, EYE.y + 0.002, EYE.z + 0.012)
		head.add_child(eye)
		_glints.append(eye)


## The middle of his face in the world, as the animation has it now.
func middle() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_bone) * _rest.affine_inverse() * MIDDLE)


## Two points in his eyes, so bright (0: none).
func glint(amount: float) -> void:
	_glint.albedo_color = GLINT * amount
	for eye: MeshInstance3D in _glints:
		eye.visible = amount > 0.0


func scream() -> void:
	_stop_opening()
	_opening = create_tween()
	_opening.tween_method(_put, 0.35, 1.0, OPENS_IN)


## Changes to the head that screams, its mouth all but shut.
func ready_the_scream() -> void:
	_heads.scream(0.01)


func rest() -> void:
	_stop_opening()
	open = 0.0
	_heads.rest()


func _put(amount: float) -> void:
	open = amount
	_heads.scream(amount)


func _stop_opening() -> void:
	if _opening != null:
		_opening.kill()
		_opening = null
