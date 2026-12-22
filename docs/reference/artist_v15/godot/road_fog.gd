extends Node
## CowHorror v15: туман на степной дороге (конец главы 1). Узел RoadFog создаёт cowhorror_setup.gd, если в куске есть marker_fog_peak.
##
## После склейки за мостом тумана почти нет, и чем дальше едем, тем он гуще: от marker_fog_start до marker_fog_peak
## (одинокое дерево и колючки). Вокруг камеры — прозрачный пузырь, как в кукурузе, только чуть теснее: у каждого игрока
## свой, сам себя и велик видит хорошо, а колючки на дороге — уже нет.
##   clear_for_cow(sec)  — прибежали к великам: туман расползается, корову на дороге видно;
##   clear_all(sec)      — у стада и дальше: остаётся лёгкая дымка, с ней же начинается ферма.
## Считается отдельно на каждом компьютере по своей камере. Окружение (Environment) берёт из WorldEnvironment сцены.

signal peak_reached
const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")

@export var color_far := Color(0.105, 0.125, 0.165)     ## цвет дымки в начале
@export var color_peak := Color(0.215, 0.235, 0.265)    ## цвет «молока» у дерева
@export var begin_far := 24.0      ## с какого расстояния начинается туман, м: начало дороги …
@export var begin_peak := 4.0      ## … и у дерева (радиус прозрачного пузыря)
@export var end_far := 210.0       ## где уже ничего не видно: начало …
@export var end_peak := 28.0       ## … и у дерева
@export var wisps := true          ## плывущие клочья

var level := 0.0                   # 0..1 — насколько сгустился
var cleared := 0.0                 # 0..1 — насколько разошёлся
var _env: Environment
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _peak := false
var _max_only := true
var _w: CPUParticles3D
var _wm: StandardMaterial3D
var _vol0 := -1.0
var _halos: Array[Node3D] = []        # дальние огни фермы: в тумане их не видно


func setup_from(root: Node) -> void:
	_a = (root.find_child("marker_fog_start", true, false) as Node3D).global_position
	_b = (root.find_child("marker_fog_peak", true, false) as Node3D).global_position
	for n in root.find_children("*_halo", "MeshInstance3D", true, false):
		_halos.append(n)


func _find_env() -> void:
	var st: Array[Node] = [get_tree().root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n is WorldEnvironment and (n as WorldEnvironment).environment:
			var we := n as WorldEnvironment
			we.environment = we.environment.duplicate()      # чужой файл .tres не портим
			_env = we.environment
			break
		st.append_array(n.get_children())
	if _env == null:
		return
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_sky_affect = 1.0
	_vol0 = _env.volumetric_fog_density
	if wisps:
		_make_wisps()


func clear_for_cow(sec := 5.0) -> void:
	create_tween().tween_property(self, "cleared", 0.62, sec).set_trans(Tween.TRANS_SINE)


func clear_all(sec := 8.0) -> void:
	create_tween().tween_property(self, "cleared", 0.9, sec).set_trans(Tween.TRANS_SINE)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _env == null:
		_find_env()
		if _env == null:
			return
	var ab := _b - _a
	var t := clampf((cam.global_position - _a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var want := pow(t, 0.85)
	level = maxf(level, want) if _max_only else want         # назад по дороге туман уже не редеет
	if level > 0.97 and not _peak:
		_peak = true
		peak_reached.emit()
	var k := level * (1.0 - cleared)
	# ближе к дереву пузырь сжимается: логарифмически, чтобы нарастало ровно на глаз
	_env.fog_depth_begin = exp(lerpf(log(begin_far), log(begin_peak), k))
	_env.fog_depth_end = exp(lerpf(log(end_far), log(end_peak), k))
	_env.fog_depth_curve = lerpf(1.0, 0.62, k)
	_env.fog_density = lerpf(0.72, 0.985, k)
	_env.fog_light_color = color_far.lerp(color_peak, k)
	_env.fog_light_energy = 1.0
	if _env.background_mode == Environment.BG_COLOR:
		_env.background_color = _env.fog_light_color.darkened(0.35 * (1.0 - k))
	if _env.volumetric_fog_enabled and _vol0 >= 0.0:
		_env.volumetric_fog_density = lerpf(_vol0 * 0.6, _vol0 * 1.6, k)
	for h in _halos:
		h.visible = k < 0.35
	if _w:
		_w.global_position = cam.global_position + Vector3(0, -0.6, 0)
		_w.emitting = k > 0.12
		_wm.albedo_color = Color(_env.fog_light_color.r * 1.5, _env.fog_light_color.g * 1.5, _env.fog_light_color.b * 1.5, 0.34 * k)


## Клочья плывут поперёк дороги. Как кукуруза, у самой камеры прозрачные — не залепляют глаза.
func _make_wisps() -> void:
	_w = CPUParticles3D.new()
	_w.amount = 34; _w.lifetime = 9.0; _w.preprocess = 6.0; _w.local_coords = false
	_w.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _w.emission_box_extents = Vector3(22, 1.2, 22)
	_w.direction = Vector3(0.35, 0.0, 1.0); _w.spread = 14.0; _w.gravity = Vector3.ZERO
	_w.initial_velocity_min = 0.3; _w.initial_velocity_max = 1.0
	_w.scale_amount_min = 3.5; _w.scale_amount_max = 8.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_w.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(1.0, 0.55)
	_wm = StandardMaterial3D.new()
	_wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wm.vertex_color_use_as_albedo = true
	_wm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_wm.albedo_texture = load("res://cowhorror_assets/assets/weather/textures/tex_fog_puff.png")
	_wm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_wm.distance_fade_min_distance = 3.0
	_wm.distance_fade_max_distance = 9.0
	_wm.disable_fog = true
	_wm.disable_receive_shadows = true
	q.material = _wm; _w.mesh = q
	_w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_w)
