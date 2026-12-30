class_name DreamFigure
extends Node3D
## Somebody in a dream: a character's own model that walks as one does, or the same as a black silhouette, a plain person
## without a face. When nearly all has rotted living eyes open in the black (`open_eyes`): some look straight on, in others
## they run about. Seen by the dream's camera only.

const ARMAN: PackedScene = preload("res://assets/models/characters/p5/char_p5.glb")
## Between the eyes of a model without a bone for the camera (Timur, who also looks the other way), as it was drawn.
const EYES_DRAWN: Vector3 = Vector3(0.0, 1.64, -0.1)
## As old as the head of a scarecrow (DreamCrow).
const SACKCLOTH: Color = Color(0.78, 0.6, 0.38)
## In so many of them the eyes run about.
const RESTLESS: float = 0.4

var _player: AnimationPlayer
var _human: bool = false
var _skeleton: Skeleton3D
## The black of a silhouette, its eyes in it (null: a friend).
var _black: ShaderMaterial
var _is_awake: bool = false
## The skins of a hollow one, their light.
var _hollow: Array[ShaderMaterial] = []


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


## A friend, or Arman (below zero), whose face is only holes (dream_hollow.gdshader). `skin_of`: a picture of DreamKit instead
## of their own skin and clothes, the sackcloth of a scarecrow.
static func hollow(character: int, skin_of: String = "") -> DreamFigure:
	var figure: DreamFigure = friend(character)
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece.mesh == null:
			continue
		for surface: int in piece.mesh.get_surface_count():
			var before: ShaderMaterial = piece.get_active_material(surface) as ShaderMaterial
			var skin: ShaderMaterial = ShaderMaterial.new()
			skin.shader = preload("res://game/farmstead/dreams/dream_hollow.gdshader")
			if skin_of != "":
				skin.set_shader_parameter(&"skin", DreamKit.picture(skin_of))
				skin.set_shader_parameter(&"tint", SACKCLOTH)
				skin.set_shader_parameter(&"colour_left", 0.9)
			elif before != null:
				skin.set_shader_parameter(&"skin", before.get_shader_parameter(&"albedo_tex"))
				var tint: Variant = before.get_shader_parameter(&"albedo")
				if tint is Color:
					skin.set_shader_parameter(&"tint", tint)
			# Until `gape` they are as they were.
			skin.set_shader_parameter(&"drained", 0.0)
			skin.set_shader_parameter(&"glow", 0.0)
			piece.set_surface_override_material(surface, skin)
			figure._hollow.append(skin)
	return figure


## How wide the mouth of a hollow one is open (0..1), and how much light its face has of its own.
func gape(share: float, glow: float) -> void:
	for skin: ShaderMaterial in _hollow:
		skin.set_shader_parameter(&"gape", share)
		skin.set_shader_parameter(&"glow", glow)
		skin.set_shader_parameter(&"drained", 1.0)
		_hold_to_head(skin)


## Between its eyes, in the world.
func eyes_at() -> Vector3:
	var head: int = _skeleton.find_bone(HumanRig.HEAD_BONE) if _skeleton != null else -1
	if head < 0:
		return global_position + global_basis.y * 1.6
	return _skeleton.to_global(_skeleton.get_bone_global_pose(head) * _skeleton.get_bone_global_rest(head).affine_inverse() * _eyes_drawn())


## Between the eyes, where they were when the model was drawn.
func _eyes_drawn() -> Vector3:
	var bone: int = _skeleton.find_bone(HumanRig.CAMERA_BONE)
	return _skeleton.get_bone_global_rest(bone).origin if bone >= 0 else EYES_DRAWN


## On which layers it is seen: those of a second sleeper are shown to one camera only.
func show_on(layer: int) -> void:
	for node: Node in find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).layers = layer


## What is drawn on a head goes with it: back to where the head was when it was drawn, there it has its place.
func _hold_to_head(look: ShaderMaterial) -> void:
	var head: int = _skeleton.find_bone(HumanRig.HEAD_BONE) if _skeleton != null else -1
	if head < 0:
		return
	# The shaders want a face that looks to +Z.
	var turn: Transform3D = Transform3D.IDENTITY if _human else Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	look.set_shader_parameter(&"to_rest", turn * _skeleton.get_bone_global_rest(head) * _skeleton.get_bone_global_pose(head).affine_inverse())
	look.set_shader_parameter(&"between", turn * _eyes_drawn())


## How wide its eyes are open (0..1). They are in the skin of its head and go with it.
func open_eyes(share: float) -> void:
	if _black == null or _skeleton == null or (share <= 0.0 and not _is_awake):
		return
	_is_awake = share > 0.0
	_black.set_shader_parameter(&"open", share)
	_hold_to_head(_black)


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
