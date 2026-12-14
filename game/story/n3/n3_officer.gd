class_name N3Officer
extends ScriptedMover
## One of the two police officers of the post (graybox: a capsule with a cap, no model yet). The host walks him along
## a path (ScriptedMover), tells everybody when he dies, and keeps his state for the checkpoint. E talks to him.

signal talked(officer: N3Officer, by: Player)
signal died(officer: N3Officer)

const HEIGHT: float = 1.8
const RADIUS: float = 0.3
const UNIFORM: Color = Color(0.15, 0.22, 0.38)
const CAP: Color = Color(0.1, 0.12, 0.2)
const FALL_SECONDS: float = 0.7

## Translation key of his name (the subtitle speaker).
@export var speaker_key: String = ""

var is_alive: bool = true
var filmable: Filmable

var _solid: StaticBody3D
var _look: Node3D
var _interactable: Interactable


func _ready() -> void:
	super()
	add_to_group(&"stateful")
	add_to_group(&"officers")
	_look = Node3D.new()
	_look.name = "Look"
	add_child(_look)
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	body.mesh = capsule
	body.material_override = Graybox.material(UNIFORM)
	body.position.y = HEIGHT / 2.0
	_look.add_child(body)
	Graybox.visual(_look, Vector3(0.64, 0.16, 0.7), Vector3(0.0, HEIGHT + 0.02, -0.05), CAP)
	_solid = StaticBody3D.new()
	_solid.name = "Solid"
	_solid.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var cylinder: CapsuleShape3D = CapsuleShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = HEIGHT
	shape.shape = cylinder
	shape.position.y = HEIGHT / 2.0
	_solid.add_child(shape)
	add_child(_solid)
	_interactable = Graybox.add_interactable(_solid, "N3_PROMPT_TALK")
	_interactable.interacted.connect(_on_talk)
	filmable = Filmable.new()
	filmable.name = "Filmable"
	filmable.category = Filmable.Category.REMAINS
	filmable.height = 0.6
	filmable.active = false
	add_child(filmable)
	multiplayer.peer_connected.connect(_send_state)


func _on_talk(player: Player) -> void:
	if multiplayer.is_server() and is_alive:
		talked.emit(self, player)


## Host: he dies here (the cow got him). Everybody sees him fall.
func kill() -> void:
	if multiplayer.is_server() and is_alive:
		_apply_dead.rpc()
		died.emit(self)


func get_state() -> Dictionary:
	return {"alive": is_alive, "at": [position.x, position.y, position.z], "yaw": rotation.y}


## Host (a checkpoint restore): an officer is alive and where the checkpoint had him.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var at: Variant = state.get("at")
	var where: Vector3 = position
	if at is Array and (at as Array).size() == 3:
		where = Vector3(float((at as Array)[0]), float((at as Array)[1]), float((at as Array)[2]))
	_apply_reset.rpc(where, float(state.get("yaw", rotation.y)))


@rpc("authority", "call_local", "reliable")
func _apply_reset(where: Vector3, yaw: float) -> void:
	is_alive = true
	is_moving = false
	_look.rotation = Vector3.ZERO
	_look.position = Vector3.ZERO
	_solid.collision_layer = 1
	filmable.active = false
	transform = Transform3D(Basis.from_euler(Vector3(0.0, yaw, 0.0)), where)
	_target = transform
	reset_physics_interpolation()


@rpc("authority", "call_local", "reliable")
func _apply_dead() -> void:
	is_alive = false
	is_moving = false
	_solid.collision_layer = 0
	filmable.active = true
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_look, "rotation:x", -PI / 2.0, FALL_SECONDS)
	tween.tween_property(_look, "position:y", 0.3, FALL_SECONDS)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and not is_alive:
		_apply_dead.rpc_id(peer_id)
