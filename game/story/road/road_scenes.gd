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
## Where he stood (model coordinates).
const SPOT: Vector3 = Vector3(1750.3, 0.8, 101.4)


static func register() -> void:
	CutsceneLibrary.register(TAPE, RoadScenes.tape)


static func tape(_args: Dictionary = {}) -> CutsceneScript:
	var spot: Vector3 = RiversideKit.to_world(SPOT)
	var eye: Vector3 = spot + Vector3.UP * 1.55
	# Away from the road: the model's +Z is the field behind the tree.
	var field: Vector3 = RiversideKit.to_world(SPOT + Vector3(-9.0, 1.2, 14.0))
	var further: Vector3 = RiversideKit.to_world(SPOT + Vector3(8.0, 1.0, 15.0))
	var behind: Vector3 = RiversideKit.to_world(SPOT + Vector3(-2.0, 1.3, -6.0))
	var ground: Vector3 = spot + Vector3.UP * 0.18
	var sky: Vector3 = RiversideKit.to_world(SPOT + Vector3(0.6, 6.0, 1.2))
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
	s.at(10.6).sound("hit_wood", spot + Vector3(1.0, 0.0, 1.0), -12.0, 0.45, 20.0)
	s.at(11.4).sound("hit_wood", spot + Vector3(2.0, 0.0, 3.0), -15.0, 0.45, 20.0)
	s.at(12.2).sound("hit_wood", spot + Vector3(3.0, 0.0, 5.0), -18.0, 0.45, 20.0)
	s.at(13.6).sound(WHISTLE, spot + Vector3(4.0, 1.0, 7.0), -8.0, 1.0, 40.0)
	s.at(17.6).fade(1.0, 0.6)
	s.at(18.3).camera_back(0.0)
	s.at(18.4).fade(0.0, 0.6)
	s.at(TAPE_SECONDS)
	return s
