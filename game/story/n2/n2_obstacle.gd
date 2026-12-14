class_name N2Obstacle
extends Area3D
## A hazard of the stubble field (a hay bale, a dead tractor, the ditch crossing): a vehicle that touches it loses speed
## (the driver's peer) and, for the bale and the tractor, 10 % of its health (the host), like `Ch5Obstacle` on chapter 5's
## road. The ditch crossing only caps the speed at 9 m/s. Never solid: the driver can steer round every one.

enum Kind { BALE, TRACTOR, DITCH }

const DAMAGE: float = 10.0
const COOLDOWN: float = 3.0

var kind: Kind = Kind.BALE
var size: Vector3 = Vector3(2.0, 1.4, 2.0)

var _used_until: float = 0.0


static func make(parent: Node, node_name: String, obstacle_kind: Kind, at: Vector3, box_size: Vector3) -> N2Obstacle:
	var made: N2Obstacle = N2Obstacle.new()
	made.name = node_name
	made.kind = obstacle_kind
	made.size = box_size
	made.position = at
	parent.add_child(made)
	return made


## Speed after the touch: halved by a bale or a tractor, capped by the ditch.
static func speed_after(obstacle_kind: Kind, speed: float) -> float:
	if obstacle_kind == Kind.DITCH:
		return clampf(speed, -N2Rules.DITCH_CAP, N2Rules.DITCH_CAP)
	return speed * 0.5


## Health lost on the touch.
static func damage_of(obstacle_kind: Kind) -> float:
	return 0.0 if obstacle_kind == Kind.DITCH else DAMAGE


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var bounds: BoxShape3D = BoxShape3D.new()
	bounds.size = size
	shape.shape = bounds
	shape.position.y = size.y / 2.0
	add_child(shape)
	var look: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(size.x, 0.12 if kind == Kind.DITCH else size.y, size.z)
	look.mesh = mesh
	look.material_override = GrayBuilder.material(_colour())
	look.position.y = mesh.size.y / 2.0
	add_child(look)
	body_entered.connect(_on_body_entered)


func _colour() -> Color:
	match kind:
		Kind.BALE:
			return Color(0.62, 0.52, 0.28)
		Kind.TRACTOR:
			return Color(0.35, 0.18, 0.12)
	return Color(0.05, 0.06, 0.08)


func _on_body_entered(body: Node3D) -> void:
	var vehicle: Vehicle = body as Vehicle
	if vehicle == null or vehicle.is_wrecked:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _used_until:
		return
	_used_until = now + COOLDOWN
	if vehicle.is_multiplayer_authority():
		vehicle.speed = speed_after(kind, vehicle.speed)
	if multiplayer.is_server() and damage_of(kind) > 0.0:
		vehicle.hurt(damage_of(kind))
