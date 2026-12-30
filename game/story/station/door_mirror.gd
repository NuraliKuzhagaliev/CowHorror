class_name DoorMirror
extends Node3D
## The glass of the shop's door when it is dark on both sides: whoever stands before it sees themselves in it, and what
## stands behind them. A second camera behind the glass draws exactly what falls into the frame of the leaf; it runs only for
## the few seconds this is needed, and only for somebody near enough. Every peer for its own eyes.

const LOOK: Shader = preload("res://game/story/station/door_mirror.gdshader")
## The two panes in the leaf: from the middle of it, from the floor (metres).
const PANES: Array[Rect2] = [Rect2(-0.485, 1.03, 0.97, 1.09), Rect2(-0.485, 0.24, 0.97, 0.72)]
const FRAME: Rect2 = Rect2(-0.5, 0.2, 1.0, 1.95)
const SIZE: Vector2i = Vector2i(200, 390)
## On this side of the leaf (metres), and how far off one sees anything in it.
const BEFORE: float = 0.06
const REACH: float = 9.0
const FAR: float = 14.0

var is_on: bool = false
## The door it is in: the glow of what can be opened would lie over the picture.
var door: Door

var _view: SubViewport
var _camera: Camera3D
var _paint: ShaderMaterial
var _glow: OmniLight3D
var _heads: Dictionary[MeshInstance3D, Array] = {}


## `leaf` is the middle of the shut leaf at the floor, its +Z into the shop.
static func create(parent: Node3D, leaf: Transform3D) -> DoorMirror:
	var made: DoorMirror = DoorMirror.new()
	made.name = "DoorMirror"
	parent.add_child(made)
	made.global_transform = leaf
	return made


func _ready() -> void:
	visible = false
	process_priority = 70
	_paint = ShaderMaterial.new()
	_paint.shader = LOOK
	for pane: Rect2 in PANES:
		var quad: QuadMesh = QuadMesh.new()
		quad.size = pane.size
		var glass: MeshInstance3D = MeshInstance3D.new()
		glass.mesh = quad
		glass.position = Vector3(pane.get_center().x, pane.get_center().y, BEFORE)
		glass.material_override = _paint
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.set_instance_shader_parameter(&"part", Vector4(
			(pane.position.x - FRAME.position.x) / FRAME.size.x, (pane.position.y - FRAME.position.y) / FRAME.size.y,
			pane.size.x / FRAME.size.x, pane.size.y / FRAME.size.y))
		add_child(glass)
	# The red of the sign outside falls through the glass on whoever stands at it.
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.42, 0.34)
	_glow.light_energy = 0.38
	_glow.omni_range = 3.2
	_glow.position = Vector3(0.0, 1.9, 0.25)
	_glow.light_volumetric_fog_energy = 0.0
	add_child(_glow)


func _exit_tree() -> void:
	switch(false)


func switch(on: bool) -> void:
	if on == is_on:
		return
	is_on = on
	visible = on
	if is_instance_valid(door):
		door.glows = not on
	if not on:
		OwnHead.hide(_heads)
		if is_instance_valid(_view):
			_view.queue_free()
		_view = null
		return
	_view = StationView.make(self, SIZE, StationView.plain_air(Color(0.5, 0.6, 0.75), 0.1), 1048575 | OwnBodyLook.WHOLE_BODY_LAYER)
	_camera = _view.get_node(^"Camera") as Camera3D
	_paint.set_shader_parameter(&"view", _view.get_texture())
	_heads = OwnHead.show(get_tree())
	_process(0.0)


## The eyes mirrored through the glass; the frame of the leaf is the near end of what they see, so nothing outside stands in
## the way and every place of the glass shows what a mirror shows there.
func _process(_delta: float) -> void:
	if not is_on or _view == null:
		return
	var eyes: Camera3D = get_viewport().get_camera_3d()
	var from: Vector3 = to_local(eyes.global_position) if eyes != null else Vector3.ZERO
	var away: float = from.z - BEFORE
	var is_seen: bool = away > 0.08 and from.length() < REACH
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_seen else SubViewport.UPDATE_DISABLED
	if not is_seen:
		return
	var middle: Vector2 = FRAME.get_center()
	# It looks into the shop (+Z here), so its right is the leaf's left.
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(from.x, from.y, BEFORE - away))
	_camera.set_frustum(FRAME.size.y, Vector2(from.x - middle.x, middle.y - from.y), away, away + FAR)
