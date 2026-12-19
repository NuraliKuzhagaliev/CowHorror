extends Node
## Records what reaches the ear in the engine itself: every set of the cow's voice at its distances, her chase loops and
## the night bed, as raw stereo floats for tools/audio/cow_levels.py (which runs this scene and prints the table).
## godot --headless --path . res://tools/audio/cow_levels.tscn -- OUT_DIR

const CASES: Array = [
	["cow_far", 90.0], ["cow_far", 150.0], ["cow_moo", 60.0], ["cow_moo", 35.0], ["cow_bell", 40.0], ["cow_bell", 15.0],
	["cow_breath", 15.0], ["cow_growl", 20.0], ["cow_step", 15.0], ["cow_alert", 30.0], ["cow_roar", 30.0], ["cow_roar", 8.0],
]
const LONGEST: float = 3.0

var _capture: AudioEffectCapture = AudioEffectCapture.new()
var _out: String


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	AudioMix.ensure_buses()
	for bus: StringName in AudioMix.LAYOUT:
		AudioMix.set_volume(bus, 1.0)
	_capture.buffer_length = 6.0
	AudioServer.add_bus_effect(0, _capture)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.make_current()
	await get_tree().create_timer(0.3).timeout
	for loop: String in [RiversideAmbience.NIGHT, RiversideAmbience.WIND]:
		var bed: AudioStreamPlayer = AudioStreamPlayer.new()
		bed.stream = AiSfx.loop(loop)
		bed.bus = AudioMix.AMBIENCE
		bed.volume_db = RiversideAmbience.BED_DB if loop == RiversideAmbience.NIGHT else RiversideAmbience.WIND_DB.y
		add_child(bed)
		bed.play()
		await _record("bed_%s" % loop, LONGEST)
		bed.free()
	for one: Array in CASES:
		var spec: Dictionary = CowVoice.SPECS[StringName(one[0])]
		var take: AudioStream = AiSfx.stream_at(AiSfx.FOLDER % [one[0], 1])
		await _play(take, float(spec["db"]), float(spec["unit"]), float(spec["reach"]), CowVoice.MAX_DB, one[1], "%s@%d" % [one[0], one[1]])
	for distance: float in [25.0, 8.0]:
		await _play(AiSfx.loop("cow_hooves_loop"), Zorka.HOOVES_DB, 14.0, 160.0, Zorka.HOOVES_MAX_DB, distance, "hooves@%d" % distance)
		await _play(load(CowSfx.CHASE_LOOP) as AudioStream, Zorka.CHASE_LOOP_DB, CowSfx.CHASE_UNIT_SIZE, CowSfx.CHASE_REACH, 3.0, distance, "chase@%d" % distance)
	# The far call as the old build played it.
	await _play(AiSfx.stream_at(AiSfx.FOLDER % ["cow_far", 1]), 10.0, 4.0, 260.0, 3.0, 125.0, "OLD_cow_far@125")
	await _play(AiSfx.loop("cow_hooves_loop"), 2.0, 6.0, 50.0, 3.0, 25.0, "OLD_hooves@25")
	await _play(load(CowSfx.CHASE_LOOP) as AudioStream, 0.0, 8.0, 40.0, 3.0, 25.0, "OLD_chase@25")
	get_tree().quit()


func _play(take: AudioStream, db: float, unit: float, reach: float, cap: float, distance: float, label: String) -> void:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = take
	speaker.volume_db = db
	speaker.unit_size = unit
	speaker.max_distance = reach
	speaker.max_db = cap
	speaker.bus = AudioMix.SFX
	speaker.position = Vector3(0.0, 0.0, -distance)
	add_child(speaker)
	speaker.play()
	await _record(label, minf(take.get_length(), LONGEST))
	speaker.free()


func _record(label: String, seconds: float) -> void:
	_capture.clear_buffer()
	await get_tree().create_timer(seconds + 0.1).timeout
	var frames: PackedVector2Array = _capture.get_buffer(_capture.get_frames_available())
	var file: FileAccess = FileAccess.open("%s/%s.f32" % [_out, label], FileAccess.WRITE)
	file.store_buffer(frames.to_byte_array())
	file.close()
	await get_tree().create_timer(0.15).timeout
