class_name YardGate
extends StaticBody3D
## The gate of the farm, under a padlock that only the farmer's ring opens (docs/story/SCRIPT_2026-12-22.md): somebody
## runs ahead with the key and holds the lock while the others bring the truck. The host decides.

signal opened

const WIDTH: float = 6.0
const HOLD_SECONDS: float = 3.0
const LOCK_NOISE: float = 12.0
const OPEN_ANGLE: float = deg_to_rad(95.0)
const OPEN_SECONDS: float = 1.1

var is_open: bool = false
## Host: whether it is time (before that the lock is left alone).
var may_open: Callable = Callable()
var lock_point: RepairPoint

var _leaves: Array[MeshInstance3D] = []
var _padlock: Node3D


static func create(level: Node3D, farm: Node3D) -> YardGate:
	var gate: YardGate = YardGate.new()
	gate.name = "Gate"
	var middle: Vector3 = SteppeKit.marker(farm, "marker_gate_lock") * Vector3(1.0, 0.0, 1.0) + Vector3(0.4, 0.0, 0.0)
	gate.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), middle)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(WIDTH, 2.2, 0.15)
	shape.shape = box
	shape.position.y = 1.1
	gate.add_child(shape)
	for side: float in [-1.0, 1.0]:
		var leaf: MeshInstance3D = FarmsteadKit.take(farm, "farm_gate_left" if side < 0.0 else "farm_gate_right")
		# A leaf runs from its hinge along +X: from each post towards the middle.
		leaf.position.x = WIDTH / 2.0 * side
		gate.add_child(leaf)
		gate._leaves.append(leaf)
	gate._padlock = farm.find_child("prop_gate_padlock", true, false) as Node3D
	gate.lock_point = gate._make_lock()
	level.add_child(gate)
	gate._show()
	return gate


func _make_lock() -> RepairPoint:
	var point: RepairPoint = RepairPoint.new()
	point.name = "Padlock"
	point.prompt_key = "F2_PROMPT_PADLOCK"
	point.seconds = HOLD_SECONDS
	point.noise_radius = LOCK_NOISE
	point.size = Vector3(1.2, 1.0, 0.7)
	point.position = Vector3(0.0, 1.0, 0.0)
	point.needs_in_slots = N2Items.data("pickup_keys")
	point.needs_message = "F2_MSG_PADLOCK"
	point.may_start = _may_start
	point.completed.connect(func(_player: Player) -> void: open())
	add_child(point)
	return point


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)


func _may_start(player: Player) -> bool:
	if not may_open.is_valid() or bool(may_open.call()):
		return true
	player.show_message("F2_MSG_PADLOCK_LATER")
	return false


## Host only.
func open() -> void:
	if multiplayer.is_server() and not is_open:
		_apply_open.rpc(true, true)


func get_state() -> Dictionary:
	return {"open": is_open}


## Host only (a checkpoint reload).
func set_state(state: Dictionary) -> void:
	if multiplayer.is_server():
		_apply_open.rpc(str(state.get("open", false)) == "true", false)


func _send_state(peer: int) -> void:
	if multiplayer.is_server() and is_open:
		_apply_open.rpc_id(peer, true, false)


@rpc("authority", "call_local", "reliable")
func _apply_open(value: bool, live: bool) -> void:
	is_open = value
	_show()
	if not live:
		return
	Sfx.play_at(self, "slam_metal", global_position + Vector3.UP, -2.0, 1.2, 30.0)
	var tween: Tween = create_tween().set_parallel()
	for index: int in _leaves.size():
		var rests: float = _leaves[index].rotation.y
		_leaves[index].rotation.y = _shut_yaw(index)
		tween.tween_property(_leaves[index], "rotation:y", rests, OPEN_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	opened.emit()


func _show() -> void:
	collision_layer = 0 if is_open else 1
	lock_point.collision_layer = 0 if is_open else VehicleParts.LAYER
	_padlock.visible = not is_open
	for index: int in _leaves.size():
		# Outwards, off the farm: the truck never catches a leaf.
		_leaves[index].rotation.y = _shut_yaw(index) + (OPEN_ANGLE * (-1.0 if index == 0 else 1.0) if is_open else 0.0)


func _shut_yaw(index: int) -> float:
	return 0.0 if index == 0 else PI
