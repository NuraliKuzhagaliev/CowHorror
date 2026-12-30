class_name TagRider
extends RefCounted
## How Arman plays tag on his bike, as pure arithmetic along his way (no nodes; `MugGame` moves him by it). A rider is a
## Vector3 here: metres along the way, metres to the right of its middle, speed along it.
##  - somebody has the mug: he keeps a little ahead of them, slips to the other side when they draw level, and gets tired;
##  - he has it: he comes up beside whoever is nearest until he can hang it on them; he gets tired of that as well.

## His speed on fresh legs and out of breath, fleeing and hunting, and in the last burst after his trick (m/s). A player rides
## 6.5, and 8 standing on the pedals.
const FLEES: float = 8.1
const FLEES_TIRED: float = 5.8
const HUNTS: float = 8.6
const HUNTS_TIRED: float = 6.3
const BURST: float = 9.6
## Riding faster than this takes his breath; so many seconds of it he has, so many he pants for, and going slower than the
## last of these he gets it back at this rate: at their usual pace it stays gone, so every dash after him counts.
const EASY: float = 6.8
const SLOWLY: float = 5.5
const FLEES_FOR: float = 6.5
const HUNTS_FOR: float = 5.0
const PANTS_FOR: float = 3.6
const RECOVERS: float = 0.6
## Fleeing he stays so far before the one who has it (metres): near enough to tease.
const TEASES_AT: float = 4.2
## When he has just hung it on them he gets so far away (metres), and is as quick about it as this (m/s²).
const OFF_TO: float = 6.5
const OFF_AT: float = 7.0
## Somebody this near behind him: he slips over to the other side, so quickly (m/s), not again for a while, and it costs breath.
const SLIPS_FROM: float = 2.6
const SLIP_SPEED: float = 2.9
const SLIP_AGAIN: float = 1.7
const SLIP_COSTS: float = 0.9
## Hunting he moves over at this speed (m/s), and rides this far to the side of them.
const DRIFT_SPEED: float = 1.8
const BESIDE: float = 1.0
## Beside them within this (metres along, metres aside) for so long he hangs it on them.
const HANGS_ALONG: float = 1.2
const HANGS_ASIDE: float = 1.5
const HANGS_AFTER: float = 0.35
## No further than this from the middle of his way (metres).
const ASIDE_MOST: float = RoadFriend.BESIDE_MOST
const ACCELERATION: float = 3.4
const BRAKING: float = 4.6
const PULL: float = 0.9

var speed: float = 0.0
## Where he wants to be beside the middle of the way, and how quickly he goes there.
var side: float = 0.0
var side_speed: float = DRIFT_SPEED
var is_tired: bool = false

var _breath: float = FLEES_FOR
var _pants: float = 0.0
var _slip_in: float = 0.0
var _beside_for: float = 0.0


## A new part of the game begins at this speed, on fresh legs or as he is.
func reset(at_speed: float, is_fresh: bool = true) -> void:
	speed = at_speed
	_beside_for = 0.0
	_slip_in = 0.0
	if is_fresh:
		is_tired = false
		_pants = 0.0
		_breath = maxf(FLEES_FOR, HUNTS_FOR)


## One tick away from the one who has it. `is_off`: he has just hung it on them and is off before they know it.
func flee(his: Vector3, from: Vector3, delta: float, is_off: bool = false) -> void:
	var gap: float = his.x - from.x
	if is_off:
		speed = move_toward(speed, clampf(from.z + PULL * (OFF_TO - gap), 0.0, BURST), OFF_AT * delta)
		return
	_breathe(FLEES_FOR, delta)
	_go(from.z + PULL * (TEASES_AT - gap), FLEES_TIRED if is_tired else FLEES, delta)
	_slip_in -= delta
	side_speed = SLIP_SPEED
	if absf(gap) <= SLIPS_FROM and not is_tired and _slip_in <= 0.0:
		_slip_in = SLIP_AGAIN
		_breath -= SLIP_COSTS
		side = -ASIDE_MOST if from.y > 0.0 or from.y == 0.0 and his.y > 0.0 else ASIDE_MOST


## One tick after `whom`. True when he can hang it on them now.
func hunt(his: Vector3, whom: Vector3, delta: float, is_burst: bool = false) -> bool:
	_breathe(HUNTS_FOR, delta)
	var ahead: float = whom.x - his.x
	_go(whom.z + PULL * 1.3 * ahead, BURST if is_burst else HUNTS_TIRED if is_tired else HUNTS, delta)
	come_beside(his, whom)
	_beside_for = _beside_for + delta if absf(ahead) <= HANGS_ALONG and absf(whom.y - his.y) <= HANGS_ASIDE else 0.0
	return _beside_for >= HANGS_AFTER


## One tick of holding still for them: level with them, within their reach, `ahead` metres before them.
func offer(his: Vector3, to: Vector3, delta: float, ahead: float = 0.4) -> void:
	_breathe(FLEES_FOR, delta)
	_go(to.z + PULL * 1.3 * (to.x + ahead - his.x), FLEES, delta)
	come_beside(his, to)


func come_beside(his: Vector3, whom: Vector3) -> void:
	side_speed = DRIFT_SPEED
	side = RoadFriend.beside_of(whom.y, his.y, BESIDE)


func _go(wanted: float, most: float, delta: float) -> void:
	wanted = clampf(wanted, 0.0, most)
	speed = move_toward(speed, wanted, (ACCELERATION if wanted > speed else BRAKING) * delta)


func _breathe(all_of_it: float, delta: float) -> void:
	if is_tired:
		_pants -= delta
		if _pants <= 0.0:
			is_tired = false
			_breath = all_of_it
		return
	_breath = minf(_breath - delta if speed > EASY else _breath + RECOVERS * delta if speed < SLOWLY else _breath, all_of_it)
	if _breath <= 0.0:
		is_tired = true
		_pants = PANTS_FOR
