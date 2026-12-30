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
}


## The fridge. `calm`: the rhythm has room for a big one. Before the farmer is home the farm's own clock decides: the ride in, with the cow
## behind them, is no longer ago than the big scares have to be apart. Later the rhythm does.
static func may_fridge(on_farm: float, signs: int, is_before_him: bool, calm: bool, his_distance: float) -> bool:
	if on_farm < NUMBERS[&"fridge_after"] or signs < int(NUMBERS[&"fridge_signs"]):
		return false
	return is_before_him or (calm and his_distance >= NUMBERS[&"fridge_he_is_off"])
