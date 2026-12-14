class_name TowerSite
extends Node3D
## The lit clearing around the forestry tower (docs/story/NEW_MECHANICS.md M17): four floodlight poles, the pool of light
## on the ground (`LitArea` 72 x 72: a player in it counts as lit for the cow's eyes), the `LightFearZone` of 26 m the cow
## will not enter, and the `TowerPower` that switches them all. Built from primitives; the chapter places it at the
## tower with `TowerSite.build`. Everything is built the same way on every peer.

const POLE_OFFSET: float = 16.0
const POLE_HEIGHT: float = 7.0
const POOL_SIZE: float = 72.0
const POOL_REACH: float = 36.0
const FALLOFF_FROM: float = 22.0
const POLE_COLOUR: Color = Color(0.22, 0.2, 0.18)
const LAMP_COLOUR: Color = Color(1.0, 0.92, 0.75)
const FLOOD_ENERGY: float = 3.2
const FLOOD_RANGE: float = 34.0
const FLOOD_ANGLE: float = 62.0

## True draws a thin ring at the edge of the zone, for the capture that checks the boundary (not shipped on).
var show_boundary: bool = false
var power: TowerPower
var zone: LightFearZone
var pool: LitArea
var lamps: Array[SpotLight3D] = []


## A site at `centre` (ground level) with its power ON.
static func build(parent: Node, centre: Vector3, with_boundary: bool = false) -> TowerSite:
	var site: TowerSite = TowerSite.new()
	site.name = "TowerSite"
	site.position = centre
	site.show_boundary = with_boundary
	parent.add_child(site)
	return site


func _ready() -> void:
	power = TowerPower.new()
	power.name = "Power"
	add_child(power)
	pool = LitArea.new()
	pool.name = "Pool"
	pool.size = Vector3(POOL_SIZE, 6.0, POOL_SIZE)
	pool.position = Vector3(0.0, 2.0, 0.0)
	add_child(pool)
	zone = LightFearZone.new()
	zone.name = "Zone"
	add_child(zone)
	for index: int in 4:
		_build_pole(index)
	power.lamps.assign(lamps)
	pool.lamps.assign(lamps)
	power.add_zone(zone)
	_build_ground_glow()
	if show_boundary:
		_build_boundary_ring()


func _build_pole(index: int) -> void:
	var corner: Vector3 = Vector3(POLE_OFFSET if index % 2 == 0 else -POLE_OFFSET, 0.0, POLE_OFFSET if index < 2 else -POLE_OFFSET)
	var pole: StaticBody3D = Graybox.box(self, Vector3(0.3, POLE_HEIGHT, 0.3), corner + Vector3(0.0, POLE_HEIGHT / 2.0, 0.0), POLE_COLOUR)
	pole.name = "Pole%d" % index
	var head: Node3D = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, POLE_HEIGHT / 2.0 + 0.1, 0.0)
	pole.add_child(head)
	var lens: MeshInstance3D = Graybox.visual(head, Vector3(0.7, 0.35, 0.45), Vector3.ZERO, LAMP_COLOUR, true)
	lens.name = "Lens"
	var light: SpotLight3D = SpotLight3D.new()
	light.name = "Light"
	light.light_color = LAMP_COLOUR
	light.light_energy = FLOOD_ENERGY
	light.spot_range = FLOOD_RANGE
	light.spot_angle = FLOOD_ANGLE
	light.shadow_enabled = false
	head.add_child(light)
	# Aimed outward and down, so the pool of light reaches 36 m from the middle.
	var outward: Vector3 = Vector3(corner.x, 0.0, corner.z).normalized()
	light.transform = Transform3D(Basis.looking_at(outward * 14.0 + Vector3.DOWN * (POLE_HEIGHT + 0.1), Vector3.UP), Vector3.ZERO)
	lamps.append(light)


## A faint warm disc on the ground: full to 22 m, fading to nothing at 36 m, so the edge of the safe place can be read.
func _build_ground_glow() -> void:
	var gradient: Gradient = Gradient.new()
	var fade_start: float = FALLOFF_FROM / POOL_REACH
	gradient.offsets = PackedFloat32Array([0.0, fade_start, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 0.9, 0.65, 0.2), Color(1.0, 0.9, 0.65, 0.16), Color(1.0, 0.9, 0.65, 0.0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(POOL_REACH * 2.0, POOL_REACH * 2.0)
	quad.orientation = PlaneMesh.FACE_Y
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow: MeshInstance3D = MeshInstance3D.new()
	glow.name = "GroundGlow"
	glow.mesh = quad
	glow.material_override = material
	glow.position = Vector3(0.0, 0.05, 0.0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	power.state_changed.connect(func(_state: int) -> void: glow.visible = power.is_powered())


func _build_boundary_ring() -> void:
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.name = "BoundaryRing"
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = zone.radius - 0.08
	torus.outer_radius = zone.radius + 0.08
	torus.rings = 64
	torus.ring_segments = 4
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.1, 0.0)
	ring.material_override = Graybox.material(Color(0.3, 0.8, 1.0))
	add_child(ring)
