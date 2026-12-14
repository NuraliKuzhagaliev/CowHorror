class_name N1Scenes
extends RefCounted
## The three scripted scenes of chapter 1 (docs/story/NEW_MECHANICS.md M5.1, M19.3), registered with the cutscene
## library from the level's `_ready()` on every peer. A scene is a pure function of its id and arguments.

const OPENING: StringName = &"n1_opening"
const LAST_RECORDING: StringName = &"n1_last_recording"
const TO_N2: StringName = &"n1_to_n2"
const IDS: Array[StringName] = [OPENING, LAST_RECORDING, TO_N2]

const ARMAN_COLOUR: Color = Color(1.0, 0.78, 0.42)
const SPEAKER: String = "N1_SPK_ARMAN"
const BELL: String = "res://assets/audio/sfx/cow_bell.wav"
## Seconds of the recording scene (the tests and the story's clock read it).
const RECORDING_SECONDS: float = 22.4


## Idempotent: registering the same builder again is harmless.
static func register_all() -> void:
	CutsceneLibrary.register(OPENING, N1Scenes.opening)
	CutsceneLibrary.register(LAST_RECORDING, N1Scenes.last_recording)
	CutsceneLibrary.register(TO_N2, N1Scenes.to_n2)


## Black cards, then the camera floats off the riverside path with the friends already there.
static func opening(_args: Dictionary = {}) -> CutsceneScript:
	var spawn: Vector3 = RiversideKit.SPAWN
	var s: CutsceneScript = CutsceneScript.new(OPENING)
	s.fade(1.0, 0.0)
	s.camera(spawn + Vector3(5.0, 1.4, 6.0), spawn + Vector3(-1.0, 1.2, -12.0), 0.0, 62.0)
	s.at(0.8).title("N1_CARD_01", 2.0)
	s.at(4.2).title("N1_CARD_02", 2.6)
	s.at(8.5).title("")
	s.at(8.5).fade(0.0, 1.6)
	s.at(8.5).camera(spawn + Vector3(3.0, 1.5, 3.0), spawn + Vector3(-1.0, 1.3, -14.0), 4.5, 62.0)
	s.at(13.0).camera_back(1.2)
	s.at(14.4)
	return s


## Arman's last recording: his selfie at the tree, a rustle, a dark shape, the camera in the grass, static.
## No cow is shown: only a dark slab crosses the frame (GDD 2: the monster is never shown before it is met).
static func last_recording(_args: Dictionary = {}) -> CutsceneScript:
	var spot: Vector3 = N1Rules.ABDUCTION
	var eye: Vector3 = spot + Vector3(1.4, 1.55, 2.0)
	var face: Vector3 = spot + Vector3(0.0, 1.5, 0.0)
	var bushes: Vector3 = spot + Vector3(9.0, 1.3, -3.0)
	var facing: float = atan2(-(eye.x - spot.x), -(eye.z - spot.z))
	var s: CutsceneScript = CutsceneScript.new(LAST_RECORDING)
	s.fade(0.0, 0.0)
	s.camera(eye, face, 0.0, 58.0)
	s.spawn(&"arman", &"arman", spot, facing)
	s.npc(&"arman", &"play", {"anim": &"idle"})
	s.sound("synth:static", eye, -24.0, 1.0, 20.0)
	s.at(0.6).subtitle(SPEAKER, "N1_TAPE_001", 5.2, ARMAN_COLOUR)
	s.at(6.0).sound("hit_wood", spot + Vector3(7.0, 0.5, -3.0), -8.0, 0.7, 30.0)
	s.at(6.2).camera(eye, bushes, 0.9, 52.0)
	s.at(6.2).npc(&"arman", &"turn", {"yaw": facing + 0.9, "seconds": 0.8})
	s.at(10.0).subtitle(SPEAKER, "N1_TAPE_002", 2.2, ARMAN_COLOUR)
	s.at(12.0).spawn(&"shape", &"backdrop", spot + Vector3(14.0, 1.2, -9.0), 0.0, {"size": Vector3(1.8, 2.4, 0.9), "colour": CutsceneProps.FLAT_BLACK})
	s.npc(&"shape", &"move", {"to": spot + Vector3(4.0, 1.2, -9.0), "seconds": 1.4})
	s.at(12.3).camera(eye, spot + Vector3(2.0, 1.2, -5.0), 0.25, 58.0)
	s.at(13.6).npc(&"shape", &"free")
	s.at(13.9).camera(spot + Vector3(0.4, 0.15, 0.4), spot + Vector3(3.0, 0.5, -2.5), 0.15, 70.0)
	s.at(14.0).npc(&"arman", &"fall")
	s.at(14.6).npc(&"arman", &"move", {"to": spot + Vector3(10.0, 0.0, -3.0), "seconds": 1.8})
	s.at(16.0).fade(1.0, 0.3)
	s.at(16.3).sound("synth:static", eye, -10.0, 1.0, 25.0)
	s.at(21.6).fade(0.0, 0.5)
	s.at(21.8).camera_back(0.0)
	s.at(22.0).npc(&"arman", &"free")
	s.at(RECORDING_SECONDS)
	return s


## The end of the chapter: a fade to black over the arrival at the farm; the camera stays in the players' hands.
static func to_n2(args: Dictionary = {}) -> CutsceneScript:
	var s: CutsceneScript = CutsceneScript.new(TO_N2)
	s.takes_camera = false
	s.skippable = false
	var origin: Vector3 = args.get("origin", Vector3.ZERO) as Vector3
	s.at(0.3).sound(BELL, origin + Vector3(-60.0, 1.0, 0.0), -10.0, 1.0, 200.0)
	s.at(0.0).fade(1.0, 2.2)
	s.at(2.6)
	return s
