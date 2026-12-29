class_name BikeTyres
extends RepairPoint
## The tyres of one bicycle. Thorns let the air out of both; then the bike only rolls to a stop, and holding E on it for six
## seconds mends it, seen and heard under the hand that does it: tape is wound tightly over the holes and the hiss gets
## thinner, then the pump from the frame fills them, stroke by stroke. Two at one bike are twice as quick
## (RepairPoint.assisted), and what is done stays done when the hand lets go. The host owns the state; it is saved with the bike.

## The numbers are saved. 3 and 5 are in older saves only (`state_from`).
enum State { WHOLE = 0, FLAT = 1, TAPED = 2, MENDED = 4 }

const NODE_NAME: StringName = &"Tyres"
## The whole work (seconds), and the share of it after which the tape is on and the pump begins.
const SECONDS: float = 6.0
const TAPE_SHARE: float = 0.5
const PROMPTS: Dictionary[State, String] = {State.FLAT: "PROMPT_TYRE_TAPE", State.TAPED: "PROMPT_TYRE_PUMP"}
const LOOKS: Dictionary[State, HeroBike.Tyres] = {
	State.WHOLE: HeroBike.Tyres.WHOLE, State.FLAT: HeroBike.Tyres.FLAT, State.TAPED: HeroBike.Tyres.TAPED, State.MENDED: HeroBike.Tyres.MENDED,
}
## Turns of the tape round the wheel, and strokes of the pump.
const PULLS: int = 3
const STROKES: int = 6
const TAPE: PackedScene = preload("res://game/items/data/models/tape.tscn")
## A bike with no air in it loses speed this fast on its own (m/s²).
const ROLL_OUT: float = 2.2
## The pump goes back to the frame when nobody has used it for so long (seconds).
const PUMP_WAITS: float = 3.0

## The hand at the rear tyre (the bike's own space): where it begins, and so far it goes round the wheel (radians).
const HAND_AT: Vector3 = Vector3(0.05, 0.345, 0.53)
const WHEEL_RADIUS: float = 0.33
const HAND_FROM: float = -0.5
const HAND_ROUND: float = 1.5

## The leak: so near one hears it (metres); how loud it is with the holes open and when the tape is all but on (dB).
const LEAK_REACH: float = 7.0
const LEAK_UNIT: float = 1.5
const LEAK_ALONE_DB: float = -13.0
const LEAK_TAPED_DB: Vector2 = Vector2(-4.0, -40.0)
const SILENT_DB: float = -60.0
const REACH: Vector3 = Vector3(0.62, 1.12, 2.02)

## Every peer: the state changed.
signal changed(state: State)

var state: State = State.WHOLE
## What shows it.
var look: HeroBike

## What the hand holds on to at the wheel, with the roll of tape in it.
var _hold: Node3D
var _roll: Node3D
var _wheel_grip: DoorHandle
var _pump_grip: DoorHandle
## Whoever works at it kneels on this side of the bike (+1 its right).
var _side: float = 1.0
var _leak: AudioStreamPlayer3D
var _pump_left: float = 0.0


static func add_to(bike: Vehicle, look_of_it: HeroBike) -> BikeTyres:
	var tyres: BikeTyres = BikeTyres.new()
	tyres.name = NODE_NAME
	tyres.look = look_of_it
	tyres.size = REACH
	tyres.position.y = REACH.y / 2.0
	tyres.seconds = SECONDS
	tyres.assisted = true
	tyres.noise_radius = 6.0
	tyres.kneels = true
	tyres.prompt_key = PROMPTS[State.FLAT]
	bike.add_child(tyres)
	return tyres


func _ready() -> void:
	super()
	_build_hold()
	moves(_work, _beats())
	completed.connect(func(_player: Player) -> void: _finish())
	multiplayer.peer_connected.connect(send_state)
	_show()


## True while it cannot be ridden.
func is_flat() -> bool:
	return PROMPTS.has(state)


## The share of the work done on it (1 when it rides).
func done() -> float:
	return interactable().progress if is_flat() else 1.0


## Host: thorns. A bike that is flat already, or was mended, stays as it is.
func puncture() -> void:
	if multiplayer.is_server() and state == State.WHOLE:
		_apply_state.rpc(State.FLAT)


## Host: puts it in this state at once (a checkpoint, a restart).
func set_to(next: State) -> void:
	if multiplayer.is_server() and next != state:
		_apply_state.rpc(next)


func _finish() -> void:
	if is_flat():
		_apply_state.rpc(State.MENDED)


@rpc("authority", "call_local", "reliable")
func _apply_state(next: State) -> void:
	if next == State.FLAT and state == State.WHOLE:
		VehSfx.play_at(self, "tyre_hiss", global_position, 0.0, 1.0, 40.0)
	state = next
	_show()
	changed.emit(state)


func send_state(peer_id: int) -> void:
	if multiplayer.is_server() and state != State.WHOLE:
		_apply_state.rpc_id(peer_id, state)


func _physics_process(delta: float) -> void:
	super(delta)
	if multiplayer.is_server() and state == State.FLAT and interactable().progress >= TAPE_SHARE:
		# The hand goes on with the pump without letting go.
		_apply_state.rpc(State.TAPED)


