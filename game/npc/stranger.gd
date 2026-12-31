class_name Stranger
extends Node3D
## The one more: whoever counts the friends gets one too many, and this is the one. Taller than any of them, thin, wet dark
## cloth, and where a face belongs there is smooth skin. It never moves and never makes a sound; it is seen for a moment, on the
## bench of the bus stop and in the picture under the bridge. Looks only, on every peer. Faces +Z like the models.

const BODY: PackedScene = preload("res://assets/models/characters/p3/char_p3.glb")
## Against the body it is made of: thin and long.
const STRETCH: Vector3 = Vector3(0.92, 1.24, 0.92)
const HEAD_SIZE: Vector3 = Vector3(0.168, 0.29, 0.2)
const HEAD_UP: float = 0.1
## From behind it is as dark as its cloth; only who has it before them sees the skin.
const SKULL: Color = Color(0.09, 0.08, 0.085)
const SKIN: Color = Color(0.44, 0.4, 0.37)
const CLOTH: Color = Color(0.1, 0.095, 0.1)

var pose: SkeletonModifier3D
var skeleton: Skeleton3D
var _model: Node3D


## `sits`: slumped on a bench, else it stands with its arms down.
static func create(sits: bool) -> Stranger:
	var made: Stranger = Stranger.new()
	made.name = "Stranger"
	made._build(sits)
	return made


func _build(sits: bool) -> void:
	_model = BODY.instantiate() as Node3D
	_model.scale = STRETCH
	skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	HumanRig.prepare(_model)
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if HumanRig.is_head_mesh(mesh.name):
			mesh.get_parent().remove_child(mesh)
			mesh.free()
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var paint: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			paint.albedo_color = SKIN if paint.resource_name == "mat_hand" else CLOTH
	_grow_head(SKULL if sits else SKIN)
	add_child(_model)
	PsxMaterial.apply_to(_model)
	var animation: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	HumanRig.set_loops(animation)
	animation.play(&"idle")
	animation.speed_scale = 0.0
	if sits:
		var slumped: SlumpedPose = SlumpedPose.new()
		slumped.hangs = 0.35
		slumped.bent = 0.2
		pose = slumped
		skeleton.add_child(pose)
		slumped.setup(skeleton, true)


func _grow_head(colour: Color) -> void:
	var egg: SphereMesh = SphereMesh.new()
	egg.radius = 0.5
	egg.height = 1.0
	egg.radial_segments = 9
	egg.rings = 6
	var skin: StandardMaterial3D = StandardMaterial3D.new()
	skin.albedo_color = colour
	skin.roughness = 0.9
	egg.material = skin
	var head: MeshInstance3D = MeshInstance3D.new()
	head.name = "Smooth"
	head.mesh = egg
	head.scale = HEAD_SIZE
	var hangs_on: BoneAttachment3D = BoneAttachment3D.new()
	hangs_on.name = "HeadBone"
	skeleton.add_child(hangs_on)
	hangs_on.bone_name = String(HumanRig.HEAD_BONE)
	hangs_on.add_child(head)
	# The bone is where the skull sits on the neck; the head goes up from it, whichever way the bone is turned at rest.
	var rest: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(HumanRig.HEAD_BONE))
	head.transform = Transform3D(rest.basis.inverse() * Basis.from_scale(HEAD_SIZE), rest.basis.inverse() * Vector3(0.0, HEAD_UP, 0.02))
