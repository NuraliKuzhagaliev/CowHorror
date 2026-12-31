class_name FarmVoice
extends Node3D
## Everything that is heard of the farmer of chapter 2, on every peer, from his state and his real steps. Far away it is
## the tune he whistles and now and then a cough; when it breaks off in the middle he has heard something. Nearer come
## the bare feet, the breath, the creak of the lantern and a drone that is felt more than heard; hunting he roars, pants
## and his running feet carry over the yard. Near him the lamps of the farm falter.

const FOLDER: String = "res://assets/audio/sfx/farmer/%s.ogg"
const MOUTH: float = 2.75
## How far each thing is heard (metres), and its level (dB).
const WHISTLE: Vector2 = Vector2(75.0, 0.0)
## In the same room it is no louder than some ten metres away: one hears that he is there, not how near.
const WHISTLE_NEAR_DB: float = -6.0
const TALK: Vector2 = Vector2(38.0, 0.0)
const ROAR: Vector2 = Vector2(110.0, 6.0)
const SCREAM: Vector2 = Vector2(110.0, 11.0)
const BREATH_CALM: Vector2 = Vector2(14.0, -4.0)
const BREATH_RUN: Vector2 = Vector2(34.0, 3.0)
const PRESENCE: Vector2 = Vector2(30.0, -2.0)
## While he kills the drone goes down by this much (dB) under the choking.
const PRESENCE_HUSH: float = -14.0
const HUSH_PER_SECOND: float = 20.0
## At a hiding place there is only his breath; while he holds it, nothing at all.
const PRESENCE_VISIT: float = -10.0
const PRESENCE_LISTENS: float = -30.0
const STEP_WALK: Vector2 = Vector2(26.0, -5.0)
const STEP_RUN: Vector2 = Vector2(60.0, 4.0)
const SQUEAK: Vector2 = Vector2(16.0, -6.0)
## Between two sounds of his throat: hunting, and walking about.
const PANT_EVERY: Vector2 = Vector2(3.5, 6.5)
const MURMUR_EVERY: Vector2 = Vector2(11.0, 24.0)
const SQUEAK_EVERY: int = 3
const DRAG_EVERY: int = 5
const LAMP_REACH: float = 13.0
## On all fours underground: nails and cloth over the clay, and a breath that is heard round the bend.
const SCRATCH: Vector2 = Vector2(28.0, 0.0)
const BREATH_LOW: Vector2 = Vector2(26.0, 4.0)
## Before a hiding place: every breath of his is meant for whoever is in there, a room away it is hardly heard.
const BREATH_NEAR: Vector2 = Vector2(18.0, 2.0)
const CATCH_NEAR: Vector2 = Vector2(12.0, 0.0)
const HAND_NEAR: Vector2 = Vector2(14.0, 1.0)
const FLING_NEAR: Vector2 = Vector2(40.0, 4.0)
const BOARD_NEAR: Vector2 = Vector2(16.0, -1.0)
const SILENT_DB: float = -60.0
const LUNGS_FADE: float = 90.0
## He whistles on so long after he had stopped for somebody, and after a mere turn of the head (seconds).
const TUNE_AGAIN: Vector2 = Vector2(4.0, 7.0)
const TUNE_SOON: float = 2.5
## Sound -> how many takes of it there are (files are <sound>_1 ... <sound>_N, tools/farmer/make_him_sounds.py).
const TAKES: Dictionary[String, int] = {
	"breath_out": 3, "breath_stop": 2, "hand_wood": 2, "door_fling": 1, "board_creak": 3, "sniffing": 2, "grunt_low": 2,
	"chop": 3, "bucket_pour": 1, "bed_springs": 1, "chalk": 3, "cough_bent": 1, "sit_groan": 1, "knock_hood": 1,
}
## His day's work (`WorkShow`): how far each is heard, and its level. The axe is the farm's clock.
const WORK: Dictionary[String, Vector2] = {
	"chop": Vector2(75.0, 6.0), "bed_springs": Vector2(30.0, 1.0), "chalk": Vector2(26.0, 2.0), "bucket_pour": Vector2(36.0, 2.0),
	"knock_hood": Vector2(42.0, 2.0),
}
## His knuckles on the ceiling of his den, one by one (`DenLurk`): heard through the holes, further than anybody gets while he counts.
const KNOCK: Vector2 = Vector2(75.0, 5.0)
const KNOCK_UNIT: float = 11.0
const GROAN: Vector2 = Vector2(40.0, 2.0)

var farmer: FarmsteadFarmer
## Every sound he started, by name (tests read it).
var heard: Array[String] = []

