class_name BikeTyres
extends RepairPoint
## The tyres of one bicycle. Thorns let the air out of both; then the bike only rolls to a stop, and holding E on it
## mends it in three steps seen on the wheels (six seconds together): tape wound tightly over the holes, its edge melted on
## with a lighter, then the pump from the frame. The lighter is whoever's still has gas, or Arman's, who leaves his with
## them: nobody is ever stuck for it. Two at one bike are twice as quick (RepairPoint.assisted). The host owns the state; it is saved with the bike.
## Each step is seen under the hand that does it: the roll goes round one wheel, then the other; the flame goes along the
## tape; every stroke of the pump fills the tyres a little more.

enum State { WHOLE, FLAT, TAPED, SEALED, MENDED }

const NODE_NAME: StringName = &"Tyres"
## What is held for at each state that is not ready: the words, the seconds and the sound.
const PROMPTS: Dictionary[State, String] = {
	State.FLAT: "PROMPT_TYRE_TAPE", State.TAPED: "PROMPT_TYRE_LIGHTER", State.SEALED: "PROMPT_TYRE_PUMP",
}
const SECONDS: Dictionary[State, float] = {State.FLAT: 2.0, State.TAPED: 2.0, State.SEALED: 2.0}
const SOUNDS: Dictionary[State, String] = {State.FLAT: "veh:tape_rip", State.TAPED: "veh:lighter_flick", State.SEALED: "veh:pump_stroke"}
const BEATS: int = 3
## What the hand works with, and how it is turned there.
const TOOLS: Dictionary[State, String] = {
	State.FLAT: "res://game/items/data/models/tape.tscn", State.TAPED: "res://game/items/data/models/lighter.tscn",
}
const NEXT: Dictionary[State, State] = {State.FLAT: State.TAPED, State.TAPED: State.SEALED, State.SEALED: State.MENDED}
## How much of the work is done.
const DONE: Dictionary[State, float] = {State.FLAT: 0.0, State.TAPED: 1.0 / 3.0, State.SEALED: 2.0 / 3.0}
const LOOKS: Dictionary[State, HeroBike.Tyres] = {
	State.WHOLE: HeroBike.Tyres.WHOLE, State.FLAT: HeroBike.Tyres.FLAT, State.TAPED: HeroBike.Tyres.TAPED,
	State.SEALED: HeroBike.Tyres.TAPED, State.MENDED: HeroBike.Tyres.MENDED,
}
## A bike with no air in it loses speed this fast on its own (m/s²).
const ROLL_OUT: float = 2.2
## The flame at the tape: beside the rear wheel, a small light that trembles.
const FLAME_AT: Vector3 = Vector3(0.06, 0.055, 0.0)
## The hand at the rear tyre (the bike's own space): where it begins, and so far it goes round the wheel (radians).
const HAND_AT: Vector3 = Vector3(0.05, 0.345, 0.53)
const WHEEL_RADIUS: float = 0.33
const HAND_FROM: float = -0.5
const HAND_ROUND: float = 1.5
const FLAME: Color = Color(1.0, 0.62, 0.25)
const FLAME_SIZE: Vector2 = Vector2(0.03, 0.07)
const FLAME_RANGE: float = 2.6
const FLAME_ENERGY: float = 1.1
const REACH: Vector3 = Vector3(0.62, 1.12, 2.02)

## Every peer: the state changed.
signal changed(state: State)

var state: State = State.WHOLE
## What shows it.
var look: HeroBike

var _flame: OmniLight3D
## What the hand holds on to at the wheel, with the tool in it.
var _hold: Node3D
var _tools: Dictionary[State, Node3D] = {}
var _wheel_grip: DoorHandle
var _pump_grip: DoorHandle


static func add_to(bike: Vehicle, look_of_it: HeroBike) -> BikeTyres:
	var tyres: BikeTyres = BikeTyres.new()
	tyres.name = NODE_NAME
	tyres.look = look_of_it
	tyres.size = REACH
	tyres.position.y = REACH.y / 2.0
	tyres.assisted = true
	tyres.noise_radius = 6.0
	tyres.kneels = true
	tyres.prompt_key = PROMPTS[State.FLAT]
	bike.add_child(tyres)
	return tyres


func _ready() -> void:
	super()
	_build_hold()
	completed.connect(_on_step_done)
	multiplayer.peer_connected.connect(send_state)
	_show()


## True while it cannot be ridden.
func is_flat() -> bool:
	return PROMPTS.has(state)


## The share of the work done on it (1 when it rides).
func done() -> float:
	return DONE.get(state, 1.0)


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
		_apply_state.rpc(NEXT[state])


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
	interactable().start_over()
	if is_flat():
		interactable().prompt_key = PROMPTS[state]
		seconds = SECONDS[state]
		moves(_work, JobMotion.rhythm(SOUNDS[state], BEATS, 0.04, 0.7))
		interactable().grip = _pump_grip if state == State.SEALED and _pump_grip != null else _wheel_grip
		_work(0.0)


func _build_hold() -> void:
	_hold = Node3D.new()
	_hold.name = "Hold"
	add_child(_hold)
	_wheel_grip = DoorHandle.on(_hold, DoorHandle.Kind.RAIL, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO), true)
	for step: State in TOOLS:
		var tool: Node3D = PsxMaterial.spawn(load(TOOLS[step]) as PackedScene)
		tool.visible = false
		_hold.add_child(tool)
		_tools[step] = tool
	if look != null:
		_pump_grip = look.pump_grip()


## Every peer: what is seen of a step at a share of it.
func _work(share: float) -> void:
	var angle: float = HAND_FROM + HAND_ROUND * share
	_hold.position = HAND_AT - position + Vector3(0.0, cos(angle), -sin(angle)) * WHEEL_RADIUS
	if look == null:
		return
	match state:
		State.FLAT:
			look.show_patches(share >= 0.5, false)
		State.SEALED:
			look.pump(share * BEATS, JobMotion.stroked(share, BEATS))


func _process(_delta: float) -> void:
	var working: bool = is_flat() and motion != null and motion.is_working()
	if look != null:
		look.set_pumping(working and state == State.SEALED)
	for step: State in _tools:
		_tools[step].visible = working and state == step
	_burn(working and state == State.TAPED)


## The flame of the lighter at the edge of the tape, while somebody holds it there.
func _burn(on: bool) -> void:
	if not on:
		if _flame != null:
			_flame.visible = false
		return
	if _flame == null:
		_build_flame()
	_flame.visible = true
	_flame.light_energy = FLAME_ENERGY * randf_range(0.8, 1.0)
	_flame.scale = Vector3(1.0, randf_range(0.8, 1.15), 1.0)


func _build_flame() -> void:
	_flame = OmniLight3D.new()
	_flame.name = "LighterFlame"
	_flame.light_color = FLAME
	_flame.omni_range = FLAME_RANGE
	_flame.light_specular = 0.0
	var tongue: MeshInstance3D = MeshInstance3D.new()
	var card: QuadMesh = QuadMesh.new()
	card.size = FLAME_SIZE
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = FLAME
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	glow.billboard_keep_scale = true
	card.material = glow
	tongue.mesh = card
	tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.add_child(tongue)
	_hold.add_child(_flame)
	_flame.position = FLAME_AT


## Every state by its number, for a save; anything else is WHOLE.
static func state_from(value: Variant) -> State:
	if (value is int or value is float) and int(value) >= State.WHOLE and int(value) <= State.MENDED:
		return int(value) as State
	return State.WHOLE
