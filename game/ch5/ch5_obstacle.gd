class_name Ch5Obstacle
extends Area3D
## A hazard on the chase track (GDD 8, Beat 5.5): a dead cow, a ditch, a fallen power line. It
## covers one side of the road, so the driver can steer around it. Touching it costs speed, and
## for the cow and the power line 10% of the car. The effect runs on the peer that drives the car.

enum Kind { COW, DITCH, LINE }

const KIND_COLOURS: Dictionary = {
	Kind.COW: Color(0.35, 0.3, 0.27), Kind.DITCH: Color(0.08, 0.06, 0.05), Kind.LINE: Color(0.05, 0.05, 0.05),
}

## Fired on the driver's peer: (vehicle, kind). The chase director turns it into damage.
signal hit(vehicle: Vehicle, kind: Kind)

var kind: Kind = Kind.COW
var _used: bool = false


## Builds one at arc length `s`, covering the road from `lateral - half` to `lateral + half`.
static func create(at_s: float, obstacle_kind: Kind, lateral: float, half_width: float) -> Ch5Obstacle:
	var obstacle: Ch5Obstacle = Ch5Obstacle.new()
	obstacle.kind = obstacle_kind
	var centre: Vector3 = Ch5Track.at(at_s)
	var direction: Vector3 = Ch5Track.tangent(at_s)
	var right: Vector3 = direction.cross(Vector3.UP).normalized()
	obstacle.position = centre + right * lateral
	obstacle.name = "Obstacle_%d" % int(at_s)
	obstacle.set_meta(&"look", direction)
	var size: Vector3 = Vector3(half_width * 2.0, 1.6, 6.0 if obstacle_kind == Kind.DITCH else 2.4)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var bounds: BoxShape3D = BoxShape3D.new()
	bounds.size = size
	shape.shape = bounds
	shape.position.y = 0.8
	obstacle.add_child(shape)
	var look: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(half_width * 2.0, 0.9 if obstacle_kind == Kind.COW else 0.12, size.z)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = KIND_COLOURS[obstacle_kind]
	mesh.material = paint
	look.mesh = mesh
	look.position.y = mesh.size.y / 2.0
	obstacle.add_child(look)
	return obstacle


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	var direction: Vector3 = get_meta(&"look", Vector3.FORWARD) as Vector3
	look_at_from_position(position, position + direction, Vector3.UP)


func _on_body_entered(body: Node3D) -> void:
	var vehicle: Vehicle = body as Vehicle
	if vehicle == null or _used or vehicle.is_wrecked:
		return
	_used = true
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void: _used = false)
	_show_effect(vehicle)
	if vehicle.is_multiplayer_authority():
		_slow(vehicle)
		hit.emit(vehicle, kind)


func _slow(vehicle: Vehicle) -> void:
	if kind == Kind.DITCH:
		vehicle.speed = clampf(vehicle.speed, -float(Ch5Rules.CHASE["ditch_speed_cap"]), float(Ch5Rules.CHASE["ditch_speed_cap"]))
	else:
		vehicle.speed *= 0.5


func _show_effect(vehicle: Vehicle) -> void:
	var where: Vector3 = vehicle.global_position + Vector3.UP * 0.5
	if kind == Kind.LINE:
		Vfx.burst(self, where, Color(0.6, 0.8, 1.0), 24, 5.0, 0.06)
		Vfx.flash(self, where, Color(0.6, 0.8, 1.0), 3.0, 8.0, 0.2)
	else:
		Sfx.play_at(self, "hit_metal", where, 0.0, 0.7, 40.0)
