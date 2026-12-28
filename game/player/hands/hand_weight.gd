class_name HandWeight
extends RefCounted
## The weight of what a hand holds. The thing hangs on the hand by a spring: it comes late when the hand starts, runs on
## when the hand stops, swings and settles, the more the heavier it is. It answers to changes of speed, not to speed, so on
## a steady walk nothing trails behind. Numbers only, no nodes: every peer works it out from the hands it sees.

## No step of the spring is longer than this (seconds): the same swing at 30 and at 144 frames a second.
const LONGEST_STEP: float = 1.0 / 120.0
## How fast the speed of the hand is believed (a share a second): a jitter of the network is no push.
const SPEED_FOLLOW: float = 40.0
## Kilograms at which half of a push goes into the thing.
const HALF_FELT: float = 0.6
## The spring (radians a second) and its damping, light and heavy.
const STIFFEST: float = 26.0
const SOFTEST: float = 9.0
const DAMPED_LIGHT: float = 0.95
const DAMPED_HEAVY: float = 0.42
const DAMPED_HEAVY_KG: float = 4.0
## It never leaves its place by more than this (metres), light and heavy.
const LIMIT_LIGHT: float = 0.012
const LIMIT_HEAVY: float = 0.055
const LIMIT_HEAVY_KG: float = 5.0
## How far a thing leans for each metre it is behind (radians), and at most.
const LEAN: float = 6.0
const LEAN_MOST: float = deg_to_rad(13.0)
## A hanging thing swings about its handle.
const SWING: float = 5.0
const SWING_MOST: float = deg_to_rad(15.0)
## A thing hugged to the belly hardly moves.
const HUG_SWAY: float = deg_to_rad(1.5)
## Further than this in one frame the hand was put there (metres).
const CUT: float = 0.5

## Where the thing is, seen from the place the hand is meant to be at (world, metres).
var offset: Vector3 = Vector3.ZERO
var kg: float = 0.0
## How much the hand has changed its speed in this frame (metres a second): what pushes what is inside the thing.
var push: Vector3 = Vector3.ZERO

var _speed: Vector3 = Vector3.ZERO
var _goal: Vector3 = Vector3.INF
var _goal_speed: Vector3 = Vector3.ZERO


## The thing keeps so much of its own way when the hand changes speed (0 to 1).
static func felt(mass: float) -> float:
	return mass / (mass + HALF_FELT)


static func stiffness(mass: float) -> float:
	return clampf(STIFFEST / sqrt(1.0 + 1.6 * mass), SOFTEST, STIFFEST)


static func damping(mass: float) -> float:
	return lerpf(DAMPED_LIGHT, DAMPED_HEAVY, clampf(mass / DAMPED_HEAVY_KG, 0.0, 1.0))


static func limit(mass: float) -> float:
	return lerpf(LIMIT_LIGHT, LIMIT_HEAVY, clampf(mass / LIMIT_HEAVY_KG, 0.0, 1.0))


## So much lower a hand hangs under it, all the time (metres).
static func sag(mass: float) -> float:
	return minf(0.006 * mass, 0.05)


## One drawn frame: the hand is meant to be at `goal` (world).
func step(goal: Vector3, mass: float, delta: float) -> void:
	kg = mass
	push = Vector3.ZERO
	if delta <= 0.0:
		return
	if not _goal.is_finite() or goal.distance_to(_goal) > CUT:
		still()
		_goal = goal
		return
	var wanted: Vector3 = (goal - _goal) / delta
	_goal = goal
	var steps: int = maxi(ceili(delta / LONGEST_STEP), 1)
	var part: float = delta / steps
	var stiff: float = stiffness(mass)
	var drag: float = 2.0 * damping(mass) * stiff
	var most: float = limit(mass)
	var began: Vector3 = _goal_speed
	for i: int in steps:
		var before: Vector3 = _goal_speed
		_goal_speed = _goal_speed.lerp(wanted, 1.0 - exp(-SPEED_FOLLOW * part))
		_speed -= (_goal_speed - before) * felt(mass)
		_speed -= (offset * stiff * stiff + _speed * drag) * part
		offset += _speed * part
		var far: float = offset.length()
		if far > most:
			var out: Vector3 = offset / far
			offset = out * most
			_speed -= out * maxf(_speed.dot(out), 0.0)
	push = _goal_speed - began


## The hand has just lifted it off: it pulls the arm down, then comes up past its place and settles.
func load_up(mass: float) -> void:
	_speed.y -= minf(0.35 + 0.28 * mass, 1.3)


## A blow through the hand (world, metres a second).
func kick(push: Vector3) -> void:
	_speed += push


## Nothing hangs on it any more, or it was put somewhere else at once.
func still() -> void:
	offset = Vector3.ZERO
	_speed = Vector3.ZERO
	_goal = Vector3.INF
	_goal_speed = Vector3.ZERO


## A thing held up before the eyes: behind its place, lower by its weight, and leaning away from where the hand goes.
func apply(frame: Transform3D, view: Basis, share: float = 1.0) -> Transform3D:
	var moved: Vector3 = frame.origin + (offset + Vector3.DOWN * sag(kg)) * share
	return Transform3D(view * Basis.from_euler(lean(view) * share) * view.inverse() * frame.basis, moved)


## How it is turned for that, about the axes of the view (radians).
func lean(view: Basis) -> Vector3:
	var seen: Vector3 = view.inverse() * offset
	return (Vector3(seen.z + seen.y, -seen.x, -seen.x) * LEAN).limit_length(LEAN_MOST)


## A thing that hangs from the hand: its lower end stays behind.
func swing() -> Basis:
	return _tip(SWING, SWING_MOST)


func hug_sway() -> Basis:
	return _tip(HUG_SWAY / LIMIT_HEAVY, HUG_SWAY)


func _tip(each_metre: float, most: float) -> Basis:
	var flat: Vector3 = Vector3(offset.x, 0.0, offset.z)
	var far: float = flat.length()
	if far < 0.0001:
		return Basis.IDENTITY
	return Basis(Vector3.DOWN.cross(flat / far), minf(far * each_metre, most))
