class_name TorchContact
extends RefCounted
## The bad contact of every flashlight (the script of 2026-12-25 v23): now and then the beam sinks to a glimmer and stays
## there until it is shaken for a moment. The less charge is left, the more often it sinks and the longer it takes. Plain
## numbers, no nodes: `Flashlight` has one on every peer. When it sinks and when it comes back is the owner's word.

## Seconds of light from one sinking to the next, and seconds of shaking, for an empty (x) and a full (y) flashlight.
const SINKS_EVERY: Vector2 = Vector2(13.0, 38.0)
const SHAKE_SECONDS: Vector2 = Vector2(3.4, 1.5)
const SPREAD: float = 0.2
const LOWEST: float = 0.1
const SINK_SPEED: float = 0.16
## Back in contact it flashes brighter than usual, and calms down.
const FLASH: float = 1.35
const CALM_SPEED: float = 0.9

## 1 a good contact, LOWEST hardly any light.
var glow: float = 1.0
var is_sinking: bool = false
var shaken: float = 0.0
var until_next: float = SINKS_EVERY.y


static func shake_needed(charge: float) -> float:
	return lerpf(SHAKE_SECONDS.x, SHAKE_SECONDS.y, clampf(charge, 0.0, 1.0))


## `often` below 1: this make of flashlight sinks more often.
func plan(charge: float, often: float = 1.0) -> void:
	until_next = lerpf(SINKS_EVERY.x, SINKS_EVERY.y, clampf(charge, 0.0, 1.0)) * randf_range(1.0 - SPREAD, 1.0 + SPREAD) * often


## Owner, while it shines: true when the beam begins to sink now.
func wears_out(delta: float) -> bool:
	if is_sinking:
		return false
	until_next -= delta
	return until_next <= 0.0


## Owner: true when it has been shaken enough.
func is_mended(delta: float, charge: float) -> bool:
	if not is_sinking:
		return false
	shaken += delta
	return shaken >= shake_needed(charge)


func sink() -> void:
	is_sinking = true
	shaken = 0.0


func mend() -> void:
	is_sinking = false
	shaken = 0.0
	glow = FLASH


## Every peer, every frame it shines.
func tick(delta: float, is_shaking: bool) -> void:
	if not is_sinking:
		glow = move_toward(glow, 1.0, delta * CALM_SPEED)
		return
	glow = move_toward(glow, LOWEST, delta * SINK_SPEED)
	if is_shaking and randf() < 0.35:
		glow = maxf(glow, LOWEST + 0.3)
