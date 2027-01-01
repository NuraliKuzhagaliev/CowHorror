class_name ItemInside
extends RefCounted
## What is inside a thing moves with it: keys ring, petrol slaps against the steel, water swings in the bottle. Two ways to
## hear it. At a step (`jolt`): every peer hears it, and whoever hunts hears it too, far more at a run; crouched it is quiet,
## in the backpack silent. In the own hand (`step`): a pendulum in the thing, pushed by every start and stop of the hand,
## is heard when it swings round; that is only for whoever holds it.

## Kind -> its sound (WorldSfx), how loud, how far the hunters hear it at a walk and at a run (metres), its pitch.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"pickup_keys": {"sound": "lib:keys", "db": -13.0, "walk": 7.0, "run": 12.0},
	&"car_keys": {"sound": "lib:keys", "db": -13.0, "walk": 7.0, "run": 12.0},
	&"pickup_fuel": {"sound": "fuel_slosh", "db": -7.0, "walk": 6.0, "run": 9.0},
	&"canister": {"sound": "fuel_slosh", "db": -7.0, "walk": 6.0, "run": 9.0},
	&"dog_food": {"sound": "tin_shake", "db": -17.0, "walk": 4.0, "run": 8.0},
	&"matches": {"sound": "matches_rattle", "db": -19.0, "walk": 3.0, "run": 6.0},
	&"water": {"sound": "water_slosh", "db": -17.0, "walk": 2.0, "run": 5.0},
	&"energy_drink": {"sound": "water_slosh", "db": -20.0, "walk": 2.0, "run": 5.0, "pitch": 1.25},
	&"soda": {"sound": "water_slosh", "db": -20.0, "walk": 2.0, "run": 5.0, "pitch": 1.2},
	&"petrol_can_small": {"sound": "water_slosh", "db": -16.0, "walk": 3.0, "run": 6.0, "pitch": 0.8},
}
## It comes a moment after the foot (seconds). Running it is this much louder (dB), and further heard by friends (metres).
const AFTER_THE_STEP: float = 0.07
const RUN_DB: float = 7.0
const REACH: float = 1.7
const REACH_LEAST: float = 6.0
## The pendulum in the hand: swings a second, damping, how far it must swing to be heard and for its loudest (metres), the
## quietest and loudest against the sound's own level (dB), and no oftener than this (seconds).
const SWING_HZ: float = 2.1
const DAMPING: float = 0.12
const HEARD_FROM: float = 0.045
const LOUDEST_AT: float = 0.26
const QUIET_DB: float = -16.0
const LOUD_DB: float = -1.0
const EVERY: float = 0.12
const LONGEST_STEP: float = 1.0 / 120.0
const HAND_REACH: float = 5.0
## The first time the keys ring at a step their owner is told why that matters.
const TELLS: Dictionary[StringName, String] = {&"pickup_keys": "FEEL_MSG_KEYS_RING"}

static var _told: Dictionary[StringName, bool] = {}

var swing: Vector3 = Vector3.ZERO
var _speed: Vector3 = Vector3.ZERO
var _since: float = EVERY
var _was_out: bool = false


static func has(item: WorldItem) -> bool:
	return is_instance_valid(item) and KINDS.has(ItemGrip.kind_of(item.data))


## Every peer, at each step of a body: what it carries in the right hand is shaken. The host tells the hunters.
static func jolt(player: Player, gait: FootstepEmitter.Gait) -> void:
	if gait == FootstepEmitter.Gait.CROUCH or player.animator == null:
		return
	var item: WorldItem = player.animator.held
	if not has(item) or player.animator.item_amount(item) < CharacterAnimator.SEEN:
		return
	var kind: StringName = ItemGrip.kind_of(item.data)
	var what: Dictionary = KINDS[kind]
	var runs: bool = gait == FootstepEmitter.Gait.SPRINT
	var heard: float = what["run"] if runs else what["walk"]
	player.get_tree().create_timer(AFTER_THE_STEP, false).timeout.connect(_ring.bind(item, float(what["db"]) + (RUN_DB if runs else 0.0), maxf(heard * REACH, REACH_LEAST)))
	NoiseSystem.report(player.global_position, heard, NoiseSystem.Kind.ITEM, player.get_multiplayer_authority())
	if player.is_multiplayer_authority() and TELLS.has(kind) and not _told.has(kind):
		_told[kind] = true
		player.show_message(TELLS[kind])


## (Untyped: the thing may be gone by then.)
static func _ring(what: Variant, volume_db: float, reach: float) -> void:
	if not is_instance_valid(what):
		return
	var item: WorldItem = what as WorldItem
	if not has(item) or not item.is_inside_tree():
		return
	var inside: Dictionary = KINDS[ItemGrip.kind_of(item.data)]
	WorldSfx.play_at(item, inside["sound"], item.global_position, volume_db, float(inside.get("pitch", 1.0)), reach)


## The own hand has moved it so that it is heard; `strength` 0 to 1. Nobody else hears that, friend or not.
static func whisper(item: WorldItem, strength: float) -> void:
	if has(item):
		_ring(item, float(KINDS[ItemGrip.kind_of(item.data)]["db"]) + lerpf(QUIET_DB, LOUD_DB, strength), HAND_REACH)


## One drawn frame. `push` is how much the hand has changed its speed since the last one (metres a second). Returns how
## loud it is heard now (0 to 1), 0 when it is not.
func step(push: Vector3, delta: float) -> float:
	if delta <= 0.0:
		return 0.0
	_since += delta
	_speed -= push
	var stiff: float = TAU * SWING_HZ
	var steps: int = maxi(ceili(delta / LONGEST_STEP), 1)
	var part: float = delta / steps
	var most: float = 0.0
	for i: int in steps:
		_speed -= (swing * stiff * stiff + _speed * 2.0 * DAMPING * stiff) * part
		swing += _speed * part
		var is_out: bool = _speed.dot(swing) > 0.0
		if _was_out and not is_out:
			most = maxf(most, swing.length())
		_was_out = is_out
	if most < HEARD_FROM or _since < EVERY:
		return 0.0
	_since = 0.0
	return clampf(inverse_lerp(HEARD_FROM, LOUDEST_AT, most), 0.05, 1.0)


func still() -> void:
	swing = Vector3.ZERO
	_speed = Vector3.ZERO
	_was_out = false


## Drinking: how much is left after so many gulps of all of them (0 to 1).
static func left_after(gulps: int, of_all: int) -> float:
	return clampf(1.0 - float(gulps) / maxi(of_all, 1), 0.0, 1.0)


## The water one sees in a thing, if there is any (Liquid).
static func liquid_in(thing: Node) -> Liquid:
	var found: Array[Node] = thing.find_children("*", "Liquid", true, false) if is_instance_valid(thing) else ([] as Array[Node])
	return found[0] as Liquid if not found.is_empty() else null


static func fill(thing: Node, share: float) -> void:
	var liquid: Liquid = liquid_in(thing)
	if liquid != null:
		liquid.wanted = share
