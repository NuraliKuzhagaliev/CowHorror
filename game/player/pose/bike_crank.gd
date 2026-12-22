class_name BikeCrank
extends RefCounted
## The crank under the rider's feet (the bike's own follows it, `HeroBike.turn_crank`): two pedals travel on a
## circle and their phase follows the wheel speed, up to a sensible cadence. When the bike coasts
## (braking, slowing down, standing) the crank stops with the pedals level, as a rider holds them.

## Pedal circle radius in metres, as the bike's model has it.
const RADIUS: float = 0.165
## How far the middle of each pedal is from the bike's centre line.
const PEDAL_SPREAD: float = 0.14
## One crank turn per this many metres of travel (a 2.1 m wheel and a 1.9:1 gear).
const METRES_PER_TURN: float = 4.0
const MAX_TURNS_PER_SECOND: float = 1.5
## Below this speed, or when decelerating harder than the drag of a free-rolling bike, nobody pedals.
const MIN_PEDALLING_SPEED: float = 0.5
const COAST_DECELERATION: float = 2.0
const SETTLE_RATE: float = 3.0

## Crank angle: 0 puts the right pedal at the top, a quarter turn puts it in front.
var phase: float = 0.0
var coasting: bool = true


## Turns per second the legs make at this speed (never backwards, never faster than a person can).
static func cadence(speed: float) -> float:
	return clampf(speed / METRES_PER_TURN, 0.0, MAX_TURNS_PER_SECOND)


## Where a pedal is, in the bike's own space relative to the crank axle. Side 1 is the right pedal.
static func pedal_offset(crank_phase: float, side: int) -> Vector3:
	var angle: float = crank_phase + (0.0 if side == RigMeasure.RIGHT else PI)
	var x: float = PEDAL_SPREAD if side == RigMeasure.RIGHT else -PEDAL_SPREAD
	return Vector3(x, RADIUS * cos(angle), -RADIUS * sin(angle))


## The pedals stay level: the nearest phase at which one pedal is forward and the other back.
static func level_phase(from: float) -> float:
	var quarter: float = PI * 0.5
	return roundf((from - quarter) / PI) * PI + quarter


## Advance by one frame. `acceleration` is the measured change of speed (metres per second squared).
func step(speed: float, acceleration: float, delta: float) -> void:
	coasting = speed < MIN_PEDALLING_SPEED or acceleration < -COAST_DECELERATION
	if coasting:
		phase = wrapf(move_toward(phase, level_phase(phase), SETTLE_RATE * delta), -PI, 3.0 * PI)
	else:
		phase = wrapf(phase + TAU * cadence(speed) * delta, 0.0, TAU)
