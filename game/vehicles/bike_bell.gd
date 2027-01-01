class_name BikeBell
extends RefCounted
## The bell on the handlebar. It says how its rider is: rung calmly, hurriedly by somebody out of breath, or barely
## touched by somebody who was on the ground a moment ago. Whoever rings, the host tells everybody of the group HEARERS
## (`heard_bell(bike, peer, voice)`), so that a story can answer (ArmanBell).

enum Voice { CALM, HURRIED, WEAK }

const HEARERS: StringName = &"bell_hearers"
## A single blow of the same bell: two of them are Arman's answer.
const ONE_BLOW: String = "bell_one"
const TAKES: Dictionary[Voice, String] = {Voice.CALM: "bike_bell", Voice.HURRIED: "bell_hurried", Voice.WEAK: "bell_weak"}
## How far it is heard by the others, and by whoever hunts by ear (metres).
const REACH: Dictionary[Voice, float] = {Voice.CALM: 60.0, Voice.HURRIED: 60.0, Voice.WEAK: 30.0}
const NOISE: Dictionary[Voice, float] = {Voice.CALM: 25.0, Voice.HURRIED: 25.0, Voice.WEAK: 10.0}
## With less of their breath left than this somebody rings like one who has run (share of the pool).
const OUT_OF_BREATH: float = 0.5
## ... and like one who has stood on the pedals for long (share of the legs).
const TIRED_LEGS: float = 0.35


## Owner: how this player rings now.
static func voice_of(rider: Player) -> Voice:
	if rider.shaken_left > 0.0 or rider.down_left > 0.0:
		return Voice.WEAK
	var stamina: Stamina = rider.get_node(^"%Stamina") as Stamina
	var is_hurried: bool = stamina.is_winded or stamina.value < Stamina.MAXIMUM * OUT_OF_BREATH or stamina.legs < TIRED_LEGS
	return Voice.HURRIED if is_hurried else Voice.CALM


## A voice as it came over the network.
static func voice_from(number: int) -> Voice:
	return number as Voice if number in Voice.values() else Voice.CALM


static func play(anchor: Node3D, voice: Voice) -> void:
	AiSfx.play_at(anchor, TAKES[voice], anchor.global_position + Vector3.UP, 0.0, REACH[voice])


## Host: somebody has rung.
static func tell(bike: Vehicle, peer: int, voice: Voice) -> void:
	bike.get_tree().call_group(HEARERS, &"heard_bell", bike, peer, voice)
