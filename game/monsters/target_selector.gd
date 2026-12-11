class_name TargetSelector
extends RefCounted
## Who the monster goes after when several players are possible (docs/GDD.md section 9.6).
## The current target is sticky: another player must lead clearly and for a while to take over.

const WEIGHTS: Dictionary[String, float] = {
	"noise": 0.35, "visible": 0.25, "in_light": 0.15, "closeness": 0.15, "ignored": 0.10,
}
const STICKY_BONUS: float = 1.2
const SWITCH_LEAD: float = 1.15
const SWITCH_SECONDS: float = 1.5

var current: int = 0

var _challenger: int = 0
var _challenger_since: float = 0.0


## Every input runs from 0 to 1. Distance is turned into closeness here.
static func score(candidate: Dictionary, max_distance: float) -> float:
	var closeness: float = 1.0 - clampf(float(candidate.get("distance", 0.0)) / max_distance, 0.0, 1.0)
	return (
		WEIGHTS["noise"] * float(candidate.get("noise", 0.0))
		+ WEIGHTS["visible"] * float(candidate.get("visible", 0.0))
		+ WEIGHTS["in_light"] * float(candidate.get("in_light", 0.0))
		+ WEIGHTS["closeness"] * closeness
		+ WEIGHTS["ignored"] * float(candidate.get("ignored", 0.0))
	)


## candidates: [{"id": peer, "noise", "visible", "in_light", "distance", "ignored"}]. Returns the target id, or 0.
func choose(candidates: Array[Dictionary], now: float, max_distance: float = 30.0) -> int:
	if candidates.is_empty():
		current = 0
		_challenger = 0
		return 0
	var scores: Dictionary[int, float] = {}
	var best: int = 0
	for candidate: Dictionary in candidates:
		var id: int = candidate["id"]
		scores[id] = score(candidate, max_distance) * (STICKY_BONUS if id == current else 1.0)
		if best == 0 or scores[id] > scores[best]:
			best = id
	if not scores.has(current):
		current = best
		_challenger = 0
		return current
	if best != current and scores[best] >= scores[current] * SWITCH_LEAD:
		if _challenger != best:
			_challenger = best
			_challenger_since = now
		elif now - _challenger_since >= SWITCH_SECONDS:
			current = best
			_challenger = 0
	else:
		_challenger = 0
	return current
