class_name BikeTyres
extends RepairPoint
## The tyres of one bicycle. Thorns let the air out of both; then the bike only rolls to a stop, and holding E on it
## mends it in three steps seen on the wheels: tape over the holes, the lighter to melt the tape on, the pump from the
## frame. Two at one bike are twice as quick (RepairPoint.assisted). The host owns the state; it is saved with the bike.

enum State { WHOLE, FLAT, TAPED, SEALED, MENDED }

const NODE_NAME: StringName = &"Tyres"
## What is held for at each state that is not ready: the words, the seconds and the sound.
const PROMPTS: Dictionary[State, String] = {
	State.FLAT: "PROMPT_TYRE_TAPE", State.TAPED: "PROMPT_TYRE_LIGHTER", State.SEALED: "PROMPT_TYRE_PUMP",
}
const SECONDS: Dictionary[State, float] = {State.FLAT: 2.6, State.TAPED: 2.0, State.SEALED: 3.0}
const SOUNDS: Dictionary[State, String] = {State.FLAT: "tape_rip", State.TAPED: "lighter_flick", State.SEALED: "pump_stroke"}
const LOOKS: Dictionary[State, HeroBike.Tyres] = {
	State.WHOLE: HeroBike.Tyres.WHOLE, State.FLAT: HeroBike.Tyres.FLAT, State.TAPED: HeroBike.Tyres.TAPED,
	State.SEALED: HeroBike.Tyres.TAPED, State.MENDED: HeroBike.Tyres.MENDED,
}
## A bike with no air in it loses speed this fast on its own (m/s²).
const ROLL_OUT: float = 2.2
const REACH: Vector3 = Vector3(0.62, 1.12, 2.02)
const FLAME_AT: Vector3 = Vector3(0.22, 0.32, 0.5)
const FLAME: Color = Color(1.0, 0.62, 0.25)

## Every peer: the state changed.
signal changed(state: State)

var state: State = State.WHOLE
## What shows it.
var look: HeroBike

var _flame: OmniLight3D


static func add_to(bike: Vehicle, look_of_it: HeroBike) -> BikeTyres:
	var tyres: BikeTyres = BikeTyres.new()
	tyres.name = NODE_NAME
	tyres.look = look_of_it
	tyres.size = REACH
	tyres.position.y = REACH.y / 2.0
	tyres.assisted = true
	tyres.noise_radius = 6.0
	tyres.noise_every = 0.62
	tyres.prompt_key = PROMPTS[State.FLAT]
	bike.add_child(tyres)
	return tyres


func _ready() -> void:
	super()
	completed.connect(_on_step_done)
	multiplayer.peer_connected.connect(send_state)
	_flame = OmniLight3D.new()
	_flame.position = FLAME_AT - position
	_flame.light_color = FLAME
	_flame.omni_range = 1.6
	_flame.visible = false
	add_child(_flame)
	_show()


## True while it cannot be ridden.
func is_flat() -> bool:
	return PROMPTS.has(state)


## Host: thorns. A bike that is flat already, or was mended, stays as it is.
func puncture() -> void:
	if multiplayer.is_server() and state == State.WHOLE:
		_apply_state.rpc(State.FLAT)


## Host: puts it in this state at once (a checkpoint, a restart).
func set_to(next: State) -> void:
	if multiplayer.is_server() and next != state:
		_apply_state.rpc(next)


func _on_step_done(_player: Player) -> void:
	if is_flat():
		_apply_state.rpc((state + 1) as State)


@rpc("authority", "call_local", "reliable")
func _apply_state(next: State) -> void:
	var burst: bool = next == State.FLAT and state == State.WHOLE
	state = next
	if burst:
		VehSfx.play_at(self, "tyre_hiss", global_position, 0.0, 1.0, 40.0)
	_show()
	changed.emit(state)


func send_state(peer_id: int) -> void:
	if multiplayer.is_server() and state != State.WHOLE:
		_apply_state.rpc_id(peer_id, state)


func _show() -> void:
	collision_layer = 1 << 2 if is_flat() else 0
	if look != null:
		look.set_tyres(LOOKS[state])
	if is_flat():
		interactable().prompt_key = PROMPTS[state]
		seconds = SECONDS[state]
		step_sound = SOUNDS[state]


func _process(_delta: float) -> void:
	var working: bool = is_flat() and interactable().progress > 0.0
	if look != null:
		look.set_pumping(working and state == State.SEALED)
	_flame.visible = working and state == State.TAPED
	if _flame.visible:
		_flame.light_energy = randf_range(0.5, 0.9)


## Every state by its number, for a save; anything else is WHOLE.
static func state_from(value: Variant) -> State:
	if (value is int or value is float) and int(value) >= State.WHOLE and int(value) <= State.MENDED:
		return int(value) as State
	return State.WHOLE
