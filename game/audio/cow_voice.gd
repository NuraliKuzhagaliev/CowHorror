class_name CowVoice
extends Node3D
## What the cow says and when (docs/COW_VOICE.md), a child of every cow monster (`Zorka`, not the farmer).
##
##   FAR    beyond 70 m: a long dreadful call across the fields, seldom
##   ROAM   she walks or stands somewhere about: moos; her bell and hooves are heard as she moves
##   NEAR   within 30 m and not hunting: breathing and low growls, few moos
##   HUNT   she runs at somebody: roars, one after another, over the gallop and the chase loop
##
## The bell rings while she roams and is silent as soon as she hunts. The host picks the moment, the take and the pitch
## and sends one call, so every peer hears the same sound; only her steps are each peer's own, from how she moves there.
## A cow nobody sees can be heard too: the story moves `ghost` (the farm: she walks round the fence in the corn).

enum Layer { SILENT, FAR, ROAM, NEAR, HUNT }

const NEAR_FROM: float = 30.0
const ROAM_TO: float = 70.0
## The mouth, from her origin.
const MOUTH: Vector3 = Vector3(0.0, 1.5, -1.3)
## A speaker never plays a sound louder than this over the file (Godot's `max_db`).
const MAX_DB: float = 3.0
## Set -> level (dB), the distance of full level (m) and the reach (m). The levels put each layer over the night bed at
## the distances it is meant for (tests/test_cow_voice.gd; measured in the engine by tools/audio/cow_levels.gd).
const SPECS: Dictionary[StringName, Dictionary] = {
	&"cow_far": {"db": 5.0, "unit": 40.0, "reach": 500.0},
	&"cow_moo": {"db": 6.0, "unit": 16.0, "reach": 300.0},
	&"cow_bell": {"db": 7.0, "unit": 18.0, "reach": 240.0},
	&"cow_breath": {"db": 9.0, "unit": 8.0, "reach": 90.0},
	&"cow_growl": {"db": 7.0, "unit": 8.0, "reach": 100.0},
	&"cow_step": {"db": 7.0, "unit": 7.0, "reach": 80.0},
	&"cow_alert": {"db": 6.0, "unit": 16.0, "reach": 260.0},
	&"cow_roar": {"db": 8.0, "unit": 16.0, "reach": 260.0},
}
## Layer -> seconds of silence after a sound (from, to) and what is said with which weight.
const LAYERS: Dictionary[Layer, Dictionary] = {
	Layer.FAR: {"gap": Vector2(22.0, 50.0), "sets": {&"cow_far": 1.0}},
	Layer.ROAM: {"gap": Vector2(10.0, 24.0), "sets": {&"cow_moo": 1.0}},
	Layer.NEAR: {"gap": Vector2(1.8, 5.0), "sets": {&"cow_breath": 0.55, &"cow_growl": 0.35, &"cow_moo": 0.1}},
	Layer.HUNT: {"gap": Vector2(0.3, 1.6), "sets": {&"cow_roar": 0.75, &"cow_alert": 0.25}},
}
## After a change of layer the next sound comes no later than this (a hunt starts with a roar, not with a pause).
const SOON: Dictionary[Layer, float] = {Layer.FAR: 8.0, Layer.ROAM: 2.5, Layer.NEAR: 1.0, Layer.HUNT: 0.1}
## Unseen she may go round for a whole chapter: her calls are this much rarer. What is heard all the time frightens nobody.
const GHOST_PATIENCE: float = 7.0
const PITCH_SPREAD: float = 0.06
## The bell of a cow who stands (a toss of the head), and of one who walks unseen: a few clanks, then a pause.
const STANDING_BELL: Vector2 = Vector2(6.0, 14.0)
const WALKING_BELL: Vector2 = Vector2(0.7, 1.5)
const BELL_CLANKS: Vector2i = Vector2i(2, 5)
## Between two walks of hers nothing for minutes; only for somebody at the edge of her corn (`NEAR`) it comes sooner: a warning.
const BELL_PAUSE: Vector2 = Vector2(75.0, 190.0)
const BELL_PAUSE_NEAR: Vector2 = Vector2(12.0, 26.0)
## One hoof step for so many metres of her way; faster than this she gallops (the hooves loop of `Zorka`).
const STEP_METRES: float = 0.85
const GALLOP: float = 4.5
## Her pace is measured over so many seconds: between two physics steps she does not move at all, so from frame to frame
## it would flicker on any screen faster than 60 Hz. A faster pace than PACE_LIMIT is a move to another place.
const PACE_SECONDS: float = 0.1
const PACE_LIMIT: float = 30.0

