class_name ZorkaForm
extends Node3D
## The body of Zorka, one of five stages (S0 normal, S1 wounded, S2 skull, S3 spider, S4 biped). It builds the right
## model with PS1 materials, shows the parts of the stage, plays the clip of what she does and moves from S2 to S3
## with the clip `transform`. It only draws: the brain, the senses and the collision of her `CharacterBody3D` stay in
## `Zorka`, which gives this node an intent (`ZorkaClips.Intent`) and listens to `box_changed`. The numbers are in
## `ZorkaClips`. Every peer runs its own copy from the replicated stage and her replicated position.
##
## The combat form (on top of the cow stages S0 to S2; numbers in `ZorkaCombat`, tentacles in `ZorkaTentacles`):
##   cow, hunting --(the one she hunts within TRANSFORM_RANGE 10 m; host decides, reliable RPC)--> TRANSFORM 1.3 s
##     0.00-0.35  the eyes and the open mouth start to glow red, the body shudders and throbs (swells in bursts)
##     0.18-0.60  red tentacles tear out of the flanks and the back (blood spray at 0.22), flailing in the air
##     0.30-0.80  the cow's own legs fold up under the belly; 0.40-0.92 the tentacles lift the body 0.55 m
##     0.72-1.00  eight tips plant on the ground, two whips stay up and wave; a scream plays from the start
##   COMBAT: she runs on the tentacles (procedural steps from her real speed on every peer, like `LimbAnimator`);
##     the brain gives her `DifficultyTable.combat_chase_speed` (the old chase speed) instead of a cow's trot
##   COMBAT, not hunting and nobody alive within REVERT_RANGE 40 m --> REVERT 1.0 s (the same, backwards) --> cow
## Progress 0 to 1 drives every part through pure functions, so all peers draw the same picture at the same moment.

## The collision of the body changed (stage or folded legs): size and the height of its centre.
signal box_changed(size: Vector3, centre_y: float)
## The stage changed (also at the start of the change to S3, before the clip ends).
signal stage_changed(stage: int)
signal transform_finished
## A foot of the spider touched the ground (0 or 1 = which of the two touches of the cycle): sound and shake hook here.
## In the combat form a tentacle tip touched the ground (0 or 1 = its group).
signal stride(touch: int)
## The combat form started to come (true) or to go (false), and finished coming or going.
signal combat_started(on: bool)
signal combat_finished(on: bool)

const BLEND_SECONDS: float = 0.15
const SPEED_SMOOTH: float = 8.0
## The models look down +Z (Blender -Y), the game looks down -Z.
const MODEL_YAW: float = PI

var stage: int = ZorkaClips.Stage.S0
## The spider with her legs folded (a narrow place): the clip and the box change.
var folded: bool = false
## What the body shows now (for tests and the debug view).
var current_clip: String = ""
var current_intent: ZorkaClips.Intent = ZorkaClips.Intent.IDLE
var speed: float = 0.0

var _models: Dictionary[int, Node3D] = {}
var _players: Dictionary[int, AnimationPlayer] = {}
var _active_kind: int = -1
var _last_position: Vector3 = Vector3.ZERO
var _have_last: bool = false
var _one_shot: String = ""
var _transforming: bool = false
var _last_phase: float = 0.0
var _pop_tween: Tween
## 0 = the plain cow, 1 = the full combat form; it runs towards `_combat_target` at the speed of the change.
var combat_progress: float = 0.0
var _combat_target: float = 0.0
var _combat_clock: float = 0.0
var tentacles: ZorkaTentacles
var _combat_pose: ZorkaCombatPose
var _glow_eyes: Array[MeshInstance3D] = []
var _glow_material: StandardMaterial3D
var _mouth_light: OmniLight3D
static var _textures: Dictionary[String, Texture2D] = {}


## Builds the body of a stage (the models are made when first needed). Safe to call again.
func setup(first_stage: int = ZorkaClips.Stage.S0) -> void:
	stage = clampi(first_stage, ZorkaClips.Stage.S0, ZorkaClips.Stage.S4)
	_show_stage(false)


func is_transforming() -> bool:
	return _transforming


## True while a clip that must not be cut (the transformation) is running: the body should stand still.
func is_busy() -> bool:
	return _transforming


