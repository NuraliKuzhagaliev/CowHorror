@tool
extends Node3D
## CowHorror: повесь этот скрипт на Node3D и положи внутрь .glb (кусок карты или модуль).
## При запуске игры (и прямо в редакторе) скрипт:
##  - включает чёткие пиксели (Nearest) на всех материалах внутри;
##  - вешает свет на точки light_* из .glb:
##      light_h_* / light_s_* / light_b_*  — фонари-«кобры» у трассы, на юге и на мосту (натриевый SpotLight3D вниз),
##      light_p_*              — парковые фонари (тёплый OmniLight3D),
##      light_u_*              — люминесцентные: под мостом, на АЗС и в магазине (OmniLight3D);
##      light_d_*              — еле живая лампочка накаливания (тусклый тёплый OmniLight3D, туалет АЗС);
##      light_l_*              — керосиновый фонарь (оранжевый OmniLight3D, гаснет только после 140 м: ориентир);
##      light_n_<цвет>_*       — неоновая вывеска: маленький цветной OmniLight3D (red, blue, pink, cyan, yellow,
##                               amber, green, orange); _flicker — мигает вместе с вывеской;
##  - у точек с суффиксом _flicker включает мигание (свет + плафон);
##  - запускает «рваную» смену цвета LED-полосы моста (bridge_led_*).
##  - делает коллизию из .glb двусторонней (иначе в невидимые стены можно зайти «с изнанки»);
##  - поля и колючки (кукуруза, подсолнух, пшеница, колючки) у самой камеры становятся прозрачными
##    (растр-дизеринг по расстоянию), чтобы в кукурузе игрок видел, куда едет, и не терялся;
##  - поля и трава колышутся от ветра (шейдер crop_wind.gdshader, по кругу, волной по полю);
##  - накладки земли mat_blend_* (песок, насыпь, пашня, притоптанная скотом трава) — плавные переходы без швов;
##  - материалы *_billboard (дальние сухие деревья) всегда повёрнуты к игроку;
##  - материалы mat_halo_* — ореолы фонарей-ориентиров: к камере, сами светятся, туман не гасит;
##  - ферма: узел GateRam (таран ворот гаража), DreamManager + DreamController на кубах снов, reveal_underground();
##  - v8: вода в реке течёт (шейдер river_water.gdshader: два слоя по течению, рябь, блики);
##  - v8: если в куске есть пути traffic_lane_* или светофоры tl_* — создаётся узел трафика (traffic.gd):
##    машины ездят по полосам, светофоры переключаются, на красный машины стоят; traffic_night — с фарами;
##  - v8: если есть event_bridge_collapse_* — узел BridgeCollapse (bridge_collapse.gd): мост садится и остаётся стоять перекошенным (warn, collapse, settle);
##  - v15: АЗС — ShopDoor (shop_door.gd), CashierScare (cashier_scare.gd); везде — ItemHighlight (аура предметов);
##    степь — RoadFog (road_fog.gd: туман густеет до дерева) и SteppeDirector (steppe_director.gd: колючки, Арман, погоня); ферма — Storm (storm.gd) и FarmExit (farm_exit.gd);
##    велики prop_bike_hero_* — BikeRig (bike_rig.gd), пикап veh_pickup_farm — PickupRig (pickup_rig.gd);
##  - v8.1: степь — узел LampBurst (lamp_burst.gd): start_chase(cow) — фонари лопаются рядом с коровой;
##    шар fx_darkness_void_* получает шейдер непроглядной тьмы (darkness_void.gdshader, параметр strength).
## Коллизию отдельно настраивать не нужно: Godot сам делает её по суффиксам -col / -colonly при импорте.
## Важно: в сцене Godot убирает суффикс из имени узла (azs_door_wc-col → azs_door_wc).

@export var lights_enabled := true
## С какого расстояния свет начинает гаснуть (экономия: в куске ~50 источников).
@export var light_fade_distance := 70.0
@export var shadows := false
@export var sodium_energy := 2.5
@export var park_energy := 1.6
## Ближние стебли полей прозрачные: ближе crop_fade_min не видно совсем, дальше crop_fade_max — как обычно.
@export var crop_near_fade := true
@export var crop_fade_min := 0.6
@export var crop_fade_max := 3.0

