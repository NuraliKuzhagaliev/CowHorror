class_name FarmsteadScenes
extends RefCounted
## The scripted end of chapter 2, registered from the level's `_ready` on every peer: the truck drives into the dark,
## the picture goes black and only the engine and the rattle of the back are heard. It does not take the camera.

const TO_VILLAGE: StringName = &"f2_to_village"


static func register() -> void:
	CutsceneLibrary.register(TO_VILLAGE, Callable(FarmsteadScenes, "to_village"))


static func to_village(args: Dictionary) -> CutsceneScript:
	var origin: Vector3 = args.get("origin", Vector3.ZERO) as Vector3
	var scene: CutsceneScript = CutsceneScript.new(TO_VILLAGE)
	scene.takes_camera = false
	scene.skippable = false
	scene.at(0.0).fade(1.0, 2.0)
	scene.at(2.2).sound("hit_metal", origin + Vector3(1.0, 0.6, 0.0), -6.0, 0.8, 30.0)
	scene.at(3.1).sound("hit_metal", origin + Vector3(1.0, 0.6, 0.0), -9.0, 0.7, 30.0)
	scene.at(3.8)
	return scene
