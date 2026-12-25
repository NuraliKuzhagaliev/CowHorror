class_name ZorkaForm
extends Node3D
## The body of Zorka, one of five stages (S0 normal, S1 wounded, S2 skull, S3 spider, S4 biped). It builds the right
## model with PS1 materials, shows the parts of the stage, plays the clip of what she does and moves from S2 to S3
## with the clip `transform`. It only draws: the brain, the senses and the collision of her `CharacterBody3D` stay in
## `Zorka`, which gives this node an intent (`ZorkaClips.Intent`) and listens to `box_changed`. The numbers are in
## `ZorkaClips`. Every peer runs its own copy from the replicated stage and her replicated position.
##
## The decay (`ZorkaCombat`, the timeline and its numbers): when she closes on her prey the body runs forward along
## S0 -> S1 -> S2 -> S3 with torn blotches spreading over the atlas and the parts dissolving in or out (shader
## `zorka_decay.gdshader`), the flesh of the face falling off (`face_fell`, `Zorka` makes the prop), the spine coming
## through, and the spider model taking over with its own `transform` clip. The regeneration plays it backwards. The host
## sends the time and the direction; every peer draws the same frame of it.

## The collision of the body changed (stage or folded legs): size and the height of its centre.
signal box_changed(size: Vector3, centre_y: float)
## The stage changed (also at the start of the change to S3, before the clip ends).
signal stage_changed(stage: int)
signal transform_finished
## A foot of the spider touched the ground (0 or 1 = which of the two touches of the cycle): sound and shake hook here.
## In the combat form a tentacle tip touched the ground (0 or 1 = its group).
signal stride(touch: int)
## The decay started (true) or the regeneration started (false); and either reached its end.
signal combat_started(on: bool)
signal combat_finished(on: bool)
## Going forwards, the flesh of her face came off the skull (the host makes the fallen prop).
signal face_fell

const DECAY_SHADER: Shader = preload("res://game/monsters/zorka_decay.gdshader")
const DECAY_PARTS_SHADER: Shader = preload("res://game/monsters/zorka_decay_parts.gdshader")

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
## Seconds along the decay timeline (`ZorkaCombat`): the start time of her stage when she is herself.
var decay_time: float = 0.0
var _decay_dir: int = 0
var _decay_clock: float = 0.0
var _leg_reach: ZorkaLegReach
var _leg_growth: ZorkaLegGrowth
## Stage 3.5: how long her flesh legs are (metres, root to claw tip); 0 = her own legs.
var leg_length: float = 0.0
var _eyes_material: StandardMaterial3D
var _eyes_energy: float = 1.0
static var _textures: Dictionary[String, Texture2D] = {}


## Builds the body of a stage (the models are made when first needed). Safe to call again.
func setup(first_stage: int = ZorkaClips.Stage.S0) -> void:
	stage = clampi(first_stage, ZorkaClips.Stage.S0, ZorkaClips.Stage.S4)
	decay_time = _floor()
	_show_stage(false)


func is_transforming() -> bool:
	return _transforming


## True while a clip that must not be cut (the transformation, the legs unfolding, the regeneration) is running: the
## body should stand still.
func is_busy() -> bool:
	return _transforming or (_decay_dir < 0) or (is_combat() and ZorkaCombat.is_still(decay_time))


## Changes the stage. S2 to S3 plays the transformation when `animated`; anything else swaps at once.
func set_stage(new_stage: int, animated: bool = true) -> void:
	new_stage = clampi(new_stage, ZorkaClips.Stage.S0, ZorkaClips.Stage.S4)
	if new_stage == stage and not _transforming:
		return
	var from: int = stage
	if is_combat():
		# The story changed her body: the decay is dropped and she is that body at once.
		_decay_dir = 0
		decay_time = ZorkaCombat.start_of(new_stage)
		_end_decay_look()
	decay_time = ZorkaCombat.start_of(new_stage) if ZorkaCombat.allowed_for_stage(new_stage) else 0.0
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
	var clip: String = ZorkaClips.clip_for(_clip_stage(), intent, speed, folded)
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
	_advance_decay(delta)
	if _leg_growth != null:
		(_models[ZorkaClips.Kind.SPIDER] as Node3D).position.y = _leg_growth.lift()
	if _transforming or (is_combat() and decay_time < ZorkaCombat.TOTAL and decay_time >= ZorkaCombat.LEGS_START):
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


