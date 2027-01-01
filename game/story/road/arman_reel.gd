class_name ArmanReel
extends RefCounted
## What is on Arman's camcorder besides his photos: the recordings of the day by the `record_key` of
## assets/items/photos/camera_files.json, as frames (TapeFrame). Every peer keeps them from one level to the next (static), so
## the camera found behind the tree can show what was filmed under the bridge. A key that was never filmed here has no
## frames: the camera shows that file as damaged.

const UNDER_THE_BRIDGE: StringName = &"under_the_bridge"
const BY_THE_RIVER: StringName = &"by_the_river"
const AFTER_THE_BRIDGE: StringName = &"after_the_bridge"
const BEHIND_THE_TREE: StringName = &"behind_the_tree"
## No file of the menu: what the tape was before he recorded over it (ChaseFootage, RoadScenes).
const CHASING_THE_MUG: StringName = &"chasing_the_mug"
const KEYS: Array[StringName] = [UNDER_THE_BRIDGE, BY_THE_RIVER, AFTER_THE_BRIDGE, BEHIND_THE_TREE, CHASING_THE_MUG]
## No recording keeps more frames than this (the newest).
const MAX_FRAMES: int = 100

static var _clips: Dictionary[StringName, Array] = {}


## Puts a whole recording on the reel, in place of an earlier one of that key.
static func keep(key: StringName, frames: Array) -> void:
	if not KEYS.has(key):
		push_error("ArmanReel: no file of the camera plays '%s'" % key)
		return
	_clips[key] = frames.slice(maxi(frames.size() - MAX_FRAMES, 0))


## One more frame at the end of a recording (from the network: checked before it is kept).
static func add_frame(key: StringName, index: int, bytes: PackedByteArray) -> void:
	if not KEYS.has(key) or index != count(key) or index >= MAX_FRAMES or TapeFrame.decode(bytes) == null:
		return
	if not _clips.has(key):
		_clips[key] = []
	_clips[key].append(bytes)


static func forget(key: StringName) -> void:
	_clips.erase(key)


## A new game starts with an empty camera.
static func clear() -> void:
	_clips.clear()


static func has(key: StringName) -> bool:
	return count(key) > 0


static func count(key: StringName) -> int:
	return _clips[key].size() if _clips.has(key) else 0


static func frame(key: StringName, index: int) -> PackedByteArray:
	return _clips[key][index] as PackedByteArray if index >= 0 and index < count(key) else PackedByteArray()


## A frame as a picture, or null (never filmed, or broken).
static func texture(key: StringName, index: int) -> Texture2D:
	var bytes: PackedByteArray = frame(key, index)
	var image: Image = TapeFrame.decode(bytes) if not bytes.is_empty() else null
	return ImageTexture.create_from_image(image) if image != null else null