func _show() -> void:
	collision_layer = 1 << 2 if is_flat() else 0
	if look != null:
		look.set_tyres(LOOKS[state])
	var use: Interactable = interactable()
	if state != State.TAPED:
		start_over()
	elif use.progress < TAPE_SHARE:
		# From a save, or for whoever joins now: the tape is on, and nobody hears it wound.
		use.progress = TAPE_SHARE
		motion.share = TAPE_SHARE
	if not is_flat():
		return
	use.prompt_key = PROMPTS[state]
	use.grip = _pump_grip if state == State.TAPED and _pump_grip != null else _wheel_grip
	_work(motion.share)


static func _beats() -> Array[JobMotion.Beat]:
	var beats: Array[JobMotion.Beat] = JobMotion.rhythm("tape_pull", PULLS, 0.02, 0.35)
	beats.append(JobMotion.beat(TAPE_SHARE - 0.02, "tape_tear"))
	for index: int in STROKES:
		beats.append(JobMotion.beat(lerpf(TAPE_SHARE, 1.0, (index + 0.12) / STROKES), "pump_push", 0.4 * index, 0.86 + 0.07 * index))
	return beats


func _build_hold() -> void:
	_hold = Node3D.new()
	_hold.name = "Hold"
	add_child(_hold)
	_wheel_grip = DoorHandle.on(_hold, DoorHandle.Kind.RAIL, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO), true)
	_roll = PsxMaterial.spawn(TAPE)
	_roll.visible = false
	_hold.add_child(_roll)
	if look != null:
		_pump_grip = look.pump_grip()


## A place at the tyre at this angle from its top (the space of this node).
func _on_the_wheel(angle: float) -> Vector3:
	return Vector3(HAND_AT.x * _side, HAND_AT.y - REACH.y / 2.0, HAND_AT.z) + Vector3(0.0, cos(angle), -sin(angle)) * WHEEL_RADIUS


## The share of the winding and of the pumping at a share of the whole.
static func _wound(share: float) -> float:
	return clampf(share / TAPE_SHARE, 0.0, 1.0)


static func _pumped(share: float) -> float:
	return clampf((share - TAPE_SHARE) / (1.0 - TAPE_SHARE), 0.0, 1.0)


## Every peer: what is seen of the work at a share of it.
func _work(share: float) -> void:
	_hold.position = _on_the_wheel(HAND_FROM + HAND_ROUND * _wound(share))
	if look == null:
		return
	if state == State.FLAT:
		look.show_patches(_wound(share) >= 0.5, false)
	elif state == State.TAPED:
		look.pump(_pumped(share) * STROKES, _pumped(share))


func _process(delta: float) -> void:
	var working: bool = is_flat() and motion.is_working()
	if not working and is_flat():
		_turn_to_whoever_kneels()
	_pump_left = PUMP_WAITS if working and state == State.TAPED else maxf(_pump_left - delta, 0.0)
	if look != null:
		look.set_pumping(state == State.TAPED and _pump_left > 0.0)
	_roll.visible = working and state == State.FLAT
	_hiss(delta)


## The hand comes from the side on which the nearest of them is.
func _turn_to_whoever_kneels() -> void:
	var best: float = 4.0
	for player: Player in Graybox.players(get_tree()):
		var far: float = player.global_position.distance_squared_to(global_position)
		if far < best and player.multiplayer == multiplayer:
			best = far
			_side = 1.0 if to_local(player.global_position).x >= 0.0 else -1.0
	_wheel_grip.basis = Basis(Vector3.UP, PI / 2.0 * _side)


## The air that goes out: thinner and thinner under the tape, gone when it is wound.
func _hiss(delta: float) -> void:
	if state != State.FLAT:
		if _leak != null and _leak.playing:
			_leak.stop()
		return
	if _leak == null:
		_leak = _make_leak()
	var is_begun: bool = motion.share > 0.0
	var loud: float = lerpf(LEAK_TAPED_DB.x, LEAK_TAPED_DB.y, _wound(motion.share)) if is_begun else LEAK_ALONE_DB
	var follow: float = 1.0 - exp(-22.0 * delta)
	_leak.volume_db = lerpf(_leak.volume_db, loud, follow)
	_leak.pitch_scale = lerpf(_leak.pitch_scale, lerpf(1.0, 1.35, _wound(motion.share)), follow)
	if not _leak.playing:
		_leak.play(randf() * 2.0)


func _make_leak() -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.name = "TyreLeak"
	speaker.stream = AiSfx.loop("tyre_leak")
	speaker.volume_db = SILENT_DB
	speaker.unit_size = LEAK_UNIT
	speaker.max_distance = LEAK_REACH
	speaker.bus = Settings.BUS_SFX
	add_child(speaker)
	speaker.position = HAND_AT - Vector3(0.0, REACH.y / 2.0, 0.0) + Vector3(0.0, WHEEL_RADIUS, 0.0)
	return speaker


## Every state by its number, for a save. In older ones the repair had more steps: 3 (the tape melted on) waits for the
## pump, 5 (the thorns pulled) for the tape. Anything else is WHOLE.
static func state_from(value: Variant) -> State:
	if not (value is int or value is float):
		return State.WHOLE
	match int(value):
		State.FLAT, 5:
			return State.FLAT
		State.TAPED, 3:
			return State.TAPED
		State.MENDED:
			return State.MENDED
	return State.WHOLE
