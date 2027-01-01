class_name VanityMirror
extends Node3D
## The middle leaf of the wife's looking glass, for the few seconds it shows anything: a second camera behind the glass draws what a mirror would show, as
## `DoorMirror` does it, and with it what stands on `LAYER`, which no player's eyes draw. Every peer for its own eyes. Its +Z looks out into the room.

## Only the glass shows it: past the layers a player's eyes draw (as OwnBodyLook.WHOLE_BODY_LAYER).
const LAYER: int = 1 << 21
const LOOK: Shader = preload("res://game/story/station/door_mirror.gdshader")
const SIZE: Vector2i = Vector2i(208, 300)
const REACH: float = 6.0
const FAR: float = 9.0
const PAST: float = 0.012
const CRACK_PIXELS: Vector2i = Vector2i(104, 150)

## Width and height of the glass (metres), its middle at the origin.
var pane: Vector2 = Vector2(0.74, 1.06)
var is_on: bool = false
## Lights only what stands on `LAYER`.
var lamp: OmniLight3D

var _glass: MeshInstance3D
var _view: SubViewport
var _camera: Camera3D
var _paint: ShaderMaterial
var _glow: OmniLight3D
var _heads: Dictionary[MeshInstance3D, Array] = {}


static func create(parent: Node3D, at: Transform3D, size: Vector2) -> VanityMirror:
	var made: VanityMirror = VanityMirror.new()
	made.name = "VanityMirror"
	made.pane = size
	parent.add_child(made)
	made.global_transform = at
	return made


## No cobweb hangs in this box any more: the triangles of the map's webs that lie in it are left out of their mesh.
static func wipe(level: Node3D, box: AABB) -> void:
	for node: Node in level.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var drawn: ArrayMesh = mesh.mesh as ArrayMesh
		if drawn == null or not (mesh.global_transform * mesh.get_aabb()).intersects(box):
			continue
		for surface: int in drawn.get_surface_count():
			var paint: Material = drawn.surface_get_material(surface)
			if paint != null and paint.resource_name.contains("cobweb"):
				mesh.mesh = _without(drawn, surface, mesh.global_transform.affine_inverse() * box)
				break


static func _without(drawn: ArrayMesh, webs: int, box: AABB) -> ArrayMesh:
	var made: ArrayMesh = ArrayMesh.new()
	for surface: int in drawn.get_surface_count():
		var arrays: Array = drawn.surface_get_arrays(surface)
		if surface == webs and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var kept: PackedInt32Array = []
			var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for first: int in range(0, corners.size(), 3):
				var middle: Vector3 = (points[corners[first]] + points[corners[first + 1]] + points[corners[first + 2]]) / 3.0
				if not box.has_point(middle):
					kept.append_array([corners[first], corners[first + 1], corners[first + 2]])
			arrays[Mesh.ARRAY_INDEX] = kept
		made.add_surface_from_arrays(drawn.surface_get_primitive_type(surface), arrays, [], {}, drawn.surface_get_format(surface) & ~(Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
		made.surface_set_material(surface, drawn.surface_get_material(surface))
	return made


func _ready() -> void:
	process_priority = 70
	_paint = ShaderMaterial.new()
	_paint.shader = LOOK
	_paint.set_shader_parameter(&"glass", 0.08)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = pane
	_glass = MeshInstance3D.new()
	_glass.mesh = quad
	_glass.material_override = _paint
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.visible = false
	add_child(_glass)
	# What a torch throws into a glass comes back out of it.
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.86, 0.93, 1.0)
	_glow.light_energy = 0.3
	_glow.omni_range = 4.5
	_glow.light_volumetric_fog_energy = 0.0
	_glow.position = Vector3(0.0, 0.1, 0.25)
	_glow.visible = false
	add_child(_glow)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(0.9, 0.95, 1.0)
	lamp.light_cull_mask = LAYER
	lamp.omni_range = 2.6
	lamp.light_volumetric_fog_energy = 0.0
	lamp.visible = false
	add_child(lamp)


func _exit_tree() -> void:
	switch(false)


func switch(on: bool) -> void:
	if on == is_on:
		return
	is_on = on
	_glass.visible = on
	_glow.visible = on
	lamp.visible = on
	if not on:
		OwnHead.hide(_heads)
		if is_instance_valid(_view):
			_view.queue_free()
		_view = null
		return
	_view = StationView.make(self, SIZE, StationView.plain_air(Color(0.5, 0.6, 0.75), 0.08), 1048575 | LAYER | OwnBodyLook.WHOLE_BODY_LAYER)
	_camera = _view.get_node(^"Camera") as Camera3D
	_paint.set_shader_parameter(&"view", _view.get_texture())
	_heads = OwnHead.show(get_tree())
	_process(0.0)


## How bright the picture in it is (1: as it is).
func shine(share: float) -> void:
	_paint.set_shader_parameter(&"gain", share)
	_glow.light_energy = 0.3 * share


func _process(_delta: float) -> void:
	if not is_on or _view == null:
		return
	var eyes: Camera3D = get_viewport().get_camera_3d()
	var from: Vector3 = to_local(eyes.global_position) if eyes != null else Vector3.ZERO
	var is_seen: bool = from.z > 0.08 and from.length() < REACH
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_seen else SubViewport.UPDATE_DISABLED
	if not is_seen:
		return
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(from.x, from.y, -from.z))
	# A hair past the glass, or the glass would be in its own picture.
	var past: float = 1.0 + PAST / from.z
	_camera.set_frustum(pane.y * past, Vector2(from.x, -from.y) * past, from.z + PAST, from.z + FAR)


