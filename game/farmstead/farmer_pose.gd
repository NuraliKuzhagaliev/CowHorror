class_name FarmerPose
extends RefCounted
## What his body does besides walking when nobody is in his hands: the lantern held up, bent down, a hand out, the head
## turned. Whoever has a wish for it (a visit at a hiding place, something he heard, his work) says so every tick after
## `begin`; everything comes and goes softly. The same on every peer.

const LIGHT_RATE: float = 1.6
const BEND_RATE: float = 1.3
const REACH_RATE: float = 2.4

var light: float = 0.0
var bend: float = 0.0
var reach: float = 0.0

## The wishes of this tick.
var wants_light: float = 0.0
var wants_bend: float = 0.0
var wants_reach: float = 0.0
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
	look_at = Vector3.INF


## Towards the wishes. True while his body is this one's: also the tick in which the last of it is put back.
func ease(delta: float) -> bool:
	light = move_toward(light, wants_light, LIGHT_RATE * delta)
	bend = move_toward(bend, wants_bend, BEND_RATE * delta)
	reach = move_toward(reach, wants_reach, REACH_RATE * delta)
	var on: bool = light > 0.0 or bend > 0.0 or reach > 0.0
	var mine: bool = on or _was_on
	_was_on = on
	return mine


## Somebody else moves his body now.
func drop() -> void:
	begin()
	light = 0.0
	bend = 0.0
	reach = 0.0
	_was_on = false


func put_on(farmer: FarmsteadFarmer) -> void:
	var rig: GiantRig = farmer.rig()
	farmer.bend = smoothstep(0.0, 1.0, bend)
	rig.show_light = smoothstep(0.0, 1.0, light)
	rig.reach = smoothstep(0.0, 1.0, reach)
	rig.reach_to = reach_to
	rig.one_hand = one_hand
