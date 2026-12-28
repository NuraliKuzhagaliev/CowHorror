class_name HandSlot
extends RefCounted
## One hand of a body and the one thing in it. Nobody moves the hand: whoever has a wish says what should be in it
## (`wanted`), and the hand goes there from wherever it is. A thing comes up in the hand, goes down in the hand, and is
## changed for another one only out of sight. Pressed ten times or once, the last wish counts. Pure numbers, no nodes, the
## same on every peer.
##
## `amount` goes from 0 (away) to 1 (up) on a critically damped spring: it starts and ends softly, keeps its speed when the
## wish changes half way, and does not care how long a tick is.

## Seconds in which half of the way is done: taken out, put away, put away because something else is wanted at once.
const OUT: float = 0.062
const AWAY: float = 0.046
const QUICK: float = 0.030
## Under this the hand is out of sight and what is in it can be changed.
const HIDDEN: float = 0.05
const NEARLY: float = 0.004

## What is in the hand (an item, the name of a light) or null, and what should be.
var thing: Variant = null
var wanted: Variant = null
var amount: float = 0.0
var speed: float = 0.0
## The amount a tick ago, for the frames drawn between two ticks.
var before: float = 0.0
## The thing has just left the palm (dropped, thrown, eaten): the empty hand opens and sinks.
var is_letting_go: bool = false


## One tick. True when another thing (or nothing) is in the hand now.
func step(delta: float) -> bool:
	before = amount
	var has_changed: bool = false
	if not _is_wanted() and amount <= HIDDEN:
		has_changed = thing != null or wanted != null
		thing = wanted
		is_letting_go = false
		if thing == null:
			amount = 0.0
			speed = 0.0
			return has_changed
	var is_up: bool = thing != null and _is_wanted()
	_spring(1.0 if is_up else 0.0, OUT if is_up else (AWAY if wanted == null else QUICK), delta)
	return has_changed


## The amount for the frame drawn now.
func shown() -> float:
	return lerpf(before, amount, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))


## The hand already holds this, up where it belongs: it closed on it out there in the world.
func seize(what: Variant) -> void:
	thing = what
	wanted = what
	amount = 1.0
	before = 1.0
	speed = 0.0
	is_letting_go = false


## The thing is gone out of the palm.
func let_go() -> void:
	if thing != null:
		thing = null
		is_letting_go = amount > HIDDEN


## At once and unseen: asleep, dead, taken off one's feet.
func clear() -> void:
	thing = null
	wanted = null
	amount = 0.0
	before = 0.0
	speed = 0.0
	is_letting_go = false


## Two nothings are the same, two things only when they are one.
func _is_wanted() -> bool:
	if thing == null or wanted == null:
		return thing == null and wanted == null and not is_letting_go
	return typeof(thing) == typeof(wanted) and thing == wanted


func _spring(goal: float, half: float, delta: float) -> void:
	var stiff: float = 2.0 * 0.693147 / half
	var off: float = amount - goal
	var pull: float = speed + off * stiff
	var fade: float = exp(-stiff * delta)
	amount = clampf(fade * (off + pull * delta) + goal, 0.0, 1.0)
	speed = fade * (speed - pull * stiff * delta)
	if absf(amount - goal) < NEARLY:
		amount = goal
		speed = 0.0
