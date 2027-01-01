class_name MenuHauntSounds
extends Node
## What is heard of what goes wrong in the picture behind the menu (`MenuHaunt`, told by `MenuStage`): a drop that falls, the bulb that gives
## way and catches again, something wet that goes by right before the lens, a tear in the tape. All of it is quiet. That the figure stands
## somewhere else makes no sound, ever: one sees it, or not.

const FOLDER: String = "res://assets/audio/sfx/menu/%s.ogg"
## Sound -> how many takes, its level (dB).
const SOUNDS: Dictionary[StringName, Vector2] = {
	&"drip": Vector2(3, 3.0), &"bulb_dies": Vector2(1, 2.0), &"bulb_returns": Vector2(1, 0.0), &"passes": Vector2(1, 0.0), &"tear": Vector2(3, 0.0),
}
const PITCH_SPREAD: float = 0.05

## Every sound so far, in order (tests).
var played: Array[StringName] = []

var _stage: MenuStage
var _last_take: int = 0


static func create(stage: MenuStage) -> MenuHauntSounds:
	var made: MenuHauntSounds = MenuHauntSounds.new()
	made.name = "HauntSounds"
	made._stage = stage
	stage.add_child(made)
	return made


func _ready() -> void:
	_stage.drop_fell.connect(play.bind(&"drip"))
	_stage.light_failed.connect(func(_seconds: float) -> void: play(&"bulb_dies"))
	_stage.light_returned.connect(play.bind(&"bulb_returns"))
	_stage.something_passed.connect(func(_seconds: float) -> void: play(&"passes"))
	_stage.tape_tore.connect(func(_seconds: float) -> void: play(&"tear"))


func play(sound: StringName) -> void:
	if not _stage.is_visible_in_tree():
		return
	played.append(sound)
	var of: Vector2 = SOUNDS[sound]
	var file: String = sound
	if of.x > 1.0:
		_last_take = FootstepBank.pick(int(of.x), _last_take, randf())
		file = "%s_%d" % [sound, _last_take]
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = load(FOLDER % file) as AudioStream
	speaker.bus = Settings.BUS_SFX
	speaker.volume_db = of.y
	speaker.pitch_scale = randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()
