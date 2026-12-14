class_name TapeRecording
extends RefCounted
## One recording in progress, on the host (docs/story/NEW_MECHANICS.md M2.3): the 5 Hz samples of every category and
## the numbers that decide the stills. Pure data and maths, no nodes; `TapeLog` feeds it and turns it into a clip.

const DEVICE_CAM: String = "cam"
const DEVICE_PHONE: String = "phone"

var uid: String = ""
var peer: int = 0
var device: String = DEVICE_CAM
var by: String = ""
var chapter: int = 1
var play_seconds: int = 0
var samples: int = 0
## Best sample so far (any category, weighted), and the strongest sample that had an action flag.
var best_value: float = 0.0
var best_sample: int = -1
var action_value: float = 0.0
var action_sample: int = -1
var last_forward: Vector3 = Vector3.ZERO
var last_stills_msec: int = -100000
var last_position: Vector3 = Vector3.INF
var captures: int = 0

var _series: Dictionary[int, PackedFloat32Array] = {}
var _action: Dictionary[int, PackedByteArray] = {}


func is_phone() -> bool:
	return device == DEVICE_PHONE


func duration() -> float:
	return float(samples) / ClipScorer.SAMPLE_RATE


## Adds one sample: `found` is category -> {"q", "action"} as `TapeSampler.sample` gives it (empty = nothing in frame).
## Returns which of "best" and "action" this sample set (the owner is asked for a still then).
func add_sample(found: Dictionary[int, Dictionary]) -> PackedStringArray:
	var events: PackedStringArray = PackedStringArray()
	for category: int in found:
		if not _series.has(category):
			var zeros: PackedFloat32Array = PackedFloat32Array()
			zeros.resize(samples)
			_series[category] = zeros
			var no_action: PackedByteArray = PackedByteArray()
			no_action.resize(samples)
			_action[category] = no_action
	var top: float = 0.0
	var top_action: float = 0.0
	for category: int in _series:
		var entry: Dictionary = found.get(category, {})
		var q: float = float(entry.get("q", 0.0))
		var flagged: bool = bool(entry.get("action", false))
		_series[category].append(q)
		_action[category].append(1 if flagged else 0)
		var weighted: float = q * Filmable.weight(category)
		top = maxf(top, weighted)
		if flagged:
			top_action = maxf(top_action, weighted)
	if top > best_value:
		best_value = top
		best_sample = samples
		events.append("best")
	if top_action > action_value:
		action_value = top_action
		action_sample = samples
		events.append("action")
	samples += 1
	return events


## Scores per category name (only those above 0) for what was filmed so far.
func scores() -> Dictionary:
	var found: Dictionary = {}
	for category: int in _series:
		var quality: int = ClipScorer.clip_quality(_series[category], _action[category])
		if quality > 0:
			found[Filmable.category_name(category)] = quality
	return found


## The headline category: best quality times weight; ties go to the heavier category.
static func headline(scores_by_name: Dictionary) -> String:
	var best: String = ""
	var best_value_found: float = -1.0
	for key: Variant in scores_by_name:
		var category: int = Filmable.category_from_name(str(key))
		var value: float = int(scores_by_name[key]) * Filmable.weight(category) + Filmable.weight(category) * 0.001
		if value > best_value_found:
			best_value_found = value
			best = str(key)
	return best


## The clip dictionary for the log, or {} when it is not worth keeping (shorter than 1 s, nothing scored).
func to_clip(stills: int) -> Dictionary:
	if duration() < ClipScorer.MIN_CLIP_SECONDS:
		return {}
	var found: Dictionary = scores()
	if found.is_empty():
		return {}
	var best: String = TapeRecording.headline(found)
	return {
		"uid": uid, "chapter": chapter, "by": by, "device": device, "at": play_seconds,
		"duration": snappedf(duration(), 0.1), "scores": found, "best": best, "quality": int(found[best]),
		"stills": stills,
	}