## Changes the stage. S2 to S3 plays the transformation when `animated`; anything else swaps at once.
func set_stage(new_stage: int, animated: bool = true) -> void:
	new_stage = clampi(new_stage, ZorkaClips.Stage.S0, ZorkaClips.Stage.S4)
	if new_stage == stage and not _transforming:
		return
	var from: int = stage
	if not ZorkaCombat.allowed_for_stage(new_stage):
		set_combat(false, false)
	if _transforming and new_stage != ZorkaClips.Stage.S3:
		_transforming = false
	stage = new_stage
	_show_stage(true)
	if animated and from == ZorkaClips.Stage.S2 and new_stage == ZorkaClips.Stage.S3:
		_start_transform()
	elif animated and new_stage == ZorkaClips.Stage.S4 and from != ZorkaClips.Stage.S4:
		_pop_in_biped()
	else:
		_transforming = false
		_play_loop_for_intent(true)
	stage_changed.emit(stage)


## One-shot cues from the brain: a scream, an attack, the loss of the target. They play once and the body goes on.
func cue(intent: ZorkaClips.Intent) -> void:
	if _transforming:
		return
	var clip: String = ZorkaClips.clip_for(stage, intent, speed, folded)
	if ZorkaClips.is_loop(clip) and intent != ZorkaClips.Intent.BASH_DOOR:
		return
	_one_shot = clip
	_play(clip, 1.0)


## What the body does between the cues; called every frame by `Zorka`.
func set_intent(intent: ZorkaClips.Intent) -> void:
	current_intent = intent


func set_folded(value: bool) -> void:
	if folded == value:
		return
	folded = value
	_emit_box()


func box_size() -> Vector3:
	return ZorkaClips.box_size(stage, folded)


func model_node() -> Node3D:
	return _models.get(_active_kind) as Node3D


func player_node() -> AnimationPlayer:
	return _players.get(_active_kind) as AnimationPlayer


func part(mesh_name: String) -> MeshInstance3D:
	var model: Node3D = model_node()
	return model.find_child(mesh_name, true, false) as MeshInstance3D if model != null else null


func _process(delta: float) -> void:
	_measure_speed(delta)
	_advance_combat(delta)
	if _transforming:
		return
	if _one_shot != "":
		var ap: AnimationPlayer = player_node()
		if ap == null or not ap.is_playing() or ap.current_animation != _plain(_one_shot):
			_one_shot = ""
		else:
			return
	_play_loop_for_intent(false)
	_emit_strides()


func _measure_speed(delta: float) -> void:
	var here: Vector3 = global_position
	if _have_last and delta > 0.0:
		var flat: Vector3 = (here - _last_position) * Vector3(1.0, 0.0, 1.0)
		speed = lerpf(speed, flat.length() / delta, clampf(delta * SPEED_SMOOTH, 0.0, 1.0))
		if speed < 0.02:
			speed = 0.0
	_last_position = here
	_have_last = true


func _play_loop_for_intent(force: bool) -> void:
	var clip: String = _loop_clip()
	if clip == current_clip and not force:
		var ap: AnimationPlayer = player_node()
		if ap != null:
			ap.speed_scale = ZorkaClips.pace_for(clip, speed)
		return
	_play(clip, ZorkaClips.pace_for(clip, speed))


## The loop of the intent; carried by the tentacles, the cow holds her stare instead of galloping in the air.
func _loop_clip() -> String:
	if ZorkaCombat.plant(combat_progress) >= 0.5 and current_intent in [ZorkaClips.Intent.MOVE, ZorkaClips.Intent.STARE]:
		return "idle_stare"
	return ZorkaClips.clip_for(stage, current_intent, speed, folded)


func _plain(clip: String) -> String:
	return clip.trim_prefix(ZorkaClips.BIPED_PREFIX)


func _play(clip: String, pace: float) -> void:
	var ap: AnimationPlayer = player_node()
	if ap == null:
		return
	var plain: String = _plain(clip)
	if not ap.has_animation(plain):
		push_warning("Zorka body has no clip %s" % plain)
		return
	current_clip = clip
	ap.speed_scale = pace
	ap.play(plain, BLEND_SECONDS)
	_last_phase = 0.0


