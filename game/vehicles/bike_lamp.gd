class_name BikeLamp
extends Node3D
## The headlamp of a bike: a round housing on the stem with a glowing glass, and the light that comes out of that glass.
## It sits on the steering `Front` node, so it turns with the bars. It covers the small box lamp of the model.

const NODE_NAME: StringName = &"Lamp"
const SIDES: int = 10
## Rings of the housing from back to front: distance ahead of the steering axis and radius (metres).
const HOUSING: Array[Vector2] = [Vector2(0.0, 0.012), Vector2(0.018, 0.04), Vector2(0.055, 0.056), Vector2(0.118, 0.058)]
const RIM: Array[Vector2] = [Vector2(0.112, 0.058), Vector2(0.112, 0.064), Vector2(0.126, 0.064), Vector2(0.126, 0.052)]
const GLASS: Array[Vector2] = [Vector2(0.121, 0.053), Vector2(0.128, 0.03), Vector2(0.13, 0.0)]
const PAINT: Color = Color(0.09, 0.09, 0.1)
const CHROME: Color = Color(0.62, 0.62, 0.6)
const LIGHT: Color = Color(1.0, 0.95, 0.8)
const DARK_GLASS: Color = Color(0.45, 0.45, 0.42)
const GLOW: float = 2.5
const REACH: float = 28.0
const ANGLE: float = 38.0
const ENERGY: float = 2.2

## While somebody in this group waits for the dark (`RoadEvents`) a lamp can only be put out.
const KEEPS_DARK: StringName = &"keeps_lamps_dark"

var is_lit: bool = true

var _light: SpotLight3D
var _glass: StandardMaterial3D
## Host: when the rider's last request was taken.
var _taken_msec: int = -VehicleRules.SWITCH_MSEC


## Puts a lamp on a bike's model (idempotent). Null when the model has no `Front`.
static func add_to(model: Node3D, lit: bool = true) -> BikeLamp:
	var front: Node3D = model.find_child("Front", true, false) as Node3D
	if front == null:
		return null
	var lamp: BikeLamp = front.get_node_or_null(NodePath(NODE_NAME)) as BikeLamp
	if lamp == null:
		lamp = BikeLamp.new()
		lamp.name = NODE_NAME
		lamp._build()
		front.add_child(lamp)
	lamp.set_lit(lit)
	return lamp


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer)


## The one in the saddle at this machine: the key.
func press() -> void:
	if not is_lit and is_kept_dark():
		return
	set_lit(not is_lit)
	VehSfx.play_at(self, "dry_click", global_position, -8.0, 1.2, 9.0)
	if multiplayer.is_server():
		_apply_lit.rpc(is_lit)
	else:
		_request_lit.rpc_id(1, is_lit)


func is_kept_dark() -> bool:
	return get_tree().get_first_node_in_group(KEEPS_DARK) != null


## Host: lit or dark for everybody.
func put(lit: bool) -> void:
	if multiplayer.is_server():
		_apply_lit.rpc(lit)


## Host: only who rides the bike switches its lamp, no quicker than a thumb clicks. Whoever was too quick, or lights it while
## it has to be dark, is told how it is.
@rpc("any_peer", "call_remote", "reliable")
func _request_lit(lit: bool) -> void:
	var up: Node = get_parent()
	while up != null and not up is Vehicle:
		up = up.get_parent()
	var bike: Vehicle = up as Vehicle
	var sender: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or bike == null or bike.driver() != sender or lit == is_lit:
		return
	var now: int = Time.get_ticks_msec()
	if not VehicleRules.takes_switch(lit, is_lit, now - _taken_msec) or lit and (bike.is_wrecked or is_kept_dark()):
		_apply_lit.rpc_id(sender, is_lit)
		return
	_taken_msec = now
	_apply_lit.rpc(lit)


@rpc("authority", "call_local", "reliable")
func _apply_lit(lit: bool) -> void:
	if lit != is_lit:
		VehSfx.play_at(self, "dry_click", global_position, -8.0, 1.2, 9.0)
	set_lit(lit)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server() and not is_lit:
		_apply_lit.rpc_id(peer_id, false)


func set_lit(lit: bool) -> void:
	is_lit = lit
	_light.visible = lit
	_glass.albedo_color = LIGHT if lit else DARK_GLASS
	_glass.emission_enabled = lit


## The ground has jumped under the wheel: the filament sinks and comes back (0 to 1).
func tremble(amount: float) -> void:
	if not is_lit or not is_inside_tree() or amount < 0.05:
		return
	var dip: Tween = create_tween()
	dip.tween_property(_light, ^"light_energy", ENERGY * (1.0 - clampf(amount, 0.0, 0.92)), 0.03)
	dip.tween_property(_light, ^"light_energy", ENERGY, 0.05 + 0.22 * amount)


func _build() -> void:
	_part(HOUSING, _material(PAINT, 0.5, 0.2))
	_part(RIM, _material(CHROME, 0.35, 0.7))
	_glass = _material(LIGHT, 0.3, 0.0)
	_glass.emission = LIGHT
	_glass.emission_energy_multiplier = GLOW
	_part(GLASS, _glass)
	_light = SpotLight3D.new()
	_light.name = "Light"
	_light.position.z = -GLASS[GLASS.size() - 1].x
	_light.spot_range = REACH
	_light.spot_angle = ANGLE
	_light.light_energy = ENERGY
	_light.light_color = LIGHT
	add_child(_light)


func _part(rings: Array[Vector2], material: StandardMaterial3D) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = turned(rings)
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)


static func _material(colour: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness
	material.metallic = metallic
	return material


## A flat-faced body of revolution about the Z axis, its rings going forward (-Z).
static func turned(rings: Array[Vector2]) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for ring: int in rings.size() - 1:
		for side: int in SIDES:
			var a: Vector3 = _on_ring(rings[ring], side)
			var b: Vector3 = _on_ring(rings[ring], side + 1)
			var c: Vector3 = _on_ring(rings[ring + 1], side + 1)
			var d: Vector3 = _on_ring(rings[ring + 1], side)
			for corner: Vector3 in [a, b, c, a, c, d]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


static func _on_ring(ring: Vector2, side: int) -> Vector3:
	var angle: float = TAU * side / SIDES
	return Vector3(cos(angle) * ring.y, sin(angle) * ring.y, -ring.x)
