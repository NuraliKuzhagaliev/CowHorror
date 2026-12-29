class_name RoadFog
extends Node3D
## The fog of the steppe road (chapter 1 after the time skip; after the artist's road_fog.gd of map set v23): almost none at
## first, thicker and thicker towards the lone tree, and thicker still with every mended bike, until nothing is seen a few
## metres off. It is dark: the thicker it is the less light comes through, it never brightens the picture. The low mist on
## the ground goes with it, and the street lamps glow no farther than it lets them. Every player has a clear bubble round
## their own eyes. When the tape has been watched it thins, when the cow stands under her lamp it parts (`CLEAR_COW`), from
## the herd on only a haze is left (`CLEAR_ALL`), and in the field it becomes the plain night the farm begins with
## (`hand_over`). Every peer reckons it from its own camera; how far it has parted is the host's word.

const NODE_NAME: String = "RoadFog"
const START_MARK: String = "marker_fog_start"
const PEAK_MARK: String = "marker_fog_peak"
const PUFF: Texture2D = preload("res://assets/weather/textures/tex_fog_puff.png")

## Where the fog begins and where nothing is seen any more (metres): x at the start of the road, y at the tree, z closed.
const BEGIN: Vector3 = Vector3(24.0, 4.0, 1.1)
const END: Vector3 = Vector3(210.0, 26.0, 6.5)
const CURVE: Vector3 = Vector3(1.0, 0.62, 0.8)
const DENSITY: Vector3 = Vector3(0.8, 0.985, 1.0)
const COLOURS: Array[Color] = [Color(0.038, 0.041, 0.074), Color(0.04, 0.046, 0.056), Color(0.026, 0.03, 0.037)]
## The sky goes under between these thicknesses, and the fog takes no colour from it any more.
const SKY_UNDER: Vector2 = Vector2(0.3, 0.96)
const SKY_COLOUR_GOES: Vector2 = Vector2(0.1, 0.8)
const CLEAR_SKY: float = 0.3
## How far it parts (0 as thick as the place has it, 1 gone), or closes (below 0; -1 as thick as it gets).
const CLEAR_NONE: float = 0.0
const THICK: float = -0.12
## Arman goes behind the tree: nobody by the bikes sees that far any more (the owner's change 21 of 2026-12-23).
const HIDES_HIM: float = -0.45
const CLOSED: float = -1.0
## With every step of the repair it closes on, noticeably once this share of the bikes is mended.
const REPAIR_FROM: float = 0.2
const REPAIR_SECONDS: float = 4.0
## When they go to look for him: the tree is just seen from the bikes (18 m), a dark shape.
const CLEAR_TREE: float = -0.08
## The tape is watched.
const CLEAR_TAPE: float = 0.42
const CLEAR_COW: float = 0.62
const CLEAR_ALL: float = 0.9
## The moon stands here at the start of the road, and moves to its place for the rest of the night when nobody sees the sky.
const FIRST_HEADING: float = 105.0
const SKY_GONE: float = 0.97
## The low mist: x at the tree, y closed (metres from the eye: nothing of it, all of it).
const MIST_NEAR: Vector2 = Vector2(3.6, 1.6)
const MIST_FAR: Vector2 = Vector2(12.5, 5.5)
const MIST_STRENGTH: Vector2 = Vector2(0.72, 1.0)
const MIST_DARK: float = 0.92
## How far the lamps glow in the thick of it (metres).
const GLOW_REACH: float = 12.0
const GLOW_CURVE: float = 0.45
const WISPS_FROM: float = 0.12
const WISP_COUNT: int = 34
const WISP_ALPHA: float = 0.4
const WISP_LIGHT: float = 1.35

## 0..1: how thick it has got on this peer. It never thins again on the way back.
var level: float = 0.0
## How far it has parted (up to 1) or closed (below 0) (the same on every peer).
var cleared: float = CLEAR_NONE

## 0..1: how far it has become the plain night of the sky (`hand_over`).
var handed: float = 0.0

var _sky: SkyRig
var _environment: Environment
var _from: Vector3
var _to: Vector3
var _mist: Array[ShaderMaterial] = []
var _wisps: CPUParticles3D
var _wisp_look: StandardMaterial3D
var _aim: float = CLEAR_NONE
var _tween: Tween
var _handing: Tween


## `sky` is the level's own (SteppeNight.build); `model` holds the two marks and the low mist.
static func create(level_node: Node3D, model: Node3D, sky: SkyRig) -> RoadFog:
	var fog: RoadFog = RoadFog.new()
	fog.name = NODE_NAME
	fog._sky = sky
	fog._environment = sky.environment
	fog._from = SteppeKit.marker(model, START_MARK)
	fog._to = SteppeKit.marker(model, PEAK_MARK)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		if node.is_in_group(MapDress.MIST_GROUP):
			fog._mist.append((node as MeshInstance3D).get_active_material(0) as ShaderMaterial)
	level_node.add_child(fog)
	return fog


func _ready() -> void:
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_build_wisps()
	_show(0.0)


