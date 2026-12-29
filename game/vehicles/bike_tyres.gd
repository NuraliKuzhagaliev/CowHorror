class_name BikeTyres
extends RepairPoint
## The tyres of one bicycle. Thorns let the air out of both; then the bike only rolls to a stop, and it is mended on
## one's knees, each step seen and heard under the hand that does it:
##  - two thorns are found in the rear wheel by ear: the palm lies on the tyre, the keys for left and right turn the wheel
##    under it, the leak hisses nearer and higher, and is choked when the palm lies on it; kept there, the fingers pull it;
##  - tape is wound tightly over the holes, and the hiss gets thinner; its edge is melted on with a lighter;
##  - the pump from the frame, stroke by stroke, a press each.
## The lighter is whoever's still has gas, or Arman's, who leaves his with them: nobody is ever stuck for it. Two at one
## bike wind and melt twice as quickly (RepairPoint.assisted), and the strokes of both count. The host owns the state; it
## is saved with the bike.

## The numbers are saved: only append (PULLED comes after FLAT, before TAPED).
enum State { WHOLE, FLAT, TAPED, SEALED, MENDED, PULLED }

const NODE_NAME: StringName = &"Tyres"
## What is held for at each state that is not ready: the words, the seconds (INF: the hand itself is the measure) and the sound.
const PROMPTS: Dictionary[State, String] = {
	State.FLAT: "C1_PROMPT_TYRE_FEEL", State.PULLED: "PROMPT_TYRE_TAPE", State.TAPED: "PROMPT_TYRE_LIGHTER", State.SEALED: "PROMPT_TYRE_PUMP",
}
const SECONDS: Dictionary[State, float] = {State.FLAT: INF, State.PULLED: 1.8, State.TAPED: 1.6, State.SEALED: INF}
const FLICKS: int = 3
const PULLS: int = 3
## What the hand works with, and how it is turned there.
const TOOLS: Dictionary[State, String] = {
	State.PULLED: "res://game/items/data/models/tape.tscn", State.TAPED: "res://game/items/data/models/lighter.tscn",
}
const NEXT: Dictionary[State, State] = {
	State.FLAT: State.PULLED, State.PULLED: State.TAPED, State.TAPED: State.SEALED, State.SEALED: State.MENDED,
}
## How much of the work is done.
const DONE: Dictionary[State, float] = {State.FLAT: 0.0, State.PULLED: 0.3, State.TAPED: 0.5, State.SEALED: 0.7}
const LOOKS: Dictionary[State, HeroBike.Tyres] = {
	State.WHOLE: HeroBike.Tyres.WHOLE, State.FLAT: HeroBike.Tyres.FLAT, State.PULLED: HeroBike.Tyres.FLAT, State.TAPED: HeroBike.Tyres.TAPED,
	State.SEALED: HeroBike.Tyres.TAPED, State.MENDED: HeroBike.Tyres.MENDED,
}
## A bike with no air in it loses speed this fast on its own (m/s²).
const ROLL_OUT: float = 2.2

## The strokes of the pump, and how long each takes at least: the fuller the tyre, the heavier the handle (seconds).
const STROKES: int = 6
const STROKE_SECONDS: float = 0.16
const STROKE_HEAVIER: float = 0.03
## After the last thorn and after the last stroke the next thing comes so much later (seconds).
const AFTER_THORNS: float = 1.05
const AFTER_STROKES: float = 0.35
## The pump goes back to the frame when nobody has used it for so long.
const PUMP_WAITS: float = 3.0
## The turn of the wheel is told so often (seconds), and what the holder's keys do.
const TELL_EVERY: float = 1.0 / 15.0
## A hand that has not been heard of for so long is off the wheel.
const FELT_FOR: float = 0.5