## Host: where a cow nobody sees walks and is heard (INF = nowhere).
var ghost: Vector3 = Vector3.INF
## Host: the story keeps a quiet (`DreadDirector`): the cow nobody sees holds her tongue.
var is_hushed: bool = false
## Every set said so far, on every peer (tests and the debug view).
var said: Array[StringName] = []
var layer: Layer = Layer.SILENT
## How fast she really goes here (m/s), on every peer: clients only get her pose.
var pace: float = 0.0

var _cow: Zorka
var _clock: float = 0.0
var _bell_clock: float = 0.0
var _clanks_left: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _mouth: AudioStreamPlayer3D
var _hoof: AudioStreamPlayer3D
var _walked: float = 0.0
var _was_at: Vector3 = Vector3.INF
var _pace_clock: float = 0.0


static func create(cow: Zorka) -> CowVoice:
	var made: CowVoice = CowVoice.new()
	made.name = "Voice"
	made._cow = cow
	cow.add_child(made)
	return made


# ---- the rules ----------------------------------------------------------------------------------------

## The layer for the distance (m) to the nearest living player.
static func layer_for(distance: float, is_hunting: bool) -> Layer:
	if is_hunting:
		return Layer.HUNT
	if distance <= NEAR_FROM:
		return Layer.NEAR
	return Layer.ROAM if distance <= ROAM_TO else Layer.FAR


## What a layer says for a roll in [0, 1).
static func pick(of_layer: Layer, roll: float) -> StringName:
	var sets: Dictionary = LAYERS[of_layer]["sets"]
	var left: float = clampf(roll, 0.0, 0.999999)
	for key: StringName in sets:
		left -= float(sets[key])
		if left < 0.0:
			return key
	return sets.keys()[0] as StringName


## Change of level (dB) between the file and the ear at `distance`, as AudioStreamPlayer3D does it (inverse distance,
## capped, and the fade towards the reach).
static func gain_at(set_name: StringName, distance: float) -> float:
	var spec: Dictionary = SPECS[set_name]
	return speaker_gain(float(spec["db"]), float(spec["unit"]), float(spec["reach"]), distance)


static func speaker_gain(db: float, unit: float, reach: float, distance: float, cap: float = MAX_DB) -> float:
	if distance >= reach:
		return -INF
	return minf(linear_to_db(unit / maxf(distance, 0.01)) + db, cap) + linear_to_db(1.0 - distance / reach)


# ---- the host decides ---------------------------------------------------------------------------------

func _ready() -> void:
	_rng.randomize()
	_mouth = _speaker(MOUTH, 2)
	_hoof = _speaker(Vector3(0.0, 0.1, 0.0), 3)


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		advance(delta)


## Host: one step of her voice (called by the physics step; tests call it).
func advance(delta: float) -> void:
	var next: Layer = _layer_now() if not _cow.is_hushed else Layer.SILENT
	if next != layer:
		layer = next
		if layer != Layer.SILENT:
			_clock = minf(_clock, SOON[layer]) if _cow.visible else maxf(_clock, SOON[layer] * GHOST_PATIENCE)
			# She is heard at once by whoever comes near; that she goes about far away is no news.
			if _cow.visible or layer == Layer.NEAR:
				_bell_clock = minf(_bell_clock, 1.0)
	if layer == Layer.SILENT:
		return
	_bell(delta)
	_clock -= delta
	if _clock <= 0.0:
		speak(pick(layer, _rng.randf()))


func _layer_now() -> Layer:
	var heard_at: Vector3 = _source()
	if not heard_at.is_finite() or _cow.state == Zorka.State.HOLD:
		return Layer.SILENT
	var nearest: float = INF
	for player: Player in Graybox.players(get_tree()):
		nearest = minf(nearest, player.global_position.distance_to(heard_at))
	if not is_finite(nearest):
		return Layer.SILENT
	return layer_for(nearest, _cow.visible and _cow.is_hunting())


