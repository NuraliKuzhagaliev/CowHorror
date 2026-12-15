class_name ZorkaCombat
extends RefCounted
## The combat form of Zorka: when to change, and how the change looks at each moment. Pure data and functions, so
## every peer computes the same picture from the same progress (0 = the plain cow, 1 = the full combat form).
## `ZorkaForm` applies it to the model, `ZorkaTentacles` draws the red tentacles, `Zorka` decides (host only).

## She changes when the one she hunts is this close (metres, flat).
const TRANSFORM_RANGE: float = 10.0
## She changes back when nobody alive is closer than this and she is no longer hunting.
const REVERT_RANGE: float = 40.0
## Seconds of the change into the combat form and back.
const TRANSFORM_SECONDS: float = 1.3
const REVERT_SECONDS: float = 1.0

## How high the tentacles lift the body (m) and how much it swells (share of its size) in the full form.
const LIFT: float = 0.55
const SWELL: float = 0.1
## The extra throbs of the swelling while it happens.
const THROB: float = 0.16
const THROBS: float = 4.0
## Radians of the shudder at its strongest (early in the change).
const SHUDDER: float = 0.07
## How far the jaw drops (radians) and how much the legs fold up (radians at the hip and at the knee).
const JAW_OPEN: float = 0.55
const HIP_FOLD: float = 1.25
const KNEE_FOLD: float = 1.6

## The eyes and the mouth: colour and the light at full glow.
const GLOW_COLOR: Color = Color(1.0, 0.08, 0.04)
const GLOW_LIGHT_ENERGY: float = 2.2
const GLOW_LIGHT_RANGE: float = 3.5

## The moment (progress) the tentacles tear through the hide: the spray of blood.
const BURST_AT: float = 0.22


## Only the cow bodies (S0 to S2) take the combat form: the spider and the biped are already monsters.
static func allowed_for_stage(stage: int) -> bool:
	return ZorkaClips.kind_of(stage) == ZorkaClips.Kind.QUADRUPED


## Host rule: change into the combat form now?
static func should_transform(hunting: bool, prey_gap: float) -> bool:
	return hunting and prey_gap <= TRANSFORM_RANGE


## Host rule: change back now? Never while she hunts; only when everybody alive is far away.
static func should_revert(hunting: bool, nearest_gap: float) -> bool:
	return not hunting and nearest_gap > REVERT_RANGE


## Smooth 0 to 1 between two progress values.
static func ramp(progress: float, from: float, to: float) -> float:
	return smoothstep(from, to, progress)


## Body scale: it throbs while it changes and stays a little swollen.
static func swell(progress: float) -> float:
	var settled: float = SWELL * ramp(progress, 0.0, 0.55)
	var throb: float = THROB * maxf(sin(progress * PI * THROBS), 0.0) * (1.0 - ramp(progress, 0.5, 0.95))
	return 1.0 + settled + throb


## Body lift: the tentacles push her up in the second half, with a small overshoot.
static func lift(progress: float) -> float:
	var up: float = ramp(progress, 0.4, 0.92)
	var overshoot: float = 0.18 * sin(ramp(progress, 0.75, 1.0) * PI)
	return LIFT * (up + overshoot)


## A shiver of the whole body: strongest early, gone in the full form. `clock` makes it run in time.
static func shudder(progress: float, clock: float) -> Vector3:
	var strength: float = SHUDDER * ramp(progress, 0.0, 0.12) * (1.0 - ramp(progress, 0.55, 0.9))
	return Vector3(sin(clock * 53.0), sin(clock * 41.0 + 1.3), sin(clock * 67.0 + 2.1)) * strength


static func eye_glow(progress: float) -> float:
	return ramp(progress, 0.0, 0.35)


static func jaw(progress: float) -> float:
	return JAW_OPEN * ramp(progress, 0.08, 0.45)


static func leg_fold(progress: float) -> float:
	return ramp(progress, 0.3, 0.8)


## How far tentacle `index` of `count` has come out (0 to 1, with a whip-like overshoot): they burst in a quick ripple.
static func extend(progress: float, index: int, count: int) -> float:
	var start: float = BURST_AT - 0.04 + 0.22 * float(index) / maxf(float(count - 1), 1.0)
	var t: float = clampf((progress - start) / 0.4, 0.0, 1.0)
	return _back_out(t)


## How much a walking tentacle has its tip on the ground (0 = flailing in the air).
static func plant(progress: float) -> float:
	return ramp(progress, 0.72, 0.98)


static func _back_out(t: float) -> float:
	if t <= 0.0:
		return 0.0
	const S: float = 1.9
	var u: float = t - 1.0
	return 1.0 + (S + 1.0) * u * u * u + S * u * u
