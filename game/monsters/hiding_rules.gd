class_name HidingRules
extends RefCounted
## Who may check which kind of hiding spot (docs/GDD.md section 9.7, 9.2, 9.3). Pure rules, no scene.
##   locker / wardrobe: the cow cannot open it, unless she SAW the player go in; the farmer opens it.
##   tall grass:        beats the farmer's eyes, not the cow's ears (the farmer never checks it).
##   under a bed:       the farmer cannot reach under beds or into crawlspaces.
##   desk, hay, other:  both may check it.


## Whether this monster may check a spot of this kind. `saw_enter`: this monster saw somebody go in.
## `other_cue`: noise made inside, or the same spot three times in a row.
static func may_check(kind: HideSpot.Kind, is_farmer: bool, saw_enter: bool, other_cue: bool) -> bool:
	if not (saw_enter or other_cue):
		return false
	if not reachable_by(kind, is_farmer):
		return false
	if kind == HideSpot.Kind.LOCKER and not is_farmer:
		return saw_enter
	return true


## Whether the monster can get at a spot of this kind at all, whatever the cue.
static func reachable_by(kind: HideSpot.Kind, is_farmer: bool) -> bool:
	if is_farmer:
		return kind != HideSpot.Kind.TALL_GRASS and kind != HideSpot.Kind.UNDER_BED
	return true
