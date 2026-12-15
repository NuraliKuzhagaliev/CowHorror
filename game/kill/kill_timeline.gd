class_name KillTimeline
extends RefCounted
## The kill scene's clock (docs/KILL_SCENE.md): the stages in their fixed order and when each begins, plus the named
## moments inside them (the rip, the stab, the bite). Pure data, so every peer that gets the same event plays the same
## seconds and nothing about the timing is sent after the start.
##
##   CATCH    she has the victim: the claws close on the chest and drag the body in front of her (longer when she is not
##            yet in her tentacle form: the decay finishes in the victim's face)
##   TURN     only when the victim stood sideways or with the back to her: the body is wrenched round to face her
##   ARM_RIP  a claw takes an arm and tears it off; the arm flies
##   GUT_STAB both claws go into the belly and lift the body
##   HEAD_EAT she pulls the body up to her mouth and bites the head off
##   DONE     the body drops, lies still; then the victim is dead (spectator) and she lets go

enum Stage { CATCH, TURN, ARM_RIP, GUT_STAB, HEAD_EAT, DONE }

## Seconds of each stage (CATCH and TURN are set per kill; these are the rest).
const CATCH_MIN: float = 0.9
const CATCH_MAX: float = 3.5
const TURN_SECONDS: float = 0.6
const ARM_RIP_SECONDS: float = 1.7
const GUT_STAB_SECONDS: float = 1.5
const HEAD_EAT_SECONDS: float = 2.1
const DONE_SECONDS: float = 1.8
## Moments, seconds into their stage.
const RIP_AT: float = 0.95
const STAB_AT: float = 0.4
const BITE_AT: float = 1.05
const DROP_AT: float = 0.0
const LAND_AT: float = 0.45
## Facing her within this angle (radians, flat) needs no turn.
const FACING_LIMIT: float = deg_to_rad(35.0)

## Moment names, in the order they happen.
const MOMENT_GRAB: StringName = &"grab"
const MOMENT_WRENCH: StringName = &"wrench"
const MOMENT_RIP: StringName = &"rip"
const MOMENT_STAB: StringName = &"stab"
const MOMENT_BITE: StringName = &"bite"
const MOMENT_DROP: StringName = &"drop"
const MOMENT_LAND: StringName = &"land"

var catch_seconds: float = CATCH_MIN
var turn_seconds: float = 0.0
## Start time of each stage, by `Stage` value; the last entry is the end of DONE.
var starts: PackedFloat32Array = PackedFloat32Array()


static func make(catch_for: float, with_turn: bool) -> KillTimeline:
	var timeline: KillTimeline = KillTimeline.new()
	timeline.catch_seconds = clampf(catch_for, CATCH_MIN, CATCH_MAX) if is_finite(catch_for) else CATCH_MIN
	timeline.turn_seconds = TURN_SECONDS if with_turn else 0.0
	var lengths: Array[float] = [timeline.catch_seconds, timeline.turn_seconds, ARM_RIP_SECONDS, GUT_STAB_SECONDS, HEAD_EAT_SECONDS, DONE_SECONDS]
	var at: float = 0.0
	for length: float in lengths:
		timeline.starts.append(at)
		at += length
	timeline.starts.append(at)
	return timeline


## Whether a victim looking along `victim_yaw` (Godot yaw: forward is -Z turned by it) must be turned to face a cow that
## lies along the flat direction `to_cow`.
static func needs_turn(victim_yaw: float, to_cow: Vector3) -> bool:
	var flat: Vector3 = Vector3(to_cow.x, 0.0, to_cow.z)
	if flat.length() < 0.01:
		return false
	var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, victim_yaw)
	return forward.angle_to(flat.normalized()) > FACING_LIMIT


## How long CATCH lasts for a cow at `decay_time` of her decay timeline: until her legs are out, within limits.
static func catch_for_decay(decay_time: float, total: float) -> float:
	return clampf(total - decay_time, CATCH_MIN, CATCH_MAX)


func total() -> float:
	return starts[starts.size() - 1]


func start_of(stage: Stage) -> float:
	return starts[int(stage)]


func length_of(stage: Stage) -> float:
	return starts[int(stage) + 1] - starts[int(stage)]


## The stage at `time` seconds (DONE after the end). A stage of zero length (no TURN) is never returned.
func stage_at(time: float) -> Stage:
	for index: int in range(Stage.DONE, -1, -1):
		if time >= starts[index] and length_of(index as Stage) > 0.0:
			return index as Stage
	return Stage.CATCH


## Seconds since `stage` began (negative before it).
func into(stage: Stage, time: float) -> float:
	return time - starts[int(stage)]


## 0 at the start of `stage`, 1 at its end, clamped.
func progress(stage: Stage, time: float) -> float:
	var length: float = length_of(stage)
	if length <= 0.0:
		return 1.0 if time >= starts[int(stage)] else 0.0
	return clampf(into(stage, time) / length, 0.0, 1.0)


## Every moment as [time, name], in time order (the wrench only with a turn).
func moments() -> Array[Array]:
	var list: Array[Array] = [[start_of(Stage.CATCH), MOMENT_GRAB]]
	if turn_seconds > 0.0:
		list.append([start_of(Stage.TURN), MOMENT_WRENCH])
	list.append([start_of(Stage.ARM_RIP) + RIP_AT, MOMENT_RIP])
	list.append([start_of(Stage.GUT_STAB) + STAB_AT, MOMENT_STAB])
	list.append([start_of(Stage.HEAD_EAT) + BITE_AT, MOMENT_BITE])
	list.append([start_of(Stage.DONE) + DROP_AT, MOMENT_DROP])
	list.append([start_of(Stage.DONE) + LAND_AT, MOMENT_LAND])
	return list


## True once the scene has gone past the point of no return (the arm is off): an interruption then kills.
func is_committed(time: float) -> bool:
	return time >= start_of(Stage.ARM_RIP) + RIP_AT
