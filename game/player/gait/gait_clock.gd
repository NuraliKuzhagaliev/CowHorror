class_name GaitClock
extends RefCounted
## The one clock of a body on foot: where in its step it is. The legs, the sound of the shoe, the dip of the eyes and the
## nod of the thing in the hand all read it, so a foot is heard, seen and felt in the same moment. It turns with the
## ground the body really covers, on every peer by itself.

## A foot came down: 0 the left one, 1 the right one (RigMeasure). `is_soft`: only set round or closed up while standing.
signal foot_down(side: int, is_soft: bool)
## Both feet came down after a time in the air, at so many metres a second.
signal landed(speed: float)

## Steps a minute by speed: a walk, a run from RUN_FROM on, a crouch. A faster body takes longer steps, not only more.
const WALK_BASE: float = 58.0
const WALK_PER_SPEED: float = 44.4
const RUN_BASE: float = 150.0
const RUN_PER_SPEED: float = 6.01
const CROUCH_BASE: float = 65.0
const CROUCH_PER_SPEED: float = 50.0
const WALK_TO: float = 2.0
const RUN_FROM: float = 2.4
## On all fours a hand or a knee goes this far (metres).
const CRAWL_STEP: float = 0.36
## Down onto the hands, and up again, in so many seconds.
const CRAWL_SECONDS: float = 0.25
## Thrown on the ground in so long; from the chest onto the knees in so long.
const FALL_SECONDS: float = 0.18
const PUSH_UP_SECONDS: float = 0.3
## Then a moment on the knees before the feet are under the body: this long after it stopped lying.
const KNEES_SECONDS: float = 0.5
## Something heavy in the arms, or real fear: shorter, quicker steps.
const HEAVY_PACE: float = 1.06
const FEAR_PACE: float = 1.08
## On stairs and steep ground the steps are shorter and quicker: so much longer a pace at STEEP, and the ground is felt so fast.
const STAIR_PACE: float = 1.35
const STEEP: float = 0.6
const SLOPE_FOLLOW: float = 5.0
const FEARFUL: int = 2
## Slower than STOPS it stands, faster than STARTS it goes (m/s): two numbers, so that a halting body does not flicker.
const STARTS: float = 0.4
const STOPS: float = 0.22
## How quickly the speed that the steps go by follows the real one (a share a second).
const FOLLOW: float = 16.0
## After standing so long the next walk begins with a leg just passing: the first shoe is heard after a quarter of the way.
const FORGET_AFTER: float = 0.3
const READY: float = 0.25
## A knee that gives bends like a landing at this speed (m/s).
const STUMBLE: float = 3.2

## 0 to 1: the left foot comes down at 0, the right one at 0.5.
var phase: float = READY
## Metres a second over the ground, a little smoothed, and which way (world, unit; the last one while it stands).
var speed: float = 0.0
var heading: Vector3 = Vector3.FORWARD
var is_going: bool = false
var crouched: bool = false
var heavy: bool = false
## 0 none to 3 close to breaking.
var fear: int = 0
## 0 on the feet, 1 on all fours; whether the roof over the body wants it there.
var crawl: float = 0.0
var crawls: bool = false
## 0 to 1: how low the back is kept on all fours, under a table that has no room for more (TableCrawl.lowness).
var ducks: float = 0.0
## 0 to 1: knocked down, on the chest; whether it still lies there or is pushing itself up already.
var flat: float = 0.0
var lies: bool = false
## A scene has this body on its hands and knees, roof or not, for so long still (seconds): at the edge of a bridge.
var kneels_for: float = 0.0
## How the ground goes along the way, metres up for each metre on (below 0 down): stairs are about 0.6.
var slope: float = 0.0
## The steps a minute of this person against everybody's.
var cadence: float = 1.0
## Seconds off the ground (0 on it), and seconds since the last landing and how hard it was (m/s).
var air_for: float = 0.0
var landed_for: float = 1000.0
var landed_at: float = 0.0

## The phase of the tick before: what is drawn lies between the two.
var _before: float = READY
var _stood_for: float = 0.0
var _knees_left: float = 0.0


## Steps a minute at a speed (m/s).
static func steps_a_minute(at_speed: float, is_crouched: bool = false) -> float:
	if is_crouched:
		return CROUCH_BASE + CROUCH_PER_SPEED * at_speed
	var walk: float = WALK_BASE + WALK_PER_SPEED * minf(at_speed, WALK_TO)
	var run: float = RUN_BASE + RUN_PER_SPEED * maxf(at_speed, RUN_FROM)
	return lerpf(walk, run, clampf((at_speed - WALK_TO) / (RUN_FROM - WALK_TO), 0.0, 1.0))


