class_name InteractionContext
extends RefCounted
## What a body is doing, as the interaction layer needs to know it. The owner and the other peers fill
## it from the same data: replicated position and look, the seat in a vehicle (found from the vehicles'
## own replicated occupants), the throw held ready and the one-shot gestures.

var vehicle: Vehicle
var seat: int = 0
## The legs and the trunk of the ride come from a clip on either rig; the hands go to the wheel once it is over.
var clip_ride: bool = false
var hands_on: bool = true
## Where the right ankle of a driver belongs at the gas pedal, and the knee from the middle of that leg (the world).
var gas_ankle: Vector3 = Vector3.ZERO
var knee_way: Vector3 = Vector3.ZERO
## A bike walked by the handlebar, and the side it is on (+1 right of the body, -1 left).
var pushed: Vehicle
var push_side: int = 1
## The body is the viewer's own: it does not lean into its own eyes.
var own: bool = false
## Where the body stands in the world.
var body_world: Vector3 = Vector3.ZERO
var look_yaw: float = 0.0
var look_pitch: float = 0.0
var velocity: Vector3 = Vector3.ZERO
var crouched: bool = false
var hiding: bool = false
## Huddled on the ground in a hiding place.
var huddled: bool = false
## How far down they bend there (0 to 1).
var bend: float = 0.0
## Where the hands are under a thing carried between two (the world: left, right); empty: nothing.
var borne: Array[Vector3] = []
## Hands a scene has on something out there (HandHold), at most one for each side.
var hands_out: Array[HandHold] = []
## The throw button is held down with something throwable in the hand: the arm is cocked back.
var throw_ready: bool = false
## Where the body faces (radians) and how far the head is turned away from it (look minus body).
var body_yaw: float = 0.0
var twist: float = 0.0
## The trunk is bent over what the eyes rest on, so far (radians).
var bent: float = 0.0
## Standing on something (no lean is measured in the air).
var grounded: bool = true
