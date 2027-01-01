class_name FarmScareRules
extends RefCounted
## The numbers of the farm's scares in one place, and the questions the host asks before each of them (docs/SCARES.md, sections 3
## to 5). `ScareRhythm` has the evening's; what stands here is about the farm. No nodes: the tests read these.

const NUMBERS: Dictionary[StringName, float] = {
	# The fridge: only the farmer beside it (metres) makes her stay away.
	&"fridge_he_is_off": 6.0,
	# The wardrobe: hidden there for so long; he is this near; so long after a catch or a scare of hers. So often somebody has hidden, or so often since the fridge.
	&"wardrobe_hidden": 3.0,
	&"wardrobe_he_is_near": 26.0,
	&"wardrobe_after_hit": 150.0,
	&"wardrobe_hidings": 3.0,
	&"wardrobe_since_fridge": 2.0,
	# The hollow in the passage: he is this far off, and nobody crawls for his life.
	&"niche_he_is_off": 16.0,
	# The coat: so often somebody has gone by it; so long after the last hit; so long he hangs there, and nobody comes.
	&"coat_gone_by": 2.0,
	&"coat_after_hit": 90.0,
	&"coat_waits": 150.0,
	# The match: the end of the chapter, so nearer to what was before; so long he sits there, and nobody comes.
	&"match_after_hit": 45.0,
	&"match_waits": 260.0,
	# The starter: they sit in the truck and he has heard it. So long after the last hit.
	&"starter_after_hit": 30.0,
}


## The fridge: at any moment of the search, from the first minute on. Before the farmer is home nobody is in her way.
static func may_fridge(is_before_him: bool, his_distance: float) -> bool:
	return is_before_him or his_distance >= NUMBERS[&"fridge_he_is_off"]


## The wardrobe. `hidings`: how often somebody has hidden so far, this time too; `since_fridge`: how often since the fridge, -1 when that has
## not been. Never the first time; with the fridge behind them, whom they know by now, one time sooner.
static func may_wardrobe(hidings: int, since_fridge: int, since_hit: float, his_distance: float) -> bool:
	if since_hit < NUMBERS[&"wardrobe_after_hit"] or his_distance > NUMBERS[&"wardrobe_he_is_near"]:
		return false
	return hidings >= int(NUMBERS[&"wardrobe_hidings"]) or since_fridge >= int(NUMBERS[&"wardrobe_since_fridge"])
