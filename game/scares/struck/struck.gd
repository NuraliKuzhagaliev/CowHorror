class_name Struck
extends Node3D
## One of those of docs/SCARES.md, section 8: the vet, the postman, the wife in the glass, the one more. A body with its clips and its face, hidden
## until a scare wants it; looks only, on every peer. Faces -Z, the feet at the origin.

enum Who { VET, POST, BRIDE, NOBODY }

const MODELS: Dictionary[Who, PackedScene] = {
	Who.VET: preload("res://assets/models/characters/struck/char_vet.glb"),
	Who.POST: preload("res://assets/models/characters/struck/char_post.glb"),
	Who.BRIDE: preload("res://assets/models/characters/struck/char_bride.glb"),
	Who.NOBODY: preload("res://assets/models/characters/struck/char_nobody.glb"),
}
## From the joint of the head to the middle of the face (the model at rest, metres), and how high a face is.
const FACE: Vector3 = Vector3(0.0, 0.07, 0.1)
const FACE_HIGH: float = 0.27

var face: ScareFace
var _model: Node3D
var _skeleton: Skeleton3D
var _clips: AnimationPlayer
var _head: int = -1
var _face_in_head: Vector3 = Vector3.ZERO


static func make(who: Who) -> Struck:
	var made: Struck = Struck.new()
	made.name = "Struck" + String(Who.find_key(who)).capitalize()
	made._model = MODELS[who].instantiate() as Node3D
	made._model.rotation.y = HumanRig.MODEL_YAW
	made.add_child(made._model)
	Asel.one_sided(made._model)
	PsxMaterial.apply_to(made._model)
	made._skeleton = made._model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	made._clips = made._model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	made._head = made._skeleton.find_bone(HumanRig.HEAD_BONE)
	var rest: Transform3D = made._skeleton.get_bone_global_rest(made._head)
	made._face_in_head = rest.affine_inverse() * (rest.origin + FACE)
	made.face = ScareFace.of(made._model)
	made.visible = false
	return made


## There, in this clip, from this second of it on.
func appear(at: Transform3D, clip: StringName, from: float = 0.0, pace: float = 1.0) -> void:
	global_transform = at
	reset_physics_interpolation()
	play(clip, from, pace)
	visible = true


func play(clip: StringName, from: float = 0.0, pace: float = 1.0) -> void:
	_clips.play(clip, 0.0, pace)
	_clips.seek(from, true)


func loop(clip: StringName) -> void:
	_clips.get_animation(clip).loop_mode = Animation.LOOP_LINEAR


func vanish() -> void:
	visible = false
	_clips.pause()
	face.rest()


## The middle of the face in the world.
func face_point() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_head) * _face_in_head)


## Moved, turned as it is, until its face is at `goal`.
func bring_face_to(goal: Vector3) -> void:
	global_position += goal - face_point()


## Only the meshes with one of these words in their names are drawn.
func show_only(words: PackedStringArray) -> void:
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).visible = Array(words).any(func(word: String) -> bool: return String(node.name).contains(word))


func meshes() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		found.append(node as MeshInstance3D)
	return found


## Turned to somebody, upright.
static func turned_to(from: Vector3, to: Vector3) -> Basis:
	var way: Vector3 = (to - from) * Vector3(1.0, 0.0, 1.0)
	return Basis.looking_at(way.normalized()) if way.length() > 0.01 else Basis.IDENTITY
