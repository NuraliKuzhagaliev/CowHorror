class_name BikeDash
extends RefCounted
## Standing up on the pedals: Shift in the saddle, for as long as the breath lasts (the same as on foot: some seven seconds,
## and three until one can again). `Vehicle.is_easy` says on which bikes and until when.

## The speed on level ground (m/s), and how quickly it is there (m/s²): felt at once.
const SPEED: float = 8.0
const ACCELERATION: float = 7.0
const KEY: StringName = &"sprint"


## The driver's peer: the key is down, they pedal forward and have breath for it.
static func is_wanted(rider: Player, throttle: float) -> bool:
	return throttle > 0.0 and Input.is_action_pressed(KEY) and not (rider.get_node(^"%Stamina") as Stamina).is_exhausted


static func top(usual: float) -> float:
	return maxf(usual, SPEED)
