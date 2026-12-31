class_name FarmScareRules
extends RefCounted
## The numbers of the farm's scares in one place, and the questions the host asks before each of them (docs/SCARES.md, sections 3
## to 5). `ScareRhythm` has the evening's; what stands here is about the farm. No nodes: the tests read these.

const NUMBERS: Dictionary[StringName, float] = {
	# The fridge: so long on the farm (seconds), and so many different signs of her that somebody has seen or heard.
	&"fridge_after": 360.0,
	&"fridge_signs": 2.0,
	# Once the farmer is about, he is at least this far from the fridge (metres).
	&"fridge_he_is_off": 32.0,
	# The wardrobe: hidden there for so long; he is this near; so long after a catch or a scare of hers. Without the fridge she needs so many signs.
	&"wardrobe_hidden": 3.0,
	&"wardrobe_he_is_near": 26.0,
	&"wardrobe_after_hit": 150.0,
	&"wardrobe_signs": 3.0,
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


## The fridge. `calm`: the rhythm has room for a big one. Before the farmer is home the farm's own clock decides: the ride in, with the cow
## behind them, is no longer ago than the big scares have to be apart. Later the rhythm does.
static func may_fridge(on_farm: float, signs: int, is_before_him: bool, calm: bool, his_distance: float) -> bool:
	if on_farm < NUMBERS[&"fridge_after"] or signs < int(NUMBERS[&"fridge_signs"]):
		return false
	return is_before_him or (calm and his_distance >= NUMBERS[&"fridge_he_is_off"])


## The wardrobe. `hidings`: how often somebody has hidden so far, this time too; `since_fridge`: how often since the fridge, -1 when that has not been.
static func may_wardrobe(hidings: int, since_fridge: int, signs: int, since_hit: float, his_distance: float) -> bool:
	if hidings < 2 or since_hit < NUMBERS[&"wardrobe_after_hit"] or his_distance > NUMBERS[&"wardrobe_he_is_near"]:
		return false
	return since_fridge >= 2 or (since_fridge < 0 and signs >= int(NUMBERS[&"wardrobe_signs"]))
