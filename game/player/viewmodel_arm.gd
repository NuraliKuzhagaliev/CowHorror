class_name ViewmodelArm
extends Node3D
## What the player sees of their own arms. Nothing while the hands are empty; with an item
## selected the right hand comes up from below the picture and holds it (both hands for a heavy
## thing); with the flashlight on and nothing else in hand, a hand holds a small torch.
## Only the owner has one: other players see the real arm of the model.

const RAISE_SPEED: float = 4.0
const SKIN: Color = Color(0.5, 0.38, 0.3)
const SLEEVE: Color = Color(0.17, 0.2, 0.26)

var player: Player

var _raise: float = 0.0
var _right: Node3D
var _left: Node3D
var _torch: MeshInstance3D


static func create(owner_player: Player) -> ViewmodelArm:
	var arm: ViewmodelArm = ViewmodelArm.new()
	arm.name = "ViewmodelArm"
	arm.player = owner_player
	arm.top_level = true
	return arm


func _ready() -> void:
	_right = _build_arm(1.0)
	_left = _build_arm(-1.0)
	add_child(_right)
	add_child(_left)
	_torch = _mesh(CylinderMesh.new(), Color(0.15, 0.15, 0.17))
	(_torch.mesh as CylinderMesh).top_radius = 0.032
	(_torch.mesh as CylinderMesh).bottom_radius = 0.026
	(_torch.mesh as CylinderMesh).height = 0.2
	_torch.rotation.x = deg_to_rad(90.0)
	_torch.position = Vector3(0.0, 0.01, -0.02)
	add_child(_torch)
	visible = false


func _process(delta: float) -> void:
	var held: WorldItem = player.inventory.held_item()
	var light_on: bool = (player.get_node(^"%Flashlight") as Flashlight).is_on
	var wanted: bool = (held != null or light_on) and not player.is_dead and not player.hiding.is_in_spot()
	_raise = move_toward(_raise, 1.0 if wanted else 0.0, RAISE_SPEED * delta)
	visible = _raise > 0.02
	if not visible:
		return
	var heavy: bool = held != null and held.data.is_heavy
	var view: Transform3D = player.view_transform()
	var out: float = ease(_raise, 0.6) * (1.0 - HeldPose.tuck(view, HeldPose.wall_distance(player, view)))
	global_transform = HeldPose.pocket_transform(view).interpolate_with(HeldPose.hand_transform(view, heavy), out)
	_left.visible = heavy
	_right.position.x = 0.0 if not heavy else 0.30
	_left.position.x = -0.30
	_torch.visible = held == null and light_on


## An arm that comes in from the lower edge of the picture to a hand at the origin.
func _build_arm(side: float) -> Node3D:
	var arm: Node3D = Node3D.new()
	var hand: MeshInstance3D = _mesh(BoxMesh.new(), SKIN)
	(hand.mesh as BoxMesh).size = Vector3(0.085, 0.07, 0.12)
	hand.position = Vector3(0.0, -0.035, 0.03)
	arm.add_child(hand)
	var elbow: Vector3 = Vector3(0.18 * side, -0.30, 0.55)
	var forearm: MeshInstance3D = _mesh(BoxMesh.new(), SLEEVE)
	var length: float = elbow.length()
	(forearm.mesh as BoxMesh).size = Vector3(0.06, 0.06, length)
	arm.add_child(forearm)
	forearm.position = elbow / 2.0
	forearm.look_at_from_position(elbow / 2.0, Vector3.ZERO, Vector3.UP)
	return arm


func _mesh(shape: Mesh, colour: Color) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = shape
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	mesh.material_override = PsxMaterial.convert_material(material, false)
	# Lit by the flashlight but casting no shadow of its own, and out of the body layer.
	mesh.layers = CharacterAnimator.OWN_BODY_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh
