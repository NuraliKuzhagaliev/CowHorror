extends Node
## CowHorror v15: гроза с дождём. Узел Storm на ферме создаёт cowhorror_setup.gd (спит до start). Можно добавить и руками в любую сцену.
##   start(sec)        — тучи, ветер, дождь за sec секунд; молнии сами, раз в 6–16 с;
##   stop(sec)         — стихает;
##   flash(power)      — молния «в небе» прямо сейчас (гром — чуть позже);
##   strike(pos)       — видимый разряд в точку + близкий гром: превращение коровы, конец фермы.
##   wind_boost        — во сколько раз сильнее качаются поля (1 → 1.8).
## Дождь идёт вокруг камеры каждого игрока и не идёт под крышей: луч вверх, в кабине и в доме слышен глухо.

signal lightning(power: float)
signal thunder(near: bool)
const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")

@export var autostart := false
@export var amount := 1500
@export var min_gap := 6.0
@export var max_gap := 16.0
@export var fog_color := Color(0.075, 0.09, 0.115)
@export var fog_end := 95.0
@export var wind_boost := 1.8

var power := 0.0                    # 0..1 — сила непогоды
var _on := false
var _rain: CPUParticles3D
var _splash: CPUParticles3D
var _snd: AudioStreamPlayer
var _sun: DirectionalLight3D
var _env: Environment
var _env0 := {}
var _next := 4.0
var _roof := 0.0
var _winds: Array = []             # [ShaderMaterial, sway]
var _mat: StandardMaterial3D
var _ray := 0


func _ready() -> void:
	set_process(true)
	if autostart:
		start.call_deferred(4.0)


func start(sec := 6.0) -> void:
	if _on:
		return
	_on = true
	_build()
	create_tween().tween_property(self, "power", 1.0, sec).set_trans(Tween.TRANS_SINE)
	_next = 1.2
	Fx.sound(self, "thunder_far", Vector3.INF, -2.0)


func stop(sec := 10.0) -> void:
	_on = false
	create_tween().tween_property(self, "power", 0.0, sec)


func _build() -> void:
	if _rain:
		return
	_rain = CPUParticles3D.new()
	_rain.amount = amount; _rain.lifetime = 0.75; _rain.preprocess = 0.7; _rain.local_coords = false
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _rain.emission_box_extents = Vector3(11, 1.5, 11)
	_rain.direction = Vector3(0.16, -1.0, 0.07); _rain.spread = 2.5
	_rain.initial_velocity_min = 15.0; _rain.initial_velocity_max = 19.0; _rain.gravity = Vector3(0, -6, 0)
	_rain.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	_rain.scale_amount_min = 0.7; _rain.scale_amount_max = 1.25
	var q := QuadMesh.new(); q.size = Vector2(0.014, 0.62)
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.62, 0.69, 0.78, 0.3)
	_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_mat.billboard_keep_scale = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.disable_receive_shadows = true
	q.material = _mat; _rain.mesh = q
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain)
	_splash = CPUParticles3D.new()                       # брызги на земле
	_splash.amount = 220; _splash.lifetime = 0.22; _splash.local_coords = false
	_splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _splash.emission_box_extents = Vector3(9, 0.03, 9)
	_splash.direction = Vector3.UP; _splash.spread = 35.0; _splash.initial_velocity_max = 0.9; _splash.gravity = Vector3(0, -4, 0)
	var bq := QuadMesh.new(); bq.size = Vector2(0.026, 0.018)
	var bm := _mat.duplicate() as StandardMaterial3D
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	bm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	bm.distance_fade_min_distance = 1.0
	bm.distance_fade_max_distance = 2.5
	bq.material = bm; _splash.mesh = bq
	add_child(_splash)
	_snd = AudioStreamPlayer.new()
	var pth := "res://cowhorror_assets/assets/audio/rain_loop.wav"
	if ResourceLoader.exists(pth):
		var st := (load(pth) as AudioStreamWAV).duplicate() as AudioStreamWAV
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_end = int(st.get_length() * st.mix_rate)
		_snd.stream = st
		_snd.volume_db = -60.0
	add_child(_snd)
	if _snd.stream:
		_snd.play()
	_sun = DirectionalLight3D.new()                      # вспышка молнии
	_sun.light_color = Color(0.72, 0.8, 1.0); _sun.light_energy = 0.0
	_sun.rotation_degrees = Vector3(-52, 35, 0)
	add_child(_sun)
	var stk: Array[Node] = [get_tree().root]
	while not stk.is_empty():
		var n: Node = stk.pop_back()
		if n is WorldEnvironment and (n as WorldEnvironment).environment and _env == null:
			(n as WorldEnvironment).environment = (n as WorldEnvironment).environment.duplicate()
			_env = (n as WorldEnvironment).environment
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(i)
				if m is ShaderMaterial and String(m.resource_name).ends_with("_wind"):
					_winds.append([m, float((m as ShaderMaterial).get_shader_parameter("sway"))])
		stk.append_array(n.get_children())
	if _env:
		_env0 = {"c": _env.fog_light_color, "bg": _env.background_color, "amb": _env.ambient_light_energy, "d": _env.fog_density}


func _process(dt: float) -> void:
	if _rain == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_ray += 1
	if _ray % 6 == 0:                                     # крыша над головой?
		var sp := cam.get_world_3d().direct_space_state
		var p := cam.global_position
		var up := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.1, 0), p + Vector3(0, 14, 0)))
		_roof = move_toward(_roof, 0.0 if up.is_empty() else 1.0, 0.25)
		var dn := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -8, 0)))
		if not dn.is_empty():
			_splash.global_position = Vector3(p.x, dn.position.y + 0.04, p.z)
	var vel := Vector3.ZERO
	var par := cam.get_parent()
	while par:
		if par is CharacterBody3D: vel = (par as CharacterBody3D).velocity; break
		if par is RigidBody3D: vel = (par as RigidBody3D).linear_velocity; break
		par = par.get_parent()
	_rain.global_position = cam.global_position + Vector3(-1.2, 7.0, -0.5) + vel * 0.35
	_rain.emitting = power > 0.05 and _roof < 0.5
	_rain.visible = _roof < 0.5
	_splash.emitting = _rain.emitting
	_mat.albedo_color.a = 0.32 * power
	if _snd.stream:
		_snd.volume_db = lerpf(-60.0, -7.0, sqrt(power)) - 9.0 * _roof
	for w in _winds:
		(w[0] as ShaderMaterial).set_shader_parameter("sway", w[1] * lerpf(1.0, wind_boost, power))
	if _env:
		var c: Color = (_env0["c"] as Color).lerp(fog_color, power)
		_env.fog_light_color = c.lerp(Color(0.55, 0.62, 0.75), clampf(_sun.light_energy * 0.22, 0.0, 0.8))
		_env.background_color = (_env0["bg"] as Color).lerp(fog_color * 0.8, power).lerp(Color(0.5, 0.57, 0.7), clampf(_sun.light_energy * 0.25, 0.0, 0.85))
		_env.ambient_light_energy = float(_env0["amb"]) * lerpf(1.0, 0.8, power) + _sun.light_energy * 0.25
	if _on and power > 0.3:
		_next -= dt
		if _next <= 0.0:
			_next = randf_range(min_gap, max_gap)
			flash(randf_range(0.5, 1.0))


func flash(p := 1.0) -> void:
	_build()
	lightning.emit(p)
	_sun.rotation_degrees = Vector3(randf_range(-65, -35), randf_range(0, 360), 0)
	var tw := create_tween()                             # двойной-тройной проблеск
	for k in randi_range(2, 4):
		tw.tween_property(_sun, "light_energy", 2.6 * p * randf_range(0.5, 1.0), 0.03)
		tw.tween_property(_sun, "light_energy", 0.25 * p, randf_range(0.05, 0.12))
	tw.tween_property(_sun, "light_energy", 0.0, 0.35)
	var near := p > 0.8
	await get_tree().create_timer(0.35 if near else randf_range(1.0, 2.6)).timeout
	Fx.sound(self, "thunder_near" if near else "thunder_far", Vector3.INF, lerpf(-8.0, 3.0, p))
	Fx.shake(self, 0.12 * p, 1.4)
	thunder.emit(near)


func strike(pos: Vector3, height := 60.0) -> void:
	_build()
	var im := ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.86, 0.92, 1.0); m.disable_fog = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(mi)
	var cam := get_viewport().get_camera_3d()
	var side := (cam.global_position - pos).cross(Vector3.UP).normalized() if cam else Vector3.RIGHT
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, m)
	var trunk: Array[Vector3] = [pos + Vector3(randf_range(-9, 9), height, randf_range(-9, 9))]
	var n := 13
	for i in range(1, n + 1):
		var t := float(i) / n
		var j := 3.2 * (1.0 - t)
		trunk.append(trunk[0].lerp(pos, t) + Vector3(randf_range(-j, j), 0, randf_range(-j, j)))
	_bolt(im, trunk, side, 0.26)
	for b in 4:                                            # боковые ветки
		var i0 := randi_range(2, n - 4)
		var br: Array[Vector3] = [trunk[i0]]
		var dir := Vector3(randf_range(-1, 1), -0.9, randf_range(-1, 1)).normalized()
		for k in randi_range(3, 5):
			br.append(br[-1] + (dir + Vector3(randf_range(-.5, .5), 0, randf_range(-.5, .5))) * 3.0)
		_bolt(im, br, side, 0.1)
	im.surface_end()
	var l := OmniLight3D.new()
	l.omni_range = 45.0; l.light_energy = 9.0; l.light_color = Color(0.75, 0.84, 1.0)
	add_child(l); l.global_position = pos + Vector3(0, 3, 0)
	_sun.light_energy = 3.2
	lightning.emit(1.0)
	Fx.sound(self, "thunder_near", Vector3.INF, 6.0)
	Fx.shake(self, 0.55, 1.6, pos, 90.0)
	thunder.emit(true)
	var tw := create_tween()
	tw.tween_property(_sun, "light_energy", 0.6, 0.07)
	tw.parallel().tween_property(l, "light_energy", 2.0, 0.07)
	tw.tween_property(_sun, "light_energy", 2.6, 0.03)
	tw.parallel().tween_property(l, "light_energy", 8.0, 0.03)
	tw.tween_property(_sun, "light_energy", 0.0, 0.4)
	tw.parallel().tween_property(l, "light_energy", 0.0, 0.5)
	await get_tree().create_timer(0.2).timeout
	for i in 3:
		await get_tree().process_frame           # на слабом компьютере разряд всё равно успевают увидеть
	mi.queue_free()
	await tw.finished
	l.queue_free()


func _bolt(im: ImmediateMesh, p: Array[Vector3], side: Vector3, w: float) -> void:
	for i in p.size() - 1:
		var a := w * (1.0 - 0.6 * i / p.size())
		var s := side * a
		for v in [p[i] - s, p[i] + s, p[i + 1] + s, p[i] - s, p[i + 1] + s, p[i + 1] - s]:
			im.surface_add_vertex(v)