## The loop of the intent for the body she shows now (in the decay: the stage of the moment).
func _loop_clip() -> String:
	return ZorkaClips.clip_for(_clip_stage(), current_intent, speed, folded)


## The stage whose clips play: her own, or during the decay the one of the moment.
func _clip_stage() -> int:
	return ZorkaCombat.display_stage(decay_time) if is_combat() else stage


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


# ---- the decay and the regeneration (ZorkaCombat) ---------------------------------------------------

## Starts the decay towards the tentacle form (from wherever she is on the timeline; it also turns a regeneration
## round). Only the cow stages decay; anything else is ignored.
func start_decay() -> void:
	if not ZorkaCombat.allowed_for_stage(stage) or _decay_dir > 0:
		return
	if not is_combat():
		_ensure_spider()
		combat_started.emit(true)
	_decay_dir = 1


## Starts the regeneration back to her own stage.
func start_regen() -> void:
	if _decay_dir < 0 or decay_time <= _floor() + 0.001:
		return
	_decay_dir = -1
	combat_started.emit(false)


## Puts her at a moment of the timeline going a way (+1, -1 or 0): checkpoints, late joiners, host corrections.
func set_decay(time: float, direction: int) -> void:
	if not ZorkaCombat.allowed_for_stage(stage):
		time = _floor()
		direction = 0
	var was_decayed: bool = is_combat()
	decay_time = clampf(time, _floor(), ZorkaCombat.TOTAL)
	_decay_dir = signi(direction)
	if decay_time > _floor() + 0.001:
		_ensure_spider()
	_apply_decay()
	if was_decayed and not is_combat():
		_end_decay_look()


## True from the start of the decay until she has fully regenerated.
func is_combat() -> bool:
	return _decay_dir > 0 or decay_time > _floor() + 0.001


func is_in_tentacle_form() -> bool:
	return decay_time >= ZorkaCombat.TOTAL - 0.001


func is_regenerating() -> bool:
	return _decay_dir < 0


func decay_direction() -> int:
	return _decay_dir


## The flesh legs of the spider grab at `target` (visual only; the caller decides who is caught).
func reach_for(target: Node3D) -> void:
	_ensure_spider()
	if _leg_reach != null:
		_leg_reach.target = target


func retract() -> void:
	if _leg_reach != null:
		_leg_reach.target = null


func is_reaching() -> bool:
	return _leg_reach != null and _leg_reach.is_reaching()


## Stage 3.5: her four flesh legs grow to `metres` from root to claw tip (0 = they shrink back to her own). The spider
## body is built now if it is not yet, so the legs are long the moment it shows.
func set_leg_length(metres: float, seconds: float = ZorkaLegGrowth.GROW_SECONDS) -> void:
	leg_length = maxf(metres, 0.0)
	_ensure_spider()
	if _leg_growth != null:
		_leg_growth.seconds = seconds
		_leg_growth.length = leg_length


## How far the legs have grown (0 = her own, 1 = at `leg_length`).
func leg_growth() -> float:
	return _leg_growth.amount if _leg_growth != null else 0.0


## Where the rest-pose vertices of her face are in the world right now (for the fallen face prop).
func face_rest_to_world() -> Transform3D:
	var model: Node3D = _models.get(ZorkaClips.Kind.QUADRUPED) as Node3D
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D if model != null else null
	if skeleton == null:
		return global_transform
	var head: int = skeleton.find_bone("head")
	return skeleton.global_transform * skeleton.get_bone_global_pose(head) * skeleton.get_bone_global_rest(head).affine_inverse()


func face_mesh() -> MeshInstance3D:
	var model: Node3D = _models.get(ZorkaClips.Kind.QUADRUPED) as Node3D
	return model.find_child("zorka_hide_face", true, false) as MeshInstance3D if model != null else null


func _floor() -> float:
	return ZorkaCombat.start_of(stage) if ZorkaCombat.allowed_for_stage(stage) else 0.0


