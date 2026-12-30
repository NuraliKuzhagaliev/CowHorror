class_name SpeechGesture
extends RefCounted
## What a body does while its line is typed: a nod, an open hand, a shrug, a pointing finger, and the small turns of a
## head that talks. The words choose it (a question opens the hands, a shout points), so every peer sees the same one
## without being told. The head always moves; the arms only when they have nothing else to do, and they go down at once
## when they get something.

enum Kind { NOD, OPEN_HAND, SHRUG, POINT }

## Seconds for a hand to come up and to go down again, and the longest it stays up.
const UP: float = 0.32
const DOWN: float = 0.45
const LONGEST: float = 2.1
## A line shorter than this is only a nod (seconds of typing and reading).
const TOO_SHORT: float = 1.5
## The arms leave it to the hands' work in so long.
const GIVE_WAY: float = 0.2
## The head: down with a word, a little aside (radians).
const NODS: float = 0.13
const TURNS: float = 0.1
const SHAKES_HEAD: float = 0.16
## Where a hand goes, from its shoulder, in arm lengths (away from the body, up, back) and its beat with the words (metres).
const OPEN_AT: Vector3 = Vector3(0.28, -0.42, -0.62)
const SHRUG_AT: Vector3 = Vector3(0.4, -0.6, -0.36)
const POINT_AT: Vector3 = Vector3(0.02, -0.16, -0.9)
const BEAT: float = 0.022
const BEATS: float = 1.7

var kind: Kind = Kind.NOD
var seconds: float = 0.0
var time: float = 0.0
## Which hand it is, if it is free (RigMeasure): people do not always take the same one.
var side: int = RigMeasure.RIGHT

var _arms: float = 1.0
var _ends_at: float = INF


## What goes with this line: by its key, and by how it ends (the same mark in every language).
static func for_line(text_key: String, long: float) -> SpeechGesture:
	var made: SpeechGesture = SpeechGesture.new()
	made.seconds = long
	var draw: int = absi(text_key.hash())
	made.side = RigMeasure.LEFT if draw % 3 == 0 else RigMeasure.RIGHT
	var words: String = TranslationServer.translate(text_key)
	var mood: SpeechVoice.Mood = SpeechVoice.mood_of(text_key)
	if long < TOO_SHORT or mood == SpeechVoice.Mood.WHISPER or mood == SpeechVoice.Mood.FADE_OUT:
		return made
	if words.ends_with("?"):
		made.kind = Kind.SHRUG if draw % 2 == 0 else Kind.OPEN_HAND
	elif words.contains("!"):
		made.kind = Kind.POINT if draw % 2 == 0 else Kind.OPEN_HAND
	else:
		made.kind = [Kind.NOD, Kind.OPEN_HAND, Kind.NOD, Kind.SHRUG, Kind.OPEN_HAND][draw % 5]
	return made


func advance(delta: float, may_use_arms: bool) -> void:
	time += delta
	_arms = move_toward(_arms, 1.0 if may_use_arms else 0.0, delta / GIVE_WAY)


## The line was cut off, or somebody else speaks now.
func end() -> void:
	_ends_at = minf(_ends_at, time)


func is_over() -> bool:
	return time > minf(seconds, _ends_at) + DOWN


## How far a hand is up now.
func share() -> float:
	var until: float = minf(minf(seconds * 0.8, LONGEST), _ends_at)
	return smoothstep(0.0, UP, time) * (1.0 - smoothstep(until, until + DOWN, time))


## What the head does on top of its look: the turn and the pitch (radians, up above 0).
func head() -> Vector2:
	var talks: float = smoothstep(0.0, 0.15, time) * (1.0 - smoothstep(minf(seconds * 0.85, _ends_at), minf(seconds * 0.85, _ends_at) + 0.3, time))
	var turn: float = sin(time * 2.3) * sin(time * 0.9 + 1.0) * TURNS
	var nod: float = -maxf(sin(time * 5.2), 0.0) * maxf(sin(time * 1.3 + 0.6), 0.0) * NODS
	match kind:
		Kind.NOD:
			nod *= 1.4
		Kind.SHRUG:
			turn += sin(time * 6.5) * SHAKES_HEAD * share()
	return Vector2(turn, nod) * talks


## Puts the free hands where the words want them. `is_free` by side.
func pose_arms(rig: RigMeasure, out: PoseTargets, is_free: Array[bool]) -> void:
	var amount: float = share() * _arms
	if kind == Kind.NOD or amount <= 0.0:
		return
	if kind == Kind.SHRUG and is_free[0] and is_free[1]:
		for hand: int in 2:
			_put(rig, out, hand, SHRUG_AT, amount)
		return
	var hand: int = side if is_free[side] else 1 - side
	if is_free[hand]:
		_put(rig, out, hand, POINT_AT if kind == Kind.POINT else OPEN_AT, amount)


func _put(rig: RigMeasure, out: PoseTargets, hand: int, at: Vector3, amount: float) -> void:
	var away: float = 1.0 if hand == RigMeasure.RIGHT else -1.0
	var beat: float = sin(time * TAU * BEATS) * BEAT * (0.4 if kind == Kind.POINT else 1.0)
	out.arm_weight[hand] = amount
	out.arm_target[hand] = rig.shoulder_rest[hand] + Vector3(at.x * away, at.y, at.z) * rig.arm_length(hand) + Vector3(0.0, beat, 0.0)
	out.arm_pole[hand] = Vector3(away * 0.7, -1.0, 0.5)
	out.arm_in_spine[hand] = true
	var fingers: Vector3 = Vector3(away * (0.5 if kind == Kind.SHRUG else 0.15), 0.1, -1.0)
	var palm: Vector3 = Vector3(-away * 0.35, 1.0, -0.1)
	if kind == Kind.POINT:
		fingers = Vector3(0.0, 0.05, -1.0)
		palm = Vector3(-away, -0.35, 0.0)
	PosePlanner.turn_palm(out, hand, palm, fingers, HandRig.pointing() if kind == Kind.POINT else HandRig.relaxed())