const CROP_MATS := ["mat_corn_row", "mat_l3_corn_row", "mat_sunflower_row", "mat_wheat_row", "mat_thornbush"]
## Поля и трава колышутся от ветра (crop_wind.gdshader): имя материала → [качание м, ячеек атласа по вертикали]
const WIND_MATS := {"mat_corn_row": [0.24, 1.0], "mat_sunflower_row": [0.14, 1.0], "mat_wheat_row": [0.09, 1.0],
	"mat_l3_grass_tuft": [0.07, 2.0], "mat_foliage_reeds": [0.12, 1.0], "mat_thornbush": [0.04, 1.0],
	## v12: всё травяное качается — кукуруза фермы, кусты, живые изгороди, клумбы, кроны деревьев
	"mat_l3_corn_row": [0.24, 1.0], "mat_foliage_bush": [0.06, 1.0], "mat_hedge": [0.03, 1.0], "mat_flowers": [0.05, 1.0],
	"mat_foliage_poplar": [0.32, 1.0], "mat_foliage_elm": [0.2, 1.0]}
const WindShader := preload("res://cowhorror_assets/godot/crop_wind.gdshader")
@export var wind_enabled := true
@export var halo_strength := 1.0           # v11: яркость ореолов фонарей-ориентиров (mat_halo_*)
@export var field_view_distance := 230.0   # v10: дальность прорисовки кусков поля (env_field_chunk_*), дальше — туман
## Вода течёт (river_water.gdshader). flow — направление течения в мировых X/Z.
const WATER_MATS := ["mat_water_river", "mat_l3_water"]
const WaterShader := preload("res://cowhorror_assets/godot/river_water.gdshader")
@export var water_enabled := true
@export var water_flow := Vector2(1.0, 0.0)
@export var water_speed := 0.45
## Трафик и светофоры (traffic.gd). На старте — день/закат, на заправке — ночь (фары).
const TrafficScript := preload("res://cowhorror_assets/godot/traffic.gd")
## Обрушение края моста (bridge_collapse.gd): узел BridgeCollapse, метод collapse().
const CollapseScript := preload("res://cowhorror_assets/godot/bridge_collapse.gd")
## v8.1: фонари лопаются за спиной во время погони (lamp_burst.gd → узел LampBurst, start_chase(cow)).
const BurstScript := preload("res://cowhorror_assets/godot/lamp_burst.gd")
## v8.1: «сверхтёмная» зона у погасшего фонаря (darkness_void.gdshader на mat_fx_darkness_void).
const DarknessShader := preload("res://cowhorror_assets/godot/darkness_void.gdshader")
@export var traffic_enabled := true
@export var traffic_night := false
@export var traffic_cars_per_lane := 6
## Накладки земли с плавной прозрачностью по вершинам (песок/насыпь/пашня/притоптанное поверх травы):
## цвет вершин × текстура, альфа из вершин; порядок рисования — по этому списку.
const BLEND_ORDER := ["mat_blend_l3_embank", "mat_blend_l3_sand", "mat_blend_l3_soil", "mat_blend_l3_wheatfloor", "mat_blend_l3_trampled"]

const SODIUM := Color("d9893a")
const PARK := Color("e8b070")
const FLUO := Color("a6b88c")
const DIM := Color("e0a050")
const LANTERN := Color("ff9a40")
const NEON := {"white": Color("e8f0ff"), "red": Color("ff2a3a"), "blue": Color("3a6aff"), "pink": Color("ff4ab8"), "cyan": Color("3ae8ff"),
	"yellow": Color("ffe23a"), "amber": Color("ffa22a"), "green": Color("3aff6a"), "orange": Color("ff7a2a")}
const FlickerScript := preload("lamp_flicker.gd")
const LedScript := preload("bridge_led.gd")

var _made: Array[Node] = []
## v15: сценки и погода локаций
const ShopDoorScript := preload("res://cowhorror_assets/godot/shop_door.gd")
const CashierScript := preload("res://cowhorror_assets/godot/cashier_scare.gd")
const HighlightScript := preload("res://cowhorror_assets/godot/item_highlight.gd")
const RoadFogScript := preload("res://cowhorror_assets/godot/road_fog.gd")
const StormScript := preload("res://cowhorror_assets/godot/storm.gd")
const FarmExitScript := preload("res://cowhorror_assets/godot/farm_exit.gd")
const BikeRigScript := preload("res://cowhorror_assets/godot/bike_rig.gd")
const PickupRigScript := preload("res://cowhorror_assets/godot/pickup_rig.gd")
@export var item_highlight := true
@export var road_fog_enabled := true
const GateRamScript := preload("res://cowhorror_assets/godot/gate_ram.gd")
const DreamControllerScript := preload("res://cowhorror_assets/godot/dream_controller.gd")
const DreamManagerScript := preload("res://cowhorror_assets/godot/dream_manager.gd")
var _halo_far: Array[MeshInstance3D] = []     # v11: ореолы «сквозь кукурузу» (без теста глубины)
var _halo_zones: Array[Node3D] = []           # где их видно (zone_halo_far*)