var _tune: AudioStreamPlayer3D
var _mouth: AudioStreamPlayer3D
var _lungs: AudioStreamPlayer3D
var _drone: AudioStreamPlayer3D
var _hands: AudioStreamPlayer3D
var _lantern: AudioStreamPlayer3D
var _feet: Array[AudioStreamPlayer3D] = []
var _thuds: Array[AudioStreamPlayer3D] = []
var _state: Zorka.State = Zorka.State.PATROL
var _tune_in: float = 2.0
var _throat_in: float = 8.0
var _steps: int = 0
var _last_step: int = 0
var _lamps: Dictionary[Light3D, float] = {}
var _clock: float = 0.0
var _is_low: bool = false
var _lungs_db: float = BREATH_CALM.y
var _last_take: Dictionary[String, int] = {}


func _ready() -> void:
	_tune = _speaker(WHISTLE, MOUTH)
	_tune.stream = FarmsteadFarmer.WHISTLE
	_tune.max_db = WHISTLE_NEAR_DB
	_mouth = _speaker(TALK, MOUTH)
	_lungs = _speaker(BREATH_CALM, MOUTH)
	_drone = _speaker(PRESENCE, 1.5)
	_drone.stream = _loop("presence")
	_lantern = _speaker(SQUEAK, 1.4)
	_hands = _speaker(TALK, 1.0)
	for index: int in 2:
		_feet.append(_speaker(STEP_WALK, 0.1))
		_thuds.append(_speaker(STEP_WALK, 0.1))
	farmer.rig().stepped.connect(_on_step)


func _process(delta: float) -> void:
	_clock += delta
	var there: bool = farmer.visible and farmer.is_active
	_keep(_drone, there)
	var kills: bool = farmer.carry != null and farmer.carry.is_choking()
	var hush: float = PRESENCE_HUSH if kills else 0.0
	if farmer.visit_show.is_hushed():
		hush = PRESENCE_LISTENS if farmer.visit_show.step == HideVisit.Step.LISTEN else PRESENCE_VISIT
	_drone.volume_db = move_toward(_drone.volume_db, PRESENCE.y + hush, (HUSH_PER_SECOND if hush > PRESENCE_LISTENS else LUNGS_FADE) * delta)
	_keep(_lungs, there)
	if not there:
		_tune.stop()
		return
	if farmer.state != _state:
		_on_state(_state, farmer.state)
		_state = farmer.state
	var busy: bool = farmer.is_hunting()
	# Killing he stands still: he does not pant as if he ran.
	_breathe(busy and not kills)
	# What he breathes at a hiding place is heard breath by breath.
	_lungs.volume_db = move_toward(_lungs.volume_db, SILENT_DB if farmer.visit_show.is_hushed() else _lungs_db, LUNGS_FADE * delta)
	_mouth.position = farmer.rig().face()
	_lungs.position = _mouth.position
	_flicker()
	_tune_in -= delta
	_throat_in -= delta
	if busy:
		if _throat_in <= 0.0 and not _mouth.playing:
			_throat_in = randf_range(PANT_EVERY.x, PANT_EVERY.y)
			_say("grunt" if randf() < 0.7 else "chuckle", TALK)
		return
	# Standing in the dark he gives nothing away but his breath; nor while a scare has him.
	if farmer.is_lurking():
		if _tune.volume_db >= WHISTLE.y:
			_break_off()
		return
	if farmer.work.is_lurking() or farmer.work.is_winded():
		return
	if _state not in [Zorka.State.PATROL, Zorka.State.SEARCH, Zorka.State.INVESTIGATE] or farmer.wary_level > FarmerWary.CALM:
		return
	if _state == Zorka.State.PATROL and _tune_in <= 0.0 and not _mouth.playing and not farmer.is_crawling() and not farmer.work.is_on():
		_tune_in = farmer.hum_every * (FarmsteadFarmer.GAUNT_WHISTLE if farmer.is_gaunt else 1.0) + _length(_tune)
		_tune.volume_db = WHISTLE.y
		_tune.play()
		heard.append("whistle")
	elif _throat_in <= 0.0 and not _tune.playing:
		_throat_in = randf_range(MURMUR_EVERY.x, MURMUR_EVERY.y)
		_say(["cough", "mutter", "mutter", "sniff"][randi() % 4], TALK)


func _on_state(before: Zorka.State, now: Zorka.State) -> void:
	if now != Zorka.State.PATROL:
		_break_off()
	var hunted: bool = before in [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE, Zorka.State.RECOVER, Zorka.State.HOLD]
	match now:
		Zorka.State.ALERT:
			_say("sniffing", TALK)
			_throat_in = MURMUR_EVERY.x
		Zorka.State.CHASE, Zorka.State.WINDUP:
			if not hunted:
				_say("roar_%d" % randi_range(1, 2), ROAR)
				_throat_in = PANT_EVERY.y
		Zorka.State.STUNNED:
			_say("roar_2", ROAR)
		Zorka.State.PATROL:
			_tune_in = 4.0 if not hunted else 9.0


