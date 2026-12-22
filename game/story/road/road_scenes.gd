class_name RoadScenes
extends RefCounted
## The friend's last recording (the owner's request of 2026-12-22): what his camcorder really filmed (`ArmanFootage`),
## played on every screen as a camcorder tape (`ArmanTapeView`). The ride with the others in it, the field round the
## tree while he stands there and hums, something behind him, his scream, and then the grass and the fog where the camera
## fell, still recording: something is dragged off, nobody is to be seen.
## The scene's length follows from how many frames each part has, which the host passes
## (`counts`); the same numbers build the same scene on every peer.

const TAPE: StringName = &"road_last_tape"
const SPEAKER: String = "N1_SPK_ARMAN"
const COLOUR: Color = Color(1.0, 0.78, 0.42)
const WHISTLE: String = "res://assets/audio/sfx/whistle.wav"
const HUM: String = "res://assets/audio/sfx/farmer_hum.wav"
## Static before the tape and between the ride and the tree; black after the fall until the end.
const INTRO_SECONDS: float = 0.8
const GAP_SECONDS: float = 0.5
const OUTRO_SECONDS: float = 1.6
## A part plays at least this long (with no frames it is static and sound only).
const PART_MIN: Array[float] = [0.0, 4.0, 6.0]
## From the fall of the camera: something is dragged off through the grass.
const DRAG_AFTER: float = 1.8
## His cry begins so long before the camera falls (`TreeLoss`).
const CRY_BEFORE: float = TreeLoss.FALL_AT
## A snatch of the farmer's tune, the last thing on the tape: so long before the part ends (the file is 2.95 s).
const WHISTLE_BEFORE_END: float = 2.6

## The counts of the scene built last (`CutscenePlayer.started` carries no arguments; the view starts in the same call).
static var last_counts: Array[int] = [0, 0, 0]


static func register() -> void:
	CutsceneLibrary.register(TAPE, RoadScenes.tape)


## Only counts that fit `ArmanFootage.KEEP` (the argument comes from the network).
static func clean_counts(raw: Variant) -> Array[int]:
	var found: Array[int] = [0, 0, 0]
	if not raw is Array:
		return found
	var list: Array = raw as Array
	for part: int in mini(list.size(), found.size()):
		if list[part] is int or list[part] is float:
			found[part] = clampi(int(list[part]), 0, ArmanFootage.KEEP[part])
	return found


## Where each part starts on the tape and how long it lasts: {"start": [3 floats], "length": [3 floats], "total"}.
static func layout(counts: Array[int]) -> Dictionary:
	var start: Array[float] = [0.0, 0.0, 0.0]
	var length: Array[float] = [0.0, 0.0, 0.0]
	var at: float = INTRO_SECONDS
	for part: int in 3:
		length[part] = maxf(counts[part] * ArmanFootage.EVERY[part], PART_MIN[part])
		if part == ArmanFootage.Part.TREE and length[ArmanFootage.Part.RIDE] > 0.0:
			at += GAP_SECONDS
		start[part] = at
		at += length[part]
	return {"start": start, "length": length, "total": at + OUTRO_SECONDS}


## Which part and frame show at `seconds` into the tape: {"part": -1 static / 0..2 / 3 the end, "frame": int, "into":
## seconds into the part}.
static func frame_at(seconds: float, counts: Array[int]) -> Dictionary:
	var plan: Dictionary = layout(counts)
	var starts: Array[float] = plan["start"]
	var lengths: Array[float] = plan["length"]
	for part: int in range(2, -1, -1):
		if lengths[part] > 0.0 and seconds >= starts[part]:
			var into: float = seconds - starts[part]
			if into >= lengths[part]:
				return {"part": 3 if part == 2 else -1, "frame": 0, "into": into}
			var frame: int = mini(int(into / ArmanFootage.EVERY[part]), maxi(counts[part] - 1, 0))
			return {"part": part, "frame": frame, "into": into}
	return {"part": -1, "frame": 0, "into": seconds}


## `args`: "spot" (world: where he stood), "away" (horizontal, from the road into the field), "counts" (frames per part).
static func tape(args: Dictionary = {}) -> CutsceneScript:
	var spot: Vector3 = args.get("spot", Vector3.ZERO) as Vector3
	var away: Vector3 = (args.get("away", Vector3.BACK) as Vector3) * Vector3(1.0, 0.0, 1.0)
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	var counts: Array[int] = clean_counts(args.get("counts", []))
	last_counts = counts
	var plan: Dictionary = layout(counts)
	var tree_at: float = (plan["start"] as Array[float])[ArmanFootage.Part.TREE]
	var tree_length: float = (plan["length"] as Array[float])[ArmanFootage.Part.TREE]
	var taken_at: float = (plan["start"] as Array[float])[ArmanFootage.Part.TAKEN]
	var eye: Vector3 = spot + Vector3.UP * 1.55
	var s: CutsceneScript = CutsceneScript.new(TAPE)
	# The picture is the full-screen tape; the camera only stands where the sounds are heard well.
	s.camera(eye, eye + away * 10.0, 0.0, 58.0)
	s.sound("synth:static", eye, -26.0, 1.0, 20.0)
	s.at(tree_at + 0.3).sound(HUM, eye, -10.0, 1.35, 20.0)
	s.at(tree_at + 0.6).subtitle(SPEAKER, "FR_TAPE_1", 3.2, COLOUR)
	s.at(maxf(taken_at - 3.4, tree_at + 0.8)).sound("hit_wood", spot - away * 2.0, -6.0, 0.6, 20.0)
	s.at(maxf(taken_at - 3.0, tree_at + 1.0)).subtitle(SPEAKER, "FR_TAPE_2", minf(1.6, tree_length), COLOUR)
	s.at(maxf(taken_at - CRY_BEFORE, tree_at)).sound(TreeLoss.voice_path(TreeLoss.CRY), eye, -2.0, 1.0, 20.0)
	s.at(maxf(taken_at - CRY_BEFORE, tree_at)).subtitle(SPEAKER, "FR_SCREAM", CRY_BEFORE, COLOUR)
	s.at(taken_at).sound("bang", spot, -10.0, 0.6, 20.0)
	s.at(taken_at + DRAG_AFTER).sound(AiSfx.file("drag"), spot + away * 2.0, -2.0, 1.0, 20.0)
	var taken_length: float = (plan["length"] as Array[float])[ArmanFootage.Part.TAKEN]
	s.at(taken_at + maxf(taken_length - WHISTLE_BEFORE_END, 0.0)).sound(WHISTLE, spot + away * 7.0, -8.0, 1.0, 40.0)
	var total: float = float(plan["total"])
	s.at(total - 0.6).fade(1.0, 0.4)
	s.at(total - 0.2).camera_back(0.0)
	s.at(total - 0.1).fade(0.0, 0.4)
	s.at(total + 0.3)
	return s