func _exit_tree() -> void:
	# The glows are shared by all the maps.
	MapDress.set_glow_reach(MapDress.HALO_REACH)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	level = maxf(level, thickness_at(camera.global_position, _from, _to))
	_show(level * (1.0 - cleared))
	if level > SKY_GONE and _sky.heading != SteppeNight.HEADING:
		_sky.heading = SteppeNight.HEADING
	_wisps.global_position = camera.global_position + Vector3.DOWN * 0.6


## How thick it is at a point on the way from `from` to `to`: 0 at the first, 1 at the second and past it.
static func thickness_at(point: Vector3, from: Vector3, to: Vector3) -> float:
	var way: Vector3 = to - from
	return pow(clampf((point - from).dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0), 0.85)


## Where nothing is seen any more, at a thickness (metres): 0 clear, 1 as at the tree, 2 closed.
static func sight_at(thickness: float) -> float:
	return _by_eye(END, thickness)


## How far it closes when this share of the bikes is mended (`clear_to`).
static func closed_by_repair(share: float) -> float:
	return lerpf(HIDES_HIM, CLOSED, smoothstep(REPAIR_FROM, 1.0, share))


## Even steps to the eye: in logarithms.
static func _by_eye(metres: Vector3, thickness: float) -> float:
	return exp(_between(Vector3(log(metres.x), log(metres.y), log(metres.z)), thickness))


static func _between(values: Vector3, thickness: float) -> float:
	return lerpf(lerpf(values.x, values.y, minf(thickness, 1.0)), values.z, clampf(thickness - 1.0, 0.0, 1.0))


func _show(thickness: float) -> void:
	var share: float = minf(thickness, 1.0)
	var closed: float = clampf(thickness - 1.0, 0.0, 1.0)
	var night: SkyRig.Look = _sky.look
	var colour: Color = COLOURS[0].lerp(COLOURS[1], share).lerp(COLOURS[2], closed).lerp(night.fog, handed)
	_environment.fog_depth_begin = lerpf(_by_eye(BEGIN, thickness), night.fog_depth.x, handed)
	_environment.fog_depth_end = lerpf(sight_at(thickness), night.fog_depth.y, handed)
	_environment.fog_depth_curve = lerpf(_between(CURVE, thickness), night.fog_depth.z, handed)
	_environment.fog_density = lerpf(_between(DENSITY, thickness), night.fog_depth.w, handed)
	_environment.fog_light_color = colour
	_environment.fog_sky_affect = lerpf(minf(night.fog_sky.y, CLEAR_SKY), 1.0, smoothstep(SKY_UNDER.x, SKY_UNDER.y, share) * (1.0 - handed))
	_environment.fog_aerial_perspective = night.fog_sky.x * maxf(1.0 - smoothstep(SKY_COLOUR_GOES.x, SKY_COLOUR_GOES.y, share), handed)
	_wisps.emitting = thickness > WISPS_FROM and handed < 0.5
	_wisp_look.albedo_color = Color(colour * WISP_LIGHT, WISP_ALPHA * share * (1.0 - handed))
	_show_mist(share * (1.0 - handed), closed, colour)
	var dimmed: float = lerpf(MapDress.HALO_REACH, GLOW_REACH, pow(share, GLOW_CURVE)) * lerpf(1.0, GLOW_CURVE, closed)
	MapDress.set_glow_reach(lerpf(dimmed, MapDress.HALO_REACH, handed))


func _show_mist(share: float, closed: float, colour: Color) -> void:
	for mist: ShaderMaterial in _mist:
		mist.set_shader_parameter(&"mist_color", Color(colour * MIST_DARK, 1.0))
		mist.set_shader_parameter(&"strength", minf(share * 1.15, 1.0) * lerpf(MIST_STRENGTH.x, MIST_STRENGTH.y, closed))
		mist.set_shader_parameter(&"near_m", lerpf(MIST_NEAR.x, MIST_NEAR.y, closed))
		mist.set_shader_parameter(&"far_m", lerpf(MIST_FAR.x, MIST_FAR.y, closed))


## Host: it parts (or closes) to `share` over `seconds`, on every peer.
func clear_to(share: float, seconds: float) -> void:
	if multiplayer.is_server() and not is_equal_approx(share, _aim):
		_apply_clear.rpc(share, seconds)


## Host: over `seconds` it becomes the plain night, the same as on the farm.
func hand_over(seconds: float) -> void:
	if multiplayer.is_server():
		_apply_hand_over.rpc(seconds)


func send_state(peer_id: int) -> void:
	_apply_clear.rpc_id(peer_id, _aim, 0.0)
	if _handing != null:
		_apply_hand_over.rpc_id(peer_id, 0.0)


@rpc("authority", "call_local", "reliable")
func _apply_hand_over(seconds: float) -> void:
	if not is_finite(seconds):
		return
	if _handing != null:
		_handing.kill()
	_handing = create_tween()
	_handing.tween_property(self, ^"handed", 1.0, clampf(seconds, 0.0, 30.0)).set_trans(Tween.TRANS_SINE)


## The fog is a fog again (a retry from before the field).
func _take_back() -> void:
	if _handing != null:
		_handing.kill()
		_handing = null
	handed = 0.0


@rpc("authority", "call_local", "reliable")
func _apply_clear(share: float, seconds: float) -> void:
	if not is_finite(share) or not is_finite(seconds):
		return
	_take_back()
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
