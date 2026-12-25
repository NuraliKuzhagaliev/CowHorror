class_name CamState
extends RefCounted
## The camcorder's own state: battery, zoom step, NightShot (docs/story/NEW_MECHANICS.md M2.1). Pure numbers; the host
## owns one in `TapeLog` and tells everybody the result.

## Seconds of recording a full battery lasts.
const RECORD_SECONDS: float = 1200.0
## Viewfinder up and idle drains at this fraction of the recording rate; NightShot adds another quarter.
const IDLE_DRAIN: float = 0.25
const NIGHT_DRAIN: float = 0.25
## Charging in a running car or on the powered desk dock: +1 % per second.
const CHARGE_PER_SECOND: float = 0.01
## The story leads the battery (there are none to find on the maps): use alone never empties it.
const LOWEST_BATTERY: float = 0.1
## NightShot has a charge of its own: seconds from full to empty, from empty to full, and the rest it needs when it ran
## quite empty. Under NIGHT_LEAST it does not start.
const NIGHT_SECONDS: float = 24.0
const NIGHT_REFILL: float = 40.0
const NIGHT_REST: float = 7.0
const NIGHT_LEAST: float = 0.06

var battery: float = 1.0
var zoom_index: int = 0
var night_shot: bool = false
var viewfinder_up: bool = false
var recording: bool = false
var night_charge: float = 1.0
var night_rest: float = 0.0


## Battery used per second of real time, as a fraction of the recording rate (1.0 = recording).
func drain_rate() -> float:
	var rate: float = 0.0
	if recording:
		rate = 1.0
	elif viewfinder_up:
		rate = IDLE_DRAIN
	if night_shot and (recording or viewfinder_up):
		rate += NIGHT_DRAIN
	return rate


## Runs `delta` seconds of use; returns true when the battery just ran out.
func tick(delta: float) -> bool:
	if battery <= 0.0:
		return false
	battery = maxf(battery - drain_rate() * delta / RECORD_SECONDS, minf(battery, LOWEST_BATTERY))
	return battery <= 0.0


func can_see_by_night() -> bool:
	return night_rest <= 0.0 and night_charge >= NIGHT_LEAST and not is_empty()


## Every peer: `delta` seconds of NightShot or of its rest; true when it just ran out.
func tick_night(delta: float) -> bool:
	if night_shot and viewfinder_up:
		night_charge = maxf(night_charge - delta / NIGHT_SECONDS, 0.0)
		if night_charge > 0.0:
			return false
		night_shot = false
		night_rest = NIGHT_REST
		return true
	if night_rest > 0.0:
		night_rest = maxf(night_rest - delta, 0.0)
	else:
		night_charge = minf(night_charge + delta / NIGHT_REFILL, 1.0)
	return false


func charge(delta: float) -> void:
	battery = minf(battery + CHARGE_PER_SECOND * delta, 1.0)


func is_empty() -> bool:
	return battery <= 0.0


func zoom() -> float:
	return ClipScorer.ZOOM_STEPS[zoom_index]


## Moves the zoom by `direction` steps (+1 in, -1 out); false at the ends.
func step_zoom(direction: int) -> bool:
	var next: int = zoom_index + signi(direction)
	if next < 0 or next >= ClipScorer.ZOOM_STEPS.size():
		return false
	zoom_index = next
	return true


func set_zoom_index(index: int) -> bool:
	if index < 0 or index >= ClipScorer.ZOOM_STEPS.size():
		return false
	zoom_index = index
	return true
