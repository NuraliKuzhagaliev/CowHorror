class_name BarnDoorLeaf
extends Node3D
## One leaf of the big barn doors (P6). It swings shut as the push fills; once shut it is barred for
## good. The node is the hinge; `side` +1 is the left leaf (reaches towards +X), -1 the right one.

signal latched_changed(is_latched: bool)

const WIDTH: float = 2.2
const HEIGHT: float = 3.2
const THICK: float = 0.25
const OPEN_DEGREES: float = 80.0
const SWING_SPEED: float = 6.0

@export var side: float = 1.0

var is_latched: bool = false
var push: PushInteractable

var _angle: float = deg_to_rad(OPEN_DEGREES)


func _ready() -> void:
	add_to_group(&"stateful")
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.position = Vector3(side * WIDTH / 2.0, HEIGHT / 2.0, 0.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(WIDTH, HEIGHT, THICK)
	shape.shape = box
	body.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = box.size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.4, 0.27, 0.15)
	box_mesh.material = paint
	mesh.mesh = box_mesh
	body.add_child(mesh)
	push = PushInteractable.new()
	push.name = "Interactable"
	push.prompt_key = "C3_PROMPT_PUSH"
	body.add_child(push)
	add_child(body)
	push.pushed.connect(_on_pushed)
	multiplayer.peer_connected.connect(_send_state)
	_angle = _target_angle()
	rotation.y = side * _angle


func _process(delta: float) -> void:
	_angle = move_toward(_angle, _target_angle(), SWING_SPEED * delta * deg_to_rad(OPEN_DEGREES) / 2.0)
	rotation.y = side * _angle


func _target_angle() -> float:
	return deg_to_rad(OPEN_DEGREES) * (1.0 - clampf(push.progress, 0.0, 1.0))


## Host only: Zorka hits the doors from outside.
func slam() -> void:
	if not multiplayer.is_server():
		return
	_apply_slam.rpc()
	push.apply_slam()


func get_state() -> Dictionary:
	return {"latched": is_latched}


func set_state(state: Dictionary) -> void:
	_apply_latched.rpc(str(state.get("latched", false)) == "true")


func _on_pushed() -> void:
	_apply_latched.rpc(true)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and is_latched:
		_apply_latched.rpc_id(peer_id, true)


@rpc("authority", "call_local", "reliable")
func _apply_latched(latched: bool) -> void:
	if latched:
		push.finish()
		Sfx.play_at(self, "slam_wood", global_position + Vector3(side * WIDTH / 2.0, 1.0, 0.0), 0.0, 0.8, 40.0)
	else:
		push.is_done = false
		push.progress = 0.0
		push.prompt_key = "C3_PROMPT_PUSH"
	var changed: bool = latched != is_latched
	is_latched = latched
	if changed:
		latched_changed.emit(latched)


@rpc("authority", "call_local", "reliable")
func _apply_slam() -> void:
	Sfx.play_at(self, "slam_wood", global_position + Vector3(side * WIDTH / 2.0, 1.2, -1.0), 3.0, 0.6, 60.0)
	Vfx.burst(self, global_position + Vector3(side * WIDTH / 2.0, 1.5, 0.4), Color(0.6, 0.5, 0.4, 0.8), 14, 2.0, 0.08, 2.0, 0.8)
