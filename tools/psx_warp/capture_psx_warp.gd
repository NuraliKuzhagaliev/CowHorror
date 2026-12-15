extends Node
## Before/after captures of the PS1 warp (branch fix/psx-warp). Renders fixed viewpoints of the
## riverside start into a 640x360 SubViewport once per PS1 preset and saves PNGs that
## tools/psx_warp/measure.py compares with the preset that has the effect off.
## Run in a real window (not headless):
##   godot --path . res://tools/psx_warp/capture_psx_warp.tscn -- --out=captures/psx_warp/after --presets=off,weak,default,strong
## Presets "off", "weak", "default", "strong" are the "PS1 effect" setting; "legacy_off" and
## "legacy_on" put back the shader and values from before the fix (tools/psx_warp/legacy_psx_lit).
## --probe swaps every texture for a coarse checker, so measure.py can follow sharp edges.

const SIZE: Vector2i = Vector2i(640, 360)
const EYE: float = 1.6
const WALK_STEPS: int = 12
const WALK_STEP: float = 0.15
const NEW_SHADER: Shader = preload("res://assets/shaders/psx_lit.gdshader")
const LEGACY_SHADER: Shader = preload("res://tools/psx_warp/legacy_psx_lit.gdshader")

var _viewport: SubViewport
var _camera: Camera3D
var _out: String = "captures/psx_warp/run"
var _presets: PackedStringArray = ["legacy_off", "legacy_on"]
var _shots: Array[Dictionary] = []
var _probe: bool = false
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--presets="):
			_presets = arg.trim_prefix("--presets=").split(",")
		elif arg == "--probe":
			_probe = true
	_build_world()
	_plan_shots()  # before the probe swaps textures: it looks for the graffiti texture
	_collect_materials()
	_run.call_deferred()


func _build_world() -> void:
	var container: SubViewportContainer = SubViewportContainer.new()
	container.stretch = false
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(_viewport)
	var world: Node3D = Node3D.new()
	_viewport.add_child(world)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.45, 0.5, 0.58)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.75, 0.75)
	environment.ambient_light_energy = 0.8
	var holder: WorldEnvironment = WorldEnvironment.new()
	holder.environment = environment
	world.add_child(holder)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 0.9
	world.add_child(sun)
	var riverside: Node3D = RiversideKit.place(world)
	# Flickering lamps and the running LED would differ between presets: take them out.
	for node: Node in riverside.find_children("*", "Light3D", true, false):
		node.queue_free()
	var led: Node = riverside.find_child("BridgeLed", true, false)
	if led != null:
		led.queue_free()
	_camera = Camera3D.new()
	_camera.fov = 75.0
	_camera.near = 0.05
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world.add_child(_camera)
	_place_props(world)


## Props close to the walking line, the way a player meets them.
func _place_props(world: Node3D) -> void:
	var base: Vector3 = RiversideKit.SPAWN + Vector3(8.0, 0.0, 0.0)
	var items: Array[Array] = [
		["res://assets/riverside/models/prop_km_post.glb", Vector3(0.0, 0.0, -0.9)],
		["res://assets/riverside/models/env_guardrail_4m.glb", Vector3(1.2, 0.0, -1.8)],
		["res://assets/riverside/models/env_bush_a.glb", Vector3(-1.4, 0.0, -2.6)],
		["res://assets/riverside/models/prop_park_lamp.glb", Vector3(0.6, 0.0, -4.0)],
	]
	for item: Array in items:
		var model: Node3D = PsxMaterial.spawn(load(item[0]) as PackedScene)
		model.position = base + (item[1] as Vector3)
		world.add_child(model)


func _plan_shots() -> void:
	var pier: Vector3 = _graffiti_pier()
	var away: Vector3 = Vector3(RiversideKit.SPAWN.x - pier.x, 0.0, RiversideKit.SPAWN.z - pier.z).normalized()
	for distance: float in [1.2, 3.0, 8.0]:
		var eye: Vector3 = Vector3(pier.x, EYE, pier.z) + away * (distance + 0.6)
		_shots.append({"name": "pier_%dcm" % int(distance * 100.0), "from": eye, "at": Vector3(pier.x, 1.4, pier.z)})
	# The ground while walking: the camera steps along the bike path looking ahead and down.
	var start: Vector3 = RiversideKit.ROUTE[0]
	var ahead: Vector3 = (RiversideKit.ROUTE[1] - start).normalized()
	for step: int in WALK_STEPS:
		var eye: Vector3 = start + ahead * (WALK_STEP * step) + Vector3(0.0, EYE, 0.0)
		_shots.append({"name": "walk_%02d" % step, "from": eye, "at": eye + ahead * 4.0 + Vector3(0.0, -EYE, 0.0)})
	var props: Vector3 = RiversideKit.SPAWN + Vector3(8.0, EYE, 0.6)
	_shots.append({"name": "props_near", "from": props, "at": props + Vector3(0.1, -0.9, -2.0)})
	var wide: Vector3 = RiversideKit.SPAWN + Vector3(0.0, EYE, 0.0)
	_shots.append({"name": "wide", "from": wide, "at": wide + Vector3(-sin(RiversideKit.SPAWN_YAW), -0.1, -cos(RiversideKit.SPAWN_YAW)) * 10.0})


