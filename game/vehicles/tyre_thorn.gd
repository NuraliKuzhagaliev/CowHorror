class_name TyreThorn
extends Node3D
## A thorn that went through a bicycle's tyre from side to side: in the rubber one sees only its two dark ends, and the dust
## that the leak blows off beside them. Pulled, it is as long as a finger, and one of them has a curl of wire round it:
## somebody tied these branches. It falls and lies there.

const LENGTH: float = 0.072
const THICK: float = 0.0052
const WOOD: Color = Color(0.11, 0.07, 0.045)
const TIP: Color = Color(0.5, 0.4, 0.25)
const IRON: Color = Color(0.46, 0.42, 0.38)
const DUST: Color = Color(0.7, 0.62, 0.48)
const SEEN_FROM: float = 8.0
## The curl of wire: its points round the thorn (metres from its middle).
const WIRE: Array[Vector3] = [
	Vector3(0.0, -0.012, 0.0072), Vector3(0.0072, -0.009, 0.0), Vector3(0.0, -0.006, -0.0072), Vector3(-0.0072, -0.003, 0.0),
	Vector3(0.0, 0.0, 0.0072), Vector3(0.0072, 0.003, 0.0), Vector3(0.0, 0.006, -0.0072), Vector3(-0.012, 0.012, 0.004),
	Vector3(-0.026, 0.006, 0.012), Vector3(-0.034, 0.02, 0.006),
]

var _spike: MeshInstance3D
var _dust: Array[CPUParticles3D] = []


## Into the tyre of `wheel` (its axle is X) at this angle from the top towards the front.
static func stick_into(wheel: Node3D, angle: float, radius: float) -> TyreThorn:
	var thorn: TyreThorn = TyreThorn.new()
	thorn.name = "Thorn"
	thorn._build()
	wheel.add_child(thorn, true)
	# Its own Y goes along the axle.
	thorn.transform = Transform3D(Basis(Vector3.RIGHT, -angle) * Basis(Vector3.BACK, -PI / 2.0), Vector3(0.0, cos(angle), -sin(angle)) * radius)
	return thorn


## Between the thumb and a finger now, whole.
func come_out(hand: TyreGrip, side: float, has_wire: bool) -> void:
	for blown: CPUParticles3D in _dust:
		blown.queue_free()
	_dust.clear()
	get_parent().remove_child(self)
	hand.add_child(self)
	var long: Vector3 = Vector3(-0.62 * side, 0.74, 0.25).normalized()
	basis = Basis(Quaternion(Vector3.DOWN, long))
	position = TyreGrip.TIPS * Vector3(side, 1.0, 1.0) + long * LENGTH * 0.34
	if has_wire:
		_spike.add_child(_wire())


## Out of the fingers and to the ground beside the wheel, where it stays with the bike.
func fall(bike: Node3D, seconds: float) -> void:
	var from: Vector3 = global_position
	get_parent().remove_child(self)
	bike.add_child(self)
	global_position = from
	var way: Tween = create_tween().set_parallel()
	way.tween_property(self, ^"position:x", position.x + randf_range(-0.06, 0.06), seconds)
	way.tween_property(self, ^"position:z", position.z + randf_range(-0.08, 0.08), seconds)
	way.tween_property(self, ^"position:y", 0.008, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	way.tween_property(self, ^"rotation", Vector3(PI / 2.0, randf() * TAU, 0.0), seconds)
	way.chain().tween_callback(func() -> void: WorldSfx.play_at(self, "thorn_tick", global_position, -6.0, 1.0, 8.0))


func _build() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var root: Vector3 = Vector3.UP * LENGTH * 0.5
	var tip: Vector3 = Vector3.DOWN * LENGTH * 0.5
	var ring: Array[Vector3] = [Vector3(THICK, 0.0, 0.0), Vector3(0.0, 0.0, THICK), Vector3(-THICK, 0.0, 0.0), Vector3(0.0, 0.0, -THICK)]
	for index: int in 4:
		var a: Vector3 = root + ring[index]
		var b: Vector3 = root + ring[(index + 1) % 4]
		for corner: Array in [[a, WOOD], [b, WOOD], [tip, TIP], [b, WOOD], [a, WOOD], [root * 1.08, TIP]]:
			tool.set_color(corner[1] as Color)
			tool.add_vertex(corner[0] as Vector3)
	tool.generate_normals()
	_spike = MeshInstance3D.new()
	_spike.name = "Spike"
	_spike.mesh = tool.commit()
	_spike.material_override = _paint(Color.WHITE, true)
	_spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spike.visibility_range_end = SEEN_FROM
	add_child(_spike)
	for side: float in [1.0, -1.0]:
		_dust.append(_blow_dust(side))


## A few grains at a time, blown off the tyre beside it: the leak is seen, not only heard.
func _blow_dust(side: float) -> CPUParticles3D:
	var blown: CPUParticles3D = CPUParticles3D.new()
	var grain: QuadMesh = QuadMesh.new()
	grain.size = Vector2.ONE * 0.006
	var paint: StandardMaterial3D = _paint(DUST, false)
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	grain.material = paint
	blown.mesh = grain
	blown.amount = 6
	blown.lifetime = 0.4
	blown.local_coords = true
	blown.direction = Vector3.UP * side
	blown.spread = 38.0
	blown.gravity = Vector3.ZERO
	blown.initial_velocity_min = 0.15
	blown.initial_velocity_max = 0.4
	blown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blown.visibility_range_end = SEEN_FROM * 0.4
	blown.position.y = side * LENGTH * 0.42
	add_child(blown)
	return blown


static func _wire() -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in WIRE.size() - 1:
		DoorHandle.add_bar(tool, WIRE[index], WIRE[index + 1], 0.0012)
	tool.generate_normals()
	var bent: MeshInstance3D = MeshInstance3D.new()
	bent.name = "Wire"
	bent.mesh = tool.commit()
	bent.material_override = _paint(IRON, false)
	bent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bent.visibility_range_end = SEEN_FROM
	return bent


static func _paint(colour: Color, by_corner: bool) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.vertex_color_use_as_albedo = by_corner
	paint.roughness = 0.9
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint
