extends RefCounted
## CowHorror v15: общие мелочи для скриптов локаций — тряска камеры, звук по имени, пыль, «где игроки».
## Подключение: const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
## Игроки — узлы Node3D в группе «players». Если группы нет (демо-сцены), игроком считается текущая камера.

const AUDIO := "res://cowhorror_assets/assets/audio/%s.wav"
const Shake := preload("res://cowhorror_assets/godot/cam_shake.gd")


static func players(from: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p in from.get_tree().get_nodes_in_group("players"):
		if p is Node3D and is_instance_valid(p):
			out.append(p)
	if out.is_empty():
		var c := from.get_viewport().get_camera_3d()
		if c:
			out.append(c)
	return out


## Тряска только у локальной камеры; far — на каком расстоянии от at её уже нет.
static func shake(from: Node, strength: float, sec: float, at := Vector3.INF, far := 60.0) -> void:
	var cam := from.get_viewport().get_camera_3d()
	if cam == null:
		return
	if at != Vector3.INF:
		strength *= clampf(1.0 - cam.global_position.distance_to(at) / far, 0.0, 1.0)
	if strength <= 0.001:
		return
	var s := from.get_tree().root.get_node_or_null("CowHorrorCamShake")
	if s == null:
		s = Shake.new()
		s.name = "CowHorrorCamShake"
		from.get_tree().root.add_child(s)
	s.call("add", strength, sec)


static func sound(parent: Node, sound_name: String, at := Vector3.INF, db := 0.0, far := 120.0) -> Node:
	var path := AUDIO % sound_name
	if not ResourceLoader.exists(path):
		return null
	var st := load(path) as AudioStream
	var p: Node
	if at == Vector3.INF:
		var a := AudioStreamPlayer.new()
		a.stream = st; a.volume_db = db
		parent.add_child(a); a.play(); a.finished.connect(a.queue_free)
		p = a
	else:
		var a3 := AudioStreamPlayer3D.new()
		a3.stream = st; a3.volume_db = db; a3.unit_size = 14.0; a3.max_distance = far
		parent.add_child(a3); a3.global_position = at; a3.play(); a3.finished.connect(a3.queue_free)
		p = a3
	return p


## Облако пыли + камешки. size — размах, м.
static func dust(parent: Node, at: Vector3, size := 3.0, amount := 26, color := Color(0.42, 0.4, 0.37, 0.55)) -> void:
	var tex: Texture2D = null
	if ResourceLoader.exists("res://cowhorror_assets/assets/weather/textures/tex_fog_puff.png"):
		tex = load("res://cowhorror_assets/assets/weather/textures/tex_fog_puff.png")
	var p := CPUParticles3D.new()
	p.one_shot = true; p.amount = amount; p.lifetime = 3.2; p.explosiveness = 0.92
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(size, 0.2, size)
	p.direction = Vector3.UP; p.spread = 75.0
	p.initial_velocity_min = 0.6; p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -0.25, 0); p.damping_min = 0.6; p.damping_max = 1.2
	p.scale_amount_min = 0.8; p.scale_amount_max = 2.6
	var g := Gradient.new()
	g.set_color(0, color); g.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(1.6, 1.6)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex; m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = m; p.mesh = q
	parent.add_child(p); p.global_position = at; p.emitting = true
	var r := CPUParticles3D.new()
	r.one_shot = true; r.amount = amount; r.lifetime = 2.0; r.explosiveness = 0.85
	r.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; r.emission_box_extents = Vector3(size, 0.1, size)
	r.direction = Vector3.UP; r.spread = 60.0; r.initial_velocity_min = 1.0; r.initial_velocity_max = 4.0
	r.angular_velocity_min = -300; r.angular_velocity_max = 300
	r.scale_amount_min = 0.4; r.scale_amount_max = 1.8
	var bx := BoxMesh.new(); bx.size = Vector3(0.12, 0.08, 0.1)
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.36, 0.34, 0.31); bx.material = bm; r.mesh = bx
	parent.add_child(r); r.global_position = at; r.emitting = true
	parent.get_tree().create_timer(5.0).timeout.connect(func():
		if is_instance_valid(p): p.queue_free()
		if is_instance_valid(r): r.queue_free())
