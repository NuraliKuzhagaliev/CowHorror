class_name FarmerPose
extends RefCounted
## What his body does besides walking when nobody is in his hands: the lantern held up, bent down, a hand out, the head
## turned. Whoever has a wish for it (a visit at a hiding place, something he heard, his work) says so every tick after
## `begin`; everything comes and goes softly. The same on every peer.

const LIGHT_RATE: float = 1.6
const BEND_RATE: float = 1.3
const REACH_RATE: float = 2.4
const SIT_RATE: float = 1.1
## His back follows a blow at once.
const BOW_RATE: float = 9.0
const DARK_RATE: float = 1.4

var light: float = 0.0
var bend: float = 0.0
var reach: float = 0.0
var sit: float = 0.0
var bow: float = 0.0
var dark: float = 0.0

## The wishes of this tick.
var wants_light: float = 0.0
var wants_bend: float = 0.0
var wants_reach: float = 0.0
## Sitting (0 to 1), his back bent forward (radians), his lantern turned down (0 to 1).
var wants_sit: float = 0.0
var wants_bow: float = 0.0
var wants_dark: float = 0.0
## Where the hands go (the world), and whether only the left one does.
var reach_to: Vector3 = Vector3.ZERO
var one_hand: bool = true
## What he looks at (the world), or INF for wherever he would look anyway.
var look_at: Vector3 = Vector3.INF

var _was_on: bool = false


func begin() -> void:
	wants_light = 0.0
	wants_bend = 0.0
	wants_reach = 0.0
	wants_sit = 0.0
	wants_bow = 0.0
	wants_dark = 0.0
	look_at = Vector3.INF


## Towards the wishes. True while his body is this one's: also the tick in which the last of it is put back.
func ease(delta: float) -> bool:
	light = move_toward(light, wants_light, LIGHT_RATE * delta)
	bend = move_toward(bend, wants_bend, BEND_RATE * delta)
	reach = move_toward(reach, wants_reach, REACH_RATE * delta)
	sit = move_toward(sit, wants_sit, SIT_RATE * delta)
	bow = move_toward(bow, wants_bow, BOW_RATE * delta)
	dark = move_toward(dark, wants_dark, DARK_RATE * delta)
	var on: bool = light > 0.0 or bend > 0.0 or reach > 0.0 or sit > 0.0 or bow != 0.0 or dark > 0.0
	var mine: bool = on or _was_on
	_was_on = on
	return mine


## Somebody else moves his body now.
func drop() -> void:
	begin()
	light = 0.0
	bend = 0.0
	reach = 0.0
	sit = 0.0
	bow = 0.0
	dark = 0.0
	_was_on = false


func put_on(farmer: FarmsteadFarmer) -> void:
	var rig: GiantRig = farmer.rig()
	farmer.bend = smoothstep(0.0, 1.0, bend)
	rig.show_light = smoothstep(0.0, 1.0, light)
	rig.reach = smoothstep(0.0, 1.0, reach)
	rig.reach_to = reach_to
	rig.one_hand = one_hand
	rig.sit = smoothstep(0.0, 1.0, sit)
	rig.bow = bow
	rig.lantern_out = dark
