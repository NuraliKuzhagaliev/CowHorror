extends Node
## CowHorror v8.1: фонари лопаются, когда мимо несётся корова (погоня по степной дороге, глава 1).
## Узел LampBurst создаёт cowhorror_setup.gd, если в куске есть фонари lamp_l3_*.
## start_chase(cow) — включить: каждый фонарь ближе radius к корове вспыхивает, хлопает (сигнал lamp_burst — сюда
## звук «лопнувшей лампы»), сыплет стекло и гаснет навсегда. Свет за спиной игроков тухнет по мере приближения коровы.
## burst_at(pos, r) — погасить вручную. stop_chase() — выключить.

const Fx := preload("res://cowhorror_assets/godot/fx_util.gd")
signal lamp_burst(position: Vector3, lamp: Node3D)

@export var lamp_prefix := "lamp_l3_"
@export var radius := 16.0
@export var flash_energy := 7.0
@export var chase_target: Node3D
@export var active := false

var _lamps: Array = []     # [MeshInstance3D, Array[Light3D], burst: bool]


func _ready() -> void:
	call_deferred("_collect")


func _collect() -> void:
	var st: Array[Node] = [get_parent()]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for c in n.get_children():
			st.append(c)
			if c is MeshInstance3D and String(c.name).begins_with(lamp_prefix) and not String(c.name).ends_with("_broken"):
				var lights: Array = c.find_children("*", "Light3D", true, false)
				_lamps.append([c, lights, false])


func start_chase(cow: Node3D) -> void:
	chase_target = cow
	active = true


func stop_chase() -> void:
	active = false


func burst_at(pos: Vector3, r: float) -> void:
	for i in _lamps.size():
		if not _lamps[i][2] and (_lamps[i][0] as Node3D).global_position.distance_to(pos) < r:
			burst(i)


func _process(_delta: float) -> void:
	if not active or chase_target == null or not is_instance_valid(chase_target):
		return
	var p := chase_target.global_position
	for i in _lamps.size():
		if not _lamps[i][2]:
			var lp: Vector3 = (_lamps[i][0] as Node3D).global_position
			if Vector2(lp.x - p.x, lp.z - p.z).length() < radius:
				burst(i)


func burst(i: int) -> void:
	var e: Array = _lamps[i]
	if e[2]:
		return
	e[2] = true
	var lamp := e[0] as MeshInstance3D
	var head := lamp.global_transform * Vector3(0, 8.8, 1.56)    # плафон (вылет поперёк дороги)
	for l in e[1]:
		var light := l as Light3D
		light.set_process(false)                                   # мигание больше не трогает этот фонарь
		var tw := light.create_tween()
		tw.tween_property(light, "light_energy", flash_energy, 0.05)
		tw.tween_property(light, "light_energy", 0.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if l.get_parent() is Node3D:
			head = (l.get_parent() as Node3D).global_position
	if lamp.mesh and lamp.mesh.get_surface_count() > 1:
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.08, 0.08, 0.07)
		dark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		lamp.set_surface_override_material(1, dark)
	# осколки стекла
	var shards := CPUParticles3D.new()
	shards.one_shot = true
	shards.emitting = false
	shards.amount = 28
	shards.lifetime = 1.6
	shards.explosiveness = 1.0
	shards.direction = Vector3(0, -1, 0)
	shards.spread = 70.0
	shards.initial_velocity_min = 2.0
	shards.initial_velocity_max = 5.0
	shards.gravity = Vector3(0, -9.8, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.01, 0.04)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.85, 0.82, 0.7)
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.75, 0.4)
	sm.emission_energy_multiplier = 0.6
	bm.material = sm
	shards.mesh = bm
	add_child(shards)
	shards.global_position = head
	shards.emitting = true
	get_tree().create_timer(2.5).timeout.connect(shards.queue_free)
	Fx.sound(self, "lamp_pop", head, 3.0)
	lamp_burst.emit(head, lamp)