func _ready() -> void:
	setup()


## v12: подземные ходы открываются после того, как фермер всех поймал: убрать крышки ug_cover_*, замок будки,
## открыть дверь будки, показать свежие раскопы ug_dug_*. Вызывать один раз из сюжетного кода.
func reveal_underground() -> void:
	for n in _descendants(self):
		var nn := String(n.name)
		if nn.begins_with("ug_cover_") or nn == "lock_shelter_hut":
			n.queue_free()
		elif nn.begins_with("ug_dug_") and n is Node3D:
			(n as Node3D).visible = true
		elif nn == "farm_shelter_door" and n is Node3D:
			(n as Node3D).rotation.y += deg_to_rad(115.0)


func _process(_dt: float) -> void:
	## v11: огни-ориентиры «сквозь кукурузу» видны только пока камера внутри zone_halo_far (в поле на подходе к ферме),
	## во дворе и в доме их нет — иначе ореол светил бы сквозь стены
	if _halo_far.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var inside := _halo_zones.is_empty()
	for z in _halo_zones:
		if not is_instance_valid(z):
			continue
		var lp := z.global_transform.affine_inverse() * cam.global_position
		if absf(lp.x) <= 1.0 and absf(lp.y) <= 1.0 and absf(lp.z) <= 1.0:
			inside = true
			break
	for h in _halo_far:
		if is_instance_valid(h):
			h.visible = inside


