class_name FusePanel
extends StaticBody3D
## One of the three fuse panels of the forest line (docs/story/NEW_MECHANICS.md M15.1): a latch (`is_open`), a main switch
## (`is_on`) and a time relay (`relay_left` seconds). It is built in code on every peer, deterministically, and decided
## on the host. Group `fuse_panels`. `LineSync` watches all panels of a level.
##
## Parts, each its own small body with an `Interactable`: the door (tap: open or close), the main switch behind it
## (hold 0.5 s: throw it ON, only when the door is open) and the relay dial on the front (tap: set the time, or stop a
## running relay). The lamps run on the panel's own battery: red = off, amber = a relay runs, green = on.

signal opened_changed(open: bool)
signal switched(panel: FusePanel, on: bool)
signal relay_changed(left: float)

const GROUP: StringName = &"fuse_panels"
const SWITCH_HOLD_SECONDS: float = 0.5
const LATCH_NOISE: float = 6.0
const SWITCH_NOISE: float = 10.0
const TICK_NOISE: float = 3.0
const ARC_NOISE: float = 30.0
## A request counts only from a player this close.
const MAX_REACH: float = Interactable.MAX_HOLD_DISTANCE + 0.5
const DOOR_OPEN_DEGREES: float = 110.0
const SIZE: Vector3 = Vector3(0.9, 1.3, 0.28)
const BODY_COLOUR: Color = Color(0.3, 0.36, 0.33)
const DOOR_COLOUR: Color = Color(0.42, 0.49, 0.44)
const SWITCH_COLOUR: Color = Color(0.75, 0.2, 0.15)
const LAMP_OFF: Color = Color(0.12, 0.05, 0.05)
const RED: Color = Color(1.0, 0.15, 0.1)
const AMBER: Color = Color(1.0, 0.7, 0.1)
const GREEN: Color = Color(0.2, 1.0, 0.3)

## The letter on the panel and on the wall diagram.
@export var label: String = "A"

var is_open: bool = false
var is_on: bool = false
## Seconds until the running relay throws the switch (0 = no relay running).
var relay_left: float = 0.0
## What the relay was set to (0 when none runs).
var relay_total: float = 0.0
## Seconds the breaker stays dead after a trip (this panel's copy of the line's reset).
var reset_left: float = 0.0

var _door: StaticBody3D
var _switch: StaticBody3D
var _dial: StaticBody3D
var _lamps: Array[MeshInstance3D] = []
var _readout: Label3D
var _latch_prompt: Interactable
var _door_tween: Tween
var _tick_clock: float = 0.0
var _sync_clock: float = 0.0
var _ui: FuseDialUi


## A panel placed in a level (the kiosk builder of chapter 4 uses it): `yaw_degrees` turns its front.
static func build(parent: Node, panel_name: String, letter: String, at: Vector3, yaw_degrees: float = 0.0) -> FusePanel:
	var panel: FusePanel = FusePanel.new()
	panel.name = panel_name
	panel.label = letter
	panel.position = at
	panel.rotation_degrees.y = yaw_degrees
	parent.add_child(panel)
	return panel


func _ready() -> void:
	collision_layer = 1
	add_to_group(GROUP)
	add_to_group(&"stateful")
	_build()
	multiplayer.peer_connected.connect(_send_state)
	if multiplayer.is_server():
		(_door.get_node(^"Interactable") as Interactable).interacted.connect(_on_latch)
		(_switch.get_node(^"Interactable") as Interactable).interacted.connect(_on_switch)
		(_dial.get_node(^"Interactable") as Interactable).interacted.connect(_on_dial)
	_refresh()


## Host: whoever comes into the running game.
func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	if is_open:
		_apply_open.rpc_id(peer_id, true)
	if is_on:
		_apply_finished.rpc_id(peer_id)
	elif relay_left > 0.0:
		_apply_relay.rpc_id(peer_id, relay_total, relay_left)


func _physics_process(delta: float) -> void:
	reset_left = maxf(reset_left - delta, 0.0)
	if relay_left > 0.0:
		_tick_relay(delta)