## The way of one full cycle, two steps (metres).
func stride() -> float:
	var pace: float = steps_a_minute(speed, crouched) * cadence
	if heavy:
		pace *= HEAVY_PACE
	if fear >= FEARFUL:
		pace *= FEAR_PACE
	pace *= lerpf(1.0, STAIR_PACE, steepness())
	var on_feet: float = 120.0 * maxf(speed, STOPS) / pace
	return lerpf(on_feet, CRAWL_STEP * 2.0, crawl)


## 0 on the level to 1 on stairs, up or down. A kerb or a gentle hill is nothing.
func steepness() -> float:
	return smoothstep(0.2, STEEP, absf(slope))


## One physics tick on the ground: the body has gone `moved` (metres; its height only says how the ground goes).
func advance(moved: Vector3, delta: float) -> void:
	_before = phase
	landed_for += delta
	if delta <= 0.0:
		return
	var flat: Vector3 = Vector3(moved.x, 0.0, moved.z)
	var way: float = flat.length()
	speed = lerpf(speed, way / delta, 1.0 - exp(-FOLLOW * delta))
	if is_going:
		is_going = speed > STOPS
	else:
		is_going = way / delta > STARTS
	if not is_going:
		slope = 0.0
		_stood_for += delta
		if _stood_for > FORGET_AFTER:
			phase = READY if phase < 0.5 else READY + 0.5
			_before = phase
		return
	_stood_for = 0.0
	if way > 0.0001:
		heading = flat / way
		slope = lerpf(slope, clampf(moved.y / way, -1.0, 1.0), 1.0 - exp(-SLOPE_FOLLOW * delta))
	phase = fposmod(phase + way / stride(), 1.0)
	if phase < _before:
		foot_down.emit(0, false)
	elif _before < 0.5 and phase >= 0.5:
		foot_down.emit(1, false)


## One tick off the ground: the legs do not go on in the air.
func fly(delta: float) -> void:
	_before = phase
	landed_for += delta
	air_for += delta


## Down again, at so many metres a second. The next step is the one after this landing.
func land(at_speed: float) -> void:
	air_for = 0.0
	landed_for = 0.0
	landed_at = absf(at_speed)
	phase = 0.04
	_before = phase
	landed.emit(landed_at)


## Out of breath: a knee gives, the body sags and goes on.
func stumble() -> void:
	landed_for = 0.0
	landed_at = STUMBLE


## A small hop that was none: a kerb, a stair.
func touch_down() -> void:
	air_for = 0.0


## Nothing of this body is on the ground by itself: carried, in a saddle, put somewhere.
func rest() -> void:
	speed = 0.0
	slope = 0.0
	is_going = false
	air_for = 0.0
	crawls = false
	ducks = 0.0
	crawl = 0.0
	lies = false
	flat = 0.0
	_knees_left = 0.0
	_before = phase


## One tick of going down on all fours or coming up again. Whoever was thrown down comes up over the hands and knees.
func bend_down(delta: float) -> void:
	flat = move_toward(flat, 1.0 if lies else (ducks if crawls and crouched else 0.0), delta / (FALL_SECONDS if lies else PUSH_UP_SECONDS))
	_knees_left = KNEES_SECONDS if lies else maxf(_knees_left - delta, 0.0)
	kneels_for = maxf(kneels_for - delta, 0.0)
	var is_low: bool = (crawls and crouched) or flat > 0.0 or _knees_left > 0.0 or kneels_for > 0.0
	crawl = move_toward(crawl, 1.0 if is_low else 0.0, delta / (FALL_SECONDS if lies else CRAWL_SECONDS))


## A foot was set round or closed up while the body stands.
func scuff(side: int) -> void:
	foot_down.emit(side, true)


## Where in its step the body is drawn now: between the last two ticks, like the body itself.
func shown_phase() -> float:
	if Engine.is_in_physics_frame() or not is_going:
		return phase
	return fposmod(_before + fposmod(phase - _before, 1.0) * Engine.get_physics_interpolation_fraction(), 1.0)


## How far the last foot down is behind, 0 at the moment it lands to 1 at the next one.
func since_step() -> float:
	return fposmod(shown_phase() * 2.0, 1.0)
