class_name InteractionContext
extends RefCounted
## What a body is doing, as the interaction layer needs to know it. The owner and the other peers fill
## it from the same data: replicated position and look, the seat in a vehicle (found from the vehicles'
## own replicated occupants), the held item and the one-shot gestures.

var vehicle: Vehicle
var seat: int = 0
## Where the body stands in the world.
var body_world: Vector3 = Vector3.ZERO
var look_yaw: float = 0.0
var look_pitch: float = 0.0
var velocity: Vector3 = Vector3.ZERO
var crouched: bool = false
## Hugging something heavy in both arms.
var carrying: bool = false
## A small item in the right hand.
var holding: bool = false
var light_on: bool = false
var hiding: bool = false