func _emit_strides() -> void:
	if not ZorkaClips.STRIDE_TIMES.has(current_clip):
		return
	var ap: AnimationPlayer = player_node()
	if ap == null or not ap.is_playing():
		return
	var cycle: float = ZorkaClips.seconds_of(current_clip)
	var phase: float = fposmod(ap.current_animation_position, cycle)
	var times: Array = ZorkaClips.STRIDE_TIMES[current_clip]
	for index: int in times.size():
		var at: float = float(times[index])
		var crossed: bool = (_last_phase < at and phase >= at) or (phase < _last_phase and (at <= phase or at > _last_phase))
		if crossed:
			stride.emit(index)
	_last_phase = phase


# ---- the combat form (ZorkaCombat) ----------------------------------------------------------------

## Into the combat form (`on`) or back. `animated` plays the change; otherwise it jumps (checkpoints, late joiners).
## Only the cow stages take it; anything else is ignored.
func set_combat(on: bool, animated: bool = true) -> void:
	if on and not ZorkaCombat.allowed_for_stage(stage):
		return
	var target: float = 1.0 if on else 0.0
	if is_equal_approx(target, _combat_target) and (animated or is_equal_approx(combat_progress, target)):
		return
	_combat_target = target
	combat_started.emit(on)
	if not animated:
		combat_progress = target
		_apply_combat()
		combat_finished.emit(on)
		return
	if on:
		_combat_clock = 0.0
		cue(ZorkaClips.Intent.SCREAM)


func is_combat() -> bool:
	return _combat_target > 0.0


## True while the change is under way (either way).
func is_changing() -> bool:
	return not is_equal_approx(combat_progress, _combat_target)


## The whips and the two front tentacles grab at `target` (visual only; the caller decides who is caught).
func reach_for(target: Node3D) -> void:
	if tentacles != null:
		tentacles.reach_for(target)


func retract() -> void:
	if tentacles != null:
		tentacles.retract()


func _advance_combat(delta: float) -> void:
	_combat_clock += delta
	if is_changing():
		var before: float = combat_progress
		var seconds: float = ZorkaCombat.TRANSFORM_SECONDS if _combat_target > combat_progress else ZorkaCombat.REVERT_SECONDS
		combat_progress = move_toward(combat_progress, _combat_target, delta / seconds)
		if before < ZorkaCombat.BURST_AT and combat_progress >= ZorkaCombat.BURST_AT and _combat_target > 0.0:
			_spray_blood()
		if not is_changing():
			combat_finished.emit(_combat_target > 0.0)
	_apply_combat()


## Puts the whole picture of the progress on the model: swell, shudder, lift, folded legs, jaw, glow, tentacles.
func _apply_combat() -> void:
	var model: Node3D = _models.get(ZorkaClips.Kind.QUADRUPED) as Node3D
	if model == null:
		return
	var p: float = combat_progress
	var shake: Vector3 = ZorkaCombat.shudder(p, _combat_clock)
	model.position = Vector3(0.0, ZorkaCombat.lift(p), 0.0)
	model.rotation = Vector3(shake.x, MODEL_YAW + shake.y, shake.z)
	var grow: float = ZorkaCombat.swell(p)
	# Swelling is mostly round the belly: wider and deeper more than longer.
	model.scale = Vector3(grow * 1.06 - 0.06, grow, grow * 0.97 + 0.03)
	if _combat_pose != null:
		_combat_pose.active = p > 0.0
		_combat_pose.fold = ZorkaCombat.leg_fold(p)
		_combat_pose.jaw_open = ZorkaCombat.jaw(p)
	var glow: float = ZorkaCombat.eye_glow(p)
	for eye: MeshInstance3D in _glow_eyes:
		eye.visible = glow > 0.01
	if _glow_material != null:
		_glow_material.albedo_color = Color(ZorkaCombat.GLOW_COLOR, glow)
		_glow_material.emission_energy_multiplier = 3.0 * glow
	if _mouth_light != null:
		_mouth_light.visible = glow > 0.01
		# A slow throb, so the light seems to breathe out of her.
		_mouth_light.light_energy = ZorkaCombat.GLOW_LIGHT_ENERGY * glow * (0.8 + 0.2 * sin(_combat_clock * 7.0))
	if tentacles != null:
		tentacles.progress = p if _active_kind == ZorkaClips.Kind.QUADRUPED else 0.0
		tentacles.body = model.transform
		tentacles.clock = _combat_clock


