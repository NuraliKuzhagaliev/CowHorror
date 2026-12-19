class_name CowSfx
extends RefCounted
## The sounds of the cow monster (Zorka and her kind): docs/AUDIO_PASS.md section 5. Zorka plays the chase loop
## (a generated take, docs/AI_SOUNDS_CH1.md) while she hunts. Every call is local presentation: the host sends the
## event, each peer plays it.
##
##   CowSfx.play_idle(pos)            a wet huff and a low grumble, close and quiet (4 variants)
##   CowSfx.play_alert(pos)           a snort and a rising, choking bellow: she noticed something (3 variants)
##   CowSfx.play_transform(pos)       bones snapping, flesh tearing, a groan sliding into a roar, 4.5 s (2 variants)
##   CowSfx.play_roar(pos)            the big low distorted roar with sub-bass (3 variants)
##   CowSfx.play_chase_loop(node)     breathing, growl and an infrasound throb that follow `node` (fades in)
##   CowSfx.stop_chase_loop(node)     fades that loop out and frees it
##   CowSfx.play_kill_hit(pos)        the kill: a body blow, crushed bones, a wet bite (3 variants)
##
## One-shots return their player (null when 12 are already playing or there is no scene tree) and free themselves at the end; a variant
## never repeats twice in a row. Files: assets/audio/sfx/cow (built by tools/make_audio_pass.py, own work and CC0 layers).

const FOLDER: String = "res://assets/audio/sfx/cow/cow_%s.wav"
const CHASE_LOOP: String = "res://assets/audio/sfx/cow/cow_chase_loop.wav"
const GROUP: StringName = &"cow_sfx_one_shot"
const LOOP_NAME: String = "CowChaseLoop"
const MAX_ONE_SHOTS: int = 12
const CHASE_FADE_IN: float = 0.8
const CHASE_FADE_OUT: float = 1.2
const SILENT_DB: float = -60.0

## Event -> [variants, unit size (m), reach (m), pitch spread].
const EVENTS: Dictionary[String, Array] = {
	"idle": [4, 3.0, 18.0, 0.04],
	"alert": [3, 6.0, 35.0, 0.03],
	"transform": [2, 8.0, 45.0, 0.0],
	"roar": [3, 12.0, 70.0, 0.03],
	"kill_hit": [3, 4.0, 25.0, 0.03],
}
## Heard over the night from 25 m on (docs/COW_VOICE.md).
const CHASE_UNIT_SIZE: float = 12.0
const CHASE_REACH: float = 120.0

static var _last: Dictionary[String, int] = {}
static var _cache: Dictionary[String, AudioStream] = {}


static func play_idle(pos: Vector3, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	return _play("idle", pos, volume_db)


static func play_alert(pos: Vector3, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	return _play("alert", pos, volume_db)


static func play_transform(pos: Vector3, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	return _play("transform", pos, volume_db)


static func play_roar(pos: Vector3, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	return _play("roar", pos, volume_db)


static func play_kill_hit(pos: Vector3, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	return _play("kill_hit", pos, volume_db)


## Starts the chase loop on `node` (it follows the node), fading in. Calling it again while it plays does nothing.
static func play_chase_loop(node: Node3D, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	if node == null or not node.is_inside_tree():
		return null
	var existing: AudioStreamPlayer3D = node.get_node_or_null(LOOP_NAME) as AudioStreamPlayer3D
	if existing != null and not existing.is_queued_for_deletion() and not existing.has_meta(&"stopping"):
		return existing
	if existing != null:
		existing.name = LOOP_NAME + "Old"
	var speaker: AudioStreamPlayer3D = _make_speaker(_stream(CHASE_LOOP), CHASE_UNIT_SIZE, CHASE_REACH)
	speaker.name = LOOP_NAME
	speaker.volume_db = SILENT_DB
	node.add_child(speaker)
	speaker.play()
	speaker.create_tween().tween_property(speaker, ^"volume_db", volume_db, CHASE_FADE_IN)
	return speaker


## Fades the chase loop of `node` out and frees it. Nothing happens if there is none.
static func stop_chase_loop(node: Node3D) -> void:
	if node == null:
		return
	var speaker: AudioStreamPlayer3D = node.get_node_or_null(LOOP_NAME) as AudioStreamPlayer3D
	if speaker == null or speaker.has_meta(&"stopping"):
		return
	speaker.set_meta(&"stopping", true)
	if not speaker.is_inside_tree():
		speaker.queue_free()
		return
	var fade: Tween = speaker.create_tween()
	fade.tween_property(speaker, ^"volume_db", SILENT_DB, CHASE_FADE_OUT)
	fade.tween_callback(speaker.queue_free)


## Every file the class promises, for the test that keeps it honest.
static func all_paths() -> Array[String]:
	var paths: Array[String] = [CHASE_LOOP]
	for event: String in EVENTS:
		for index: int in range(1, int(EVENTS[event][0]) + 1):
			paths.append(FOLDER % ("%s_%d" % [event, index]))
	return paths


static func _play(event: String, pos: Vector3, volume_db: float) -> AudioStreamPlayer3D:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or tree.get_nodes_in_group(GROUP).size() >= MAX_ONE_SHOTS:
		return null
	var spec: Array = EVENTS[event]
	var previous: int = _last[event] if _last.has(event) else 0
	var variant: int = FootstepBank.pick(int(spec[0]), previous, randf())
	_last[event] = variant
	var speaker: AudioStreamPlayer3D = _make_speaker(_stream(FOLDER % ("%s_%d" % [event, variant])), float(spec[1]), float(spec[2]))
	var spread: float = float(spec[3])
	speaker.pitch_scale = randf_range(1.0 - spread, 1.0 + spread)
	speaker.volume_db = volume_db
	speaker.finished.connect(speaker.queue_free)
	speaker.add_to_group(GROUP)
	tree.root.add_child(speaker)
	speaker.global_position = pos
	speaker.play()
	return speaker


static func _make_speaker(heard: AudioStream, unit: float, reach: float) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = heard
	speaker.unit_size = unit
	speaker.max_distance = reach
	speaker.bus = Settings.BUS_SFX
	# 4.7: zones (reverb, muffle) only reach players with an area mask.
	speaker.area_mask = 1
	return speaker


static func _stream(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path) as AudioStream
	return _cache[path]
