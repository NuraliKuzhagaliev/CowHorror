extends Node
## CowHorror v15: подсветка предметов, которые можно взять. Узел ItemHighlight создаёт cowhorror_setup.gd.
## Сам находит предметы по началу имени (prefixes). Аура тёплая и слабая, видна ближе 7 м.
##   add(node)              — предмет появился во время игры (выпал, положили обратно);
##   remove(node)           — взяли в руку;
##   set_focus(node, true)  — игрок навёл прицел (аура ярче, пора показать «E»).

const Glow := preload("res://cowhorror_assets/godot/item_glow.gdshader")
@export var prefixes: PackedStringArray = ["pickup_azs_", "pickup_item_", "pickup_pump_", "event_tree_camera", "prop_part_", "prop_pickup_key"]
@export var strength := 0.22
@export var color := Color(1.0, 0.86, 0.58)

var _mats := {}            # Node3D → ShaderMaterial


func _ready() -> void:
	call_deferred("_collect")


func _collect() -> void:
	var st: Array[Node] = [get_parent()]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for c in n.get_children():
			if c is Node3D and _is_item(String(c.name)):
				add(c)
			else:
				st.append(c)


func _is_item(nm: String) -> bool:
	for p in prefixes:
		if nm.begins_with(p):
			return true
	return false


func items() -> Array:
	return _mats.keys().filter(func(n): return is_instance_valid(n))


func add(n: Node3D) -> void:
	if _mats.has(n):
		return
	var m := ShaderMaterial.new()
	m.shader = Glow
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("glow_color", color)
	_mats[n] = m
	_apply(n, m)
	if String(n.name).begins_with("event_tree_camera"):
		_led(n)


## Камеру Армана нельзя пропустить: на ней редко мигает красный огонёк записи.
func _led(n: Node3D) -> void:
	var l := OmniLight3D.new()
	l.name = "RecLed"
	l.light_color = Color(1.0, 0.12, 0.08); l.omni_range = 0.8; l.light_energy = 0.0
	n.add_child(l)
	l.position = Vector3(-0.03, 0.05, 0.035)
	var b := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.006, 0.006, 0.004)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.1, 0.06)
	bx.material = m; b.mesh = bx; b.position = Vector3(-0.034, 0.052, 0.014); n.add_child(b)
	var tw := l.create_tween().set_loops()
	tw.tween_callback(func(): b.visible = true)
	tw.tween_property(l, "light_energy", 0.55, 0.06)
	tw.tween_interval(0.35)
	tw.tween_property(l, "light_energy", 0.0, 0.1)
	tw.tween_callback(func(): b.visible = false)
	tw.tween_interval(1.2)


func remove(n: Node3D) -> void:
	if _mats.erase(n):
		_apply(n, null)


func set_focus(n: Node3D, on: bool) -> void:
	if _mats.has(n):
		(_mats[n] as ShaderMaterial).set_shader_parameter("focus", 1.0 if on else 0.0)


func _apply(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_overlay = m
	for c in n.get_children():
		_apply(c, m)