## The hand at the rear tyre (the bike's own space): where it begins, and so far it goes round the wheel (radians).
const HAND_AT: Vector3 = Vector3(0.05, 0.345, 0.53)
const WHEEL_RADIUS: float = 0.33
const HAND_FROM: float = -0.5
const HAND_ROUND: float = 1.5
## The palm lies on the side of the tyre, so far from the middle of the wheel; it hovers so far off until it is laid on, and
## comes so far out and up with a thorn between the fingers (metres). The thorns sit in the middle of the tyre.
const PALM_ASIDE: float = 0.03
const PALM_OFF: float = 0.012
const THORN_OUT: float = 0.17
const THORN_UP: float = 0.05
const THORN_RADIUS: float = 0.318
## Listening for it one brings the head near: the field of view, and how long it takes to get there (degrees, seconds).
const LISTENS_FOV: float = 52.0
const LISTENS_IN: float = 0.6
## From the palm to where the eyes rest meanwhile.
const LOOKS_AT: Vector3 = Vector3(0.0, -0.05, -0.1)
## How long the fingers have it (seconds), and how long it falls.
const THORN_HELD: float = 0.95
const THORN_FALLS: float = 0.28
## Rubber under the palm is heard every so many radians of the wheel.
const RUB_EVERY: float = 0.55

## The leak: so near one hears it (metres), and how loud it is when nobody is at the wheel and when the holes are open (dB).
const LEAK_REACH: float = 7.0
const LEAK_UNIT: float = 1.5
const LEAK_ALONE_DB: float = -13.0
const LEAK_TAPED_DB: Vector2 = Vector2(-4.0, -40.0)
const SILENT_DB: float = -60.0

## The flame at the tape: beside the rear wheel, a small light that trembles.
const FLAME_AT: Vector3 = Vector3(0.06, 0.055, 0.0)
const FLAME: Color = Color(1.0, 0.62, 0.25)
const FLAME_TIP: Color = Color(1.0, 0.36, 0.1)
const FLAME_SIZE: Vector2 = Vector2(0.03, 0.07)
const FLAME_TONGUES: int = 4
## A draught bends its tip so far aside (metres).
const FLAME_LEAN: float = 0.075
const FLAME_RANGE: float = 2.6
const FLAME_ENERGY: float = 1.1
const REACH: Vector3 = Vector3(0.62, 1.12, 2.02)

## Every peer: the state changed.
signal changed(state: State)
## Every peer: this many thorns are out of the wheel now, the last of them pulled by this peer.
signal thorn_pulled(out: int, peer: int)

var state: State = State.WHOLE
## What shows it.
var look: HeroBike
## The search for the thorns, while the tyre is flat.
var feel: TyreFeel

var _flame: OmniLight3D
var _tongues: Array[MeshInstance3D] = []
var _draught: Vector3 = Vector3.ZERO
## What the hand holds on to at the wheel, with the tool in it.
var _hold: Node3D
var _tools: Dictionary[State, Node3D] = {}
var _wheel_grip: TyreGrip
## Whoever works at it kneels on this side of the bike (+1 its right).
var _side: float = 1.0
var _listens: float = 0.0
var _listener: Player
var _pump_grip: DoorHandle
var _seed: int = 0
var _thorns: Array[TyreThorn] = []
## Between the fingers now.
var _held_thorn: TyreThorn
var _held_for: float = 0.0
var _leak: AudioStreamPlayer3D
var _leak_choked: AudioStreamPlayer3D
## Every peer: seconds until the hand counts as gone from the wheel; the turn the host last told.
var _felt_left: float = 0.0
var _told_angle: float = 0.0
var _rubbed: float = 0.0
var _tell_clock: float = 0.0
var _is_steering: bool = false
## Host: what the keys of each holder do, the strokes done and asked for, and the seconds until the next step comes.
var _axes: Dictionary[int, float] = {}
var _strokes: int = 0
var _is_stroke_asked: bool = false
var _stroke_wait: float = 0.0
var _next_in: float = -1.0
var _pump_left: float = 0.0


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
	interactable().taken_up.connect(_on_pressed)
	# What is done of a step stays done, also when the step is short.
	interactable().keeps_progress = true
	multiplayer.peer_connected.connect(send_state)
	_show()


