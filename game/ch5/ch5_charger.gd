class_name Ch5Charger
extends StaticBody3D
## P13, the battery charger in the machinery shed (docs/chapters/ch5_mechanics.md section 2).
## The battery goes in, the charge counts only while it sits in a powered charger, and the hum is
## a 25 m noise every second. Everything is decided on the host; each change sends the whole state.

signal charged_changed

const BATTERY: ItemData = preload("res://game/items/data/car_battery.tres")
const SEND_EVERY: float = 0.5

var battery_in: bool = false
var powered: bool = false
var charge: float = 0.0
var required: float = 0.0
var charged: bool = false
## True in chapter 5 only; the prompts are empty before.
var active: bool = false
## The battery item (a WorldItem of the Ch5 node); set by the controller.
var battery_item: WorldItem

var _socket: Interactable
var _switch: Interactable
var _lamp: Label3D
var _bar: MeshInstance3D
var _battery_look: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _noise_clock: float = 0.0
var _send_clock: float = 0.0


func _ready() -> void:
	add_to_group(&"stateful")
	collision_layer = Ch5World.PROP_LAYER
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var bounds: BoxShape3D = BoxShape3D.new()
	bounds.size = Vector3(1.0, 0.9, 0.6)
	shape.shape = bounds
	shape.position.y = 0.45
	add_child(shape)
	var table: MeshInstance3D = Ch5World.box(self, Vector3(1.0, 0.9, 0.6), Vector3(0.0, 0.45, 0.0), Color(0.25, 0.3, 0.25), false) as MeshInstance3D
	table.name = "Table"
	_battery_look = Ch5World.box(self, Vector3(0.32, 0.22, 0.18), Vector3(-0.2, 1.01, 0.0), Color(0.1, 0.1, 0.12), false) as MeshInstance3D
	_battery_look.visible = false
	_bar = Ch5World.box(self, Vector3(0.9, 0.08, 0.04), Vector3(0.0, 1.6, 0.31), Color(0.9, 0.2, 0.1), false, false) as MeshInstance3D
	_lamp = Label3D.new()
	_lamp.position = Vector3(0.0, 1.35, 0.32)
	_lamp.font_size = 64
	_lamp.pixel_size = 0.004
	_lamp.no_depth_test = false
	add_child(_lamp)
	_socket = Ch5World.interactable(self, "", Interactable.Kind.TAP)
	var plug: StaticBody3D = Ch5World.prop_body(self, "Switch", Vector3(0.25, 0.25, 0.2), Vector3(0.32, 1.05, 0.0), Color(0.7, 0.1, 0.1))
	_switch = Ch5World.interactable(plug, "", Interactable.Kind.TAP)
	_socket.interacted.connect(_on_socket)
	_switch.interacted.connect(_on_switch)
	multiplayer.peer_connected.connect(_send_state)
	_refresh()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not active:
		return
	var running: bool = battery_in and powered and not charged
	if not running:
		return
	charge = Ch5Rules.charge_step(charge, required, delta, running)
	_noise_clock -= delta
	if _noise_clock <= 0.0:
		_noise_clock = Ch5Rules.CHARGER_NOISE_EVERY
		NoiseSystem.report(global_position, Ch5Rules.CHARGER_NOISE_RADIUS, NoiseSystem.Kind.ENGINE)
	var done: bool = charge >= required
	_send_clock -= delta
	if done or _send_clock <= 0.0:
		_send_clock = SEND_EVERY
		_push(done)


func is_charging() -> bool:
	return battery_in and powered and not charged


func progress() -> float:
	return clampf(charge / required, 0.0, 1.0) if required > 0.0 else 0.0


## Host only: the battery goes in or comes out.
func _on_socket(player: Player) -> void:
	if not multiplayer.is_server() or not active:
		return
	if battery_in:
		_take_out()
		return
	var item: WorldItem = player.inventory.find_item(BATTERY)
	if item == null:
		player.show_message("C5_MSG_NEED_BATTERY")
		return
	item._apply_consumed.rpc()
	if required <= 0.0:
		required = Ch5Rules.holdout_seconds(Ch5World.team_size(get_tree()))
	battery_in = true
	powered = true
	_push(false)


func _take_out() -> void:
	battery_in = false
	_push(false)
	if battery_item != null:
		battery_item.release(global_position + global_basis.z * 0.9 + Vector3.UP * 0.5, Vector3.ZERO)


func _on_switch(_player: Player) -> void:
	if not multiplayer.is_server() or not active or not battery_in or charged:
		return
	powered = not powered
	_push(false)


func _push(done: bool) -> void:
	_apply.rpc(battery_in, powered, required if done else charge, required, charged or done)


@rpc("authority", "call_local", "reliable")
func _apply(inside: bool, on: bool, seconds: float, needed: float, finished: bool) -> void:
	var was_charged: bool = charged
	battery_in = inside
	powered = on
	charge = seconds
	required = needed
	charged = finished
	_refresh()
	if charged and not was_charged:
		Sfx.play_at(self, "switch", global_position, 2.0, 0.6, 40.0)
		charged_changed.emit()


func _refresh() -> void:
	if _socket == null:
		return
	_socket.prompt_key = "" if not active else ("C5_PROMPT_BATTERY_OUT" if battery_in else "C5_PROMPT_BATTERY_IN")
	var switch_text: String = "C5_PROMPT_SWITCH_OFF" if powered else "C5_PROMPT_SWITCH_ON"
	_switch.prompt_key = "" if (not active or not battery_in or charged) else switch_text
	_battery_look.visible = battery_in
	var share: float = progress()
	_bar.scale.x = maxf(share, 0.02)
	_bar.position.x = -0.45 * (1.0 - maxf(share, 0.02))
	var colour: Color = Color(0.2, 0.9, 0.3) if charged else (Color(0.95, 0.75, 0.1) if is_charging() else Color(0.9, 0.2, 0.1))
	((_bar.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = colour
	var label: String = "%d %%" % int(round(share * 100.0))
	if battery_in and not powered and not charged:
		label += "  ||"
	_lamp.text = label if battery_in else "--"
	_lamp.modulate = colour
	_update_hum()


func _update_hum() -> void:
	if _hum == null:
		_hum = Sfx.make_loop("generator", self, -4.0, 40.0)
	if _hum == null:
		return
	if is_charging() and not _hum.playing:
		_hum.play()
	elif not is_charging() and _hum.playing:
		_hum.stop()


func get_state() -> Dictionary:
	return {"battery_in": battery_in, "powered": powered, "charge": charge, "required": required, "charged": charged}


func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	battery_in = bool(state.get("battery_in", false))
	powered = bool(state.get("powered", false))
	charge = maxf(float(state.get("charge", 0.0)), 0.0)
	required = maxf(float(state.get("required", 0.0)), 0.0)
	charged = bool(state.get("charged", false))
	_push(false)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply.rpc_id(peer_id, battery_in, powered, charge, required, charged)