func _spray_blood() -> void:
	if not is_inside_tree():
		return
	var belly: Vector3 = global_transform * Vector3(0.0, 0.9 + ZorkaCombat.LIFT * 0.3, 0.0)
	Vfx.burst(self, belly, Color(0.45, 0.02, 0.03), 26, 3.6, 0.07, 9.0, 0.9)


## The glowing eyes, the light in her mouth, the leg fold and the tentacles: built once with the quadruped model.
func _build_combat(model: Node3D) -> void:
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	_combat_pose = ZorkaCombatPose.new()
	_combat_pose.name = "CombatPose"
	_combat_pose.active = false
	skeleton.add_child(_combat_pose)
	var head: int = skeleton.find_bone("head")
	if head >= 0:
		var attachment: BoneAttachment3D = BoneAttachment3D.new()
		attachment.name = "CombatGlow"
		skeleton.add_child(attachment)
		attachment.bone_name = "head"
		var rest: Transform3D = skeleton.get_bone_global_rest(head)
		_glow_material = StandardMaterial3D.new()
		_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow_material.emission_enabled = true
		_glow_material.emission = ZorkaCombat.GLOW_COLOR
		var eye_mesh: SphereMesh = SphereMesh.new()
		eye_mesh.radius = 0.065
		eye_mesh.height = 0.1
		eye_mesh.radial_segments = 6
		eye_mesh.rings = 3
		for side: float in [1.0, -1.0]:
			var eye: MeshInstance3D = MeshInstance3D.new()
			eye.name = "GlowEyeL" if side > 0.0 else "GlowEyeR"
			eye.mesh = eye_mesh
			eye.material_override = _glow_material
			eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# The model's eyes sit at x 0.17, y 1.40, z 1.15 of the model; the attachment follows the head bone.
			eye.position = rest.affine_inverse() * Vector3(0.17 * side, 1.405, 1.16)
			eye.visible = false
			attachment.add_child(eye)
			_glow_eyes.append(eye)
		_mouth_light = OmniLight3D.new()
		_mouth_light.name = "MouthGlow"
		_mouth_light.light_color = ZorkaCombat.GLOW_COLOR
		_mouth_light.omni_range = ZorkaCombat.GLOW_LIGHT_RANGE
		_mouth_light.shadow_enabled = false
		_mouth_light.position = rest.affine_inverse() * Vector3(0.0, 1.2, 1.3)
		_mouth_light.visible = false
		attachment.add_child(_mouth_light)
	tentacles = ZorkaTentacles.new()
	tentacles.name = "Tentacles"
	add_child(tentacles)
	tentacles.planted.connect(func(_index: int, group: int) -> void: stride.emit(group))


# ---- stages and the transformation ---------------------------------------------------------------

func _start_transform() -> void:
	_transforming = true
	_one_shot = ""
	_play("transform", 1.0)
	var ap: AnimationPlayer = player_node()
	if ap != null:
		ap.animation_finished.connect(_on_transform_done, CONNECT_ONE_SHOT)
	# A safety net: the clip ends by itself, but a freed player or a paused tree must not leave her frozen.
	get_tree().create_timer(ZorkaClips.TRANSFORM_SECONDS + 0.5).timeout.connect(_finish_transform)


func _on_transform_done(_clip: StringName) -> void:
	_finish_transform()


func _finish_transform() -> void:
	if not _transforming:
		return
	_transforming = false
	current_clip = ""
	_play_loop_for_intent(true)
	transform_finished.emit()


func _pop_in_biped() -> void:
	_transforming = false
	_one_shot = ""
	_play_loop_for_intent(true)
	var model: Node3D = model_node()
	if model == null:
		return
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	model.scale = Vector3.ONE * 0.6
	_pop_tween = create_tween()
	_pop_tween.tween_property(model, "scale", Vector3.ONE, ZorkaClips.BIPED_ARRIVE_SECONDS)
	cue(ZorkaClips.Intent.SCREAM)