## True while it cannot be ridden.
func is_flat() -> bool:
	return PROMPTS.has(state)


## The share of the work done on it (1 when it rides).
func done() -> float:
	match state:
		State.FLAT:
			return DONE[State.PULLED] * (1.0 - float(feel.left()) / TyreFeel.THORNS)
		State.SEALED:
			return lerpf(DONE[State.SEALED], 1.0, float(_strokes) / STROKES)
	return DONE.get(state, 1.0)


## Every peer: somebody's palm is on the wheel now.
func is_felt() -> bool:
	return state == State.FLAT and _felt_left > 0.0


## Host: thorns. A bike that is flat already, or was mended, stays as it is.
func puncture() -> void:
	if multiplayer.is_server() and state == State.WHOLE:
		_apply_state.rpc(State.FLAT, randi())


## Host: puts it in this state at once (a checkpoint, a restart).
func set_to(next: State) -> void:
	if multiplayer.is_server() and next != state:
		_apply_state.rpc(next, randi())


func _on_step_done(_player: Player) -> void:
	if is_flat():
		_apply_state.rpc(NEXT[state], randi())


## `at_seed`: where the thorns are; `out`: which of them are out already (bits).
@rpc("authority", "call_local", "reliable")
func _apply_state(next: State, at_seed: int, out: int = 0) -> void:
	var burst: bool = next == State.FLAT and state == State.WHOLE
	state = next
	_seed = at_seed
	if burst:
		VehSfx.play_at(self, "tyre_hiss", global_position, 0.0, 1.0, 40.0)
	_show()
	for index: int in _thorns.size():
		if out & (1 << index) != 0:
			feel.pull(index)
			_thorns[index].visible = false
	changed.emit(state)


func send_state(peer_id: int) -> void:
	if not multiplayer.is_server() or state == State.WHOLE:
		return
	var out: int = 0
	if state == State.FLAT:
		for index: int in feel.is_out.size():
			out |= int(feel.is_out[index]) << index
	_apply_state.rpc_id(peer_id, state, _seed, out)


func _show() -> void:
	collision_layer = 1 << 2 if is_flat() else 0
	if look != null:
		look.set_tyres(LOOKS[state])
	_axes.clear()
	_strokes = 0
	_is_stroke_asked = false
	_next_in = -1.0
	_felt_left = 0.0
	_set_thorns()
	var use: Interactable = interactable()
	use.start_over()
	use.steers = state == State.FLAT
	use.by_presses = is_flat() and state != State.FLAT
	if not is_flat():
		return
	use.prompt_key = PROMPTS[state]
	seconds = SECONDS[state]
	use.hold_seconds = seconds
	moves(_work, _beats(state))
	use.grip = _pump_grip if state == State.SEALED and _pump_grip != null else _wheel_grip
	_work(0.0)


static func _beats(of: State) -> Array[JobMotion.Beat]:
	match of:
		State.FLAT:
			return [JobMotion.beat(1.0, "thorn_pop")]
		State.PULLED:
			var winds: Array[JobMotion.Beat] = JobMotion.rhythm("tape_pull", PULLS, 0.03, 0.68)
			winds.append(JobMotion.beat(0.97, "tape_tear"))
			return winds
		State.TAPED:
			return JobMotion.rhythm("veh:lighter_flick", FLICKS, 0.04, 0.7)
	var strokes: Array[JobMotion.Beat] = []
	for index: int in STROKES:
		strokes.append(JobMotion.beat((index + 0.12) / STROKES, "pump_push", 0.4 * index, 0.86 + 0.07 * index))
	return strokes


