class_name Achievements
extends RefCounted
## Steam achievements. The ids must match the ones created in the Steamworks partner site
## (Stats and Achievements); until then, and whenever Steam is not running, nothing happens.

const ESCAPED_BARN: String = "ACH_ESCAPED_BARN"
const FIRST_ESCAPE: String = "ACH_FIRST_ESCAPE"
const ENDING_SIGNAL: String = "ACH_ENDING_SIGNAL"
const ENDING_STATIC: String = "ACH_ENDING_STATIC"


## Unlocks one for the local player. Returns whether Steam took it.
static func unlock(steam: Node, achievement: String) -> bool:
	if steam == null or not bool(steam.get("is_available")):
		return false
	return bool(steam.call(&"unlock_achievement", achievement))


## What reaching an ending of the first act earns (the ids must be created in Steamworks first).
static func for_ending(ending: StringName) -> Array[String]:
	match ending:
		Chapters.ENDING_SIGNAL:
			return [ENDING_SIGNAL]
		Chapters.ENDING_STATIC:
			return [ENDING_STATIC]
	return []


## What an escape from a level earns.
static func for_escape(level: String, first_ever: bool) -> Array[String]:
	var earned: Array[String] = []
	if first_ever:
		earned.append(FIRST_ESCAPE)
	if level == "barn_east":
		earned.append(ESCAPED_BARN)
	return earned