func _advance_decay(delta: float) -> void:
	_decay_clock += delta
	if _decay_dir == 0:
		return
	var before: float = decay_time
	var rate: float = 1.0 if _decay_dir > 0 else ZorkaCombat.REGEN_RATE
	decay_time = clampf(decay_time + float(_decay_dir) * delta * rate, _floor(), ZorkaCombat.TOTAL)
	if _decay_dir > 0:
		if before < ZorkaCombat.HEAD_DROP_AT and decay_time >= ZorkaCombat.HEAD_DROP_AT:
			face_fell.emit()
		if before < ZorkaCombat.SCREAM_AT and decay_time >= ZorkaCombat.SCREAM_AT:
			_one_shot = ""
			cue(ZorkaClips.Intent.SCREAM)
		if before < ZorkaCombat.SETTLE_AT and decay_time >= ZorkaCombat.SETTLE_AT:
			_one_shot = ""
			var ap: AnimationPlayer = _players.get(ZorkaClips.Kind.QUADRUPED) as AnimationPlayer
			if ap != null:
				current_clip = "idle"
				ap.speed_scale = 1.0
				ap.play("idle", ZorkaCombat.LEGS_START - ZorkaCombat.SETTLE_AT - 0.05)
		if decay_time >= ZorkaCombat.TOTAL:
			_decay_dir = 0
			combat_finished.emit(true)
	elif decay_time <= _floor():
		_decay_dir = 0
		_apply_decay()
		_end_decay_look()
		combat_finished.emit(false)
		return
	_apply_decay()