func _build_hold() -> void:
	_hold = Node3D.new()
	_hold.name = "Hold"
	add_child(_hold)
	_wheel_grip = TyreGrip.on_tyre(_hold)
	for step: State in TOOLS:
		var tool: Node3D = PsxMaterial.spawn(load(TOOLS[step]) as PackedScene)
		tool.visible = false
		_hold.add_child(tool)
		_tools[step] = tool
	if look != null:
		_pump_grip = look.pump_grip()


## A place at the tyre at this angle from its top, so far aside from the middle of the wheel (the space of this node).
func _on_the_wheel(angle: float, aside: float) -> Vector3:
	return Vector3(aside * _side, HAND_AT.y - REACH.y / 2.0, HAND_AT.z) + Vector3(0.0, cos(angle), -sin(angle)) * WHEEL_RADIUS


## Every peer: what is seen of a step at a share of it.
func _work(share: float) -> void:
	_wheel_grip.holds = TyreGrip.Holds.PALM if state == State.FLAT else TyreGrip.Holds.ROUND
	if state == State.FLAT:
		_hold.position = _on_the_wheel(HAND_FROM, PALM_ASIDE + PALM_OFF)
	else:
		_hold.position = _on_the_wheel(HAND_FROM + HAND_ROUND * share, HAND_AT.x)
	if look == null:
		return
	match state:
		State.PULLED:
			look.show_patches(share >= 0.5, false)
		State.SEALED:
			look.pump(share * STROKES, share)


func _process(delta: float) -> void:
	var working: bool = is_flat() and motion != null and motion.is_working()
	if not working and not is_felt() and is_flat():
		_turn_to_whoever_kneels()
	_pump_left = PUMP_WAITS if working and state == State.SEALED else maxf(_pump_left - delta, 0.0)
	if look != null:
		look.set_pumping(state == State.SEALED and _pump_left > 0.0)
	for step: State in _tools:
		_tools[step].visible = working and state == step
	_burn(working and state == State.TAPED)
	if state == State.FLAT:
		_steer_own(delta)
		_show_the_search(delta)
	_listen(delta)
	_move_the_thorn(delta)
	_hiss(delta)


# ---- the search for the thorns ----------------------------------------------------------------------------------------

## New thorns for a flat tyre, none for any other.
func _set_thorns() -> void:
	for thorn: TyreThorn in _thorns:
		if is_instance_valid(thorn) and thorn != _held_thorn:
			thorn.queue_free()
	_thorns.clear()
	if state != State.FLAT:
		return
	feel = TyreFeel.new(_seed, HAND_FROM)
	_told_angle = 0.0
	if look == null:
		return
	for angle: float in feel.holes:
		_thorns.append(TyreThorn.stick_into(look.rear_wheel(), angle, THORN_RADIUS))


## The hand comes from the side on which the nearest of them is.
func _turn_to_whoever_kneels() -> void:
	var best: float = 4.0
	for player: Player in Graybox.players(get_tree()):
		var far: float = player.global_position.distance_squared_to(global_position)
		if far < best and player.multiplayer == multiplayer:
			best = far
			_side = _side_of(player)
	_wheel_grip.face(_side)


## The head of the player of this machine comes near to the wheel while they listen to it.
func _listen(delta: float) -> void:
	var own: Player = interactable().own_hand if state == State.FLAT else null
	var near: bool = is_instance_valid(own)
	if near:
		_listener = own
	elif not is_instance_valid(_listener):
		return
	_listens = move_toward(_listens, 1.0 if near else 0.0, delta / LISTENS_IN)
	if near and _listens < 1.0:
		# The eyes come down with the head and rest on the wheel; from then on they are free.
		var eyes: Vector3 = own.view_transform().origin
		var way: Vector3 = to_global(_on_the_wheel(HAND_FROM, 0.0) + LOOKS_AT) - eyes
		var share: float = 1.0 - exp(-9.0 * delta)
		own.set_pitch(lerpf(own.get_pitch(), atan2(way.y, Vector2(way.x, way.z).length()), share))
		own.rotation.y = lerp_angle(own.rotation.y, atan2(-way.x, -way.z), share)
	_listener.fov_override = lerpf(Settings.field_of_view, minf(LISTENS_FOV, Settings.field_of_view), smoothstep(0.0, 1.0, _listens))
	if _listens <= 0.0:
		_listener.fov_override = 0.0
		_listener = null


