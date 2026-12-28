class_name FarmsteadScenes
extends RefCounted
## The scripted end of chapter 2, registered from the level's `_ready` on every peer.
##
## `TO_VILLAGE`: the fade when the truck is at the end of the track, with the engine still heard; then it is quiet, and then
## the light and the tune in the dark (`DarkLantern`, which has the same clock). What comes before it is live (`FarmFinale`).

const TO_VILLAGE: StringName = &"f2_to_village"
## A moment of nothing after the tune has broken off.
const END: float = 8.0


static func register() -> void:
	CutsceneLibrary.register(TO_VILLAGE, Callable(FarmsteadScenes, "to_village"))


static func to_village(args: Dictionary) -> CutsceneScript:
	var origin: Vector3 = args.get("origin", Vector3.ZERO) as Vector3
	var scene: CutsceneScript = CutsceneScript.new(TO_VILLAGE)
	scene.takes_camera = false
	scene.skippable = false
	scene.at(0.0).fade(1.0, 2.0)
	_rattle(scene, 2.2, origin)
	scene.at(END)
	return scene


## The engine and the rattle of the back in the dark.
static func _rattle(scene: CutsceneScript, from: float, at: Vector3) -> void:
	scene.at(from).sound("hit_metal", at + Vector3(1.0, 0.6, 0.0), -6.0, 0.8, 30.0)
	scene.at(from + 0.9).sound("hit_metal", at + Vector3(1.0, 0.6, 0.0), -9.0, 0.7, 30.0)
