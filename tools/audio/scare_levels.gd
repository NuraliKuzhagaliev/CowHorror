extends Node
## Records what reaches the ear in the engine itself: the beds of the shop, the corn and the farm, and every sound of the
## scares at the distance it is met at, as raw stereo floats for tools/audio/check_scare_sounds.py (which runs this scene).
## godot --headless --path . res://tools/audio/scare_levels.tscn -- OUT_DIR

const FOLDER: String = "res://assets/audio/sfx/scares/"
const LONGEST: float = 2.0
## Several recordings run at the same time, each on a bus of its own, so that the whole table takes a minute.
const AT_ONCE: int = 12
const UNIT: float = 4.0
## What is met far away needs a bigger voice than that (unit_size), or the night bed swallows it.
const BIG: Dictionary[String, float] = {"bell_cow_far": 40.0, "bell_cow_near": 16.0, "arman_ring_body_loop": 16.0, "payphone_ring_loop": 10.0}
## How far away a sound is met (metres); the rest are played at an arm's length and a bit.
const FAR: Dictionary[String, float] = {"bell_cow_far": 40.0, "bell_cow_near": 20.0, "arman_ring_body_loop": 20.0, "bowl_below": 4.0, "payphone_ring_loop": 6.0}
const NEAR: float = 0.6
const USUAL: float = 2.0

var _out: String


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	AudioMix.ensure_buses()
	for bus: StringName in AudioMix.LAYOUT:
		AudioMix.set_volume(bus, 1.0)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.make_current()
	await get_tree().create_timer(0.3).timeout
	var jobs: Array[Callable] = [_bed_shop, _bed_corn, _bed_farm, _roar]
	for file: String in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".ogg"):
			jobs.append(_one.bind(file.get_basename()))
	while not jobs.is_empty():
		var running: Array[Callable] = jobs.slice(0, AT_ONCE)
		jobs = jobs.slice(AT_ONCE)
		for job: Callable in running:
			job.call()
		await get_tree().create_timer(LONGEST + 1.0).timeout
	get_tree().quit()


func _bed_shop() -> void:
	var bus: StringName = _bus("bed_shop", LONGEST)
	_flat(RiversideAmbience.NIGHT, RiversideAmbience.BED_DB, bus)
	_at(AiSfx.loop(LampHum.LOOP), LampHum.LEVEL_DB, LampHum.UNIT, 2.0, bus)
	for number: int in 4:
		_at(load(FOLDER + "fridge_hum_%d_loop.ogg" % (number + 1)) as AudioStream, 0.0, UNIT, 3.0 + number, bus)


func _bed_corn() -> void:
	var bus: StringName = _bus("bed_corn", LONGEST)
	_flat(RiversideAmbience.NIGHT, RiversideAmbience.BED_DB, bus)
	_flat(RiversideAmbience.CORN, -8.0, bus)
	_flat(RiversideAmbience.WIND, -12.0, bus)


func _bed_farm() -> void:
	var bus: StringName = _bus("bed_farm", LONGEST)
	_flat(RiversideAmbience.NIGHT, RiversideAmbience.BED_DB, bus)
	_flat(RiversideAmbience.WIND, -12.0, bus)


## The loudest thing the game has: the roar of the cow that has caught up.
func _roar() -> void:
	var spec: Dictionary = CowVoice.SPECS[&"cow_roar"]
	_at(AiSfx.stream_at(AiSfx.FOLDER % ["cow_roar", 1]), float(spec["db"]), float(spec["unit"]), 5.0, _bus("game_cow_roar", LONGEST))


func _one(sound: String) -> void:
	var take: AudioStream = load(FOLDER + sound + ".ogg") as AudioStream
	var bus: StringName = _bus(sound, LONGEST)
	if sound.begins_with("silence") or sound.begins_with("hush"):
		_flat_stream(take, 0.0, bus, 13.0 if sound.begins_with("silence") else 0.0)
	else:
		_at(take, 0.0, BIG.get(sound, UNIT), FAR.get(sound, NEAR if sound.begins_with("hit") else USUAL), bus)


func _flat(loop: String, db: float, bus: StringName) -> void:
	_flat_stream(AiSfx.loop(loop), db + AudioMix.BASE_DB[AudioMix.AMBIENCE], bus)


func _flat_stream(take: AudioStream, db: float, bus: StringName, from: float = 0.0) -> void:
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = take
	speaker.volume_db = db
	speaker.bus = bus
	add_child(speaker)
	speaker.play(from)


func _at(take: AudioStream, db: float, unit: float, distance: float, bus: StringName) -> void:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = take
	speaker.volume_db = db
	speaker.unit_size = unit
	speaker.max_distance = 260.0
	speaker.bus = bus
	speaker.position = Vector3(0.0, 0.0, -distance)
	add_child(speaker)
	speaker.play()


## A bus that is written down to a file and then taken away again.
func _bus(label: String, seconds: float) -> StringName:
	var index: int = AudioServer.bus_count
	var bus: StringName = StringName("record_" + label)
	AudioServer.add_bus()
	AudioServer.set_bus_name(index, bus)
	var capture: AudioEffectCapture = AudioEffectCapture.new()
	capture.buffer_length = seconds + 2.0
	AudioServer.add_bus_effect(index, capture)
	_write_down(label, bus, capture, seconds)
	return bus


func _write_down(label: String, bus: StringName, capture: AudioEffectCapture, seconds: float) -> void:
	await get_tree().create_timer(seconds + 0.2).timeout
	var frames: PackedVector2Array = capture.get_buffer(capture.get_frames_available())
	var file: FileAccess = FileAccess.open("%s/%s.f32" % [_out, label], FileAccess.WRITE)
	file.store_buffer(frames.to_byte_array())
	file.close()
	for child: Node in get_children():
		if child.get(&"bus") == bus:
			child.queue_free()
	AudioServer.remove_bus(AudioServer.get_bus_index(bus))