## The player of this machine turns the wheel with the keys that move them otherwise. The hiss answers at once; the host
## turns its own wheel by the same keys and decides what is found.
func _steer_own(delta: float) -> void:
	var own: Player = interactable().own_hand
	var steers: bool = is_instance_valid(own)
	var axis: float = 0.0
	if steers:
		axis = Input.get_axis(&"move_left", &"move_right") * _side_of(own)
		_felt_left = FELT_FOR
	if multiplayer.is_server():
		if steers:
			_axes[own.get_multiplayer_authority()] = axis
		return
	if steers:
		feel.turn(axis, delta)
		if is_zero_approx(axis):
			feel.angle = lerp_angle(feel.angle, _told_angle, 1.0 - exp(-6.0 * delta))
	_tell_clock -= delta
	if (steers and _tell_clock <= 0.0) or (_is_steering and not steers):
		_tell_clock = TELL_EVERY
		_request_turn.rpc_id(1, axis)
	_is_steering = steers


## Which way the wheel goes for the key to the right: with it, on whichever side of the bike they kneel.
func _side_of(player: Player) -> float:
	return 1.0 if to_local(player.global_position).x >= 0.0 else -1.0


## Host: the keys of a guest whose hand is on it.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _request_turn(axis: float) -> void:
	if not multiplayer.is_server() or not is_finite(axis):
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if interactable().holders().any(func(player: Player) -> bool: return player.get_multiplayer_authority() == sender):
		_axes[sender] = clampf(axis, -1.0, 1.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server() or not is_flat():
		return
	if _next_in >= 0.0:
		_next_in -= delta
		if _next_in < 0.0:
			_apply_state.rpc(NEXT[state], _seed)
		return
	match state:
		State.FLAT:
			_feel(delta)
		State.SEALED:
			_pump(delta)


## Host: the wheel turns under the hands that are on it, and gives up its thorns.
func _feel(delta: float) -> void:
	var hands: Array[Player] = interactable().holders()
	if hands.is_empty():
		if not _axes.is_empty():
			_axes.clear()
			feel.rest()
		return
	var axis: float = 0.0
	for player: Player in hands:
		axis += float(_axes.get(player.get_multiplayer_authority(), 0.0))
	_felt_left = FELT_FOR
	feel.turn(clampf(axis, -1.0, 1.0), delta)
	var found: int = feel.feel(delta) if _held_thorn == null else -1
	if found >= 0:
		# The search of this peer has it out already: the others are told, and here it is shown.
		_apply_thorn.rpc(found, hands[0].get_multiplayer_authority())
		if feel.left() == 0:
			_next_in = AFTER_THORNS
	_tell_clock -= delta
	if _tell_clock <= 0.0:
		_tell_clock = TELL_EVERY
		_apply_turn.rpc(feel.angle)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_turn(angle: float) -> void:
	if is_finite(angle):
		_told_angle = angle
		_felt_left = FELT_FOR


## Every peer: the fingers have closed on it and it comes out, with a pop and a breath of air in the face. The second one
## has a curl of wire on it.
@rpc("authority", "call_local", "reliable")
func _apply_thorn(index: int, peer: int) -> void:
	if state != State.FLAT or index < 0 or index >= _thorns.size():
		return
	feel.pull(index)
	var out: int = TyreFeel.THORNS - feel.left()
	_drop_the_thorn()
	_held_thorn = _thorns[index]
	_held_for = 0.0
	_held_thorn.come_out(_wheel_grip, _side, out == TyreFeel.THORNS)
	WorldSfx.play_at(self, "thorn_pop", _hold.global_position, 0.0, 1.0, 14.0)
	thorn_pulled.emit(out, peer)


func _show_the_search(delta: float) -> void:
	_felt_left = maxf(_felt_left - delta, 0.0)
	if not multiplayer.is_server() and not is_instance_valid(interactable().own_hand):
		feel.angle = lerp_angle(feel.angle, _told_angle, 1.0 - exp(-14.0 * delta))
	if look != null:
		var before: float = -look.rear_wheel().rotation.x
		look.turn_rear(feel.angle)
		_rubbed += absf(wrapf(feel.angle - before, -PI, PI))
	if _rubbed >= RUB_EVERY:
		_rubbed = 0.0
		WorldSfx.play_at(self, "tyre_rub", _hold.global_position, -9.0, 1.0, 9.0)
	if _held_thorn == null:
		_wheel_grip.holds = TyreGrip.Holds.PALM
		_hold.position = _on_the_wheel(HAND_FROM, PALM_ASIDE + (0.0 if is_felt() else PALM_OFF))


## Out of the rubber, up between the fingers, looked at, and let fall.
func _move_the_thorn(delta: float) -> void:
	if _held_thorn == null:
		return
	_held_for += delta
	var way: float = 0.3 * smoothstep(0.0, 0.08, _held_for) + 0.7 * smoothstep(0.1, 0.4, _held_for)
	way *= 1.0 - smoothstep(THORN_HELD - 0.1, THORN_HELD + 0.1, _held_for)
	_wheel_grip.holds = TyreGrip.Holds.PINCH
	_hold.position = _on_the_wheel(HAND_FROM, PALM_ASIDE + THORN_OUT * way) + Vector3.UP * THORN_UP * way
	if _held_for >= THORN_HELD:
		_drop_the_thorn()


func _drop_the_thorn() -> void:
	if _held_thorn != null and is_instance_valid(_held_thorn) and is_inside_tree():
		_held_thorn.fall(get_parent_node_3d(), THORN_FALLS)
	_held_thorn = null


# ---- the leak -----------------------------------------------------------------------------------------------------------

## The air that goes out: by where the palm is while somebody searches, thinner and thinner under the tape, gone when it
## is wound.
func _hiss(delta: float) -> void:
	if not state in [State.FLAT, State.PULLED]:
		if _leak != null and _leak.playing:
			_leak.stop()
			_leak_choked.stop()
		return
	if _leak == null:
		_leak = _make_leak("tyre_leak")
		_leak_choked = _make_leak("tyre_leak_palm")
	var open_db: float = LEAK_ALONE_DB
	var choked_db: float = SILENT_DB
	var pitch: float = 1.0
	if state == State.PULLED:
		var share: float = motion.share if motion != null else 0.0
		open_db = lerpf(LEAK_TAPED_DB.x, LEAK_TAPED_DB.y, share)
		pitch = lerpf(1.0, 1.35, share)
	elif is_felt() and feel.left() > 0 and _held_thorn == null:
		var near: float = feel.gap(feel.holes[feel.nearest()])
		var is_choked: bool = feel.is_under_palm()
		open_db = TyreFeel.hiss_db(near) if not is_choked else SILENT_DB * 0.6
		choked_db = TyreFeel.CHOKED_DB if is_choked else SILENT_DB
		pitch = TyreFeel.hiss_pitch(near)
	elif _held_thorn != null:
		open_db = 0.0
		pitch = 1.1
	var follow: float = 1.0 - exp(-22.0 * delta)
	for pair: Array in [[_leak, open_db], [_leak_choked, choked_db]]:
		var speaker: AudioStreamPlayer3D = pair[0]
		speaker.volume_db = lerpf(speaker.volume_db, float(pair[1]), follow)
		speaker.pitch_scale = lerpf(speaker.pitch_scale, pitch, follow)
		if not speaker.playing:
			speaker.play(randf() * 2.0)


func _make_leak(sound: String) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.name = sound.to_pascal_case()
	speaker.stream = AiSfx.loop(sound)
	speaker.volume_db = SILENT_DB
	speaker.unit_size = LEAK_UNIT
	speaker.max_distance = LEAK_REACH
	speaker.bus = Settings.BUS_SFX
	add_child(speaker)
	speaker.position = HAND_AT - Vector3(0.0, REACH.y / 2.0, 0.0) + Vector3(0.0, WHEEL_RADIUS, 0.0)
	return speaker


# ---- the pump ----------------------------------------------------------------------------------------------------------

## Host: a press of the button. Pressed too early it is kept for the moment the handle is up again.
func _on_pressed(player: Player) -> void:
	var is_near: bool = Interactable.gap_to(self, player.global_position) <= Interactable.MAX_HOLD_DISTANCE
	if is_near and state == State.SEALED and _next_in < 0.0 and check(player):
		_is_stroke_asked = true


func _pump(delta: float) -> void:
	_stroke_wait = maxf(_stroke_wait - delta, 0.0)
	if not _is_stroke_asked or _stroke_wait > 0.0:
		return
	_is_stroke_asked = false
	_strokes += 1
	_stroke_wait = STROKE_SECONDS + STROKE_HEAVIER * _strokes
	# The share goes out to everybody with it (Interactable); a full one would end the hold by itself.
	interactable().progress = minf(float(_strokes) / STROKES, 0.999)
	if _strokes >= STROKES:
		_next_in = AFTER_STROKES


## The least time the strokes of one pair of hands take (seconds).
static func quickest_pumping() -> float:
	var all: float = AFTER_STROKES
	for stroke: int in range(1, STROKES):
		all += STROKE_SECONDS + STROKE_HEAVIER * stroke
	return all


# ---- the flame ----------------------------------------------------------------------------------------------------------

## Every peer: a draught of air bends the flame (the world, 0 to 1 long).
func draught(way: Vector3) -> void:
	_draught = way


## The flame of the lighter at the edge of the tape, while somebody holds it there.
func _burn(on: bool) -> void:
	if not on:
		if _flame != null:
			_flame.visible = false
		return
	if _flame == null:
		_build_flame()
	_flame.visible = true
	_flame.light_energy = FLAME_ENERGY * randf_range(0.8, 1.0) * (1.0 - 0.35 * _draught.length())
	var tall: float = randf_range(0.85, 1.1)
	var aside: Vector3 = _flame.global_basis.inverse() * _draught * FLAME_LEAN
	for index: int in _tongues.size():
		var up: float = float(index) / (_tongues.size() - 1)
		_tongues[index].position = Vector3(0.0, FLAME_SIZE.y * up * tall * (1.0 - 0.55 * _draught.length()), 0.0) + aside * up * up


## Small squares one above the other, narrower and redder towards the tip.
func _build_flame() -> void:
	_flame = OmniLight3D.new()
	_flame.name = "LighterFlame"
	_flame.light_color = FLAME
	_flame.omni_range = FLAME_RANGE
	_flame.light_specular = 0.0
	for index: int in FLAME_TONGUES:
		var up: float = float(index) / (FLAME_TONGUES - 1)
		var card: QuadMesh = QuadMesh.new()
		card.size = Vector2(FLAME_SIZE.x * lerpf(1.0, 0.35, up), FLAME_SIZE.y / FLAME_TONGUES * 1.5)
		var glow: StandardMaterial3D = StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = FLAME.lerp(FLAME_TIP, up)
		glow.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		glow.billboard_keep_scale = true
		card.material = glow
		var tongue: MeshInstance3D = MeshInstance3D.new()
		tongue.mesh = card
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame.add_child(tongue)
		_tongues.append(tongue)
	_hold.add_child(_flame)
	_flame.position = FLAME_AT


## Every state by its number, for a save; anything else is WHOLE.
static func state_from(value: Variant) -> State:
	if (value is int or value is float) and int(value) >= State.WHOLE and int(value) <= State.PULLED:
		return int(value) as State
	return State.WHOLE