## He has somebody by the waist.
func grab() -> void:
	_say("grunt", ROAR)
	_throat_in = 2.2


## Something burst at his feet: his breath stops.
func startle() -> void:
	_say("breath_stop", ROAR)
	_throat_in = 2.0


## In the face of somebody he has got.
func scream() -> void:
	_say("roar_1", SCREAM)
	_mouth.pitch_scale = 1.15
	_throat_in = 2.2


## Every peer: he has made something out, or has let it be again (`FarmerWary`).
func wary(before: int, now: int) -> void:
	if now > FarmerWary.CALM:
		if _break_off() and now < FarmerWary.NOTICED:
			# The breath he would have whistled with.
			_say("breath_stop", TALK)
		if now == FarmerWary.NOTICED and before < FarmerWary.NOTICED:
			_say("sniffing", TALK)
		return
	_throat_in = MURMUR_EVERY.x
	if before >= FarmerWary.NOTICED and not farmer.is_hunting():
		_say("grunt_low", TALK)
	_tune_in = randf_range(TUNE_AGAIN.x, TUNE_AGAIN.y) if before >= FarmerWary.NOTICED else TUNE_SOON


func is_whistling() -> bool:
	return _tune.playing


## In the middle of the tune. False when he was not whistling.
func _break_off() -> bool:
	if not _tune.playing:
		return false
	create_tween().tween_property(_tune, "volume_db", -60.0, 0.06)
	get_tree().create_timer(0.08, false).timeout.connect(_tune.stop)
	heard.append("silence")
	return true


## Every peer: he does something else at a hiding place (`VisitShow`).
func visit(step: HideVisit.Step, spot: HideSpot, has_doors: bool) -> void:
	var front: Vector3 = spot.exit_position()
	match step:
		HideVisit.Step.STOP:
			if _ground(front) == &"wood":
				_put(_thuds[0], _take("board_creak"), front, BOARD_NEAR, randf_range(0.9, 1.0))
				heard.append("board_creak")
		HideVisit.Step.OUT:
			_say("breath_out", BREATH_NEAR)
		HideVisit.Step.LISTEN:
			_say("breath_stop", CATCH_NEAR)
		HideVisit.Step.HAND:
			_say("breath_out", BREATH_NEAR)
			_put(_lantern, _take("hand_wood"), farmer.visit_show.hand_place(), HAND_NEAR, randf_range(0.92, 1.0))
			heard.append("hand_wood")
		HideVisit.Step.OPEN:
			if has_doors:
				_put(_lantern, _take("door_fling"), farmer.visit_show.hand_place(), FLING_NEAR, 1.0)
				heard.append("door_fling")
		HideVisit.Step.LEAVE:
			_say("grunt_low", TALK)
			_throat_in = MURMUR_EVERY.x


## Every peer: a beat of his work (`WorkShow`), where it is.
func work(sound: String, at: Vector3) -> void:
	_hands.unit_size = 5.0
	_put(_hands, _take(sound), at, WORK[sound], randf_range(0.95, 1.04))
	heard.append(sound)


## Every peer: one of those he counts; the last of them, the one too many, is lower, and he breathes out after it.
func knock(at: Vector3, is_last: bool) -> void:
	_hands.unit_size = KNOCK_UNIT
	_put(_hands, _take("hand_wood"), at, KNOCK, 0.62 if is_last else 0.78)
	heard.append("knock")
	if is_last:
		_say("breath_out", BREATH_NEAR)


## Every peer: what the work costs him.
func groan(sound: String) -> void:
	_say(sound, GROAN)
	_throat_in = MURMUR_EVERY.x


## A take of a sound, not the one heard last time.
func _take(sound: String) -> AudioStream:
	if not TAKES.has(sound):
		return load(FOLDER % sound) as AudioStream
	var take: int = FootstepBank.pick(TAKES[sound], int(_last_take.get(sound, 0)), randf())
	_last_take[sound] = take
	return load(FOLDER % ("%s_%d" % [sound, take])) as AudioStream


func _say(sound: String, how: Vector2) -> void:
	_mouth.stream = _take(sound)
	_mouth.volume_db = how.y
	_mouth.max_distance = how.x
	_mouth.pitch_scale = randf_range(0.94, 1.05)
	_mouth.play()
	heard.append(sound)