## Shows the model of the stage (and only it), its parts and its textures, and tells the body its new box.
func _show_stage(changed: bool) -> void:
	var kind: int = ZorkaClips.kind_of(stage)
	if not _models.has(kind):
		_build(kind)
	for other: int in _models:
		_models[other].visible = other == kind
	_active_kind = kind
	if kind == ZorkaClips.Kind.QUADRUPED:
		_apply_quadruped_parts()
	_apply_textures(_models[kind])
	if not changed:
		current_clip = ""
		_play_loop_for_intent(true)
	_emit_box()


func _emit_box() -> void:
	var size: Vector3 = box_size()
	box_changed.emit(size, size.y * 0.5)


func _build(kind: int) -> void:
	var scene: PackedScene = load(ZorkaClips.MODEL_DIR + ZorkaClips.MODEL_FILES[kind]) as PackedScene
	var model: Node3D = scene.instantiate() as Node3D
	model.rotation.y = MODEL_YAW
	# Every instance owns its materials: stages differ in texture, and two Zorkas can stand in different stages.
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var source: Material = mesh.get_active_material(surface)
			if source == null:
				continue
			var own: Material = source.duplicate() as Material
			# The exporter marks every material double-sided; only the cut-out small parts really are (ASSETS.md),
			# and a single-sided body is what lets the PS1 shader take it.
			if own is StandardMaterial3D and not _is_parts(own):
				(own as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_BACK
			mesh.set_surface_override_material(surface, own)
	PsxMaterial.apply_to(model)
	_pixelate_the_rest(model)
	add_child(model)
	_models[kind] = model
	var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_players[kind] = ap
	_set_loops(ap, kind)
	if kind == ZorkaClips.Kind.QUADRUPED:
		_build_combat(model)


## Materials the PS1 shader cannot stand in for (glowing eyes, the cut-out small parts) still look at their pixels.
func _pixelate_the_rest(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for surface: int in mesh.mesh.get_surface_count():
			var standard: StandardMaterial3D = mesh.get_surface_override_material(surface) as StandardMaterial3D
			if standard != null:
				standard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST


## The imported clips all start as one-shots and carry one key more than the cycle; the table says which loop and how long.
func _set_loops(ap: AnimationPlayer, kind: int) -> void:
	if ap == null:
		return
	for plain: String in ap.get_animation_list():
		var key: String = (ZorkaClips.BIPED_PREFIX + plain) if kind == ZorkaClips.Kind.BIPED else plain
		var info: Dictionary = ZorkaClips.clip_info(key)
		if info.is_empty():
			continue
		var animation: Animation = ap.get_animation(plain)
		if bool(info["loop"]):
			animation.length = minf(animation.length, float(info["seconds"]))
			animation.loop_mode = Animation.LOOP_LINEAR
		else:
			animation.loop_mode = Animation.LOOP_NONE


func _apply_quadruped_parts() -> void:
	var model: Node3D = _models[ZorkaClips.Kind.QUADRUPED]
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		node.visible = ZorkaClips.part_shown(node.name, stage)


func _apply_textures(model: Node3D) -> void:
	var body: Texture2D = _texture(ZorkaClips.BODY_TEXTURE[stage])
	var parts: Texture2D = _texture(ZorkaClips.PARTS_TEXTURE)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var material: Material = mesh.get_surface_override_material(0)
		var uses_parts: bool = _is_parts(material)
		var texture: Texture2D = parts if uses_parts else body
		if material is ShaderMaterial:
			(material as ShaderMaterial).set_shader_parameter(&"albedo_tex", texture)
			(material as ShaderMaterial).set_shader_parameter(&"use_texture", true)
		elif material is StandardMaterial3D:
			(material as StandardMaterial3D).albedo_texture = texture


func _is_parts(material: Material) -> bool:
	return material != null and material.resource_name.contains("parts")


static func _texture(file: String) -> Texture2D:
	if not _textures.has(file) or not is_instance_valid(_textures[file]):
		_textures[file] = load(ZorkaClips.TEXTURE_DIR + file) as Texture2D
	return _textures[file]
