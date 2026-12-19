class_name FarmsteadRules
extends RefCounted
## The pure rules of chapter 2 on the artist's farm (docs/chapters/ch2_farmstead.md). No nodes: tests read these.

const CHAPTER: int = 2
## The numbers are in the saves: the one that was taking off the flat wheel is free (the truck has none there any more).
enum Step { JACK_UP = 0, WHEEL_ON = 2, JACK_DOWN = 3, BATTERY = 4, BELT = 5, KEYS = 6 }

## The four parts, in any order; a part is in when its last step is done. Only the wheel has steps before that.
const PARTS: Dictionary[StringName, Step] = {
	&"battery": Step.BATTERY, &"wheel": Step.JACK_DOWN, &"belt": Step.BELT, &"keys": Step.KEYS,
}
const WHEEL_STEPS: Array[Step] = [Step.JACK_UP, Step.WHEEL_ON, Step.JACK_DOWN]
const HOLD_SECONDS: Dictionary[Step, float] = {
	Step.JACK_UP: 4.0, Step.WHEEL_ON: 7.0, Step.JACK_DOWN: 3.0, Step.BATTERY: 4.0, Step.BELT: 4.0, Step.KEYS: 1.0,
}
## How far a step is heard. The farmer takes no notice of anything under 9 m: only the wheel is loud.
const STEP_NOISE: Dictionary[Step, float] = {
	Step.JACK_UP: 8.0, Step.WHEEL_ON: 20.0, Step.JACK_DOWN: 8.0, Step.BATTERY: 6.0, Step.BELT: 6.0, Step.KEYS: 0.0,
}
## Cranks that only cough: it runs at the third.
const COUGHS: int = 2
const PETROL_LITRES: float = 0.55
## By installed parts: seconds between two looks of the farmer at the truck, and between two of his whistles.
const LOOK_EVERY: Array[float] = [100.0, 75.0, 55.0, 40.0, 30.0]
const WHISTLE_EVERY: Array[float] = [9.0, 13.0, 18.0, 26.0, 40.0]

## The yard with the strip of corn round it, and the strip she takes people from (the map's zones: x, z).
const SAFE: Rect2 = Rect2(-12.0, -122.0, 164.0, 137.0)
const WARNING: Rect2 = Rect2(-24.0, -134.0, 188.0, 158.0)
enum Corn { SAFE, WARNING, DEADLY }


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
	if place > 0 and not done.has(int(WHEEL_STEPS[place - 1])):
		return ["", "F2_MSG_JACK_FIRST", "F2_MSG_ON_FIRST"][place]
	return ""


## A value of one of the tables above for this many parts.
static func by_parts(table: Array[float], parts: int) -> float:
	return table[clampi(parts, 0, table.size() - 1)]
