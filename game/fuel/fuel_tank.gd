class_name FuelTank
extends Node
## A vehicle's tank (docs/story/NEW_MECHANICS.md M13.1). A child of the `Vehicle` (`vehicle.fuel`).
## The host owns the litres: it burns them (`burn`), pours into them (`add`) and tells everybody (every second and on a
## change above 0.05 L). Clients only show what they were told.

## The tank ran dry (litres reached zero while `floor_litres` was 0). Host only.
signal emptied
## The litres changed (every peer; for the dash).
signal changed(litres: float)

const SYNC_STEP: float = 0.05
const SYNC_EVERY: float = 1.0

@export var capacity: float = 60.0
@export var litres: float = 0.0
## Where the level keeps the tank from emptying (the chase keeps 0.05 L so the stall happens at the village sign).
var floor_litres: float = 0.0

var _sent: float = -1.0
var _clock: float = 0.0
var _was_empty: bool = false


## Pours in `amount` litres. Returns what did not fit (0 when all went in).
func add(amount: float) -> float:
	if amount <= 0.0 or not is_finite(amount):
		return 0.0
	var room: float = maxf(capacity - litres, 0.0)
	var poured: float = minf(amount, room)
	litres += poured
	if poured > 0.0:
		_was_empty = false
		_sync(true)
	return amount - poured


## Burns `amount` litres (host). The tank never goes below `floor_litres`; reaching 0 emits `emptied` once.
## Returns true while there is fuel left.
func burn(amount: float) -> bool:
	if amount <= 0.0 or not is_finite(amount):
		return litres > 0.0
	litres = maxf(litres - amount, floor_litres)
	if litres <= 0.0 and not _was_empty:
		_was_empty = true
		emptied.emit()
	return litres > 0.0


func is_empty() -> bool:
	return litres <= 0.0


func fraction() -> float:
	return clampf(litres / maxf(capacity, 0.001), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if not is_inside_tree() or not multiplayer.is_server():
		return
	_clock += delta
	_sync(_clock >= SYNC_EVERY)


func _sync(force: bool) -> void:
	if not is_inside_tree() or not multiplayer.is_server():
		return
	if force or absf(litres - _sent) > SYNC_STEP:
		_clock = 0.0
		if absf(litres - _sent) > 0.0001:
			_sent = litres
			_apply_litres.rpc(litres)


func send_state(peer_id: int) -> void:
	_apply_litres.rpc_id(peer_id, litres)


@rpc("any_peer", "call_local", "reliable")
func _apply_litres(value: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if (sender == 0 or sender == 1) and is_finite(value):
		litres = clampf(value, 0.0, capacity)
		changed.emit(litres)


func get_state() -> Dictionary:
	return {"litres": litres}


## Host only (a checkpoint reload).
func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("litres", litres)
	if multiplayer.is_server() and (saved is float or saved is int) and is_finite(float(saved)):
		litres = clampf(float(saved), 0.0, capacity)
		_was_empty = litres <= 0.0
		_sent = -1.0
		_sync(true)
