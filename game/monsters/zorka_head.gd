class_name ZorkaHead
extends RigidBody3D
## The torn hide over one half of Zorka's face (the model's own `zorka_hide_face` part, with her own texture; the artist's
## S2 hides it to bare the skull, ASSETS.md) when it falls off during the decay. Not the whole head: the other half of
## her face keeps its eye, ear and tag. It drops, tumbles and stays on the ground; on the way back (regeneration) it melts into the ground while the
## face grows back on her. The host simulates it; clients hold a frozen copy and follow the host's pose (sent with her
## regular sync), so every peer has it in the same place, a late joiner too.

## Seconds a client takes to catch up with a new pose from the host.
const FOLLOW_SMOOTH: float = 12.0

var _material: ShaderMaterial
var _start: Transform3D = Transform3D.IDENTITY
var _target: Transform3D
var _following: bool = false


## A face for `mesh` (rest-pose vertices of the model), placed so the mesh sits where `rest_to_world` puts it.
## `simulated` is true on the host (it falls); clients get a frozen body that follows `follow()`.
static func make(mesh: Mesh, material: ShaderMaterial, rest_to_world: Transform3D, simulated: bool) -> ZorkaHead:
	var head: ZorkaHead = ZorkaHead.new()
	head.name = "ZorkaFallenFace"
	var centre: Vector3 = mesh.get_aabb().get_center()
	var size: Vector3 = mesh.get_aabb().size
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = -centre
	head._material = material.duplicate() as ShaderMaterial
	# The fur of the face as it was before it tore, whatever the body is blending into.
	head._material.set_shader_parameter(&"albedo_tex", ZorkaForm.body_texture(ZorkaCombat.FACE_STAGE))
	head._material.set_shader_parameter(&"blend", 0.0)
	head._material.set_shader_parameter(&"reveal", 1.0)
	visual.material_override = head._material
	head.add_child(visual)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = (size * 0.8).max(Vector3.ONE * 0.08)
	shape.shape = box
	head.add_child(shape)
	# It lies on the world and nothing trips over it.
	head.collision_layer = 0
	head.collision_mask = 1
	head.mass = 6.0
	head._start = rest_to_world * Transform3D(Basis.IDENTITY, centre)
	head.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	head.freeze = not simulated
	return head


func _ready() -> void:
	global_transform = _start
	_target = _start
	if not freeze:
		# It slumps forward off the skull and turns over once.
		apply_central_impulse((-global_basis.z * 0.4 + Vector3.DOWN * 0.2) * mass)
		apply_torque_impulse(global_basis.x * 1.6)


## Client: the host's pose. The first one snaps (a late joiner), later ones are eased into.
func follow(pose: Transform3D) -> void:
	if not _following:
		global_transform = pose
	_target = pose
	_following = true


func _process(delta: float) -> void:
	if freeze and _following:
		global_transform = global_transform.interpolate_with(_target, clampf(delta * FOLLOW_SMOOTH, 0.0, 1.0))


## 0 = whole, 1 = melted away (it is freed by its owner then).
func set_melt(amount: float) -> void:
	_material.set_shader_parameter(&"reveal", 1.0 - amount)


func melt() -> float:
	return 1.0 - float(_material.get_shader_parameter(&"reveal"))
