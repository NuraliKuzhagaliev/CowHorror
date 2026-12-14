class_name TapePlayback
extends RefCounted
## The team playback scene `tape_playback` (docs/story/NEW_MECHANICS.md M5.3): everybody watches up to 4 clips on the
## TV or the monitor, 5 s each (the 4 stills, 1.2 s apiece, with static between them). The scene is a CutsceneScript
## of plain length (so skipping, locking the players and the HUD hiding are the cutscene system's); the picture is the
## full-screen `TapePlaybackView`, started on every peer when the scene starts.

const SCENE: StringName = &"tape_playback"
const MAX_CLIPS: int = 4
const CLIP_SECONDS: float = 5.0
const STILL_SECONDS: float = 1.2
const INTRO_SECONDS: float = 1.0
const OUTRO_SECONDS: float = 1.0

## The uids of the scene built last: `CutscenePlayer.started` carries no arguments, and the view starts right after
## the build in the same call.
static var last_uids: Array[String] = []


## Adds the scene to the library (idempotent). `TapeLog` calls it on every peer.
static func register() -> void:
	CutsceneLibrary.register(SCENE, build)


## The scene for `args = {"uids": Array of clip uids}`; at most 4, each valid uid once.
static func build(args: Dictionary) -> CutsceneScript:
	var uids: Array[String] = clean_uids(args.get("uids", []))
	last_uids = uids
	var scene: CutsceneScript = CutsceneScript.new(SCENE)
	scene.at(duration_of(uids.size()))
	return scene


static func duration_of(clip_count: int) -> float:
	return INTRO_SECONDS + CLIP_SECONDS * clip_count + OUTRO_SECONDS


## Only well-formed, distinct uids, at most 4 (the argument may come from the network).
static func clean_uids(raw: Variant) -> Array[String]:
	var found: Array[String] = []
	if not raw is Array:
		return found
	for entry: Variant in raw as Array:
		if entry is String and SaveData.still_path(entry as String, 0) != "" and not found.has(entry):
			found.append(entry as String)
		if found.size() >= MAX_CLIPS:
			break
	return found


## Which clip and still show at `seconds` into the scene: {"clip": int (-1 = intro, size = outro), "slot": int,
## "into": float (seconds into the still)}.
static func frame_at(seconds: float, clip_count: int) -> Dictionary:
	if seconds < INTRO_SECONDS:
		return {"clip": -1, "slot": 0, "into": seconds}
	var local: float = seconds - INTRO_SECONDS
	var clip: int = int(local / CLIP_SECONDS)
	if clip >= clip_count:
		return {"clip": clip_count, "slot": 0, "into": local - clip_count * CLIP_SECONDS}
	var inside: float = local - clip * CLIP_SECONDS
	var slot: int = mini(int(inside / STILL_SECONDS), TapeStills.SLOTS - 1)
	return {"clip": clip, "slot": slot, "into": inside - slot * STILL_SECONDS}


## Hooks one CutscenePlayer: the picture shows while `tape_playback` runs.
static func attach(player: CutscenePlayer, anchor: Node) -> void:
	var holder: Array[TapePlaybackView] = []
	player.started.connect(func(id: StringName) -> void:
		if id != SCENE:
			return
		if not is_instance_valid(anchor):
			return
		var view: TapePlaybackView = TapePlaybackView.new()
		anchor.add_child(view)
		view.begin(last_uids.duplicate())
		holder.append(view))
	var stop: Callable = func(_id: StringName, _skipped: bool = false) -> void:
		for view: TapePlaybackView in holder:
			if is_instance_valid(view):
				view.queue_free()
		holder.clear()
	player.finished.connect(stop)
	player.cancelled.connect(stop.bind(false))
