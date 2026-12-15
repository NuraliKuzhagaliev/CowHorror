class_name InteractionContext
extends RefCounted
## What a body is doing, as the interaction layer needs to know it. The owner and the other peers fill
## it from the same data: replicated position and look, the seat in a vehicle (found from the vehicles'
## own replicated occupants), the throw held ready and the one-shot gestures.

var vehicle: Vehicle
var seat: int = 0
## Where the body stands in the world.
var body_world: Vector3 = Vector3.ZERO
var look_yaw: float = 0.0
var look_pitch: float = 0.0
var velocity: Vector3 = Vector3.ZERO
var crouched: bool = false
var hiding: bool = false
## The throw button is held down with something throwable in the hand: the arm is cocked back.
var throw_ready: bool = false
## Where the body faces (radians) and how far the head is turned away from it (look minus body).
var body_yaw: float = 0.0
var twist: float = 0.0
## Standing on something (no lean is measured in the air).
var grounded: bool = true
