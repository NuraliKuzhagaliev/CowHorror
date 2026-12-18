class_name RoadScenes
extends RefCounted
## The friend's last recording: what his camera saw. He films the field and hums, something rustles behind him, the
## camera falls into the thorns and only the sky is left while something is dragged away and whistles. Nobody and
## nothing is ever in the picture.

const TAPE: StringName = &"road_last_tape"
const SPEAKER: String = "N1_SPK_ARMAN"
const COLOUR: Color = Color(1.0, 0.78, 0.42)
const WHISTLE: String = "res://assets/audio/sfx/whistle.wav"
const HUM: String = "res://assets/audio/sfx/farmer_hum.wav"
const TAPE_SECONDS: float = 19.0


static func register() -> void:
	CutsceneLibrary.register(TAPE, RoadScenes.tape)


## `args`: "spot" (world: where he stood) and "away" (the horizontal direction from the road into the field behind him).
static func tape(args: Dictionary = {}) -> CutsceneScript:
	var spot: Vector3 = args.get("spot", Vector3.ZERO) as Vector3
	var away: Vector3 = (args.get("away", Vector3.BACK) as Vector3) * Vector3(1.0, 0.0, 1.0)
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	var side: Vector3 = away.cross(Vector3.UP)
	var eye: Vector3 = spot + Vector3.UP * 1.55
	var field: Vector3 = spot + away * 14.0 + side * -9.0 + Vector3.UP * 1.2
	var further: Vector3 = spot + away * 15.0 + side * 8.0 + Vector3.UP * 1.0
	var behind: Vector3 = spot - away * 6.0 + side * -2.0 + Vector3.UP * 1.3
	var ground: Vector3 = spot + Vector3.UP * 0.18
	var sky: Vector3 = spot + away * 1.2 + side * 0.6 + Vector3.UP * 6.0
	var s: CutsceneScript = CutsceneScript.new(TAPE)
	s.fade(0.0, 0.0)
	s.camera(eye, field, 0.0, 58.0)
	s.sound("synth:static", eye, -26.0, 1.0, 20.0)
	s.at(0.5).sound(HUM, eye, -10.0, 1.35, 20.0)
	s.at(0.6).camera(eye, further, 5.4, 55.0)
	s.at(1.2).subtitle(SPEAKER, "FR_TAPE_1", 3.6, COLOUR)
	s.at(6.2).sound("hit_wood", spot + Vector3(-2.0, 0.3, -2.0), -6.0, 0.6, 20.0)
	s.at(7.0).subtitle(SPEAKER, "FR_TAPE_2", 2.0, COLOUR)
	s.at(7.2).camera(eye, behind, 1.4, 58.0)
	s.at(9.2).sound("bang", spot, -10.0, 0.6, 20.0)
	s.at(9.2).camera(ground, sky, 0.3, 70.0)
	# Something heavy dragged away through the thorns, past the fallen camera.
	s.at(10.4).sound(AiSfx.file("drag"), spot + Vector3(2.0, 0.2, 3.0), -2.0, 1.0, 20.0)
	s.at(13.6).sound(WHISTLE, spot + Vector3(4.0, 1.0, 7.0), -8.0, 1.0, 40.0)
	s.at(17.6).fade(1.0, 0.6)
	s.at(18.3).camera_back(0.0)
	s.at(18.4).fade(0.0, 0.6)
	s.at(TAPE_SECONDS)
	return s
