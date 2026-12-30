class_name CashierFace
extends Node
## The cashier's face: shut, as he always is, or open wider than a mouth opens. The model with the screaming head
## (`SCREAM_MODEL`) is the same man with a second head beside his own, of which one is shown at a time. As long as that
## file is not in the game his old model stands in for it, with a black pit for a mouth and staring whites.

const SCREAM_MODEL: String = "res://assets/models/characters/cashier/char_cashier_scream.glb"
const CALM_MODEL: String = "res://assets/models/characters/cashier/char_cashier.glb"
const OWN_HEAD: String = "cashier_head"
const SCREAM_PARTS: Array[String] = ["cashier_scream_head", "cashier_scream_eyes"]
const SHAPES: Array[StringName] = [&"mouth_open", &"eyes_wide"]
const HEAD_BONE: StringName = &"head"
## The middle of the face, the mouth and an eye in the model at rest (metres).
const MIDDLE: Vector3 = Vector3(0.0, 1.605, 0.1)
const MOUTH: Vector3 = Vector3(0.0, 1.553, 0.098)
const EYE: Vector3 = Vector3(0.034, 1.633, 0.096)
## Chin to crown.
const HEIGHT: float = 0.27

## 0 shut, 1 as wide as it goes.
var open: float = 0.0

var _skeleton: Skeleton3D
var _bone: int = -1
var _rest: Transform3D
var _own_head: MeshInstance3D
var _parts: Array[MeshInstance3D] = []
## The stand-ins.
var _pit: MeshInstance3D
var _whites: Array[MeshInstance3D] = []
## The points of light in his eyes when it is dark.
var _glints: Array[MeshInstance3D] = []
var _glint: StandardMaterial3D


static func model() -> PackedScene:
	return load(SCREAM_MODEL if ResourceLoader.exists(SCREAM_MODEL) else CALM_MODEL) as PackedScene


static func add_to(figure: Node3D, skeleton: Skeleton3D) -> CashierFace:
	var made: CashierFace = CashierFace.new()
	made.name = "Face"
	made._skeleton = skeleton
	made._bone = skeleton.find_bone(HEAD_BONE)
	made._rest = skeleton.get_bone_global_rest(made._bone)
	made._own_head = figure.find_child(OWN_HEAD, true, false) as MeshInstance3D
	for part: String in SCREAM_PARTS:
		var mesh: MeshInstance3D = figure.find_child(part, true, false) as MeshInstance3D
		if mesh != null:
			mesh.visible = false
			made._parts.append(mesh)
	figure.add_child(made)
	return made


func _ready() -> void:
	if _parts.is_empty():
		_build_stand_ins()
	_glint = StandardMaterial3D.new()
	_glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side: float in [-1.0, 1.0]:
		var point: MeshInstance3D = _on_the_head(Vector3(EYE.x * side, EYE.y + 0.002, EYE.z + 0.012), Color.WHITE)
		point.scale = Vector3.ONE * 0.0052
		point.material_override = _glint
		_glints.append(point)


func can_scream() -> bool:
	return not _parts.is_empty()


## The middle of his face in the world, as the animation has it now.
func middle() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_bone) * _rest.affine_inverse() * MIDDLE)


## Two points in his eyes, so bright (0: none).
func glint(amount: float) -> void:
	_glint.albedo_color = Color(0.75, 0.9, 0.86) * amount
	for point: MeshInstance3D in _glints:
		point.visible = amount > 0.0


func scream(amount: float) -> void:
	open = clampf(amount, 0.0, 1.0)
	var screams: bool = open > 0.0
	if can_scream():
		_own_head.visible = not screams
		for part: MeshInstance3D in _parts:
			part.visible = screams
			for shape: StringName in SHAPES:
				var index: int = part.find_blend_shape_by_name(shape)
				if index >= 0:
					part.set_blend_shape_value(index, open)
		return
	_pit.visible = screams
	_pit.position = Vector3.DOWN * 0.017 * open
	_pit.scale = Vector3(0.026 + 0.004 * open, 0.006 + 0.05 * open, 0.022)
	for white: MeshInstance3D in _whites:
		white.visible = screams


func _build_stand_ins() -> void:
	_pit = _on_the_head(MOUTH, Color(0.012, 0.004, 0.004))
	for side: float in [-1.0, 1.0]:
		var white: MeshInstance3D = _on_the_head(Vector3(EYE.x * side, EYE.y, EYE.z), Color(0.86, 0.88, 0.8))
		white.scale = Vector3(0.0115, 0.0085, 0.006)
		var black: MeshInstance3D = _ball(Color(0.01, 0.01, 0.01))
		black.position = Vector3(0.0, 0.0, 0.9)
		black.scale = Vector3(0.3, 0.34, 0.3)
		white.add_child(black)
		_whites.append(white)
		var hollow: MeshInstance3D = _on_the_head(Vector3(EYE.x * side, EYE.y + 0.002, EYE.z - 0.004), Color(0.13, 0.07, 0.065))
		hollow.scale = Vector3(0.018, 0.015, 0.007)
		_whites.append(hollow)


func _on_the_head(at: Vector3, colour: Color) -> MeshInstance3D:
	var holder: BoneAttachment3D = BoneAttachment3D.new()
	holder.bone_name = HEAD_BONE
	_skeleton.add_child(holder)
	var frame: Node3D = Node3D.new()
	frame.transform = _rest.affine_inverse() * Transform3D(Basis.IDENTITY, at)
	holder.add_child(frame)
	var ball: MeshInstance3D = _ball(colour)
	ball.visible = false
	frame.add_child(ball)
	return ball


static func _ball(colour: Color) -> MeshInstance3D:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = colour
	look.roughness = 1.0
	sphere.material = look
	var ball: MeshInstance3D = MeshInstance3D.new()
	ball.mesh = sphere
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ball
