class_name Ch5Gate
extends Node3D
## P14, the electric gate (docs/chapters/ch5_mechanics.md section 5): a button on a post beside the
## gatehouse lifts the shell's `Gate` for 20 s. The host runs the timer; every peer moves the gate.

signal opened(first_time: bool)

const BUTTON_OFFSET: Vector3 = Vector3(-3.0, 0.0, 0.0)
const SENSOR_HALF: Vector2 = Vector2(3.0, 2.0)

var state: Ch5Rules.GateState = Ch5Rules.GateState.CLOSED
var left: float = 0.0
## Once the chase starts the gate stays open for good.
var locked_open: bool = false
## Set by the controller: the car runs (CP5.1 reached).
var car_ready: bool = false
var active: bool = false
var gate_shell: Node3D

var _button: Interactable
var _base_y: float = 0.0
var _beeps: int = 0
var _was_opened_before: bool = false


func _ready() -> void:
	add_to_group(&"stateful")
	var post: StaticBody3D = Ch5World.prop_body(self, "ButtonPost", Vector3(0.4, 1.2, 0.4), FarmLayout.GATEHOUSE_CENTRE + BUTTON_OFFSET + Vector3(0.0, 0.6, 0.0), Color(0.3, 0.3, 0.3))
	Ch5World.box(post, Vector3(0.22, 0.22, 0.12), Vector3(0.0, 0.45, 0.22), Color(0.9, 0.1, 0.1), false, false)
	_button = Ch5World.interactable(post, "", Interactable.Kind.TAP)
	_button.interacted.connect(_on_button)
	multiplayer.peer_connected.connect(_send_state)
	if gate_shell != null:
		_base_y = gate_shell.position.y
	_refresh()


func _process(delta: float) -> void:
	if state == Ch5Rules.GateState.OPENING or state == Ch5Rules.GateState.CLOSING:
		if not multiplayer.is_server():
			left = maxf(left - delta, 0.0)
	_move_shell()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not active:
		return
	var before: int = int(state)
	var result: Dictionary = Ch5Rules.gate_tick(state, left, delta, _is_blocked(), locked_open)
	state = result["state"] as Ch5Rules.GateState
	left = float(result["left"])
	if state == Ch5Rules.GateState.OPEN and left <= Ch5Rules.GATE_WARN_SECONDS and left > 0.0 and ceili(left) != _beeps:
		_beeps = ceili(left)
		NoiseSystem.report(FarmLayout.GATE_CENTRE, Ch5Rules.GATE_BUZZER_RADIUS, NoiseSystem.Kind.ITEM)
		_beep.rpc()
	if int(state) != before:
		_push()


## Whether somebody stands in the gate's way (the safety sensor keeps it open).
func _is_blocked() -> bool:
	var centre: Vector3 = FarmLayout.GATE_CENTRE
	for group: StringName in [&"players", &"vehicles"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node3D = node as Node3D
			if absf(body.global_position.x - centre.x) < SENSOR_HALF.x and absf(body.global_position.z - centre.z) < SENSOR_HALF.y:
				return true
	return false


## Host only: the button.
func _on_button(player: Player) -> void:
	if not multiplayer.is_server() or not active:
		return
	var press: Ch5Rules.Press = Ch5Rules.gate_press(car_ready, state, left)
	match press:
		Ch5Rules.Press.REFUSED:
			player.show_message("C5_MSG_GATE_CAR_FIRST")
		Ch5Rules.Press.OPENED:
			state = Ch5Rules.GateState.OPENING
			left = Ch5Rules.GATE_MOVE_SECONDS
			_beeps = 0
			NoiseSystem.report(FarmLayout.GATE_CENTRE, Ch5Rules.GATE_MOTOR_RADIUS, NoiseSystem.Kind.ENGINE, player.get_multiplayer_authority())
			var first: bool = not _was_opened_before
			_was_opened_before = true
			_push()
			opened.emit(first)
		Ch5Rules.Press.EXTENDED:
			left = Ch5Rules.GATE_OPEN_SECONDS
			_beeps = 0
			_push()


## Host only: the chase begins, the gate stays open.
func lock_open() -> void:
	if not multiplayer.is_server():
		return
	locked_open = true
	if state != Ch5Rules.GateState.OPEN:
		state = Ch5Rules.GateState.OPENING
		left = Ch5Rules.GATE_MOVE_SECONDS
	_push()


func _push() -> void:
	_apply.rpc(int(state), left, locked_open)


@rpc("authority", "call_local", "reliable")
func _apply(new_state: int, seconds: float, locked: bool) -> void:
	state = clampi(new_state, 0, Ch5Rules.GateState.CLOSING) as Ch5Rules.GateState
	left = seconds
	locked_open = locked
	_refresh()
	if state == Ch5Rules.GateState.OPENING:
		Sfx.play_at(self, "slam_metal", FarmLayout.GATE_CENTRE, -6.0, 0.5, 40.0)


@rpc("authority", "call_local", "unreliable")
func _beep() -> void:
	Sfx.play_at(self, "click", FarmLayout.GATE_CENTRE + Vector3.UP * 2.0, 6.0, 2.0, 30.0)


func _refresh() -> void:
	if _button != null:
		_button.prompt_key = "C5_PROMPT_GATE_BUTTON" if active else ""


func _move_shell() -> void:
	if gate_shell == null:
		return
	gate_shell.position.y = _base_y + Ch5Rules.GATE_LIFT * Ch5Rules.gate_openness(state, left)


func get_state() -> Dictionary:
	return {"locked_open": locked_open}


func set_state(saved: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	state = Ch5Rules.GateState.CLOSED
	left = 0.0
	locked_open = bool(saved.get("locked_open", false))
	if locked_open:
		state = Ch5Rules.GateState.OPEN
		left = Ch5Rules.GATE_OPEN_SECONDS
	_push()


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply.rpc_id(peer_id, int(state), left, locked_open)