## The middle of the graffiti pier nearest to the players' start.
func _graffiti_pier() -> Vector3:
	var best: Vector3 = RiversideKit.SPAWN
	var best_distance: float = INF
	for node: Node in _viewport.find_children("bridge_pier_*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var has_graffiti: bool = false
		for surface: int in mesh.mesh.get_surface_count():
			var material: Material = mesh.get_active_material(surface)
			var texture: Variant = material.get_shader_parameter(&"albedo_tex") if material is ShaderMaterial else null
			if texture is Texture2D and (texture as Texture2D).resource_path.contains("graffiti"):
				has_graffiti = true
		var centre: Vector3 = mesh.global_transform * mesh.get_aabb().get_center()
		var distance: float = centre.distance_to(RiversideKit.SPAWN)
		if has_graffiti and distance < best_distance:
			best_distance = distance
			best = centre
	print("graffiti pier at ", best, " (", best_distance, " m from the start)")
	return best


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + _out) if not _out.is_absolute_path() else _out)
	var times: Dictionary = {}
	for preset: String in _presets:
		_apply_preset(preset)
		for shot: Dictionary in _shots:
			_camera.look_at_from_position(shot["from"] as Vector3, shot["at"] as Vector3)
			for _i: int in 3:
				await RenderingServer.frame_post_draw
			var image: Image = _viewport.get_texture().get_image()
			var path: String = "%s/%s__%s.png" % [_out, preset, shot["name"]]
			image.save_png(path if path.is_absolute_path() else "res://" + path)
		times[preset] = await _gpu_time()
	print("gpu_ms_per_frame ", times)
	get_tree().quit()


## Average frame time of the wide shot over 120 frames, for the cost of the preset.
func _gpu_time() -> float:
	var shot: Dictionary = _shots[_shots.size() - 1]
	_camera.look_at_from_position(shot["from"] as Vector3, shot["at"] as Vector3)
	for _i: int in 10:
		await RenderingServer.frame_post_draw
	RenderingServer.viewport_set_measure_render_time(_viewport.get_viewport_rid(), true)
	var total: float = 0.0
	for _i: int in 120:
		await RenderingServer.frame_post_draw
		total += RenderingServer.viewport_get_measured_render_time_gpu(_viewport.get_viewport_rid())
	return total / 120.0


func _apply_preset(preset: String) -> void:
	var legacy: bool = preset.begins_with("legacy_")
	Settings.psx_effect = maxi(0, ["off", "weak", "default", "strong"].find(preset)) as PsxMaterial.Effect
	Settings.apply()
	if legacy:
		# The values the old Settings gave the old shader (jitter 1, affine on).
		var on: bool = preset == "legacy_on"
		RenderingServer.global_shader_parameter_set(&"psx_snap_grid", PsxMaterial.SNAP_GRID if on else Vector2.ZERO)
		RenderingServer.global_shader_parameter_set(&"psx_affine_strength", 0.6 if on else 0.0)
	for material: ShaderMaterial in _materials:
		material.shader = LEGACY_SHADER if legacy else NEW_SHADER


## Every PS1 material in the picture; with --probe their textures become the checker.
func _collect_materials() -> void:
	var checker: ImageTexture = _checker()
	for node: Node in _viewport.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var found: Array[Material] = [mesh.material_override]
		for surface: int in mesh.get_surface_override_material_count():
			found.append(mesh.get_surface_override_material(surface))
		for material: Material in found:
			if material is ShaderMaterial and (material as ShaderMaterial).shader == NEW_SHADER and not _materials.has(material):
				_materials.append(material as ShaderMaterial)
				if _probe:
					material.set_shader_parameter(&"albedo_tex", checker)
					material.set_shader_parameter(&"use_texture", true)
					material.set_shader_parameter(&"use_vertex_color", false)
					material.set_shader_parameter(&"albedo", Color.WHITE)
	print("PS1 materials: ", _materials.size(), " probe: ", _probe)


## 64x64 texels in 32x32 checks: two per tile, large enough not to alias far away.
func _checker() -> ImageTexture:
	var image: Image = Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y: int in 64:
		for x: int in 64:
			image.set_pixel(x, y, Color.WHITE if (x / 32 + y / 32) % 2 == 0 else Color(0.1, 0.1, 0.1))
	return ImageTexture.create_from_image(image)
