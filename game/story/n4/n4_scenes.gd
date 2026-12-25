class_name N4Scenes
extends RefCounted
## The two closing scenes of chapter 4 (docs/story/NEW_STORY_SPEC.md 4.2, M19.3): `n4_end_signal` (the lit clearing, the
## far helicopter, the cow's bell at the edge, the dawn they lived to see) and `n4_end_static` (black, static, a bell). Registered from the level's
## `_ready()` on every peer; raw graybox, no new art.

const END_SIGNAL: StringName = &"n4_end_signal"
const END_STATIC: StringName = &"n4_end_static"
const IDS: Array[StringName] = [END_SIGNAL, END_STATIC]
const BELL: String = "res://assets/audio/sfx/cow_bell.wav"
const KORDON_COLOUR: Color = Color(0.6, 0.8, 0.9)
const STEPANYCH_COLOUR: Color = Color(0.85, 0.8, 0.55)


## Idempotent: the same builder again is harmless.
static func register_all() -> void:
	CutsceneLibrary.register(END_SIGNAL, Callable(N4Scenes, "build_signal"))
	CutsceneLibrary.register(END_STATIC, Callable(N4Scenes, "build_static"))


static func unregister_all() -> void:
	for id: StringName in IDS:
		CutsceneLibrary.unregister(id)


## SIGNAL: the camera backs away from the tower in its floodlight, a far rotor, the bell once, a last line.
static func build_signal(args: Dictionary) -> CutsceneScript:
	var origin: Vector3 = args.get("origin", N4Rules.TOWER) as Vector3
	var s: CutsceneScript = CutsceneScript.new(END_SIGNAL)
	s.camera(origin + Vector3(-8.0, 1.7, 22.0), origin + Vector3(0.0, 4.0, -6.0), 0.0, 60.0)
	s.camera(origin + Vector3(-4.0, 3.0, 30.0), origin + Vector3(0.0, 8.0, -6.0), 12.0, 52.0)
	# They lived till the morning (n4_forest.gd).
	s.world(".", "is_morning", true)
	s.at(1.0).sound("synth:static", origin + Vector3(0.0, 2.0, -4.0), -12.0, 0.7, 40.0)
	s.at(3.0).subtitle("N4_SPK_KORDON", "N4_END_SIGNAL_LINE", 5.0, KORDON_COLOUR)
	s.at(7.5).sound(BELL, origin + Vector3(36.0, 1.0, 20.0), -4.0, 0.8, 200.0)
	s.at(11.0).fade(1.0, 1.4)
	s.at(12.6)
	return s


## STATIC: the lights are far away, the radio hisses, a bell comes closer, black.
static func build_static(args: Dictionary) -> CutsceneScript:
	var origin: Vector3 = args.get("origin", N4Rules.TOWER) as Vector3
	var s: CutsceneScript = CutsceneScript.new(END_STATIC)
	s.camera(origin + Vector3(30.0, 1.4, 40.0), origin + Vector3(0.0, 2.0, 0.0), 0.0, 55.0)
	s.at(0.2).fade(0.6, 0.4)
	s.at(1.0).sound("synth:static", origin + Vector3(30.0, 1.0, 40.0), -6.0, 1.0, 60.0)
	s.at(2.5).subtitle("N4_SPK_STEPANYCH", "N4_END_STATIC_LINE", 4.5, STEPANYCH_COLOUR)
	s.at(6.0).sound(BELL, origin + Vector3(20.0, 1.0, 30.0), -2.0, 0.85, 120.0)
	s.at(8.5).fade(1.0, 1.2)
	s.at(10.2)
	return s
