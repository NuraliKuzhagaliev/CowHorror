class_name KillBody
extends Node3D
## A copy of the victim's own model that the kill scene moves and poses (docs/KILL_SCENE.md), and later the corpse left
## where the victim died. Each peer builds its own from the character index, so no bone is ever sent over the network:
## the player's real body is hidden while this one plays. The model stands in `pivot`, which tips over when the body falls.
##
## Children: `Pivot` (the fall) > the model (the human rig turned half a turn, as in `Player._add_model`).

## A dead body lies on its back this high (the thickness of the torso), feet towards where it stood.
const LIE_HEIGHT: float = 0.12
## The clip under the struggle (`idle_scared` on the human rig, `idle` on Timur's). Not `caught`: that clip lays the
## body down by itself, which fights the scene's own lift and fall.
const HELD_CLIPS: Array[StringName] = [&"idle_scared", &"idle"]
## Blood-red caps on the stumps.
const STUMP_COLOR: Color = Color(0.32, 0.02, 0.02)
const STUMP_SIZE: Vector3 = Vector3(0.11, 0.05, 0.11)
## Hung up by one arm the body swings under it (radians about its own forward).
const HANG_TILT: float = 0.13

var character: int = 0
## The model when it is not a player's (`create_from`).
var source: PackedScene
var pivot: Node3D
var model: Node3D
var skeleton: Skeleton3D
var pose: KillPose
## True for `rig_human` (Alina, Danil, Kira): the model faces +Z in its own space.
var human: bool = false

var _animation: AnimationPlayer
var _stumps: Dictionary[StringName, Node3D] = {}
var _frozen: bool = false


static func create(character_index: int) -> KillBody:
	var body: KillBody = KillBody.new()
	body.character = clampi(character_index, 0, Player.BODY_MODELS.size() - 1)
	body.name = "KillBody"
	body._build()
	return body


## A body made from any model on `rig_human` that is no player's (the friend). `key` stands in for the character index
## (below zero, one per model), so the pieces cut from it are cached apart from the players'.
static func create_from(scene: PackedScene, key: int) -> KillBody:
	var body: KillBody = KillBody.new()
	body.character = key
	body.source = scene
	body.name = "KillBody"
	body._build()
	return body


## The corpse of a finished kill: lying on its back, the torn arm and the head gone, limp. The same picture on every
## peer and after a reload, because it is made from these numbers alone.
static func corpse(character_index: int, arm_side: int) -> KillBody:
	var body: KillBody = create(character_index)
	body.name = "Corpse"
	body.remove_part(KillPose.arm_part(arm_side))
	body.remove_part(KillPose.HEAD)
	body.set_lying(1.0)
	body.freeze_clip()
	return body


func _build() -> void:
	pivot = Node3D.new()
	pivot.name = "Pivot"
	add_child(pivot)
	model = (source if source != null else Player.BODY_MODELS[character]).instantiate() as Node3D
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	human = HumanRig.is_human(skeleton)
	if human:
		HumanRig.prepare(model)
		model.rotation.y = HumanRig.MODEL_YAW
	pivot.add_child(model)
	PsxMaterial.apply_to(model)
	HeroLook.dress(model)
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	_animation = players[0] as AnimationPlayer if not players.is_empty() else null
	if _animation != null and human:
		HumanRig.set_loops(_animation)
	if skeleton != null:
		pose = KillPose.new()
		pose.name = "KillPose"
		skeleton.add_child(pose)
		# Before the model is turned: the rig's own forward. rig_human faces +Z.
		pose.setup(skeleton, human)


func _ready() -> void:
	_play_held()
	if _frozen:
		_hold_first_frame()


func _play_held() -> void:
	if _animation == null:
		return
	for clip: StringName in HELD_CLIPS:
		if _animation.has_animation(clip):
			_animation.play(clip)
			return


## Stops the clip on its first frame, so the pose is the same wherever and whenever the body is built.
func freeze_clip() -> void:
	_frozen = true
	if is_inside_tree():
		_hold_first_frame()


func _hold_first_frame() -> void:
	if _animation == null:
		return
	var clip: StringName = _animation.current_animation if _animation.current_animation != &"" else _animation.assigned_animation
	if clip != &"":
		_animation.play(clip)
		_animation.seek(0.0, true)
	_animation.pause()


## A part is gone (`KillPose.ARM_RIGHT`, `ARM_LEFT`, `HEAD`): its bone shrinks to nothing and a raw stump caps the joint.
func remove_part(part: StringName) -> void:
	if pose == null or pose.gone.has(part):
		return
	pose.remove_part(part)
	var index: int = pose.part_bone(part)
	if index < 0 or _stumps.has(part):
		return
	# On the parent bone (a shrunk bone would shrink the cap too), at the joint where the part was.
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = "Stump_" + str(part)
	attachment.bone_idx = maxi(skeleton.get_bone_parent(index), 0)
	skeleton.add_child(attachment)
	var cap: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = STUMP_SIZE
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = STUMP_COLOR
	material.roughness = 0.35
	box.material = material
	cap.mesh = box
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.position = skeleton.get_bone_rest(index).origin
	attachment.add_child(cap)
	_stumps[part] = attachment


func has_part(part: StringName) -> bool:
	return pose == null or not pose.gone.has(part)


## 0 standing, 1 lying on the back (tipped backwards about the body's right side), with the limbs gone limp.
func set_lying(amount: float) -> void:
	var t: float = clampf(amount, 0.0, 1.0)
	pivot.rotation.x = t * PI * 0.5
	pivot.position.y = t * LIE_HEIGHT
	if pose != null:
		pose.limp = t


## Dead, hung up by the right wrist: the shoulder on that side is drawn up. With `aside` the arm goes out to the side so far
## (radians), and something at his back holds the rest of him.
func set_hanging(aside: float = 0.0) -> void:
	pivot.rotation.z = HANG_TILT * (1.0 - minf(aside, 1.0) * 0.6)
	if pose != null:
		pose.hung = 1.0
		pose.hung_aside = aside


## Where a bone is in the world (its joint, as last drawn), or this body's origin when the rig has no such bone.
func bone_position(key: StringName) -> Vector3:
	if pose == null or pose.bone(key) < 0:
		return global_position
	return skeleton.global_transform * pose.final_pose(skeleton, pose.bone(key)).origin


## Where a part is: the shoulder of an arm, the neck joint of the head.
func part_position(part: StringName) -> Vector3:
	if pose == null or pose.part_bone(part) < 0:
		return global_position + Vector3.UP * 1.4
	return skeleton.global_transform * pose.final_pose(skeleton, pose.part_bone(part)).origin


## Chest and belly heights above the feet of a standing body.
func chest() -> Vector3:
	return global_position + global_basis.y * 1.25


func belly() -> Vector3:
	return global_position + global_basis.y * 0.98


## The body's skinned meshes (head and torso), for cutting a piece out.
func meshes() -> Array[MeshInstance3D]:
	var list: Array[MeshInstance3D] = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.skin != null and mesh.mesh != null:
			list.append(mesh)
	return list
