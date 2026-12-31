class_name FarmScareSounds
extends RefCounted
## What the scares of the farm sound like: one row a sound, as in `ScareSounds`, whose files and soft mode they share.

## name -> its layers, all started together: [file as in ScareSounds, dB, pitch].
const TABLE: Dictionary[String, Array] = {
	# She screams, and the scream becomes a moo.
	"asel_scream": [["hit_asel", 0.0, 1.0]],
	"asel_moo": [["asel_moo", -3.0, 1.0]],
	"asel_crawl_wood": [["asel_crawl_wood", 0.0, 1.0]],
	"asel_crawl_stone": [["asel_crawl_stone", 0.0, 1.0]],
	"asel_crawl_straw": [["asel_crawl_straw", 0.0, 1.0]],
	"asel_shh": [["asel_shh", 6.0, 1.0]],
	"asel_whisper": [["asel_whisper_moo", 4.0, 1.0]],
	# A hand out of the dark: skin on stone, then she draws in her breath.
	"hand_out": [["palm_shoulder", 2.0, 0.85], ["asel_shh", 0.0, 1.25]],
	"match": [["match_strike", 2.0, 1.0]],
	"he_rises": [["hit_farmer", 0.0, 1.0], ["lantern_light", -2.0, 1.0]],
	"palm_on_glass": [["palm_car_glass", 1.0, 1.0]],
	"he_is_there": [["lantern_light", 0.0, 1.0], ["breath_ear", -4.0, 0.8]],
	"off_hook": [["palm_shoulder", 2.0, 0.7], ["hit_farmer", -2.0, 1.05]],
	"tarp_stirs": [["tarp_move", 0.0, 1.0]],
	"bowl_falls": [["bowl_below", 4.0, 1.0]],
	"bowl_on_stone": [["bowl_concrete", 0.0, 1.0]],
}
const LOOPS: Dictionary[String, String] = {"asel_breath": "asel_breath_loop", "coat_breath": "coat_breath_loop"}


static func soft_db() -> float:
	return ScareSounds.SOFT_DB if ScareKit.is_soft() else 0.0


## One take of the first layer.
static func stream(sound: String) -> AudioStream:
	var files: PackedStringArray = ScareSounds.files_of(str((TABLE[sound] as Array)[0][0]))
	return load(files[randi() % files.size()]) as AudioStream


static func loop(sound: String) -> AudioStream:
	var heard: AudioStreamOggVorbis = load(ScareSounds.FOLDER + LOOPS[sound] + ".ogg") as AudioStreamOggVorbis
	heard.loop = true
	return heard


## At a place, or in the player's own ears without one. The scares' own bus: a hush does not take it away.
static func hit(kit: ScareKit, sound: String, at: Vector3 = Vector3.INF, volume_db: float = 0.0, reach: float = 45.0) -> void:
	for layer: Array in TABLE[sound]:
		var files: PackedStringArray = ScareSounds.files_of(str(layer[0]))
		var heard: AudioStream = load(files[randi() % files.size()]) as AudioStream
		var level: float = volume_db + float(layer[1]) + soft_db()
		if at.is_finite():
			var there: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
			there.unit_size = 5.0
			there.max_distance = reach
			there.max_db = 6.0
			there.stream = heard
			there.volume_db = level
			there.pitch_scale = float(layer[2])
			there.bus = AudioMix.SCARE
			there.finished.connect(there.queue_free)
			kit.add_child(there)
			there.global_position = at
			there.play()
		else:
			var here: AudioStreamPlayer = AudioStreamPlayer.new()
			here.stream = heard
			here.volume_db = level
			here.pitch_scale = float(layer[2])
			here.bus = AudioMix.SCARE
			here.finished.connect(here.queue_free)
			kit.add_child(here)
			here.play()


## Everything read from the disk ahead; hold on to it.
static func warm() -> Array[Resource]:
	var held: Array[Resource] = []
	for sound: String in TABLE:
		for layer: Array in TABLE[sound]:
			for file: String in ScareSounds.files_of(str(layer[0])):
				held.append(load(file))
	for sound: String in LOOPS:
		held.append(loop(sound))
	return held