func _process(_delta: float) -> void:
	_refresh_readout()


## The line this panel belongs to, or null.
func line() -> LineSync:
	return LineSync.of(get_tree())


## Host: this panel is turned ON now (a hand or the relay), if it can be.
func throw_on() -> bool:
	if not multiplayer.is_server() or is_on:
		return false
	var sync: LineSync = line()
	if sync != null and not sync.can_throw():
		return false
	_apply_on.rpc(true)
	if sync != null:
		sync.panel_switched_on(self)
	return true


## Host: the line tripped; every relay and switch is cleared and the breaker rests for `reset_seconds`.
func trip(reset_seconds: float) -> void:
	_apply_trip.rpc(reset_seconds, is_on)


## Host: the line is up; relays are cleared, the switches stay on.
func finish(solved: bool) -> void:
	if relay_left > 0.0:
		_apply_relay.rpc(0.0, 0.0)
	if solved:
		_apply_finished.rpc()


## Seconds of a running relay as a short text for the readout and the dial: "143", or "--".
static func readout_text(left: float) -> String:
	return "--" if left <= 0.0 else str(ceili(left))


func _tick_relay(delta: float) -> void:
	relay_left = TimeRelay.step(relay_left, delta)
	_tick_clock += delta
	if _tick_clock >= 1.0:
		_tick_clock = 0.0
		WalkieSfx.play_at(self, "relay_tick", global_position, -14.0, 8.0)
		if multiplayer.is_server():
			NoiseSystem.report(global_position, TICK_NOISE, NoiseSystem.Kind.ITEM)
	if not multiplayer.is_server():
		return
	_sync_clock += delta
	if _sync_clock >= 1.0 and relay_left > 0.0:
		_sync_clock = 0.0
		_apply_relay_left.rpc(relay_left)
	if relay_left <= 0.0:
		relay_total = 0.0
		_apply_relay.rpc(0.0, 0.0)
		throw_on()


# ---- the three interactions (host) ----------------------------------------------------------------

func _on_latch(_player: Player) -> void:
	NoiseSystem.report(global_position, LATCH_NOISE, NoiseSystem.Kind.DOOR)
	_apply_open.rpc(not is_open)


func _on_switch(player: Player) -> void:
	var sync: LineSync = line()
	if not is_open:
		player.show_message("PANEL_MSG_OPEN_FIRST")
	elif is_on:
		player.show_message("PANEL_MSG_ALREADY_ON")
	elif reset_left > 0.0 or (sync != null and not sync.can_throw()):
		player.show_message("PANEL_MSG_RESET")
	else:
		throw_on()


func _on_dial(player: Player) -> void:
	if is_on:
		player.show_message("PANEL_MSG_ALREADY_ON")
	elif reset_left > 0.0:
		player.show_message("PANEL_MSG_RESET")
	elif relay_left > 0.0:
		_apply_relay.rpc(0.0, 0.0)
	elif player.is_multiplayer_authority():
		_open_ui(player)
	else:
		_open_dial_for.rpc_id(player.get_multiplayer_authority())


@rpc("authority", "call_remote", "reliable")
func _open_dial_for() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			_open_ui(node as Player)


func _open_ui(player: Player) -> void:
	if _ui != null:
		return
	_ui = FuseDialUi.new()
	_ui.setup(self, player)
	get_tree().root.add_child(_ui)
	_ui.tree_exited.connect(func() -> void: _ui = null)


## A player (through the dial) sets and starts the relay: `seconds` in steps of 5 between 10 and 240.
func ask_relay(seconds: float) -> void:
	request_relay.rpc_id(1, seconds)


static func valid_seconds(seconds: float) -> bool:
	return is_finite(seconds) and seconds >= TimeRelay.MIN_SECONDS and seconds <= TimeRelay.MAX_SECONDS and is_zero_approx(fmod(seconds, TimeRelay.STEP_SECONDS))


