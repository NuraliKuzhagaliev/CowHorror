extends Node3D
## CowHorror v8: городской трафик и светофоры. Узел создаёт cowhorror_setup.gd сам, если в куске есть
## пустышки путей traffic_lane_* или светофоры tl_*. Можно поставить и вручную (дочерним узлом к куску).
##  - traffic_lane_<полоса>_<NNN> — точки пути по порядку движения (полосы: hw_e, hw_w, rd_e, rd_w …);
##  - traffic_stop_<полоса>_<группа> — стоп-линия: машины стоят, пока у группы для машин красный/жёлтый;
##  - tl_<группа>_A_<NN> — светофор для машин (поверхности: 0 корпус, 1 красный, 2 жёлтый, 3 зелёный);
##    tl_<группа>_P_<NN> — пешеходный (1 красный, 2 зелёный): зелёный, когда машинам красный.
## Машины — veh_*.glb из vehicles_dir, цвет кузова случайный из tex_veh_<имя>_<цвет>.png. Колёса крутятся,
## машины держат дистанцию, тормозят на красный, в конце пути исчезают и снова появляются в начале.
## Ночью (night = true) у машин горят фары (SpotLight3D) — для локации с заправкой.

@export var enabled := true
@export var vehicles_dir := "res://cowhorror_assets/assets/vehicles/models/"
@export var textures_dir := "res://cowhorror_assets/assets/vehicles/textures/"
@export var cars_per_lane := 6
@export var speed_min := 9.0
@export var speed_max := 14.0
@export var night := false
@export var headlight_energy := 2.2
@export var green_time := 14.0
@export var yellow_time := 2.5
@export var red_time := 12.0

## имя → [вес, цвета]
const FLEET := {
	"sedan_classic": [6, ["white", "beige", "red", "skyblue", "green"]],
	"hatch": [6, ["cherry", "white", "sand", "blue", "gray"]],
	"sedan_90s": [5, ["silver", "darkgreen", "black", "wine", "white"]],
	"taxi": [2, ["taxi"]],
	"police": [1, ["police"]],
	"suv_boxy": [2, ["khaki", "gray", "white"]],
	"van": [3, ["yellow", "white"]],
	"bus": [1, ["bus_cream", "bus_blue"]],
	"truck": [1, ["truck_orange", "truck_blue"]],
	"tanker": [1, ["tanker"]],
}

var _lanes := {}       # имя → {curve, length, stops: [[offset, gid]]}
var _groups := {}      # gid → {t, a: [MeshInstance3D], p: [...]}
var _cars: Array = []  # {node, lane, s, v, vmax, half, wheels: [[node, r]]}
var _scenes := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("cowhorror_traffic")
	_rng.seed = 2006
	if not enabled:
		return
	call_deferred("_build")


func _build() -> void:
	var root := get_parent()
	var pts := {}
	var stops := []
	for n in _all(root):
		var nm := String(n.name)
		if nm.begins_with("traffic_lane_") and n is Node3D:
			var rest := nm.trim_prefix("traffic_lane_")
			var idx := rest.rfind("_")
			var lane := rest.substr(0, idx)
			if not pts.has(lane):
				pts[lane] = []
			pts[lane].append([int(rest.substr(idx + 1)), (n as Node3D).global_position])
		elif nm.begins_with("traffic_stop_") and n is Node3D:
			var r2 := nm.trim_prefix("traffic_stop_")
			var i2 := r2.rfind("_")
			stops.append([r2.substr(0, i2), r2.substr(i2 + 1), (n as Node3D).global_position])
		elif nm.begins_with("tl_") and n is MeshInstance3D:
			var parts := nm.split("_")
			if parts.size() >= 4:
				var gid := parts[1]
				if not _groups.has(gid):
					_groups[gid] = {"t": _rng.randf_range(0.0, green_time + yellow_time + red_time), "a": [], "p": []}
				_groups[gid]["p" if parts[2] == "P" else "a"].append(_prep_light(n as MeshInstance3D, parts[2] == "P"))
	for lane in pts:
		var arr: Array = pts[lane]
		arr.sort_custom(func(a, b): return a[0] < b[0])
		var c := Curve3D.new()
		c.bake_interval = 1.0
		for p in arr:
			c.add_point(to_local(p[1]))
		_lanes[lane] = {"curve": c, "length": c.get_baked_length(), "stops": []}
	for s in stops:
		if _lanes.has(s[0]):
			var L: Dictionary = _lanes[s[0]]
			L["stops"].append([(L["curve"] as Curve3D).get_closest_offset(to_local(s[2])), s[1]])
	for lane in _lanes:
		var L2: Dictionary = _lanes[lane]
		var n_ := cars_per_lane
		for k in n_:
			var s0: float = (float(k) + _rng.randf_range(0.0, 0.5)) / n_ * float(L2["length"])
			_spawn(lane, s0)


