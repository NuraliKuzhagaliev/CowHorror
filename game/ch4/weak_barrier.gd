class_name WeakBarrier
extends StaticBody3D
## A marked weak barrier of chapter 4 (docs/GDD.md 9.2 "Breakables" and the Ch4 escalation row): a plank
## wall, a hay stack or a crate blockade with cracked boards. It is solid for everybody until a monster
## breaks it, which happens only in chapter 4 (`MonsterDirector.weak_barriers_breakable()`), only in a
## zone the team has escaped from twice (`EscalationTracker.is_escalated`), and only when a hunting-
## capable monster presses against it: a charge breaks it at once, steady pushing in 1.5 s.
## Never placed on a required path (see tests/test_weak_barriers.gd). Saved in checkpoints.

signal broken_down

const GROUP: StringName = &"weak_barriers"
## A monster this close (horizontal, to the barrier's face) and facing it counts as pushing.
const REACH: float = 2.4
const PUSH_SECONDS: float = 1.5
const FACING: float = 0.5
const BANG_RADIUS: float = 18.0

@export var size: Vector3 = Vector3(4.0, 2.0, 0.4)
@export var colour: Color = Color(0.42, 0.3, 0.18)

var is_broken: bool = false

var _push: float = 0.0
var _shapes: Array[CollisionShape3D] = []


func _ready() -> void:
	collision_layer = 1
	add_to_group(GROUP)
	add_to_group(&"stateful")
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	_shapes.append(shape)
	_add_boards()
	multiplayer.peer_connected.connect(_send_state)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or is_broken:
		return
	var pusher: Zorka = _pusher()
	if pusher == null or not _allowed():
		_push = 0.0
		return
	_push += delta
	if pusher.state == Zorka.State.CHARGE or _push >= PUSH_SECONDS:
		break_down()


## Host: the barrier gives way now (a monster, or a test).
func break_down() -> void:
	if not multiplayer.is_server() or is_broken:
		return
	_apply_broken.rpc(true)
	NoiseSystem.report(global_position, BANG_RADIUS, NoiseSystem.Kind.DOOR)
	broken_down.emit()


## Chapter 4 and an escalated zone around the barrier.
func _allowed() -> bool:
	var director: MonsterDirector = MonsterDirector.current
	if director == null or not MonsterDirector.weak_barriers_breakable():
		return false
	return director.escalation.is_escalated(director.escalation.zone_of(get_tree(), global_position))


## The monster that stands at the barrier's face looking at it, if any.
func _pusher() -> Zorka:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var monster: Zorka = node as Zorka
		if monster == null or not monster.visible or monster.state == Zorka.State.BACKSTAGE:
			continue
		if monster.state in [Zorka.State.STUNNED, Zorka.State.FLEE]:
			continue
		if is_facing_and_close(monster.global_position, -monster.global_basis.z):
			return monster
	return null


## Pure geometry: close to the barrier box (horizontal) and looking towards it.
func is_facing_and_close(at: Vector3, forward: Vector3) -> bool:
	var local: Vector3 = to_local(at)
	var gap: Vector2 = Vector2(maxf(absf(local.x) - size.x / 2.0, 0.0), maxf(absf(local.z) - size.z / 2.0, 0.0))
	if gap.length() > REACH or absf(local.y) > size.y + 1.0:
		return false
	var to_barrier: Vector3 = global_position - at
	to_barrier.y = 0.0
	var flat: Vector3 = Vector3(forward.x, 0.0, forward.z)
	if to_barrier.length() < 0.01 or flat.length() < 0.01:
		return false
	return flat.normalized().dot(to_barrier.normalized()) >= FACING


func get_state() -> Dictionary:
	return {"broken": is_broken}


## Host only: every peer shows the barrier as the snapshot had it.
func set_state(state: Dictionary) -> void:
	if multiplayer.is_server():
		_apply_broken.rpc(str(state.get("broken", false)) == "true")


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_broken.rpc_id(peer_id, is_broken)


@rpc("authority", "call_local", "reliable")
func _apply_broken(broken: bool) -> void:
	is_broken = broken
	_push = 0.0
	collision_layer = 0 if broken else 1
	for child: Node in get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = not broken
	if broken:
		Sfx.play_at(self, "slam_wood", global_position, 2.0, 0.8, 40.0)


## Cracked boards: the face of the barrier is a few planks with dark gaps between them.
func _add_boards() -> void:
	var boards: int = maxi(roundi(size.y / 0.35), 3)
	var step: float = size.y / float(boards)
	for index: int in boards:
		var plank: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(size.x, step * 0.86, size.z)
		plank.mesh = mesh
		plank.material_override = GrayBuilder.material(colour.darkened(0.12 * float(index % 3)))
		plank.position.y = -size.y / 2.0 + step * (float(index) + 0.5)
		add_child(plank)
	var crack: MeshInstance3D = MeshInstance3D.new()
	var crack_mesh: BoxMesh = BoxMesh.new()
	crack_mesh.size = Vector3(0.06, size.y * 0.9, size.z + 0.04)
	crack.mesh = crack_mesh
	crack.material_override = GrayBuilder.material(Color(0.1, 0.07, 0.04))
	crack.rotation.z = 0.25
	add_child(crack)