@rpc("any_peer", "call_local", "reliable")
func request_relay(seconds: float) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var player: Player = WalkieHub.player_of(get_tree(), 1 if sender == 0 else sender)
	if player == null or player.is_dead or player.global_position.distance_to(global_position) > MAX_REACH:
		return
	if not valid_seconds(seconds) or is_on or relay_left > 0.0:
		return
	var sync: LineSync = line()
	if reset_left > 0.0 or (sync != null and not sync.can_throw()):
		player.show_message("PANEL_MSG_RESET")
		return
	_apply_relay.rpc(seconds, seconds)


# ---- state, on every peer --------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_open(open: bool) -> void:
	is_open = open
	WalkieSfx.play_at(self, "switch_clack", global_position, -10.0, 12.0)
	_swing_door()
	_refresh()
	opened_changed.emit(open)


@rpc("authority", "call_local", "reliable")
func _apply_on(on: bool) -> void:
	is_on = on
	if on:
		relay_left = 0.0
		relay_total = 0.0
		Sfx.play_at(self, "slam_metal", global_position, -4.0, 0.8, 22.0)
		WalkieSfx.play_at(self, "switch_clack", global_position, 2.0, 28.0)
		if multiplayer.is_server():
			NoiseSystem.report(global_position, SWITCH_NOISE, NoiseSystem.Kind.ITEM)
	_refresh()
	switched.emit(self, on)


@rpc("authority", "call_local", "reliable")
func _apply_relay(total: float, left: float) -> void:
	relay_total = total
	relay_left = left
	_tick_clock = 0.0
	_sync_clock = 0.0
	_refresh()
	relay_changed.emit(left)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_relay_left(left: float) -> void:
	if relay_left > 0.0:
		relay_left = left


@rpc("authority", "call_local", "reliable")
func _apply_trip(reset_seconds: float, was_on: bool) -> void:
	is_on = false
	relay_left = 0.0
	relay_total = 0.0
	reset_left = reset_seconds
	if was_on:
		WalkieSfx.play_at(self, "arc", global_position, 4.0, 60.0)
		Vfx.burst(self, global_position + Vector3.UP * 0.9, Color(0.7, 0.85, 1.0), 26, 5.0, 0.05)
		Vfx.flash(self, global_position + Vector3.UP * 0.9, Color(0.7, 0.85, 1.0), 6.0, 8.0, 0.2)
		if multiplayer.is_server():
			NoiseSystem.report(global_position, ARC_NOISE, NoiseSystem.Kind.ITEM)
	else:
		WalkieSfx.play_at(self, "trip_buzz", global_position, -8.0, 14.0)
	_refresh()
	switched.emit(self, false)


@rpc("authority", "call_local", "reliable")
func _apply_finished() -> void:
	is_on = true
	relay_left = 0.0
	_refresh()


# ---- saving ---------------------------------------------------------------------------------------

## What a checkpoint stores: the latch and the switch. Relays and a half-done sync are not kept.
func get_state() -> Dictionary:
	return {"open": is_open, "on": is_on}


