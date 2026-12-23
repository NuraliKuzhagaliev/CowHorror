class_name TowerPower
extends Node
## The power of the forestry tower (docs/story/NEW_MECHANICS.md M17): ON at the start, CUT by the story, RESTORED when the three
## panels are thrown together. After RESTORED it never fails again. The host decides, every peer follows.
## The floodlights (`lamps`) show while the power is on; the `LightFearZone`s registered with `add_zone` are active
## exactly while it is on, so the cow never enters the light (and runs from it when it comes back).

signal state_changed(state: int)

enum State { ON, CUT, RESTORED }

var state: State = State.ON
## The lamps this power feeds (floodlights, cabin lamps): shown when ON or RESTORED, dark when CUT.
var lamps: Array[Light3D] = []
var _zones: Array[LightFearZone] = []


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)


## Host: whoever comes into the running game.
func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer_id, state)


## Host only: the lights go out (only from ON).
func cut() -> void:
	if multiplayer.is_server() and state == State.ON:
		_apply_state.rpc(State.CUT)


## Host only: the lights come back for good (only from CUT).
func restore() -> void:
	if multiplayer.is_server() and state == State.CUT:
		_apply_state.rpc(State.RESTORED)


## True while the lamps burn.
func is_powered() -> bool:
	return state != State.CUT


## A zone that follows the power: active while it burns.
func add_zone(zone: LightFearZone) -> void:
	_zones.append(zone)
	zone.active = is_powered()


@rpc("authority", "call_local", "reliable")
func _apply_state(new_state: int) -> void:
	state = new_state as State
	_follow_state()
	state_changed.emit(state)


func _follow_state() -> void:
	for lamp: Light3D in lamps:
		if is_instance_valid(lamp):
			lamp.visible = is_powered()
	for zone: LightFearZone in _zones:
		if is_instance_valid(zone):
			zone.active = is_powered()


func get_state() -> Dictionary:
	return {"state": int(state)}


## Host: a reload puts the power back as it was (never RESTORED -> CUT: restored power is for good).
func set_state(saved: Dictionary) -> void:
	var wanted: Variant = saved.get("state", State.ON)
	if not (wanted is int or wanted is float) or int(wanted) < 0 or int(wanted) >= State.size():
		return
	if state == State.RESTORED and int(wanted) != State.RESTORED:
		return
	if multiplayer.is_server():
		_apply_state.rpc(int(wanted))