func _all(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	var st: Array[Node] = [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		for c in n.get_children():
			if c == self:
				continue
			out.append(c)
			st.append(c)
	return out


func _prep_light(mi: MeshInstance3D, ped: bool) -> Array:
	var mats := []
	var cols := [Color("ff2a2a"), Color("ffb02a"), Color("3aff6a")] if not ped else [Color("ff2a2a"), Color("3aff6a")]
	for i in range(1, mi.mesh.get_surface_count()):
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[i - 1] * 0.25
		m.emission_enabled = true
		m.emission = cols[i - 1]
		m.emission_energy_multiplier = 0.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mi.set_surface_override_material(i, m)
		mats.append(m)
	return mats


func _set_lamp(mats: Array, idx: int) -> void:
	for i in mats.size():
		var m: StandardMaterial3D = mats[i]
		m.emission_energy_multiplier = 2.0 if i == idx else 0.0
		m.albedo_color = (m.emission if i == idx else m.emission * 0.2)


func _state(gid: String) -> int:
	## 0 зелёный, 1 жёлтый, 2 красный — для машин
	var t: float = fmod(float(_groups[gid]["t"]), green_time + yellow_time + red_time)
	if t < green_time:
		return 0
	if t < green_time + yellow_time:
		return 1
	return 2


func _pick() -> Array:
	var total := 0
	for k in FLEET:
		total += int(FLEET[k][0])
	var r := _rng.randi_range(0, total - 1)
	for k in FLEET:
		r -= int(FLEET[k][0])
		if r < 0:
			var cols: Array = FLEET[k][1]
			return [k, cols[_rng.randi_range(0, cols.size() - 1)]]
	return ["sedan_classic", "white"]


func _spawn(lane: String, s: float) -> void:
	var pick := _pick()
	var nm: String = pick[0]
	if not _scenes.has(nm):
		var path := vehicles_dir + "veh_" + nm + ".glb"
		_scenes[nm] = load(path) if ResourceLoader.exists(path) else null
	var ps: PackedScene = _scenes[nm]
	if ps == null:
		return
	var car: Node3D = ps.instantiate()
	add_child(car)
	var wheels := []
	var half := 2.2
	for n in _all(car):
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var nn := String(mi.name)
			for i in mi.mesh.get_surface_count():
				var bm := mi.get_active_material(i) as BaseMaterial3D
				if bm:
					bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			if nn.contains("_wheel_"):
				wheels.append([mi, mi.get_aabb().size.y * 0.5])
			elif nn.ends_with("_body"):
				half = mi.get_aabb().size.x * 0.5
				var tex_path := textures_dir + "tex_veh_" + nm + "_" + String(pick[1]) + ".png"
				var bm0 := mi.get_active_material(0) as BaseMaterial3D
				if bm0 and ResourceLoader.exists(tex_path):
					var m2 := bm0.duplicate() as BaseMaterial3D
					m2.albedo_texture = load(tex_path)
					mi.set_surface_override_material(0, m2)
	if night:
		for sy in [-0.55, 0.55]:
			var sl := SpotLight3D.new()
			sl.light_color = Color("fff0c8")
			sl.light_energy = headlight_energy
			sl.spot_range = 28.0
			sl.spot_angle = 28.0
			sl.distance_fade_enabled = true
			sl.distance_fade_begin = 80.0
			car.add_child(sl)
			sl.transform = Transform3D(Basis.looking_at(Vector3(1.0, -0.13, 0.0), Vector3.UP), Vector3(half, 0.7, sy))
	var v := _rng.randf_range(speed_min, speed_max)
	if nm in ["bus", "truck", "tanker"]:
		v *= 0.75
	_cars.append({"node": car, "lane": lane, "s": s, "v": v, "vmax": v, "half": half, "wheels": wheels})


## Убрать все машины и больше не спавнить (после обрушения моста / таймскипа — «ни души»). Светофоры продолжают мигать.
func clear_traffic() -> void:
	for c in _cars:
		if is_instance_valid(c["node"]):
			(c["node"] as Node).queue_free()
	_cars.clear()


func _process(delta: float) -> void:
	if _lanes.is_empty():
		return
	for gid in _groups:
		_groups[gid]["t"] = float(_groups[gid]["t"]) + delta
		var st := _state(gid)
		for mats in _groups[gid]["a"]:
			_set_lamp(mats, [2, 1, 0][st])
		for mats in _groups[gid]["p"]:
			_set_lamp(mats, 1 if st == 2 and fmod(float(_groups[gid]["t"]), green_time + yellow_time + red_time) < green_time + yellow_time + red_time - 2.0 else 0)
	# по полосам: сортировка по пройденному пути
	var by_lane := {}
	for c in _cars:
		if not by_lane.has(c["lane"]):
			by_lane[c["lane"]] = []
		by_lane[c["lane"]].append(c)
	for lane in by_lane:
		var arr: Array = by_lane[lane]
		arr.sort_custom(func(a, b): return a["s"] < b["s"])
		var L: Dictionary = _lanes[lane]
		var curve: Curve3D = L["curve"]
		var length: float = L["length"]
		for i in arr.size():
			var c: Dictionary = arr[i]
			var target: float = c["vmax"]
			if i + 1 < arr.size():
				var ah: Dictionary = arr[i + 1]
				var gap: float = float(ah["s"]) - float(c["s"]) - float(ah["half"]) - float(c["half"])
				target = min(target, max(0.0, (gap - 3.0) * 0.9))
			for sp in L["stops"]:
				var d: float = float(sp[0]) - float(c["s"]) - float(c["half"])
				if d > -0.5 and d < 35.0 and _groups.has(sp[1]):
					var st2 := _state(sp[1])
					if st2 == 2 or (st2 == 1 and d > 4.0):
						target = min(target, max(0.0, (d - 1.0) * 0.8))
			var v: float = c["v"]
			v = move_toward(v, target, (6.0 if target < v else 2.5) * delta)
			c["v"] = v
			c["s"] = float(c["s"]) + v * delta
			if float(c["s"]) > length - 1.0:
				var first_s: float = float(arr[0]["s"]) if arr[0] != c else 999.0
				if first_s > 12.0:
					c["s"] = 0.0
				else:
					c["s"] = length - 1.0
					c["v"] = 0.0
			var p := curve.sample_baked(float(c["s"]))
			var q := curve.sample_baked(min(float(c["s"]) + 2.0, length))
			var dir := q - p
			dir.y = 0.0
			if dir.length() > 0.01:
				dir = dir.normalized()
				var car: Node3D = c["node"]
				car.position = p
				car.basis = Basis(dir, Vector3.UP, dir.cross(Vector3.UP))
				for w in c["wheels"]:
					(w[0] as Node3D).rotate_object_local(Vector3(0, 0, 1), -v * delta / max(0.1, float(w[1])))
