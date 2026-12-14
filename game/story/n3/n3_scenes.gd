class_name N3Scenes
extends RefCounted
## The scenes of chapter 3 in the CutsceneLibrary (docs/story/NEW_MECHANICS.md M19.3): the lines of the attack at the
## post (players keep control: no camera, no lock) and the fade into chapter 4. Registered by the level on every peer.

const BEKOV_COLOUR: Color = Color(0.7, 0.85, 0.7)
const SADYKOV_COLOUR: Color = Color(0.7, 0.8, 0.9)
## The spoken lines of the attack: time (matches N3Rules.ATTACK_TIMELINE), speaker key, text key, seconds shown.
const ATTACK_LINES: Array[Dictionary] = [
	{"t": 2.0, "speaker": "N3_SPK_SADYKOV", "key": "N3_SAD_040", "seconds": 2.6, "colour": SADYKOV_COLOUR},
	{"t": 9.0, "speaker": "N3_SPK_BEKOV", "key": "N3_BEK_042", "seconds": 2.6, "colour": BEKOV_COLOUR},
]


static func register_all() -> void:
	CutsceneLibrary.register(N3Rules.SCENE_ATTACK, attack_scene)
	CutsceneLibrary.register(N3Rules.SCENE_TO_N4, to_n4_scene)


## The attack's subtitles as a scene without camera: the host's timeline does everything else.
static func attack_scene(_args: Dictionary) -> CutsceneScript:
	var s: CutsceneScript = CutsceneScript.new(N3Rules.SCENE_ATTACK)
	s.takes_camera = false
	s.skippable = false
	for line: Dictionary in ATTACK_LINES:
		s.at(float(line["t"])).subtitle(str(line["speaker"]), str(line["key"]), float(line["seconds"]), line["colour"] as Color)
	s.at(N3Rules.ATTACK_SAFE_UNTIL)
	return s


## A fade to black over the run into the forest; the camera stays in the players' hands.
static func to_n4_scene(args: Dictionary) -> CutsceneScript:
	var s: CutsceneScript = CutsceneScript.new(N3Rules.SCENE_TO_N4)
	s.takes_camera = false
	s.skippable = false
	var origin: Vector3 = args.get("origin", Vector3.ZERO) as Vector3
	s.at(0.3).sound("synth:static", origin + Vector3(-10.0, 1.0, 0.0), -16.0, 0.8, 80.0)
	s.at(0.0).fade(1.0, 2.2)
	s.at(2.6)
	return s
