class_name N4Worker
extends ScriptedMover
## Stepanych, the forestry fire-watch operator (graybox figure: boxes, a torch). The host walks him along a path with the
## ScriptedMover clock; every peer shows the pose. `lying` turns him into the body found beside panel A.

const COAT: Color = Color(0.32, 0.36, 0.22)
const SKIN: Color = Color(0.72, 0.58, 0.48)
const TROUSERS: Color = Color(0.2, 0.22, 0.28)
const HEIGHT: float = 1.72

var lying: bool = false
var torch: SpotLight3D

var _body: Node3D


func _ready() -> void:
	super._ready()
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	Graybox.visual(_body, Vector3(0.55, 0.7, 0.3), Vector3(0.0, 1.15, 0.0), COAT)
	Graybox.visual(_body, Vector3(0.22, 0.24, 0.22), Vector3(0.0, 1.62, 0.0), SKIN)
	Graybox.visual(_body, Vector3(0.26, 0.1, 0.26), Vector3(0.0, 1.78, 0.0), Color(0.15, 0.13, 0.1))
	Graybox.visual(_body, Vector3(0.2, 0.8, 0.22), Vector3(-0.14, 0.4, 0.0), TROUSERS)
	Graybox.visual(_body, Vector3(0.2, 0.8, 0.22), Vector3(0.14, 0.4, 0.0), TROUSERS)
	Graybox.visual(_body, Vector3(0.14, 0.6, 0.16), Vector3(-0.36, 1.1, 0.0), COAT)
	Graybox.visual(_body, Vector3(0.14, 0.6, 0.16), Vector3(0.36, 1.1, 0.0), COAT)
	torch = SpotLight3D.new()
	torch.name = "Torch"
	torch.position = Vector3(0.35, 1.0, -0.2)
	torch.spot_range = 14.0
	torch.spot_angle = 28.0
	torch.light_energy = 2.0
	torch.visible = false
	_body.add_child(torch)


## Every peer: the figure stands or lies (the body of the dead ranger, torch left on).
func set_lying(on: bool) -> void:
	lying = on
	_body.rotation.x = -PI / 2.0 if on else 0.0
	_body.position.y = 0.2 if on else 0.0


func set_torch(on: bool) -> void:
	torch.visible = on


## Host: starts the walk and tells everyone to show the figure.
func walk(new_path: PackedVector3Array, new_speed: float = 1.8) -> void:
	_apply_visible.rpc(true)
	start(new_path, new_speed)


## Host: shown or hidden on every peer.
func show_to_all(on: bool) -> void:
	_apply_visible.rpc(on)


@rpc("authority", "call_local", "reliable")
func _apply_visible(on: bool) -> void:
	visible = on
