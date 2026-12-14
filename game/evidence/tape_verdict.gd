class_name TapeVerdict
extends RefCounted
## What the police and the military make of the tape (docs/story/NEW_MECHANICS.md M5.4 and M6).
## Pure rules over clip dictionaries (see `TapeLog` for the format); no nodes.

## The police believe a team evidence score of this or more, if the tape was shown at all.
const POLICE_BELIEVE: int = 220
## The military are convinced by sent clips whose weighted best scores add up to this ...
const MILITARY_SUM: int = 300
## ... or by any one sent clip of the cow (ZORKA or ZORKA_ATTACK) of at least this quality.
const MILITARY_CLEAR_COW: int = 75


## Chapter 3: BELIEVE when the tape was shown and the score reaches POLICE_BELIEVE.
static func police_believes(score: int, shown: bool) -> bool:
	return shown and score >= POLICE_BELIEVE


## Chapter 4: `sent` are the uploaded clips (dictionaries as in `TapeLog.clips()`).
static func military_convinced(sent: Array[Dictionary]) -> bool:
	var best: Dictionary[int, int] = {}
	for clip: Dictionary in sent:
		var scores: Variant = clip.get("scores", {})
		if not scores is Dictionary:
			continue
		for key: Variant in (scores as Dictionary):
			var category: int = Filmable.category_from_name(str(key))
			var quality: int = int((scores as Dictionary)[key])
			if category < 0:
				continue
			best[category] = maxi(best.get(category, 0), quality)
	var sum: float = 0.0
	for category: int in best:
		sum += best[category] * Filmable.weight(category)
		var cow: bool = category == Filmable.Category.ZORKA or category == Filmable.Category.ZORKA_ATTACK
		if cow and best[category] >= MILITARY_CLEAR_COW:
			return true
	return roundi(sum) >= MILITARY_SUM
