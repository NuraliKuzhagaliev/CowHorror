class_name ZorkaForm
extends Node3D
## The body of Zorka, one of five stages (S0 normal, S1 wounded, S2 skull, S3 spider, S4 biped). It builds the right
## model with PS1 materials, shows the parts of the stage, plays the clip of what she does and moves from S2 to S3
## with the clip `transform`. It only draws: the brain, the senses and the collision of her `CharacterBody3D` stay in
## `Zorka`, which gives this node an intent (`ZorkaClips.Intent`) and listens to `box_changed`. The numbers are in
## `ZorkaClips`. Every peer runs its own copy from the replicated stage and her replicated position.

## The collision of the body changed (stage or folded legs): size and the height of its centre.
signal box_changed(size: Vector3, centre_y: float)
## The stage changed (also at the start of the change to S3, before the clip ends).
signal stage_changed(stage: int)
signal transform_finished
## A foot of the spider touched the ground (0 or 1 = which of the two touches of the cycle): sound and shake hook here.
signal stride(touch: int)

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
	var clip: String = ZorkaClips.clip_for(stage, current_intent, speed, folded)
	if clip == current_clip and not force:
		var ap: AnimationPlayer = player_node()
		if ap != null:
			ap.speed_scale = ZorkaClips.pace_for(clip, speed)
		return
	_play(clip, ZorkaClips.pace_for(clip, speed))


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
