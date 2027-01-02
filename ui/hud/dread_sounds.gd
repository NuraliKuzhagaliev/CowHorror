class_name DreadSounds
extends RefCounted
## What a card of the HUD and the notebook sound like: a nail that writes the new task, a mouth at the ear for a hint, the book, and
## what breathes while it is open. Only for the player of this peer; no monster hears it. Made by tools/make_dread_sounds.py.

const FOLDER: String = "res://assets/audio/sfx/dread/%s.ogg"
## Sound -> how many takes.
const TAKES: Dictionary[StringName, int] = {&"goal": 3, &"hint": 3, &"nudge": 2, &"open": 2, &"shut": 2}
const UNDER: String = "under_loop"
const PITCH_SPREAD: float = 0.04

## Every sound so far, in order (tests).
static var played: Array[StringName] = []
static var _last: Dictionary[StringName, int] = {}


static func play(anchor: Node, sound: StringName) -> AudioStreamPlayer:
	if not anchor.is_inside_tree():
		return null
	played.append(sound)
	var take: int = FootstepBank.pick(TAKES[sound], _last.get(sound, 0), randf())
	_last[sound] = take
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.name = "DreadSound"
	speaker.stream = load(FOLDER % ("%s_%d" % [sound, take])) as AudioStream
	speaker.bus = Settings.BUS_SFX
	speaker.pitch_scale = randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	speaker.finished.connect(speaker.queue_free)
	anchor.add_child(speaker)
	speaker.play()
	return speaker


## What belongs to something that is no longer on the screen is not heard to its end.
## A Variant, because one that has come to its end by itself is freed, and a freed thing has no type any more.
static func cut(speaker: Variant) -> void:
	if is_instance_valid(speaker):
		(speaker as AudioStreamPlayer).queue_free()


## Breathes as long as somebody lets it; silent at first.
static func under() -> AudioStreamPlayer:
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.name = "Under"
	var stream: AudioStreamOggVorbis = (load(FOLDER % UNDER) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	speaker.stream = stream
	speaker.bus = Settings.BUS_SFX
	speaker.volume_linear = 0.0
	return speaker
