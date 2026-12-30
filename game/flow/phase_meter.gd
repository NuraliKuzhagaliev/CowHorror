class_name PhaseMeter
extends Node
## What the player at this machine does with the seconds of the story: does something, holds the pedals down, rolls, or
## stands and waits. `PhaseLog` writes the sums into the game log when a part of the story is over, so a dull part is a
## number and not a feeling. Nothing is sent and nothing is kept.

enum Doing { ACTS, PEDALS, ROLLS, STANDS }

const NODE_NAME: String = "PhaseMeter"
## The keys that are a deed; one of them counts for so long after it was pressed (seconds).
const DEEDS: Array[StringName] = [
	&"interact", &"use_item", &"drop_item", &"bike_bell", &"flashlight", &"headlights", &"phone", &"notebook", &"push_bike", HandSignals.ACTION,
]
const LINGERS: float = 2.0
## Slower than this (m/s) is standing.
const MOVES_FROM: float = 0.3
## The first scene holds the feet from its first tick on: until then they are not free, only not held yet (seconds).
const SETTLES: float = 0.5

## Seconds of this part of the story, by `Doing`.
static var spent: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]

var _deed_left: float = 0.0
var _is_free: bool = false
var _clock: float = 0.0


static func add_to(level: Node) -> PhaseMeter:
	var made: PhaseMeter = PhaseMeter.new()
	made.name = NODE_NAME
	level.add_child(made)
	return made


## The sums so far, and the next part begins with none.
static func take() -> PackedFloat32Array:
	var sums: PackedFloat32Array = spent.duplicate()
	spent.fill(0.0)
	return sums


## On foot everybody goes where they like: that is a deed. With a bike there is one road and one key.
static func doing(has_deed: bool, has_bike: bool, pace: float, holds_forward: bool) -> Doing:
	if has_deed or not has_bike and pace > MOVES_FROM:
		return Doing.ACTS
	if pace <= MOVES_FROM:
		return Doing.STANDS
	return Doing.PEDALS if holds_forward else Doing.ROLLS


func _physics_process(delta: float) -> void:
	_clock += delta
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			_measure(player, delta)


func _measure(player: Player, delta: float) -> void:
	_deed_left -= delta
	if DEEDS.any(func(action: StringName) -> bool: return Input.is_action_pressed(action)):
		_deed_left = LINGERS
	var ride: Vehicle = player.vehicle
	var pace: float = absf(ride.speed) if ride != null else Vector2(player.velocity.x, player.velocity.z).length()
	var now: Doing = doing(_deed_left > 0.0, ride != null or player.is_pushing(), pace, Input.is_action_pressed(&"move_forward"))
	spent[now] += delta
	if not _is_free and _clock > SETTLES and not player.feet_locked:
		_is_free = true
		print("STORY free to walk after %.1f s" % _clock)
