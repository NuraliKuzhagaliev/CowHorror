class_name DreamGoalFire
extends DreamGoal
## Under the bridge: one barrel burns higher than all the others. It burns down; whoever is not there in time stands in
## the dark, something runs, and the fire before it burns again. The last fire stands where the light falls in: the end of
## the bridge.

const BRISK: float = 1.7
const SPARE: float = 11.0
const TALL: float = 2.3

var _flame: MeshInstance3D
var _burns_for: float = 30.0


func hint_key() -> String:
	return "F2_DREAM_HINT_BRIDGE"


func _colour() -> Color:
	return Color(1.0, 0.55, 0.2)


func _call() -> StringName:
	return &"fire"


func _call_every() -> float:
	return 1.6


func _build(build: DreamBuilder, node: Node3D, is_last_one: bool) -> void:
	build.box(Vector3(-0.34, 0.0, -0.34), Vector3(0.34, 0.95, 0.34), &"mat_metal_rust", 1.0, false)
	if is_last_one:
		# A hole in the deck, and the day behind it.
		build.box(Vector3(-1.5, 5.6, -1.5), Vector3(1.5, 5.66, 1.5), &"dream_bulb", 1.0, false)
	var tongues: DreamBuilder = DreamBuilder.new()
	for k: int in 7:
		var angle: float = k * TAU / 7.0
		var foot: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * (0.2 if k % 2 == 0 else 0.08)
		tongues.limb(foot, foot * 0.4 + Vector3(sin(k * 2.0) * 0.12, TALL * (0.55 + 0.15 * (k % 4)), cos(k * 3.0) * 0.12), 0.15, 0.01, &"dream_fire")
	var holder: Node3D = Node3D.new()
	tongues.commit(holder, DreamKit.materials())
	_flame = holder.get_child(0) as MeshInstance3D
	holder.remove_child(_flame)
	holder.free()
	_flame.position.y = 0.9
	node.add_child(_flame)


func _on_placed() -> void:
	var metres: float = 0.0
	for leg: int in way.size() - 1:
		metres += way[leg].distance_to(way[leg + 1])
	_burns_for = metres / BRISK + SPARE


## The last tenth goes fast; before it one sees that it gets smaller.
func _burning() -> float:
	return clampf(1.0 - rule_age / _burns_for, 0.0, 1.0) ** 0.5


func _is_broken(_delta: float) -> bool:
	var share: float = _burning()
	_flame.scale = Vector3(1.0, maxf(share * (0.9 + 0.1 * sin(age * 17.0)), 0.02), 1.0)
	return share <= 0.0
