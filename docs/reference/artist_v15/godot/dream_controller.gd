extends Node3D
## CowHorror v14: один сон = один куб (dream_cube_N_<тема> из env_farm_dreams.glb). Скрипт вешает cowhorror_setup.gd.
## Сам мир сна строит dream_world.gd (бесконечный, генерируется вокруг игрока). Здесь — правила:
##   begin(player)            — игрок попадает в сон: стоит в проходе, впереди уходят трое «друзей»;
##   realized                 — дошёл до угла, проход пуст — «это сон»; дальше пугалки «режиссёра»;
##   set_pressure(0..1)       — насколько громко его будят снаружи (голос спасателя) или насколько далеко зашла
##                              эскалация (соло / все в клетках): небо и экран злее, пугалки чаще;
##   lethality ≥ fall_lethal  — только тогда сон может убить (охотники догоняют, падение в провал = смерть).
##                              До этого всё только пугает: охотник исчезает в шаге, падение — выброс на твёрдую землю;
##   kill(причина, force)     — смерть во сне → сигнал dream_died (= пробуждение в клетке). Без force при низкой
##                              lethality не убивает (сигнал npc_cue "scare_instead") и возвращает false;
##   wake()                   — сон окончен, мир сна стирается.
## Небо (v14, dream_sky.gdshader): сначала настоящее — ясная ночь с луной (дом, поле), поздние сумерки (дерево),
##   чёрная пустота (мост). Через sky_delay секунд после «понял, что это сон» оно за sky_morph_sec плавно
##   превращается в красный шум (сигнал npc_cue "sky_morph" — начало, "sky_noise" — всё съедено). Когда будят,
##   быстрее. Так во ВСЕХ снах. reveal_sky(сек) — превратить сразу.
## npc_scenes — массив PackedScene: модели «друзей» вместо капсул-заглушек (ведёт их сам генератор; если у модели
##   есть метод set_walking(bool), он вызывается).
## npc_cue(cube, what) — события для звука/монстров игры: start, slow_walk_on/off (игрок идёт медленно, бег выключен),
##   vanish, peek, breath_behind, friend_back, hunter, jumpscare, lights_out, sky_flash, tilt_tease, fell_back,
##   whisper, footsteps, cowbell, whistle, scream_far, door_slam, farmer_breath, scare_instead.
## wrapped(cube, shift) — мир сна сдвинулся (закольцовка): сдвиньте на shift своих монстров в этом кубе.

signal npc_cue(cube: Node3D, what: String)
signal realized(cube: Node3D)
signal dream_died(cube: Node3D, player: Node3D, elapsed_ms: int, reason: String)
signal woke(cube: Node3D, player: Node3D)
signal wrapped(cube: Node3D, shift: Vector3)

const SkyShader := preload("res://cowhorror_assets/godot/dream_sky.gdshader")
const DreamWorldScript := preload("res://cowhorror_assets/godot/dream_world.gd")

var index := 0
var scene_name := ""
var player: Node3D = null
var pressure := 0.0
var lethality := 0.05
@export var sky_delay := 10.0        # сек после «понял» до начала превращения неба
@export var sky_morph_sec := 45.0    # за сколько небо становится шумом
@export var npc_scenes: Array[PackedScene] = []
@export_range(0, 4) var friends := 0 # v15: сколько «друзей» впереди; 0 — сам посчитает (игроков в группе players столько же: остальные + Арман)
@export var fall_lethal := 0.3       # с какой lethality сон может убить (≈ pressure 0.5)
var markers := {}
var world: Node3D
var _sky: ShaderMaterial
var _t0 := 0
var _realized := false
var _rest: Transform3D
var _tw: Tween
var sky_morph := 0.0                 # 0 — настоящее небо, 1 — шум
var _sky_wait := -1.0
var _moon: DirectionalLight3D
const MOON_DIR := Vector3(-0.42, 0.52, -0.74)
var _tilt_t := 0.0
var _tilt_a := 0.0
var _tilt_axis := Vector3.RIGHT
var _seed_n := 0


func _ready() -> void:
	var parts := String(name).split("_")              # dream_cube_3_field
	index = int(parts[2]) if parts.size() > 2 else 0
	scene_name = parts[3] if parts.size() > 3 else ""
	_rest = transform
	var pre := "dream_%d_" % index
	for n in _all(self):
		var nm := String(n.name)
		if nm.begins_with(pre) and n is Node3D:
			markers[nm.substr(pre.length())] = n
		if nm == "dream_kit_materials" and n is Node3D:
			(n as Node3D).visible = false
		if n is MeshInstance3D:
			(n as MeshInstance3D).layers = 1 << 19        # слой 20: сны не попадают в обычные камеры/зонды
			if nm.contains("sky_shell"):
				_sky = ShaderMaterial.new()
				_sky.shader = SkyShader
				(n as MeshInstance3D).material_override = _sky
				(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world = DreamWorldScript.new()
	world.name = "DreamWorld"
	world.position = Vector3(0, -20.0, 0)
	add_child(world)
	world.connect("fell", func(_w): _on_fall())
	world.connect("caught", func(r): kill(r))
	world.connect("npc_cue", _on_cue)
	world.connect("realized_now", _on_realize)
	world.connect("wrapped", func(s): wrapped.emit(self, s))
	if scene_name in ["field", "tree"]:                    # слабый свет неба (только слой снов, без теней)
		_moon = DirectionalLight3D.new()
		_moon.light_cull_mask = 1 << 19
		_moon.shadow_enabled = false
		_moon.visible = false
		add_child(_moon)
		_moon.look_at_from_position(Vector3.ZERO, -MOON_DIR if scene_name == "field" else Vector3(-0.25, -0.35, 1.0), Vector3.UP)
	set_physics_process(true)
	set_process(true)                                      # скрипт вешают на узел, который уже в дереве: сам не включится
	_apply()


func _kit_materials() -> Dictionary:
	var d := {}
	var root: Node = get_parent() if get_parent() else self
	for n in _all(root):
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var m := (n as MeshInstance3D).mesh
			for i in m.get_surface_count():
				var mt := m.surface_get_material(i)
				if mt and mt.resource_name != "":
					d[mt.resource_name] = mt
	return d


func begin(p: Node3D) -> void:
	player = p
	_realized = false
	pressure = 0.0
	lethality = 0.05
	if _tw and _tw.is_running():
		_tw.kill()
	_tilt_a = 0.0
	transform = _rest
	_seed_n += 1
	_set_morph(0.0)
	_sky_wait = -1.0
	_tilt_t = 0.0
	world.set("npc_scenes", npc_scenes)
	world.set("friends_count", friends if friends > 0 else (clampi(get_tree().get_nodes_in_group("players").size(), 1, 4) if get_tree().get_nodes_in_group("players").size() > 0 else 3))
	if world.get("mats").is_empty():
		world.call("setup", scene_name, index * 1000 + 17, _kit_materials())
	world.set("seed_", index * 1000 + 17 + _seed_n * 7919)   # каждый раз немного другой сон
	world.set("pressure", 0.0)
	world.set("lethal", false)
	world.call("start", p)
	_t0 = Time.get_ticks_msec()
	_apply()
	npc_cue.emit(self, "start")


func set_pressure(v: float) -> void:
	pressure = clampf(v, 0.0, 1.0)
	lethality = lerpf(0.05, 1.0, pressure * pressure)
	world.set("pressure", pressure)
	world.set("lethal", lethality >= fall_lethal)
	_apply()


func reveal_sky(sec := 3.0) -> void:
	if _sky == null:
		return
	_sky_wait = -1.0
	var tw := create_tween()
	tw.tween_method(_set_morph, sky_morph, 1.0, maxf(sec, 0.01))


## Крен куба вокруг самого игрока (пол не выбивает из-под ног и не проваливает), вниз по склону его тащит.
func tilt(deg := 35.0, sec := 2.5, axis := Vector3(1, 0, 0)) -> void:
	_tilt_axis = axis.normalized()
	_tween_tilt(deg_to_rad(deg), sec)


func untilt(sec := 1.5) -> void:
	_tween_tilt(0.0, sec)


func _tween_tilt(to: float, sec: float) -> void:
	if _tw and _tw.is_running():
		_tw.kill()
	_tw = create_tween()
	_tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tw.tween_method(_set_tilt, _tilt_a, to, maxf(sec, 0.02)).set_trans(Tween.TRANS_SINE)


func _set_tilt(a: float) -> void:
	_tilt_a = a
	var piv := player.global_position if player else global_position
	var keep := to_local(piv)
	transform.basis = _rest.basis.rotated(_tilt_axis, a) if absf(a) > 0.0005 else _rest.basis
	global_position += piv - to_global(keep)                     # точка под игроком остаётся на месте
	if absf(a) <= 0.0005 and player:                             # выровнялись — незаметно вернуть куб и игрока на место
		var gp := global_position
		position = _rest.origin
		player.global_position -= gp - global_position


func _physics_process(dt: float) -> void:
	if player is CharacterBody3D and _tilt_a > deg_to_rad(8.0):
		var up := global_transform.basis.y
		var down := (Vector3.DOWN - up * Vector3.DOWN.dot(up)).normalized()
		(player as CharacterBody3D).move_and_collide(down * 4.0 * sin(_tilt_a) * dt * (2.0 if lethality > 0.75 else 0.3))


func kill(reason := "monster", force := false) -> bool:
	if player == null:
		return false
	if not force and lethality < fall_lethal:
		npc_cue.emit(self, "scare_instead")
		return false
	dream_died.emit(self, player, Time.get_ticks_msec() - _t0, reason)
	return true


func wake() -> void:
	var p := player
	player = null
	world.call("clear")
	if _tw and _tw.is_running():
		_tw.kill()
	_tilt_a = 0.0
	transform = _rest
	pressure = 0.0
	lethality = 0.05
	_realized = false
	_sky_wait = -1.0
	if _moon:
		_moon.visible = false
	_apply()
	woke.emit(self, p)


func is_free() -> bool:
	return player == null


func marker(short_name: String) -> Node3D:
	return markers.get(short_name, null)


func _process(dt: float) -> void:
	if player == null:
		return
	if _sky_wait >= 0.0:
		_sky_wait -= dt * (1.0 + 3.0 * pressure)
		if _sky_wait < 0.0:
			npc_cue.emit(self, "sky_morph")
			_set_morph(0.001)
	elif _realized and sky_morph > 0.0 and sky_morph < 1.0:
		_set_morph(minf(sky_morph + dt * (1.0 + 4.0 * pressure) / sky_morph_sec, 1.0))
		if sky_morph >= 1.0:
			npc_cue.emit(self, "sky_noise")
	if _moon:
		var cam := get_viewport().get_camera_3d()           # светит только тому, чья камера в этом кубе
		_moon.visible = cam != null and (cam.global_position - global_position).length() < 90.0
		_moon.light_color = Color(0.62, 0.72, 1.0).lerp(Color(1.0, 0.16, 0.10), sky_morph)
		_moon.light_energy = 0.16 + 0.10 * sky_morph
	if lethality > 0.75:                                            # когда будят по-настоящему — куб кренится
		_tilt_t += dt
		if _tilt_t > 9.0:
			_tilt_t = 0.0
			var ax := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			tilt(randf_range(18.0, 32.0), 2.0, ax)
			get_tree().create_timer(4.5).timeout.connect(func(): if player: untilt(2.0))


func _on_cue(what: String) -> void:
	match what:
		"sky_flash":
			if _sky:
				_sky.set_shader_parameter("flash", 0.85)
				get_tree().create_timer(0.16).timeout.connect(func(): _sky.set_shader_parameter("flash", 0.0))
		"tilt_tease":
			tilt(6.0, 1.0, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized())
			get_tree().create_timer(1.6).timeout.connect(func(): untilt(1.2))
	npc_cue.emit(self, what)


func _on_fall() -> void:
	if lethality >= fall_lethal:
		kill("fall")
		return
	untilt(0.3)
	world.call("return_to_safe")                         # сон «выплёвывает» обратно — страшно, но не смерть
	npc_cue.emit(self, "fell_back")


func _on_realize() -> void:
	_realized = true
	realized.emit(self)
	_sky_wait = sky_delay


func _apply() -> void:
	if _sky:
		_sky.set_shader_parameter("style", {"bridge": 0, "tree": 2}.get(scene_name, 1))
		_sky.set_shader_parameter("moon_dir", MOON_DIR)
		_sky.set_shader_parameter("pressure", pressure)
		_sky.set_shader_parameter("red_amount", 0.75 + 0.25 * pressure)


func _set_morph(v: float) -> void:
	sky_morph = v
	if _sky:
		_sky.set_shader_parameter("morph", v)


func _all(n: Node) -> Array:
	var out := [n]
	var i := 0
	while i < out.size():
		for c in out[i].get_children():
			out.append(c)
		i += 1
	return out
