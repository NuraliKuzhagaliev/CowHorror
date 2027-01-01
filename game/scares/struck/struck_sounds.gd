class_name StruckSounds
extends RefCounted
## What the ambushes sound like: one row a sound, as in `ScareSounds`, whose files and soft mode they share.

## name -> its layers, all started together: [file as in ScareSounds, dB, pitch].
const TABLE: Dictionary[String, Array] = {
	"vet_scream": [["hit_vet", 1.0, 1.0]],
	"chain_creak": [["chain_jerk", 0.0, 0.8]],
	"chain_drag": [["chain_drag", 2.0, 1.0]],
	"roof_run": [["roof_run", 3.0, 1.0]],
	"tag_falls": [["tag_falls", 4.0, 1.0]],
	"locker": [["locker", 1.0, 1.0]],
	"locker_rattle": [["locker_rattle", 2.0, 1.0]],
	"breath_behind": [["breath_ear", -2.0, 0.84]],
	"grin": [["hit_grin", 3.0, 1.0]],
	"nail_taps": [["nail_taps", 3.0, 1.0]],
	"glass_scream": [["hit_glass", 1.0, 1.0]],
	"mirror_crack": [["mirror_crack", 0.0, 1.0]],
	"ankle": [["hit_ankle", 1.0, 1.0]],
	"nails_scrape": [["nails_scrape", 4.0, 1.0]],
	"nobody_scream": [["hit_nobody", 1.0, 1.0]],
	"rack_creak": [["rack_creak", 2.0, 1.0]],
	"gasp": [["gasp_ear", 2.0, 1.0]],
	"gasp_low": [["gasp_ear", 2.0, 0.84]],
}
const STEPS: String = "run_steps_loop"


## At a place, or in the player's own ears without one. The scares' own bus: a hush does not take it away.
static func hit(kit: ScareKit, sound: String, at: Vector3 = Vector3.INF, volume_db: float = 0.0, reach: float = 45.0) -> void:
	for layer: Array in TABLE[sound]:
		var files: PackedStringArray = ScareSounds.files_of(str(layer[0]))
		var heard: AudioStream = load(files[randi() % files.size()]) as AudioStream
		var level: float = volume_db + float(layer[1]) + FarmScareSounds.soft_db()
		if at.is_finite():
			var there: AudioStreamPlayer3D = speaker(heard, level, reach)
			there.pitch_scale = float(layer[2])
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


static func speaker(heard: AudioStream, level: float, reach: float) -> AudioStreamPlayer3D:
	var made: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	made.stream = heard
	made.volume_db = level
	made.unit_size = 5.0
	made.max_distance = reach
	made.max_db = 6.0
	made.bus = AudioMix.SCARE
	return made


static func steps() -> AudioStream:
	var heard: AudioStreamOggVorbis = load(ScareSounds.FOLDER + STEPS + ".ogg") as AudioStreamOggVorbis
	heard.loop = true
	return heard


## These read from the disk ahead; hold on to them.
static func warm(sounds: PackedStringArray) -> Array[Resource]:
	var held: Array[Resource] = []
	for sound: String in sounds:
		for layer: Array in TABLE[sound]:
			for file: String in ScareSounds.files_of(str(layer[0])):
				held.append(load(file))
	return held