## The whole picture of the moment `decay_time` on both models: atlases, parts, the swap, the legs, the eyes.
func _apply_decay() -> void:
	if not is_combat():
		return
	var t: float = decay_time
	var quad: Node3D = _models.get(ZorkaClips.Kind.QUADRUPED) as Node3D
	var quad_shown: float = ZorkaCombat.quadruped_reveal(t)
	if quad != null:
		quad.visible = quad_shown > 0.0
		var pair: Array = ZorkaCombat.body_blend(t)
		var shake: Vector3 = ZorkaCombat.shudder(t, _decay_clock)
		quad.rotation = Vector3(shake.x, MODEL_YAW + shake.y, shake.z)
		for node: Node in quad.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			var reveal: float = _part_reveal(mesh.name, t) * quad_shown
			mesh.visible = reveal > 0.0
			var material: ShaderMaterial = mesh.get_surface_override_material(0) as ShaderMaterial
			if material == null:
				continue
			material.set_shader_parameter(&"reveal", reveal)
			if _is_parts(material):
				continue
			if ZorkaCombat.NATIVE_STAGE.has(mesh.name):
				material.set_shader_parameter(&"albedo_tex", body_texture(ZorkaCombat.NATIVE_STAGE[mesh.name]))
				material.set_shader_parameter(&"blend", 0.0)
			else:
				material.set_shader_parameter(&"albedo_tex", body_texture(int(pair[0])))
				material.set_shader_parameter(&"albedo_tex_b", body_texture(int(pair[1])))
				material.set_shader_parameter(&"blend", float(pair[2]))
	if _eyes_material != null:
		_eyes_material.emission_energy_multiplier = _eyes_energy * ZorkaCombat.eye_glow(t)
	var spider: Node3D = _models.get(ZorkaClips.Kind.SPIDER) as Node3D
	if spider != null:
		var spider_shown: float = ZorkaCombat.spider_reveal(t)
		spider.visible = spider_shown > 0.0
		for node: Node in spider.find_children("*", "MeshInstance3D", true, false):
			var material: ShaderMaterial = (node as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
			if material != null:
				material.set_shader_parameter(&"reveal", spider_shown)
	var kind: int = ZorkaClips.Kind.SPIDER if t >= ZorkaCombat.LEGS_START + ZorkaCombat.SWAP_SECONDS * 0.5 else ZorkaClips.Kind.QUADRUPED
	if kind != _active_kind:
		_active_kind = kind
		current_clip = ""
		_one_shot = ""
	_pose_legs(t)


## The quadruped part at `t`: the face falls at once on the way there and grows back on the way back.
func _part_reveal(mesh_name: String, t: float) -> float:
	if mesh_name in ["zorka_hide_face", "zorka_hide_glint"] and _decay_dir >= 0:
		return ZorkaCombat.face_reveal_forward(t)
	return ZorkaCombat.part_reveal(mesh_name, t)


## While the legs unfold or fold, the spider holds the frame of its `transform` clip that belongs to `t`.
func _pose_legs(t: float) -> void:
	var ap: AnimationPlayer = _players.get(ZorkaClips.Kind.SPIDER) as AnimationPlayer
	if ap == null:
		return
	if t < ZorkaCombat.TOTAL - 0.001:
		if ap.current_animation != "transform":
			ap.play("transform", 0.0)
		ap.speed_scale = 0.0
		ap.seek(ZorkaCombat.legs_clip_time(t), true)
		if _active_kind == ZorkaClips.Kind.SPIDER:
			current_clip = "transform"
	elif ap.current_animation == "transform" and _active_kind == ZorkaClips.Kind.SPIDER:
		ap.speed_scale = 1.0
		current_clip = ""


## Back to the plain body of her stage, the way `_show_stage` draws it.
func _end_decay_look() -> void:
	for kind: int in [ZorkaClips.Kind.QUADRUPED, ZorkaClips.Kind.SPIDER]:
		var model: Node3D = _models.get(kind) as Node3D
		if model == null:
			continue
		model.rotation = Vector3(0.0, MODEL_YAW, 0.0)
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var material: ShaderMaterial = (node as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
			if material != null:
				material.set_shader_parameter(&"reveal", 1.0)
				material.set_shader_parameter(&"blend", 0.0)
	if _eyes_material != null:
		_eyes_material.emission_energy_multiplier = _eyes_energy
	retract()
	_show_stage(false)


## The spider model is built when the decay first starts, so the swap later costs nothing.
func _ensure_spider() -> void:
	if not _models.has(ZorkaClips.Kind.SPIDER):
		_build(ZorkaClips.Kind.SPIDER)
		_models[ZorkaClips.Kind.SPIDER].visible = _active_kind == ZorkaClips.Kind.SPIDER
		_apply_textures(_models[ZorkaClips.Kind.SPIDER], ZorkaClips.Stage.S3)


## Every mesh of a model gets the decay shader (the PS1 surface plus blend and dissolve); the glowing eyes keep theirs.
func _use_decay_materials(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var source: Material = mesh.get_surface_override_material(0)
		if source == null or (source is StandardMaterial3D and (source as StandardMaterial3D).emission_enabled):
			if source is StandardMaterial3D and mesh.name == "zorka_eyes" and _eyes_material == null:
				_eyes_material = source as StandardMaterial3D
				_eyes_energy = _eyes_material.emission_energy_multiplier
			continue
		var parts: bool = _is_parts(source)
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = DECAY_PARTS_SHADER if parts else DECAY_SHADER
		material.resource_name = source.resource_name
		material.set_shader_parameter(&"use_texture", true)
		material.set_shader_parameter(&"alpha_cut", 0.5 if parts else 0.0)
		for surface: int in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(surface, material)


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
	# Before the model enters the tree, so the renderer never holds the PS1 materials these replace.
	if kind in [ZorkaClips.Kind.QUADRUPED, ZorkaClips.Kind.SPIDER]:
		_use_decay_materials(model)
	add_child(model)
	_models[kind] = model
	var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_players[kind] = ap
	_set_loops(ap, kind)
	if kind == ZorkaClips.Kind.SPIDER:
		var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
		if skeleton != null:
			# The legs grow first, then the front pair grabs with the long legs.
			_leg_growth = ZorkaLegGrowth.new()
			_leg_growth.name = "LegGrowth"
			_leg_growth.length = leg_length
			_leg_growth.active = false
			skeleton.add_child(_leg_growth)
			_leg_reach = ZorkaLegReach.new()
			_leg_reach.name = "LegReach"
			_leg_reach.active = false
			skeleton.add_child(_leg_reach)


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


func _apply_textures(model: Node3D, for_stage: int = -1) -> void:
	var body: Texture2D = _texture(ZorkaClips.BODY_TEXTURE[stage if for_stage < 0 else for_stage])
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


## The body atlas of a stage.
static func body_texture(of_stage: int) -> Texture2D:
	return _texture(ZorkaClips.BODY_TEXTURE[clampi(of_stage, ZorkaClips.Stage.S0, ZorkaClips.Stage.S4)])


func _is_parts(material: Material) -> bool:
	return material != null and material.resource_name.contains("parts")


static func _texture(file: String) -> Texture2D:
	if not _textures.has(file) or not is_instance_valid(_textures[file]):
		_textures[file] = load(ZorkaClips.TEXTURE_DIR + file) as Texture2D
	return _textures[file]
