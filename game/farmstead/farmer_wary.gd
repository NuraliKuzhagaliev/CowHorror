class_name FarmerWary
extends RefCounted
## Host: the steps between not knowing and hunting, read off his sight meter. Wary: his tune breaks off and only his head
## turns. Noticed: he stops, lifts the lantern at them and smells the air. Nearly sure: a slow step or two nearer. Whoever
## stands still in the dark, or is out of his sight again, he takes for nothing after a while: a grunt, and he goes on.

signal changed(level: int, peer: int)
## He had stopped for this one, and has let it be.
signal missed(peer: int)

enum { CALM = 0, WARY = 1, NOTICED = 2, NEARLY = 3 }

## The meter from which each step begins, and under which he has forgotten it.
const FROM: Array[float] = [0.22, 0.5, 0.8]
const FORGOTTEN: float = 0.05
## Once he has stopped he looks for at least so long; at somebody who does not stir, so long and no longer.
const LOOKS_AT_LEAST: float = 1.6
const STARES: float = 2.8
## Somebody slower than this stands still. Unlit and not right before him such a one never makes him quite sure.
const STILL_SPEED: float = 0.35
const STILL_MOST: float = 0.9
## Whom he has let be he does not see again for so long, as long as they do not stir.
const TRUSTS: float = 7.0
## The same one in the same place once more: he knows that post now and does not stop for it again for so long.
const TRUSTS_A_POST: float = 60.0
## Another one draws his eyes only when he has made out clearly more of them.
const MORE_BY: float = 0.15
## How fast he makes somebody out, by the distance (metres): right before him, across a room, across the yard.
const NEAR: float = 5.0
const ROOM: float = 9.0
const RATE_NEAR: float = 2.4
const RATE_ROOM: float = 0.55
const RATE_FAR: float = 0.4

var level: int = CALM
var peer: int = 0
## Seconds since he stopped for them.
var looks_for: float = 0.0


static func level_of(meter: float) -> int:
	var found: int = CALM
	for index: int in FROM.size():
		if meter >= FROM[index]:
			found = index + 1
	return found


static func rate(distance: float, furthest: float) -> float:
	if distance <= ROOM:
		return lerpf(RATE_NEAR, RATE_ROOM, clampf((distance - NEAR) / (ROOM - NEAR), 0.0, 1.0))
	return lerpf(RATE_ROOM, RATE_FAR, clampf((distance - ROOM) / maxf(furthest - ROOM, 1.0), 0.0, 1.0))


## Whether his eyes can make sure of somebody at all: right before him, in the light, or moving.
static func stands_out(distance: float, is_lit: bool, speed: float) -> bool:
	return is_lit or distance <= NEAR or speed > STILL_SPEED


## One step. `meters` are what he has made out of each, `shows` tells whether one stands out.
func tick(delta: float, meters: Dictionary[int, float], shows: Callable) -> void:
	var most: int = 0
	for one: int in meters:
		if most == 0 or meters[one] > meters[most]:
			most = one
	if level == CALM:
		if most != 0 and level_of(meters[most]) > CALM:
			_go(level_of(meters[most]), most)
		return
	if most != 0 and most != peer and meters[most] > meters.get(peer, 0.0) + MORE_BY:
		_go(maxi(level, level_of(meters[most])), most)
		return
	var now: float = meters.get(peer, 0.0)
	if level >= NOTICED:
		looks_for += delta
	if level_of(now) > level:
		_go(level_of(now), peer)
	elif now <= FORGOTTEN and (level == WARY or looks_for >= LOOKS_AT_LEAST):
		_let_be()
	elif level >= NOTICED and looks_for >= STARES and not bool(shows.call(peer)):
		_let_be()


## He hunts, or something else is on his mind.
func reset() -> void:
	if level != CALM:
		_go(CALM, 0)


func _let_be() -> void:
	var had_stopped: bool = level >= NOTICED
	var who: int = peer
	_go(CALM, 0)
	if had_stopped:
		missed.emit(who)


func _go(next: int, who: int) -> void:
	if level < NOTICED or next < NOTICED or who != peer:
		looks_for = 0.0
	level = next
	peer = who
	changed.emit(level, peer)
