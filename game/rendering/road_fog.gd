class_name RoadFog
extends Node3D
## The fog of the steppe road (chapter 1 after the time skip; the artist's road_fog.gd): almost none at first, thicker
## and thicker towards the lone tree. Every player has a clear bubble round their own eyes, so they see themselves and
## the bike well and the thorns on the road not at all. When the cow stands under her lamp it parts (`CLEAR_COW`), from
## the herd on only a haze is left (`CLEAR_ALL`), the one the farm begins with.
## Every peer reckons it from its own camera; how far it has parted is the host's word.

const NODE_NAME: String = "RoadFog"
const START_MARK: String = "marker_fog_start"
const PEAK_MARK: String = "marker_fog_peak"
const PUFF: Texture2D = preload("res://assets/weather/textures/tex_fog_puff.png")

## Where the fog begins and where nothing is seen any more (metres): x at the start of the road, y at the tree.
const BEGIN: Vector2 = Vector2(24.0, 4.0)
const END: Vector2 = Vector2(210.0, 28.0)
const CURVE: Vector2 = Vector2(1.0, 0.62)
const DENSITY: Vector2 = Vector2(0.72, 0.985)
const FAR_COLOUR: Color = Color(0.07, 0.088, 0.122)
const PEAK_COLOUR: Color = Color(0.15, 0.166, 0.192)
const SKY_AFFECT: Vector2 = Vector2(0.12, 1.0)
## How far it parts (0 as thick as the place has it, 1 gone), or closes (below 0): thicker at the thorns, and so thick when
## Arman goes behind the tree that nothing is seen 10 m away (the owner's change 21 of 2026-12-23).
const CLEAR_NONE: float = 0.0
const THICK: float = -0.25
const CLOSED: float = -0.55
## When they go to look for him: the tree is just seen from the bikes (18 m), a dark shape.
const CLEAR_TREE: float = -0.08
const CLEAR_COW: float = 0.62
const CLEAR_ALL: float = 0.9
## The lights of the farm are not seen through more than this.
const HIDES_LIGHTS_FROM: float = 0.35
const WISPS_FROM: float = 0.12
const WISP_COUNT: int = 34
const WISP_ALPHA: float = 0.3

## 0..1: how thick it has got on this peer. It never thins again on the way back.
var level: float = 0.0
## How far it has parted (up to 1) or closed (below 0) (the same on every peer).
var cleared: float = CLEAR_NONE

var _environment: Environment
var _from: Vector3
var _to: Vector3
var _halos: Array[Node3D] = []
var _wisps: CPUParticles3D
var _wisp_look: StandardMaterial3D
var _aim: float = CLEAR_NONE
var _tween: Tween


## `environment` is the level's own (SteppeNight.build); `model` holds the two marks and the halos of the far lights.
static func create(level_node: Node3D, model: Node3D, environment: Environment) -> RoadFog:
	var fog: RoadFog = RoadFog.new()
	fog.name = NODE_NAME
	fog._environment = environment
	fog._from = SteppeKit.marker(model, START_MARK)
	fog._to = SteppeKit.marker(model, PEAK_MARK)
	for node: Node in model.find_children("*farm_far*_halo*", "MeshInstance3D", true, false):
		# The far ones shine through everything: `FarmAhead` shows them.
		if not String(node.name).ends_with(FarmAhead.FAR):
			fog._halos.append(node as Node3D)
	level_node.add_child(fog)
	return fog


func _ready() -> void:
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_build_wisps()
	_show(0.0)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	level = maxf(level, thickness_at(camera.global_position, _from, _to))
	_show(level * (1.0 - cleared))
	_wisps.global_position = camera.global_position + Vector3.DOWN * 0.6


## How thick it is at a point on the way from `from` to `to`: 0 at the first, 1 at the second and past it.
static func thickness_at(point: Vector3, from: Vector3, to: Vector3) -> float:
	var way: Vector3 = to - from
	return pow(clampf((point - from).dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0), 0.85)


## Where nothing is seen any more, at a thickness (metres). Even steps to the eye: in logarithms.
static func sight_at(thickness: float) -> float:
	return exp(lerpf(log(END.x), log(END.y), thickness))


func _show(thickness: float) -> void:
	_environment.fog_depth_begin = exp(lerpf(log(BEGIN.x), log(BEGIN.y), thickness))
	_environment.fog_depth_end = sight_at(thickness)
	# Closed, it only comes nearer: colour and curve stay as at their thickest.
	var share: float = minf(thickness, 1.0)
	_environment.fog_depth_curve = lerpf(CURVE.x, CURVE.y, share)
	_environment.fog_density = lerpf(DENSITY.x, 1.0 if thickness > 1.0 else DENSITY.y, share)
	_environment.fog_light_color = FAR_COLOUR.lerp(PEAK_COLOUR, share)
	_environment.fog_sky_affect = lerpf(SKY_AFFECT.x, SKY_AFFECT.y, share)
	for halo: Node3D in _halos:
		halo.visible = thickness < HIDES_LIGHTS_FROM
	_wisps.emitting = thickness > WISPS_FROM
	_wisp_look.albedo_color = Color(_environment.fog_light_color * 1.5, WISP_ALPHA * share)


## Host: it parts (or closes) to `share` over `seconds`, on every peer.
func clear_to(share: float, seconds: float) -> void:
	if multiplayer.is_server() and not is_equal_approx(share, _aim):
		_apply_clear.rpc(share, seconds)


func send_state(peer_id: int) -> void:
	_apply_clear.rpc_id(peer_id, _aim, 0.0)


@rpc("authority", "call_local", "reliable")
func _apply_clear(share: float, seconds: float) -> void:
	if not is_finite(share) or not is_finite(seconds):
		return
	_aim = clampf(share, CLOSED, 1.0)
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0:
		cleared = _aim
		return
	_tween = create_tween()
	_tween.tween_property(self, ^"cleared", _aim, minf(seconds, 30.0)).set_trans(Tween.TRANS_SINE)


## Rags of it drift across the road; right before the eyes they are clear, like the corn.
func _build_wisps() -> void:
	_wisps = CPUParticles3D.new()
	_wisps.name = "Wisps"
	_wisps.amount = WISP_COUNT
	_wisps.lifetime = 9.0
	_wisps.preprocess = 6.0
	_wisps.local_coords = false
	_wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wisps.emission_box_extents = Vector3(22.0, 1.2, 22.0)
	_wisps.direction = Vector3(0.35, 0.0, 1.0)
	_wisps.spread = 14.0
	_wisps.gravity = Vector3.ZERO
	_wisps.initial_velocity_min = 0.3
	_wisps.initial_velocity_max = 1.0
	_wisps.scale_amount_min = 3.5
	_wisps.scale_amount_max = 8.0
	var life: Gradient = Gradient.new()
	life.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	life.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_wisps.color_ramp = life
	_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wisp_look = StandardMaterial3D.new()
	_wisp_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wisp_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wisp_look.vertex_color_use_as_albedo = true
	_wisp_look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_wisp_look.albedo_texture = PUFF
	_wisp_look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_wisp_look.distance_fade_min_distance = 3.0
	_wisp_look.distance_fade_max_distance = 9.0
	_wisp_look.disable_fog = true
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(1.0, 0.55)
	card.material = _wisp_look
	_wisps.mesh = card
	add_child(_wisps)