func set_state(saved: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved_open: Variant = saved.get("open", false)
	var saved_on: Variant = saved.get("on", false)
	var open: bool = saved_open is bool and saved_open
	var on: bool = saved_on is bool and saved_on
	_apply_relay.rpc(0.0, 0.0)
	if open != is_open:
		_apply_open.rpc(open)
	if on != is_on:
		if on:
			_apply_finished.rpc()
		else:
			_apply_on.rpc(false)


# ---- the look ---------------------------------------------------------------------------------------

func _build() -> void:
	Graybox.add_parts(self, SIZE, BODY_COLOUR)
	# The door is hinged on its left edge and swings towards the viewer.
	_door = StaticBody3D.new()
	_door.name = "Door"
	_door.collision_layer = 1
	_door.position = Vector3(-SIZE.x / 2.0, 0.0, SIZE.z / 2.0 + 0.02)
	var leaf: Node3D = Node3D.new()
	leaf.name = "Leaf"
	_door.add_child(leaf)
	Graybox.add_parts(leaf, Vector3(SIZE.x - 0.04, SIZE.y - 0.06, 0.04), DOOR_COLOUR)
	leaf.position = Vector3((SIZE.x - 0.04) / 2.0, 0.0, 0.0)
	var handle: MeshInstance3D = Graybox.visual(leaf, Vector3(0.05, 0.16, 0.05), Vector3((SIZE.x - 0.04) / 2.0 - 0.1, 0.0, 0.05), Color(0.7, 0.7, 0.66))
	handle.name = "Handle"
	_latch_prompt = Graybox.add_interactable(_door, "PANEL_PROMPT_OPEN")
	add_child(_door)
	# The main switch sits inside, behind the door.
	_switch = StaticBody3D.new()
	_switch.name = "Switch"
	_switch.collision_layer = 1
	_switch.position = Vector3(0.0, -0.1, SIZE.z / 2.0 - 0.02)
	Graybox.add_parts(_switch, Vector3(0.22, 0.36, 0.12), SWITCH_COLOUR)
	var switch_interactable: Interactable = Graybox.add_interactable(_switch, "PANEL_PROMPT_SWITCH")
	switch_interactable.kind = Interactable.Kind.HOLD
	switch_interactable.hold_seconds = SWITCH_HOLD_SECONDS
	add_child(_switch)
	# The relay dial is on the front, on the right of the door, with its readout above it.
	_dial = StaticBody3D.new()
	_dial.name = "Dial"
	_dial.collision_layer = 1
	_dial.position = Vector3(SIZE.x / 2.0 + 0.2, 0.05, SIZE.z / 2.0)
	Graybox.add_parts(_dial, Vector3(0.3, 0.34, 0.1), Color(0.14, 0.14, 0.16))
	Graybox.add_interactable(_dial, "PANEL_PROMPT_RELAY")
	add_child(_dial)
	_readout = Graybox.label(_dial, "--", Vector3(0.0, 0.02, 0.06), 40)
	_readout.name = "Readout"
	_readout.modulate = AMBER
	# Three lamps above the door and the letter.
	for index: int in 3:
		var lamp: MeshInstance3D = Graybox.visual(self, Vector3(0.12, 0.12, 0.04), Vector3(-0.2 + index * 0.2, SIZE.y / 2.0 - 0.14, SIZE.z / 2.0 + 0.03), LAMP_OFF, true)
		lamp.name = "Lamp%d" % index
		_lamps.append(lamp)
	var letter: Label3D = Graybox.label(self, label, Vector3(0.0, SIZE.y / 2.0 + 0.2, 0.0), 96)
	letter.name = "Letter"
	letter.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func _swing_door() -> void:
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween()
	_door_tween.tween_property(_door, "rotation_degrees:y", -DOOR_OPEN_DEGREES if is_open else 0.0, 0.3)


func _refresh() -> void:
	if _latch_prompt == null:
		return
	_latch_prompt.prompt_key = "PANEL_PROMPT_CLOSE" if is_open else "PANEL_PROMPT_OPEN"
	(_dial.get_node(^"Interactable") as Interactable).prompt_key = "PANEL_PROMPT_RELAY_STOP" if relay_left > 0.0 else "PANEL_PROMPT_RELAY"
	_set_lamp(0, RED if (not is_on and relay_left <= 0.0) else LAMP_OFF)
	_set_lamp(1, AMBER if relay_left > 0.0 else LAMP_OFF)
	_set_lamp(2, GREEN if is_on else LAMP_OFF)
	var lever: MeshInstance3D = _switch.get_node(^"Mesh") as MeshInstance3D
	lever.material_override = Graybox.material(Color(0.2, 0.7, 0.3) if is_on else SWITCH_COLOUR)
	_refresh_readout()


func _set_lamp(index: int, colour: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamps[index].material_override = material


func _refresh_readout() -> void:
	if _readout != null:
		_readout.text = readout_text(relay_left)
		_readout.modulate = AMBER if relay_left > 0.0 else Color(0.5, 0.5, 0.5)


## The lamp that is lit, for tests and the dial: "off", "relay" or "on".
func lamp_state() -> String:
	if is_on:
		return "on"
	return "relay" if relay_left > 0.0 else "off"