func setup() -> void:
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	_made.clear()
	var leds: Array[MeshInstance3D] = []
	var has_traffic := false
	var has_collapse := false
	var has_l3_lamps := false
	_halo_far.clear()
	_halo_zones.clear()
	var has_gate := false
	var dream_cubes: Array[Node3D] = []
	var rigs: Array = []
	var has := {}
	for n in _descendants(self):
		var nn := String(n.name)
		if nn.begins_with("ug_dug_") and n is Node3D:
			(n as Node3D).visible = false            # v12: раскопы видны только после поимки (reveal_underground)
		if nn in ["azs_door_shop", "path_azs_scare_01", "marker_fog_peak", "marker_exit_stall", "pickup_item_flashlight_01"]:
			has[nn] = true
		if nn.begins_with("prop_bike_hero_") and nn.length() == 17:
			rigs.append([n, BikeRigScript])
		if nn == "veh_pickup_farm" and not (n is MeshInstance3D):
			rigs.append([n, PickupRigScript])
		if nn in ["event_dog_bowl_food", "event_farmer_blood"] and n is Node3D:
			(n as Node3D).visible = false
		if nn == "gate_leaf_L_s0":
			has_gate = true
		if nn.begins_with("dream_cube_") and n is Node3D:
			dream_cubes.append(n)
		if String(n.name).begins_with("zone_halo_far") and n is Node3D:
			_halo_zones.append(n)
			if n is MeshInstance3D:
				(n as MeshInstance3D).visible = false
		if n is MeshInstance3D and String(n.name).contains("_halo_far"):
			_halo_far.append(n)
		if String(n.name).begins_with("lamp_l3_"):
			has_l3_lamps = true
		if String(n.name).begins_with("event_bridge_sag"):
			has_collapse = true
		if String(n.name).begins_with("traffic_lane_") or String(n.name).begins_with("tl_"):
			has_traffic = true
		if n is CollisionShape3D and n.shape is ConcavePolygonShape3D:
			(n.shape as ConcavePolygonShape3D).backface_collision = true
		if n is MeshInstance3D:
			_pixelate(n)
			if String(n.name).begins_with("bridge_led_"):
				leds.append(n)
			if String(n.name).begins_with("env_field_chunk_") or String(n.get_parent().name).begins_with("env_field_chunk_"):
				(n as MeshInstance3D).visibility_range_end = field_view_distance
				(n as MeshInstance3D).visibility_range_end_margin = 25.0
				(n as MeshInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if lights_enabled and n is Node3D and String(n.name).begins_with("light_") and not (n is Light3D):
			_add_light(n)
	if not Engine.is_editor_hint():
		if has.has("azs_door_shop"):
			var sd := _spawn("ShopDoor", ShopDoorScript)
			sd.call("setup_from", self)
			if has.has("path_azs_scare_01"):
				_spawn("CashierScare", CashierScript).call("setup_from", self, sd)
		if has.has("marker_fog_peak") and road_fog_enabled:
			_spawn("RoadFog", RoadFogScript).call("setup_from", self)
			_spawn("SteppeDirector", preload("res://cowhorror_assets/godot/steppe_director.gd")).call("setup_from", self)
		if has.has("marker_exit_stall"):
			var st := _spawn("Storm", StormScript)
			_spawn("FarmExit", FarmExitScript).call("setup_from", self, st)
		if has.has("pickup_item_flashlight_01"):
			_spawn("FlashlightSpares", preload("res://cowhorror_assets/godot/flashlight_spares.gd")).call("setup_from", self)
		if item_highlight:
			_spawn("ItemHighlight", HighlightScript)
		for r in rigs:
			if (r[0] as Node).get_node_or_null("Rig") == null:
				var rg := Node.new()
				rg.name = "Rig"
				rg.set_script(r[1])
				(r[0] as Node).add_child(rg)
				_made.append(rg)
	if has_gate and not Engine.is_editor_hint():
		var gr := Node3D.new()
		gr.name = "GateRam"
		gr.set_script(GateRamScript)
		add_child(gr)
		gr.call("setup_from", self)
		_made.append(gr)
	if not dream_cubes.is_empty() and not Engine.is_editor_hint():
		var dm := Node.new()
		dm.name = "DreamManager"
		dm.set_script(DreamManagerScript)
		add_child(dm)
		_made.append(dm)
		for c in dream_cubes:
			if c.get_script() == null:
				c.set_script(DreamControllerScript)
				c.call("_ready")
			dm.call("register_cube", c)
	if has_traffic and traffic_enabled and not Engine.is_editor_hint():
		var tn := Node3D.new()
		tn.name = "CityTraffic"
		tn.set_script(TrafficScript)
		tn.set("night", traffic_night)
		tn.set("cars_per_lane", traffic_cars_per_lane)
		add_child(tn)
		_made.append(tn)
	if has_l3_lamps:
		var lb := Node.new()
		lb.name = "LampBurst"
		lb.set_script(BurstScript)
		add_child(lb)
		_made.append(lb)
	if has_collapse:
		var bc := Node.new()
		bc.name = "BridgeCollapse"
		bc.set_script(CollapseScript)
		add_child(bc)
		_made.append(bc)
	if not leds.is_empty():
		var c := Node.new()
		c.name = "BridgeLedController"
		c.set_script(LedScript)
		c.set("segments", leds)
		add_child(c)
		_made.append(c)


func _spawn(nm: String, scr: Script) -> Node:
	var n := Node.new()
	n.name = nm
	n.set_script(scr)
	add_child(n)
	_made.append(n)
	return n


func _descendants(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			out.append(c)
			stack.append(c)
	return out


func _pixelate(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i)
		if m is BaseMaterial3D:
			var bm := m as BaseMaterial3D
			bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			if String(bm.resource_name).begins_with("mat_blend_"):
				bm.vertex_color_use_as_albedo = true
				bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bm.render_priority = BLEND_ORDER.find(bm.resource_name) + 1
			if String(bm.resource_name).begins_with("mat_halo_"):
				## v11: ореол фонаря-ориентира — всегда к камере, светится сам, складывается со светом,
				## туман его не гасит (огонь виден издалека и чуть просвечивает сквозь кукурузу)
				bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
				bm.billboard_keep_scale = true
				bm.cull_mode = BaseMaterial3D.CULL_DISABLED
				bm.disable_fog = true
				bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				bm.albedo_color = Color(halo_strength, halo_strength, halo_strength, 1.0)
				if String(bm.resource_name).begins_with("mat_halo_far"):
					bm.no_depth_test = true            # просвечивает сквозь кукурузу (видимость — по zone_halo_far, см. _process)
					bm.render_priority = 10
					bm.albedo_color = Color(halo_strength * 0.55, halo_strength * 0.55, halo_strength * 0.55, 1.0)
				bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			if String(bm.resource_name).contains("_billboard"):
				## дальние сухие деревья: карточка всегда повёрнута к камере (только вокруг вертикали)
				bm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
				bm.billboard_keep_scale = true
			if crop_near_fade and bm.resource_name in CROP_MATS:
				bm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				bm.distance_fade_min_distance = crop_fade_min
				bm.distance_fade_max_distance = crop_fade_max
			if String(bm.resource_name) == "mat_fx_darkness_void":
				var dm := ShaderMaterial.new()
				dm.resource_name = "mat_fx_darkness_void_shader"
				dm.shader = DarknessShader
				mi.set_surface_override_material(i, dm)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			if water_enabled and String(bm.resource_name) in WATER_MATS and bm.albedo_texture:
				var wm := ShaderMaterial.new()
				wm.resource_name = String(bm.resource_name) + "_flow"
				wm.shader = WaterShader
				wm.set_shader_parameter("albedo_tex", bm.albedo_texture)
				wm.set_shader_parameter("flow_dir", water_flow)
				wm.set_shader_parameter("flow_speed", water_speed)
				mi.set_surface_override_material(i, wm)
				continue
			if wind_enabled and WIND_MATS.has(String(bm.resource_name)) and bm.albedo_texture:
				var p: Array = WIND_MATS[String(bm.resource_name)]
				var sm := ShaderMaterial.new()
				sm.resource_name = String(bm.resource_name) + "_wind"
				sm.shader = WindShader
				sm.set_shader_parameter("albedo_tex", bm.albedo_texture)
				sm.set_shader_parameter("sway", p[0])
				sm.set_shader_parameter("uv_cells", p[1])
				sm.set_shader_parameter("near_fade", crop_near_fade and bm.resource_name in CROP_MATS)
				sm.set_shader_parameter("fade_min", crop_fade_min)
				sm.set_shader_parameter("fade_max", crop_fade_max)
				mi.set_surface_override_material(i, sm)


func _add_light(anchor: Node3D) -> void:
	var nm := String(anchor.name)
	# в отдельных модулях точка называется light_anchor: тип берём по имени фонаря
	if nm == "light_anchor" and String(anchor.get_parent().name).contains("park"):
		nm = "light_p_anchor"
	var l: Light3D
	if nm.begins_with("light_n_"):
		var n := OmniLight3D.new()
		var col := nm.get_slice("_", 2)
		n.omni_range = 3.5
		n.light_color = NEON.get(col, Color("ff4ab8"))
		n.light_energy = 0.7
		l = n
	elif nm.begins_with("light_l_"):
		var lt := OmniLight3D.new()          # v11: керосиновый фонарь-«летучая мышь» (видно издалека сквозь кукурузу)
		lt.omni_range = 6.0
		lt.light_color = LANTERN
		lt.light_energy = 0.9
		l = lt
	elif nm.begins_with("light_d_"):
		var d := OmniLight3D.new()
		d.omni_range = 4.5
		d.light_color = DIM
		d.light_energy = 0.45
		l = d
	elif nm.begins_with("light_p_") or nm.begins_with("light_u_"):
		var o := OmniLight3D.new()
		var under := nm.begins_with("light_u_")
		o.omni_range = 9.0 if under else 8.0
		o.light_color = FLUO if under else PARK
		o.light_energy = park_energy
		l = o
	else:
		var s := SpotLight3D.new()
		s.spot_range = 16.0
		s.spot_angle = 65.0
		s.light_color = SODIUM
		s.light_energy = sodium_energy
		s.rotation_degrees = Vector3(-90, 0, 0)  # светит вниз
		l = s
	l.name = "Light"
	l.shadow_enabled = shadows
	l.distance_fade_enabled = true
	l.distance_fade_begin = light_fade_distance
	if nm.begins_with("light_l_") or nm == "light_p_farm_beacon":
		l.distance_fade_begin = max(light_fade_distance, 140.0)   # ориентиры: светят издалека
	l.distance_fade_length = 15.0
	if nm.ends_with("_flicker"):
		l.set_script(FlickerScript)
		if nm.begins_with("light_d_"):
			l.set("on_chance", 0.85)        # лампочка в основном горит, изредка гаснет
		elif nm.begins_with("light_l_"):
			l.set("on_chance", 0.97)        # фонарь: огонь дрожит, но почти не гаснет
		var lamp := anchor.get_parent()
		if lamp is MeshInstance3D:
			l.set("lamp_mesh", lamp)
	anchor.add_child(l)
	_made.append(l)
