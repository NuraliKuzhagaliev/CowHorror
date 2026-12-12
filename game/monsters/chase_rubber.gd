class_name ChaseRubber
extends RefCounted
## Rubber-banding for the scripted bike chase (Stage 12): the pursuer keeps a target gap
## behind the player. Far behind it speeds up, too close it eases off, so the chase is
## always tense and never hopeless. All the numbers are data, tuned in playtests.

var desired_gap: float = 12.0
## Metres per second added or removed per metre of gap error.
var gain: float = 0.5
var max_boost: float = 3.0
var max_ease: float = 4.0
## The pursuer never stops to wait, and never outruns this.
var min_speed: float = 2.0
var top_speed: float = 18.0


## Pursuer speed for the player's speed and the current gap behind them.
func speed_for(player_speed: float, gap: float) -> float:
	var change: float = clampf((gap - desired_gap) * gain, -max_ease, max_boost)
	return clampf(player_speed + change, min_speed, top_speed)