## Where she is heard: the cow that is there, or the one that walks unseen.
func _source() -> Vector3:
	if _cow.visible and _cow.state != Zorka.State.BACKSTAGE:
		return _cow.global_position
	return Vector3.INF if is_hushed else ghost


## Host: she says one of `set_name` now; `at` is a place in the world, or INF for her own mouth.
func speak(set_name: StringName, at: Vector3 = Vector3.INF) -> void:
	if not multiplayer.is_server() or not SPECS.has(set_name):
		return
	if not at.is_finite() and not _cow.visible:
		at = ghost + Vector3.UP * MOUTH.y if ghost.is_finite() else _cow.global_position
	var file: String = AiSfx.path(set_name)
	if set_name != &"cow_bell":
		var gap: Vector2 = LAYERS[layer]["gap"] if layer != Layer.SILENT else Vector2.ZERO
		_clock = AiSfx.stream_at(file).get_length() + _rng.randf_range(gap.x, gap.y) * (1.0 if _cow.visible else GHOST_PATIENCE)
	_say.rpc(set_name, file, _rng.randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD), at)


## The bell that does not come from her own walk (`Zorka` rings that one): standing, or unseen in the corn.
func _bell(delta: float) -> void:
	if layer == Layer.HUNT:
		return
	_bell_clock -= delta
	if _bell_clock > 0.0:
		return
	if _cow.visible:
		_bell_clock = _rng.randf_range(STANDING_BELL.x, STANDING_BELL.y)
		# Ringing as she walks already, or standing still to listen.
		if _cow.bell_ringing or _cow.state != Zorka.State.PATROL:
			return
	else:
		_clanks_left -= 1
		var pause: Vector2 = WALKING_BELL
		if _clanks_left <= 0:
			_clanks_left = _rng.randi_range(BELL_CLANKS.x, BELL_CLANKS.y)
			pause = BELL_PAUSE_NEAR if layer == Layer.NEAR else BELL_PAUSE
		_bell_clock = _rng.randf_range(pause.x, pause.y)
	speak(&"cow_bell")


# ---- every peer plays ---------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _say(set_name: StringName, file: String, pitch: float, at: Vector3) -> void:
	if not SPECS.has(set_name):
		return
	var heard: AudioStream = AiSfx.stream_at(file)
	if heard == null:
		return
	said.append(set_name)
	var speaker: AudioStreamPlayer3D = _mouth
	if at.is_finite() or set_name == &"cow_bell":
		speaker = _speaker(MOUTH, 1)
		speaker.finished.connect(speaker.queue_free)
		if at.is_finite():
			speaker.top_level = true
			speaker.global_position = at
	tune(speaker, set_name)
	speaker.stream = heard
	speaker.pitch_scale = pitch
	speaker.play()


## This peer: whatever comes out of her mouth breaks off in the middle.
func cut_off() -> void:
	_mouth.stop()


func _process(delta: float) -> void:
	_pace_clock += delta
	if _pace_clock < PACE_SECONDS:
		return
	var at: Vector3 = _cow.global_position
	var moved: float = Vector2(at.x - _was_at.x, at.z - _was_at.z).length() if _was_at.is_finite() else 0.0
	_was_at = at
	pace = moved / _pace_clock
	if pace > PACE_LIMIT:
		pace = 0.0
	_pace_clock = 0.0
	if not _cow.visible or _cow.is_hushed or pace > GALLOP or pace <= 0.0:
		return
	_walked += moved
	if _walked >= STEP_METRES:
		_walked = 0.0
		said.append(&"cow_step")
		tune(_hoof, &"cow_step")
		_hoof.stream = AiSfx.stream("cow_step")
		_hoof.pitch_scale = randf_range(0.92, 1.06)
		_hoof.play()


func _speaker(at: Vector3, voices: int) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.bus = Settings.BUS_SFX
	speaker.max_db = MAX_DB
	speaker.max_polyphony = voices
	# 4.7: zones (reverb, muffle) only reach players with an area mask.
	speaker.area_mask = 1
	speaker.position = at
	add_child(speaker)
	return speaker


## Gives a speaker the level and the reach of a set.
func tune(speaker: AudioStreamPlayer3D, set_name: StringName) -> void:
	var spec: Dictionary = SPECS[set_name]
	speaker.volume_db = float(spec["db"])
	speaker.unit_size = float(spec["unit"])
	speaker.max_distance = float(spec["reach"])