## It has burst, and two hands have been on it, from the other side.
func burst() -> void:
	if get_node_or_null(^"Cracks") != null:
		return
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = pane
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_texture = cracks()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	look.roughness = 0.35
	var drawn: MeshInstance3D = MeshInstance3D.new()
	drawn.name = "Cracks"
	drawn.mesh = sheet
	drawn.material_override = look
	drawn.position.z = 0.004
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)
	var upright: Basis = Basis(Vector3.RIGHT, PI / 2.0)
	for side: float in [-1.0, 1.0]:
		WetPalm.on(self, Transform3D(Basis(Vector3.BACK, -0.16 * side) * upright, Vector3(0.23 * side, 0.06 + 0.04 * side, 0.008)), side < 0.0)


## Black glass with a white break in it, from where her forehead was to the rim.
static func cracks() -> ImageTexture:
	var drawn: Image = Image.create_empty(CRACK_PIXELS.x, CRACK_PIXELS.y, false, Image.FORMAT_RGBA8)
	drawn.fill(Color(0.012, 0.014, 0.018, 1.0))
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 1974
	var middle: Vector2 = Vector2(50.0, 58.0)
	for ray: int in 13:
		var way: float = TAU * (ray + dice.randf() * 0.7) / 13.0
		var at: Vector2 = middle
		var bright: float = dice.randf_range(0.35, 0.7)
		while Rect2(Vector2.ZERO, CRACK_PIXELS).has_point(at):
			drawn.set_pixel(int(at.x), int(at.y), Color(bright, bright * 1.03, bright * 1.05))
			way += dice.randf_range(-0.16, 0.16)
			at += Vector2.from_angle(way)
	for ring: int in 2:
		var far: float = 9.0 + 13.0 * ring
		for step: int in 90:
			var turn: float = TAU * step / 90.0
			if sin(turn * 5.0 + ring) > -0.35:
				var place: Vector2 = middle + Vector2.from_angle(turn) * (far + 2.0 * sin(turn * 7.0))
				drawn.set_pixelv(Vector2i(place.clamp(Vector2.ZERO, Vector2(CRACK_PIXELS - Vector2i.ONE))), Color(0.4, 0.42, 0.44))
	return ImageTexture.create_from_image(drawn)
