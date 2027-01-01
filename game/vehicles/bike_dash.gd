class_name BikeDash
extends RefCounted
## Standing up on the pedals: Shift in the saddle, for as long as the legs last (`Stamina.tick_legs`: over twenty seconds,
## and two until one can again; it costs no breath). `Vehicle.is_easy` says on which bikes and until when.

## The speed on level ground (m/s), and how quickly it is there (m/s²): felt at once.
const SPEED: float = 8.0
const ACCELERATION: float = 7.0
const KEY: StringName = &"sprint"


## The driver's peer: the key is down, they pedal forward and have the legs for it.
static func is_wanted(rider: Player, throttle: float) -> bool:
	return throttle > 0.0 and Input.is_action_pressed(KEY) and not (rider.get_node(^"%Stamina") as Stamina).are_legs_spent


static func top(usual: float) -> float:
	return maxf(usual, SPEED)
