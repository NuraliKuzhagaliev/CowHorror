class_name DreamRules
extends RefCounted
## The numbers and decisions of the captured players' dreams (docs/story/SCRIPT_2026-12-22.md, "Dreams"), without a scene.
## The host decides who sleeps, in which world, how hard they are being woken and when they wake; the world itself is
## made on the sleeper's own machine from a seed.

## The four worlds. A sleeper never meets another one: two who sleep at once are always in different worlds.
const THEMES: Array[StringName] = [&"bridge", &"house", &"field", &"tree"]

## With nobody free a dream rises by itself to its worst in this long, and ends for certain a little later (seconds).
const RISE_SECONDS: float = 150.0
const END_AFTER_TOP: float = 25.0
## From this pressure on the dream can kill.
const LETHAL_FROM: float = 0.5
## The host believes a death this long after the pressure was last deadly (the sleeper hears of it a moment later).
const BELIEVE_SECONDS: float = 3.0
## Shaken without a pause a sleeper wakes in this long, whatever they do in the dream; at full pressure by voices alone too.
const SHAKE_SECONDS: float = 12.0
const LOUD_SECONDS: float = 12.0
const LOUD_FROM: float = 0.9
## How much of the pressure shaking gives at its end.
const SHAKE_SHARE: float = 0.9
## Loudness of a microphone (0..1) that does nothing, and that of a shout which does all it can.
const QUIET_VOICE: float = 0.02
const LOUD_VOICE: float = 0.3
## A voice wakes fully from this near, not at all from this far (metres).
const VOICE_NEAR: float = 3.0
const VOICE_FAR: float = 9.0
## The pressure of a voice rises and ebbs so fast (per second), so that words with pauses add up.
const VOICE_RISE: float = 0.9
const VOICE_EBB: float = 0.12

## The sky: so long after one knows it is a dream it begins to break, and so long until the sky of the nightmare is there.
const SKY_DELAY: float = 10.0
const SKY_SECONDS: float = 22.0
## The red noise over it comes with what happens (DreamScares): how strong (0..1), how long it stays, how long it ebbs (s).
const SHOCKS: Dictionary[StringName, Vector3] = {
	&"jump": Vector3(1.0, 0.9, 5.0), &"flash": Vector3(0.9, 0.12, 0.5), &"dark": Vector3(0.62, 1.2, 4.0),
	&"runner": Vector3(0.55, 2.0, 6.0), &"behind": Vector3(0.42, 0.8, 3.0), &"friend": Vector3(0.4, 1.0, 4.0),
	&"scream": Vector3(0.34, 0.5, 2.5), &"slam": Vector3(0.3, 0.2, 1.5), &"breath": Vector3(0.26, 0.8, 2.5),
	&"lean": Vector3(0.24, 0.8, 1.6), &"peek": Vector3(0.22, 0.3, 1.5), &"whisper": Vector3(0.14, 0.4, 2.0),
}
## Shaken this hard the noise covers the whole sky.
const NOISE_FULL_AT: float = 0.55
## A long dream has a little noise of its own: this much after so many seconds.
const NOISE_DRIFT: float = 0.22
const NOISE_DRIFT_SECONDS: float = 240.0
## How fast the noise comes and goes (per second).
const NOISE_RISE: float = 5.0
const NOISE_EBB: float = 0.45
## The way out (DreamGoal): so many marks, each so far from the last (metres as the crow flies), 1 to 2.5 minutes in all with the
## walk behind the friends.
const GOAL_MARKS: int = 6
const GOAL_STEP: float = 30.0
## The first one calls so long after falling asleep, ahead, beyond where the friends vanish; the rules of the worlds count
## from when one knows it is a dream.
const GOAL_AFTER: float = 1.5
## Who breaks the rule of a world is thrown back at most so often; after that the way out is certain.
const MAX_SLIPS: int = 3
## Seconds without coming nearer until a line helps, and until it helps again.
const HINT_AFTER: float = 20.0
const HINT_AGAIN: float = 35.0
## The host believes nobody who says they found the way out sooner than this after falling asleep.
const SOONEST_WAY_OUT: float = 25.0
## How much of the full pressure the scares feel by the last mark: they come more often on the way.
const GOAL_TENSION: float = 0.6

## The friends ahead: at most so many (the fourth route is the last).
const MAX_FRIENDS: int = 4


## Which world a new sleeper gets: one nobody sleeps in now and, if there is a choice, not the one they had last.
static func pick_theme(taken: Array[int], last: int, roll: float) -> int:
	var free: Array[int] = []
	for index: int in THEMES.size():
		if not taken.has(index):
			free.append(index)
	if free.is_empty():
		return clampi(int(roll * THEMES.size()), 0, THEMES.size() - 1)
	if free.size() > 1:
		free.erase(last)
	return free[clampi(int(roll * free.size()), 0, free.size() - 1)]


## The noise a dream wants now, from its pressure, the last shock and how long it has been known for a dream.
static func noise(at: float, shock: float, known_for: float) -> float:
	return maxf(maxf(smoothstep(0.03, NOISE_FULL_AT, at), shock), NOISE_DRIFT * clampf(known_for / NOISE_DRIFT_SECONDS, 0.0, 1.0))


## The pressure a voice of this loudness gives to a sleeper this far away.
static func voice_pressure(loudness: float, distance: float) -> float:
	var loud: float = clampf(inverse_lerp(QUIET_VOICE, LOUD_VOICE, loudness), 0.0, 1.0)
	return loud * clampf(inverse_lerp(VOICE_FAR, VOICE_NEAR, distance), 0.0, 1.0)


## The voices' share of the pressure one tick later.
static func follow_voice(now: float, heard: float, delta: float) -> float:
	return move_toward(now, heard, (VOICE_RISE if heard > now else VOICE_EBB) * delta)


## How far a dream has risen by itself after so long with nobody free.
static func rise(alone_for: float) -> float:
	return clampf(alone_for / RISE_SECONDS, 0.0, 1.0)


## All that wakes a sleeper together (each 0..1).
static func pressure(risen: float, voice: float, shaken: float) -> float:
	return clampf(maxf(risen, voice) + shaken * SHAKE_SHARE, 0.0, 1.0)


static func is_lethal(at: float) -> bool:
	return at >= LETHAL_FROM


## Whether the dream ends now without the sleeper dying in it.
static func must_end(alone_for: float, loud_for: float) -> bool:
	return alone_for >= RISE_SECONDS + END_AFTER_TOP or loud_for >= LOUD_SECONDS


## Host: a sleeper says they died in the dream. Only a dream that could kill a moment ago is believed.
static func believes_death(since_lethal: float) -> bool:
	return since_lethal <= BELIEVE_SECONDS


## Host: a sleeper says they found the way out of their dream.
static func believes_way_out(asleep_for: float) -> bool:
	return asleep_for >= SOONEST_WAY_OUT


## Seconds between two scares.
static func scare_period(at: float) -> float:
	return lerpf(20.0, 6.0, clampf(at, 0.0, 1.0))


## Who walks ahead: Arman first (-1), then the characters of the others.
static func friends(others: Array[int]) -> Array[int]:
	var walkers: Array[int] = [-1]
	walkers.append_array(others)
	return walkers.slice(0, MAX_FRIENDS)
