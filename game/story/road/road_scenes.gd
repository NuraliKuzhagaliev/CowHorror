class_name RoadScenes
extends RefCounted
## The friend's last recording (the owner's request of 2026-12-22): what his camcorder really filmed (`ArmanFootage`),
## played on every screen as a camcorder tape (`ArmanTapeView`). The ride with the others in it, the field round the
## tree while he stands there and hums, somebody's whistling right behind him, his scream, and then the grass and the fog
## where the camera fell, still recording: he is dragged off by his feet, quick steps, and by whom is not to be seen.
## Before it, when he has it on tape, a few seconds of their own chase after his mug that same evening (ChaseFootage).
## The scene's length follows from how many frames each part has, which the host passes
## (`counts`); the same numbers build the same scene on every peer.

const TAPE: StringName = &"road_last_tape"
const SPEAKER: String = "N1_SPK_ARMAN"
const COLOUR: Color = Color(1.0, 0.78, 0.42)
const WHISTLE: String = "res://assets/audio/sfx/whistle.wav"
const CLINK: String = "res://assets/audio/sfx/world/enamel_clink_%d.wav"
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
## A man's even whistling right behind the camera, so long before it falls (the file is 2.95 s); after the fall quick steps go
## off through the grass.
const WHISTLE_BEFORE_FALL: float = 4.6
const STEPS_FROM: float = 1.0

## Their chase comes first: no fewer frames than this are worth showing, and no more than so many are (the newest).
const CHASE_AT_LEAST: int = 6
const CHASE_AT_MOST: int = 10
const CHASE_STATIC: float = 0.4

## How many frames of the chase the scene built last begins with.
static var last_chase: int = 0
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


## How many frames of the chase are shown when there are so many (the number comes from the network): 0 is no chase at all.
static func clean_chase(raw: Variant) -> int:
	var count: int = int(raw) if raw is int or raw is float else 0
	return mini(count, CHASE_AT_MOST) if count >= CHASE_AT_LEAST else 0


## How much later everything of his last recording is for it (seconds): static, the chase; the static after it is the tape's own.
static func lead(chase: int) -> float:
	return CHASE_STATIC + chase * ArmanFootage.CLIP_EVERY if chase > 0 else 0.0


## Which frame of the chase shows at `seconds` into the scene; -1: static, or it is over.
static func chase_frame_at(seconds: float, chase: int) -> int:
	if chase <= 0 or seconds < CHASE_STATIC or seconds >= lead(chase):
		return -1
	return mini(int((seconds - CHASE_STATIC) / ArmanFootage.CLIP_EVERY), chase - 1)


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


## `args`: "spot" (world: where he stood), "away" (horizontal, from the road into the field), "counts" (frames per part), "chase" (frames of
## their chase before it).
static func tape(args: Dictionary = {}) -> CutsceneScript:
	var spot: Vector3 = args.get("spot", Vector3.ZERO) as Vector3
	var away: Vector3 = (args.get("away", Vector3.BACK) as Vector3) * Vector3(1.0, 0.0, 1.0)
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	var counts: Array[int] = clean_counts(args.get("counts", []))
	last_counts = counts
	last_chase = clean_chase(args.get("chase", 0))
	var late: float = lead(last_chase)
	var plan: Dictionary = layout(counts)
	var tree_at: float = late + (plan["start"] as Array[float])[ArmanFootage.Part.TREE]
	var taken_at: float = late + (plan["start"] as Array[float])[ArmanFootage.Part.TAKEN]
	var eye: Vector3 = spot + Vector3.UP * 1.55
	var s: CutsceneScript = CutsceneScript.new(TAPE)
	# They watch it to its end (TapeCircle).
	s.skippable = false
	# The picture is the full-screen tape; the camera only stands where the sounds are heard well.
	s.camera(eye, eye + away * 10.0, 0.0, 58.0)
	s.sound("synth:static", eye, -26.0, 1.0, 20.0)
	if last_chase > 0:
		# His mug against the bar (and the chain, which breaks off with the picture: ArmanTapeView).
		for clink: int in 3:
			s.at(CHASE_STATIC + 0.5 + clink * 1.15).sound(CLINK % (clink + 1), eye, -9.0, 0.95, 20.0)
		s.at(late).sound("synth:static", eye, -20.0, 1.0, 20.0)
	s.at(tree_at + 0.3).sound(HUM, eye, -10.0, 1.35, 20.0)
	s.at(maxf(taken_at - 3.4, tree_at + 0.8)).sound("hit_wood", spot - away * 2.0, -6.0, 0.6, 20.0)
	s.at(maxf(taken_at - WHISTLE_BEFORE_FALL, tree_at + 0.4)).sound(WHISTLE, spot - away * 2.5, -4.0, 1.0, 40.0)
	s.at(maxf(taken_at - CRY_BEFORE, tree_at)).sound(TreeLoss.voice_path(TreeLoss.CRY), eye, -2.0, 1.0, 20.0)
	s.at(taken_at).sound("bang", spot, -10.0, 0.6, 20.0)
	s.at(taken_at + DRAG_AFTER).sound(AiSfx.file("drag"), spot + away * 2.0, -2.0, 1.0, 20.0)
	s.at(taken_at + STEPS_FROM).sound(AiSfx.file("corn_stalker"), spot + away * 3.0, -4.0, 1.2, 30.0)
	var total: float = late + float(plan["total"])
	s.at(total - 0.6).fade(1.0, 0.4)
	s.at(total - 0.2).camera_back(0.0)
	s.at(total - 0.1).fade(0.0, 0.4)
	s.at(total + 0.3)
	return s
