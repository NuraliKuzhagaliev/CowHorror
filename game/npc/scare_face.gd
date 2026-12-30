class_name ScareFace
extends RefCounted
## The face of somebody who frightens (the models of tools/scares): how far the mouth is open, how wide the eyes are. For the
## cashier it also changes his two heads: his own while everything is at rest, the one with a jaw from the first scream on.
## Every peer sets it for itself, like any other look.

const MOUTH: StringName = &"mouth_open"
const WIDE: StringName = &"eyes_wide"
const SHUT: StringName = &"eyes_shut"
## Asel's hair off her face with the mouth shut. The open mouth throws it off by itself: never both.
const HAIR: StringName = &"hair_apart"
## The farmer's eyes under the brim, a little lit.
const LIT: StringName = &"eyes_lit"
## His own head and the end of the neck that belongs to it.
const CALM_PARTS: Array[StringName] = [&"cashier_head", &"cashier_neck"]
const SCREAM_HEAD: String = "cashier_scream"
const COAT: PackedScene = preload("res://assets/models/farmer/farmer_coat.glb")

var _shapes: Dictionary[StringName, float] = {}
var _faces: Array[MeshInstance3D] = []
var _calm: Array[MeshInstance3D] = []
var _screaming: Array[MeshInstance3D] = []


## `model`: the scene of char_cashier_scream.glb, char_asel.glb or char_farmer.glb.
static func of(model: Node) -> ScareFace:
	var face: ScareFace = ScareFace.new()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.get_blend_shape_count() > 0:
			face._faces.append(mesh)
		if mesh.name in CALM_PARTS:
			face._calm.append(mesh)
		elif String(mesh.name).begins_with(SCREAM_HEAD):
			face._screaming.append(mesh)
	face.rest()
	return face


## His own calm face again.
func rest() -> void:
	for shape: StringName in [MOUTH, WIDE, SHUT, HAIR, LIT]:
		put(shape, 0.0)


## One shape so far, 0 to 1.
func put(shape: StringName, amount: float) -> void:
	_shapes[shape] = amount
	for mesh: MeshInstance3D in _faces:
		var index: int = mesh.find_blend_shape_by_name(shape)
		if index >= 0:
			mesh.set_blend_shape_value(index, amount)
	if not _calm.is_empty():
		var screams: bool = _shapes.values().any(func(value: float) -> bool: return value > 0.0)
		for mesh: MeshInstance3D in _calm:
			mesh.visible = not screams
		for mesh: MeshInstance3D in _screaming:
			mesh.visible = screams


## Mouth and eyes together: 1 is the scream.
func scream(amount: float) -> void:
	put(MOUTH, amount)
	put(WIDE, amount)
	put(LIT, amount)


func amount_of(shape: StringName) -> float:
	return _shapes.get(shape, 0.0)


## The long coat on the farmer's own bones; free it to take it off.
static func dress(farmer_model: Node) -> MeshInstance3D:
	var skeleton: Skeleton3D = farmer_model.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	var wardrobe: Node = COAT.instantiate()
	var coat: MeshInstance3D = wardrobe.find_children("*", "MeshInstance3D", true, false).front() as MeshInstance3D
	coat.owner = null
	coat.get_parent().remove_child(coat)
	skeleton.add_child(coat)
	coat.skeleton = ^".."
	wardrobe.free()
	return coat
