class_name FarmsteadRules
extends RefCounted
## The pure rules of chapter 2 on the artist's farm (docs/chapters/ch2_farmstead.md). No nodes: tests read these.

const CHAPTER: int = 2
## The numbers are in the saves; an old save knows no nuts (FarmPickup._apply_all).
enum Step { JACK_UP = 0, NUTS = 1, WHEEL_ON = 2, JACK_DOWN = 3, BATTERY = 4, BELT = 5, KEYS = 6, FUEL = 7 }

## The five parts, in any order (the can stands by the truck); a part is in when its last step is done. Only the wheel has steps before that.
const PARTS: Dictionary[StringName, Step] = {
	&"fuel": Step.FUEL, &"battery": Step.BATTERY, &"wheel": Step.JACK_DOWN, &"belt": Step.BELT, &"keys": Step.KEYS,
}
const WHEEL_STEPS: Array[Step] = [Step.JACK_UP, Step.NUTS, Step.WHEEL_ON, Step.JACK_DOWN]
const HOLD_SECONDS: Dictionary[Step, float] = {
	Step.JACK_UP: 4.0, Step.NUTS: 7.4, Step.WHEEL_ON: 4.5, Step.JACK_DOWN: 2.5, Step.BATTERY: 4.0, Step.BELT: 4.0, Step.KEYS: 1.0,
	Step.FUEL: 4.0,
}
## How far a step is heard. The farmer takes no notice of anything under 9 m: only the wheel is loud, and
## most of all its rusted nuts (WheelNuts.beats: each squeal, each crack has its own reach).
const STEP_NOISE: Dictionary[Step, float] = {
	Step.JACK_UP: 8.0, Step.NUTS: 20.0, Step.WHEEL_ON: 12.0, Step.JACK_DOWN: 8.0, Step.BATTERY: 6.0, Step.BELT: 6.0, Step.KEYS: 0.0,
	Step.FUEL: 0.0,
}
## Cranks that only cough: it runs at the third.
const COUGHS: int = 2
const PETROL_LITRES: float = 0.55
## By installed parts: seconds between two looks of the farmer at the truck, and between two of his whistles.
const LOOK_EVERY: Array[float] = [100.0, 75.0, 55.0, 40.0, 30.0]
const WHISTLE_EVERY: Array[float] = [24.0, 30.0, 38.0, 48.0, 62.0]

## The yard with the strip of corn round it, and the strip she takes people from (the map's zones: x, z).
const SAFE: Rect2 = Rect2(-12.0, -122.0, 164.0, 137.0)
const WARNING: Rect2 = Rect2(-24.0, -134.0, 188.0, 158.0)
## The field the team rides in through (`FarmHunters.corn_for`): nobody is hers there until they are at the farm.
const ARRIVAL: Array[Rect2] = [Rect2(40.0, 10.0, 72.0, 91.0), Rect2(-40.0, 101.0, 175.0, 339.0)]
enum Corn { SAFE, WARNING, DEADLY }


static func is_on_the_way_in(at: Vector2) -> bool:
	return ARRIVAL.any(func(part: Rect2) -> bool: return part.has_point(at))


static func corn_at(point: Vector3) -> Corn:
	var flat: Vector2 = Vector2(point.x, point.z)
	if SAFE.has_point(flat):
		return Corn.SAFE
	return Corn.WARNING if WARNING.has_point(flat) else Corn.DEADLY


static func parts_in(done: Dictionary) -> Array[StringName]:
	var found: Array[StringName] = []
	for part: StringName in PARTS:
		if done.has(int(PARTS[part])):
			found.append(part)
	return found


static func is_complete(done: Dictionary) -> bool:
	return parts_in(done).size() == PARTS.size()


## Why a step may not be done now, as a message key; "" when it may.
static func refusal(step: Step, done: Dictionary) -> String:
	if done.has(int(step)):
		return "N2_MSG_ALREADY_DONE"
	var place: int = WHEEL_STEPS.find(step)
	for before: int in range(1, place):
		if not done.has(int(WHEEL_STEPS[before - 1])):
			# The first one that is missing is what they are told.
			place = before
			break
	if place > 0 and not done.has(int(WHEEL_STEPS[place - 1])):
		return ["", "F2_MSG_JACK_FIRST", "FEEL_MSG_NUTS_FIRST", "F2_MSG_ON_FIRST"][place]
	return ""


## A value of one of the tables above for this many parts.
static func by_parts(table: Array[float], parts: int) -> float:
	return table[clampi(parts, 0, table.size() - 1)]


## What the team is told when it has been stuck on the truck for a long time (`StepHints`): the step that is next, as a
## hint key. With everything in, how to start it. `carried`: the parts somebody has with them, nobody is sent to look for
## those; "" when there is nothing else to look for.
static func stuck_hint(done: Dictionary, covered: bool, carried: Array[StringName] = []) -> String:
	if covered:
		return "F2_HINT_TARP"
	if done.has(int(Step.JACK_UP)) and not done.has(int(Step.JACK_DOWN)):
		if not done.has(int(Step.NUTS)):
			return "FEEL_HINT_NUTS" if not carried.has(&"spanner") else ""
		return "F2_HINT_JACK_DOWN" if done.has(int(Step.WHEEL_ON)) else "F2_HINT_WHEEL_ON"
	var missing: StringName = first_missing(done, carried)
	if missing == &"":
		return "F2_HINT_CRANK" if is_complete(done) else ""
	return "F2_HINT_FIND_%s" % String(missing).to_upper()


## The things (`FarmsteadScene.parts`) that hint is about: one that lies somewhere else by now is told of instead.
static func hinted_things(done: Dictionary, carried: Array[StringName] = []) -> Array[String]:
	if done.has(int(Step.JACK_UP)) and not done.has(int(Step.JACK_DOWN)):
		if not done.has(int(Step.NUTS)):
			return ["wrench"]
		if not done.has(int(Step.WHEEL_ON)):
			return ["pickup_wheel"]
		return []
	var missing: StringName = first_missing(done, carried)
	if missing == &"wheel":
		return ["pickup_jack", "pickup_wheel"]
	if missing == &"":
		return []
	return ["pickup_%s" % missing]


## Why a crank with not all of it in does not start it, as a message key: the jack left under the truck first.
static func wont_start(done: Dictionary) -> String:
	if done.has(int(Step.JACK_UP)) and not done.has(int(Step.JACK_DOWN)):
		return "F2_WONT_JACK" if done.has(int(Step.WHEEL_ON)) else "F2_WONT_WHEEL"
	var missing: StringName = first_missing(done)
	return "VEH_MSG_WONT_START" if missing == &"" else "F2_WONT_%s" % String(missing).to_upper()


## The first part that is not in yet, in the order of `PARTS`; &"" when all are. `besides`: parts to leave out.
static func first_missing(done: Dictionary, besides: Array[StringName] = []) -> StringName:
	for part: StringName in PARTS:
		if not done.has(int(PARTS[part])) and not besides.has(part):
			return part
	return &""
