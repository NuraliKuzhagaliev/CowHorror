class_name CutsceneScript
extends RefCounted
## The list of steps of one cutscene, written with a cursor: `wait()` moves the cursor, every other
## call adds a step at the cursor (so steps without a wait between them start together).
## Pure data, no nodes: the same script is built on every peer and compared in tests.

var id: StringName = &""
var steps: Array[CutsceneStep] = []
## False for scenes that must never be cut short.
var skippable: bool = true
## True if the scene takes the camera and locks the players' input; false for a plain fade.
var takes_camera: bool = true

var _cursor: float = 0.0


func _init(scene_id: StringName = &"") -> void:
	id = scene_id


## Moves the cursor to an absolute time.
func at(seconds: float) -> CutsceneScript:
	_cursor = maxf(seconds, 0.0)
	return self


func wait(seconds: float) -> CutsceneScript:
	_cursor += maxf(seconds, 0.0)
	return self


func cursor() -> float:
	return _cursor


## Camera at `pos` looking at `look`. With `seconds` > 0 it glides there from where it is, else it cuts.
func camera(pos: Vector3, look: Vector3, seconds: float = 0.0, fov: float = 70.0) -> CutsceneScript:
	return _add(CutsceneStep.CAMERA, {"pos": pos, "look": look, "seconds": seconds, "fov": fov})


## The camera glides (or cuts, with 0 seconds) back to the eyes of the local player, who then gets the view back.
func camera_back(seconds: float = 0.0) -> CutsceneScript:
	return _add(CutsceneStep.CAMERA, {"back": true, "seconds": seconds})


## A subtitle line: `speaker` and `text` are translation keys.
func subtitle(speaker: String, text: String, seconds: float, colour: Color = Color.WHITE) -> CutsceneScript:
	return _add(CutsceneStep.SUBTITLE, {"speaker": speaker, "text": text, "seconds": seconds, "colour": colour})


## A sound by name ("synth:static", "res://...", or a name from the SFX library) at a place.
func sound(source: String, where: Vector3, volume_db: float = 0.0, pitch: float = 1.0, reach: float = 60.0) -> CutsceneScript:
	return _add(CutsceneStep.SOUND, {"source": source, "at": where, "db": volume_db, "pitch": pitch, "reach": reach})


## The black cover goes to `alpha` (0 clear, 1 black) over `seconds`.
func fade(alpha: float, seconds: float) -> CutsceneScript:
	return _add(CutsceneStep.FADE, {"alpha": alpha, "seconds": seconds})


## Text typed out on the black card (a translation key); "" clears it.
func title(text: String, type_seconds: float = 0.0) -> CutsceneScript:
	return _add(CutsceneStep.TITLE, {"text": text, "seconds": type_seconds})


## Puts a placeholder figure or prop into the scene under `npc_id` (see CutsceneProps).
func spawn(npc_id: StringName, prop_kind: StringName, pos: Vector3, yaw: float = 0.0, extra: Dictionary = {}) -> CutsceneScript:
	var args: Dictionary = {"id": npc_id, "prop": prop_kind, "pos": pos, "yaw": yaw}
	args.merge(extra)
	return _add(CutsceneStep.SPAWN, args)


## Something a spawned figure does: "play" an animation, "move" to a point, "fall" or "free".
func npc(npc_id: StringName, action: StringName, extra: Dictionary = {}) -> CutsceneScript:
	var args: Dictionary = {"id": npc_id, "action": action}
	args.merge(extra)
	return _add(CutsceneStep.NPC, args, action == &"free")


## Sets a property of a node of the level (a path relative to the level), at once or over `seconds`.
func world(node_path: String, property: String, value: Variant, seconds: float = 0.0) -> CutsceneScript:
	return _add(CutsceneStep.WORLD, {"node": node_path, "property": property, "value": value, "seconds": seconds}, true)


## When the whole scene is over: the last step's end or the cursor, whichever is later.
func duration() -> float:
	var last: float = _cursor
	for step: CutsceneStep in steps:
		last = maxf(last, step.end_time())
	return last


## One text for the whole scene (the determinism check of the tests).
func signature() -> String:
	var parts: PackedStringArray = PackedStringArray([String(id), str(skippable), str(takes_camera)])
	for step: CutsceneStep in steps:
		parts.append(step.signature())
	return "\n".join(parts)


func _add(kind: StringName, args: Dictionary, keep: bool = false) -> CutsceneScript:
	steps.append(CutsceneStep.new(_cursor, kind, args, keep))
	return self
