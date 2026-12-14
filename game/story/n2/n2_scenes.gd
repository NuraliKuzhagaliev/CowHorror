class_name N2Scenes
extends RefCounted
## The scripted scenes of chapter 2, registered with `CutsceneLibrary.register` from the level's `_ready` on every peer
## (docs/story/NEW_MECHANICS.md M19.3). Neither takes the camera: the players keep control and see everything.

const FARMER_KILL: StringName = &"n2_farmer_kill"
const TO_N3: StringName = &"n2_to_n3"
const STATIC_SOUND: String = "synth:static"
const BELL: String = "res://assets/audio/sfx/cow_bell.wav"


## Idempotent: the same builders again are harmless.
static func register_all() -> void:
	CutsceneLibrary.register(FARMER_KILL, Callable(N2Scenes, "farmer_kill"))
	CutsceneLibrary.register(TO_N3, Callable(N2Scenes, "to_n3"))


## The sounds and the line of the kill at the point given in `args["at"]`: the scream, the thud, the cow's breath.
static func farmer_kill(args: Dictionary) -> CutsceneScript:
	var at: Vector3 = args.get("at", N2Rules.KILL_POINT) as Vector3
	var s: CutsceneScript = CutsceneScript.new(FARMER_KILL)
	s.takes_camera = false
	s.skippable = false
	s.at(0.0).sound("hurt", at + Vector3(0.0, 1.5, 0.0), 6.0, 0.6, 70.0)
	s.at(0.15).sound("hit_wood", at, 4.0, 0.7, 50.0)
	s.at(1.2).sound("monster_snarl", at + Vector3(0.0, 1.0, 0.0), 0.0, 0.6, 45.0)
	s.at(2.4)
	return s


## The engine dies in sight of the village: the static, then a fade over the end of the chapter.
static func to_n3(args: Dictionary) -> CutsceneScript:
	var origin: Vector3 = args.get("origin", Vector3.ZERO) as Vector3
	var s: CutsceneScript = CutsceneScript.new(TO_N3)
	s.takes_camera = false
	s.skippable = false
	s.at(0.3).sound(BELL, origin + Vector3(-30.0, 1.0, 10.0), -14.0, 0.7, 120.0)
	s.at(0.0).fade(1.0, 2.2)
	s.at(2.6)
	return s
