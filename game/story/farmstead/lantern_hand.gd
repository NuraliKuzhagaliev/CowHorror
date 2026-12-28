class_name LanternHand
extends SkeletonModifier3D
## What her last body does with a man's things: she bends at the hips and her right hand goes to a point (the lantern on the
## ground), then carries it before her as he did. On top of whatever clip she plays.

const UPPER: String = "arm_upper.R"
const LOWER: String = "arm_lower.R"
const HAND: String = "hand.R"
const HIPS: String = "spine"

## 0 to 1: how far the arm follows `goal` instead of its clip.
var weight: float = 0.0
## Where the palm goes (the world).
var goal: Vector3 = Vector3.ZERO
## How far she bends forward (radians).
var bend: float = 0.0
## The palm now (the world), as she is drawn.
var palm: Vector3 = Vector3.INF

var _upper: int = -1
var _lower: int = -1
var _hand: int = -1
var _hips: int = -1
var _upper_way: Vector3
var _lower_way: Vector3


## On the skeleton of the body she shows now; null when it has no such arm.
static func on(body: Node3D) -> LanternHand:
	var skeletons: Array[Node] = body.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton: Skeleton3D = skeletons[0] as Skeleton3D
	var made: LanternHand = LanternHand.new()
	made.name = "LanternHand"
	made._upper = skeleton.find_bone(UPPER)
	made._lower = skeleton.find_bone(LOWER)
	made._hand = skeleton.find_bone(HAND)
	made._hips = skeleton.find_bone(HIPS)
	if [made._upper, made._lower, made._hand, made._hips].has(-1):
		push_warning("LanternHand: her last body has other bones")
		made.free()
		return null
	made._upper_way = skeleton.get_bone_rest(made._lower).origin
	# To the palm: a little beyond the wrist.
	made._lower_way = skeleton.get_bone_rest(made._hand).origin * 1.12
	skeleton.add_child(made)
	return made


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	if bend != 0.0:
		# She looks down +Z in her own model.
		var hips: Transform3D = skeleton.get_bone_global_pose(_hips)
		hips.basis = Basis(Vector3.RIGHT, bend) * hips.basis
		skeleton.set_bone_global_pose(_hips, hips)
	if weight > 0.0:
		var to_skeleton: Transform3D = skeleton.global_transform.affine_inverse()
		InteractionPose.solve_limb(skeleton, _upper, _lower, _upper_way, _lower_way, to_skeleton * goal, Vector3(-0.8, -0.3, -0.7), weight)
	palm = skeleton.global_transform * (skeleton.get_bone_global_pose(_lower) * _lower_way)