func _breathe(busy: bool) -> void:
	var low: bool = farmer.is_crawling()
	var wanted: AudioStream = _loop("breath_run" if busy or low else "breath_calm")
	if _lungs.stream == wanted and low == _is_low:
		return
	var how: Vector2 = BREATH_LOW if low else (BREATH_RUN if busy else BREATH_CALM)
	_is_low = low
	_lungs.stream = wanted
	_lungs.max_distance = how.x
	_lungs_db = how.y
	_lungs.volume_db = how.y
	_lungs.play()


func _on_step(at: Vector3, running: float) -> void:
	if not farmer.is_active:
		return
	_steps += 1
	var how: Vector2 = STEP_WALK.lerp(STEP_RUN, running)
	var index: int = _steps % 2
	if farmer.is_crawling():
		_scratch(at, index)
		return
	_last_step = FootstepBank.pick(FootstepBank.VARIANTS, _last_step, randf())
	var ground: StringName = _ground(at)
	_put(_feet[index], FootstepBank.stream(StepSurface.sound(ground), _last_step), at, Vector2(how.x * 0.7, how.y - 2.0), randf_range(0.62, 0.72))
	if StepSurface.is_loose_board(ground, at):
		WorldSfx.play_at(self, "board_creak", at, how.y + 1.0, 0.78, how.x)
		heard.append("creak")
	_put(_thuds[index], load(FOLDER % ("stomp_%d" % randi_range(1, 3))) as AudioStream, at, how, randf_range(0.85, 1.0))
	if _steps % SQUEAK_EVERY == 0:
		_put(_lantern, load(FOLDER % "squeak") as AudioStream, farmer.to_global(farmer.rig().hand(GiantStride.RIGHT)), SQUEAK, randf_range(0.85, 1.15))


func _scratch(at: Vector3, index: int) -> void:
	_last_step = FootstepBank.pick(FootstepBank.VARIANTS, _last_step, randf())
	_put(_feet[index], FootstepBank.stream(&"gravel", _last_step), at, SCRATCH, randf_range(1.25, 1.6))
	if _steps % DRAG_EVERY == 0:
		_put(_thuds[index], AiSfx.stream("ai:drag"), at, Vector2(SCRATCH.x, SCRATCH.y - 6.0), randf_range(1.1, 1.4))
	heard.append("scratch")


func _put(speaker: AudioStreamPlayer3D, stream: AudioStream, at: Vector3, how: Vector2, pitch: float) -> void:
	speaker.stream = stream
	speaker.global_position = at
	speaker.max_distance = how.x
	speaker.volume_db = how.y
	speaker.pitch_scale = pitch
	speaker.play()


func _ground(at: Vector3) -> StringName:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 0.6, 1, [farmer.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return StepSurface.under(hit) if not hit.is_empty() else &"gravel"


## The lamps of the farm near him: each remembers the light it had.
func _flicker() -> void:
	for lamp: Light3D in _lamps:
		if not is_instance_valid(lamp):
			continue
		var gap: float = lamp.global_position.distance_to(farmer.global_position)
		var near: float = 1.0 - smoothstep(LAMP_REACH * 0.45, LAMP_REACH, gap)
		if near <= 0.0 and not lamp.has_meta(&"faltering"):
			continue
		var beat: float = sin(_clock * 23.0 + gap) * sin(_clock * 7.3) * sin(_clock * 41.0)
		lamp.light_energy = _lamps[lamp] * (1.0 - near * clampf(0.45 + beat, 0.0, 0.95))
		if near > 0.0:
			lamp.set_meta(&"faltering", true)
		else:
			lamp.remove_meta(&"faltering")


## The lamps that falter (lights that flicker by themselves stay as they are).
func watch_lamps(farm: Node3D) -> void:
	for node: Node in farm.find_children("light_*", "Node3D", true, false):
		var lamp: Light3D = node.get_node_or_null(^"Light") as Light3D
		if lamp != null and not String(node.name).contains("flicker"):
			_lamps[lamp] = lamp.light_energy


func _keep(speaker: AudioStreamPlayer3D, on: bool) -> void:
	if on and not speaker.playing and speaker.stream != null:
		speaker.play()
	elif not on and speaker.playing:
		speaker.stop()


static func _loop(sound: String) -> AudioStream:
	var stream: AudioStream = load(FOLDER % sound) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	return stream


static func _length(speaker: AudioStreamPlayer3D) -> float:
	return speaker.stream.get_length() if speaker.stream != null else 0.0


func _speaker(how: Vector2, height: float) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.bus = Settings.BUS_SFX
	speaker.max_distance = how.x
	speaker.volume_db = how.y
	speaker.unit_size = 5.0
	speaker.area_mask = 1
	speaker.position.y = height
	add_child(speaker)
	return speaker
