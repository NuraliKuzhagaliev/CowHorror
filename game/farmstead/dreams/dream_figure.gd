class_name DreamFigure
extends Node3D
## Somebody in a dream: a character's own model that walks as one does, or the same as a black silhouette, a plain person
## without a face. When nearly all has rotted living eyes open in the black (`open_eyes`): some look straight on, in others
## they run about. Seen by the dream's camera only.

const ARMAN: PackedScene = preload("res://assets/models/characters/p5/char_p5.glb")
## In so many of them the eyes run about.
const RESTLESS: float = 0.4

var _player: AnimationPlayer
var _human: bool = false
var _skeleton: Skeleton3D
## The black of a silhouette, its eyes in it (null: a friend).
var _black: ShaderMaterial
var _is_awake: bool = false


## A friend: `character` as in PlayerRegistry.CHARACTERS, below zero Arman.
static func friend(character: int) -> DreamFigure:
	var scene: PackedScene = ARMAN if character < 0 else Player.BODY_MODELS[clampi(character, 0, Player.BODY_MODELS.size() - 1)]
	return _make(scene)


static func shadow() -> DreamFigure:
	var figure: DreamFigure = _make(ARMAN)
	figure._black = ShaderMaterial.new()
	figure._black.shader = preload("res://game/farmstead/dreams/dream_silhouette.gdshader")
	figure._black.set_shader_parameter(&"frames", DreamKit.picture("eye_gif"))
	figure._black.set_shader_parameter(&"is_restless", randf() < RESTLESS)
	figure._black.set_shader_parameter(&"seed", randf() * 9.0)
	for node: Node in figure.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).material_override = figure._black
	return figure


## How wide its eyes are open (0..1). They are in the skin of its head and go with it.
func open_eyes(share: float) -> void:
	if _black == null or _skeleton == null or (share <= 0.0 and not _is_awake):
		return
	_is_awake = share > 0.0
	var head: int = _skeleton.find_bone(HumanRig.HEAD_BONE)
	_black.set_shader_parameter(&"open", share)
	# Back to where the head was when it was drawn: there the eyes have their places.
	_black.set_shader_parameter(&"to_rest", _skeleton.get_bone_global_rest(head) * _skeleton.get_bone_global_pose(head).affine_inverse())
	_black.set_shader_parameter(&"between", _skeleton.get_bone_global_rest(_skeleton.find_bone(HumanRig.CAMERA_BONE)).origin)


static func _make(scene: PackedScene) -> DreamFigure:
	var figure: DreamFigure = DreamFigure.new()
	var model: Node3D = scene.instantiate() as Node3D
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	figure._skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	figure._human = not skeletons.is_empty() and HumanRig.is_human(skeletons[0] as Skeleton3D)
	if figure._human:
		HumanRig.prepare(model)
		model.rotation.y = HumanRig.MODEL_YAW
	figure.add_child(model)
	PsxMaterial.apply_to(model)
	HeroLook.dress(model)
	for node: Node in model.find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).layers = DreamBuilder.LAYER
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		figure._player = players[0] as AnimationPlayer
		if figure._human:
			HumanRig.set_loops(figure._player)
		else:
			for clip: StringName in CharacterAnimator.LOOPED:
				if figure._player.has_animation(clip):
					figure._player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return figure


## Moves the legs for this ground speed (m/s).
func pace(speed: float) -> void:
	if _player == null:
		return
	var clip: StringName = HumanRig.pick(speed, false, false) if _human else CharacterAnimator.pick(Vector3(0.0, 0.0, speed), false)
	_player.speed_scale = HumanRig.pace(clip, speed) if _human else speed / float(CharacterAnimator.DRAWN_SPEED.get(clip, maxf(speed, 0.01)))
	if clip == &"idle":
		_player.speed_scale = 1.0
	if _player.assigned_animation != clip:
		_player.play(clip, 0.2)


## Turns towards a way on the ground (the models look down -Z).
func face(way: Vector3, share: float = 1.0) -> void:
	if Vector2(way.x, way.z).length() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), clampf(share, 0.0, 1.0))
