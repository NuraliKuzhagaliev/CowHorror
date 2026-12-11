class_name BarkLimiter
extends RefCounted
## Barks never overlap: one every 8 s per character and one every 3 s across the team
## (docs/SCRIPT.md section 2).

const PER_CHARACTER_SECONDS: float = 8.0
const TEAM_SECONDS: float = 3.0

var _last_team: float = -1000.0
var _last_by_character: Dictionary[int, float] = {}


## True, and remembers it, if this character may speak now.
func try(character: int, now: float) -> bool:
	if now - _last_team < TEAM_SECONDS:
		return false
	if now - _last_by_character.get(character, -1000.0) < PER_CHARACTER_SECONDS:
		return false
	_last_team = now
	_last_by_character[character] = now
	return true
