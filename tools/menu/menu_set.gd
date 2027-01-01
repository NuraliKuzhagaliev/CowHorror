extends Node3D
## What tools/menu/make_menu_pictures.gd puts into a level before it takes a picture of it: night air, one weak light, wet
## blood on the ground, and whoever stands there. Not shipped. The blood is painted by tools/menu/make_menu_art.py.

enum Who { HORNED, FARMER, ARMAN, CRAWLS }

const FOLIAGE: Shader = preload("res://assets/shaders/psx_foliage.gdshader")
const ART: String = "res://tools/menu/art/%s.png"
## Model, clip, the moment of the clip, and its yaw so that it faces -Z.
const BODIES: Dictionary[Who, Array] = {
	Who.HORNED: ["res://assets/models/zorka/models/char_zorka_s4_biped.glb", "idle", 1.0, PI],
	Who.FARMER: ["res://assets/models/farmer/char_farmer.glb", "farmer_idle", 1.0, PI],
	Who.ARMAN: ["res://assets/models/characters/p5/char_p5.glb", "p5_at_tree", 2.0, PI],
	Who.CRAWLS: ["res://assets/models/characters/asel/char_asel.glb", "asel_scuttle", 0.0, PI],
}
## Of their own colours so much is left: one is never sure that somebody stands there.
const DARK: float = 0.16
const ABOVE_GROUND: float = 0.014
## A light that gives little shine. Not less: below this the number says for the game's own materials which room it lights.
const DULL: float = 0.26

## The lights that go out for a moment.
var lights: Array[Light3D] = []
var _energies: Array[float] = []
## A road of our own, which no ray finds: the part of the world it covers (x, z) and how high it lies.
var _road: Rect2 = Rect2()
var _road_y: float = 0.0


## Night without a friendly sky: nearly black above, a little less at the edge of the earth, and mist the light hangs in.
static func air(top: Color, edge: Color, ambient: float, mist: float) -> Environment:
	var made: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var colours: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	colours.sky_top_color = top
	colours.sky_horizon_color = edge
	colours.ground_bottom_color = top
	colours.ground_horizon_color = edge
	colours.sky_curve = 0.06
	colours.sun_angle_max = 0.0
	sky.sky_material = colours
	made.sky = sky
	made.background_mode = Environment.BG_SKY
	made.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	made.ambient_light_color = Color(0.36, 0.42, 0.62)
	made.ambient_light_energy = ambient
	made.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	made.volumetric_fog_enabled = mist > 0.0
	made.volumetric_fog_density = mist
	made.volumetric_fog_albedo = Color(0.62, 0.62, 0.66)
	made.volumetric_fog_length = 48.0
	made.volumetric_fog_ambient_inject = 0.0
	made.volumetric_fog_sky_affect = 0.0
	return made


func spot(at: Vector3, to: Vector3, colour: Color, energy: float, reach: float, angle: float) -> SpotLight3D:
	var made: SpotLight3D = SpotLight3D.new()
	made.spot_range = reach
	made.spot_angle = angle
	made.spot_angle_attenuation = 0.8
	made.spot_attenuation = 0.9
	_light(made, at, colour, energy)
	made.look_at(to)
	return made


func bulb(at: Vector3, colour: Color, energy: float, reach: float, goes_out: bool = true) -> OmniLight3D:
	var made: OmniLight3D = OmniLight3D.new()
	made.omni_range = reach
	_light(made, at, colour, energy)
	if not goes_out:
		lights.pop_back()
		_energies.pop_back()
	return made


func _light(made: Light3D, at: Vector3, colour: Color, energy: float) -> void:
	made.light_color = colour
	made.light_energy = energy
	made.light_volumetric_fog_energy = 1.0
	made.shadow_enabled = true
	made.shadow_bias = 0.04
	add_child(made)
	made.global_position = at
	lights.append(made)
	_energies.append(energy)


## A share of their light (1: all of it).
func burn(share: float) -> void:
	for index: int in lights.size():
		lights[index].light_energy = _energies[index] * share
		lights[index].visible = share > 0.0


func ground(at: Vector3, from: float = 1.2) -> Vector3:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * from, at + Vector3.DOWN * 4.0, 1))
	var found: Vector3 = hit["position"] as Vector3 if not hit.is_empty() else at
	if _road.has_point(Vector2(at.x, at.z)):
		found.y = maxf(found.y, _road_y)
	return found


static func _wet(art: String, shine: float) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(ART % art)))
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.roughness = 1.0 - shine
	made.metallic_specular = 0.9
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made


## A band of blood along these points, laid on the ground.
func trail(art: String, points: Array[Vector3], wide: float, shine: float = 0.72, tile: float = 4.0) -> MeshInstance3D:
	var curve: Curve3D = Curve3D.new()
	for index: int in points.size():
		var before: Vector3 = points[maxi(index - 1, 0)]
		var after: Vector3 = points[mini(index + 1, points.size() - 1)]
		curve.add_point(points[index], (before - after) / 6.0, (after - before) / 6.0)
	var made: SurfaceTool = SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long_: float = curve.get_baked_length()
	var steps: int = int(long_ / 0.16)
	for step: int in steps + 1:
		var far: float = long_ * step / steps
		var here: Vector3 = curve.sample_baked(far)
		var ahead: Vector3 = curve.sample_baked(minf(far + 0.1, long_)) - curve.sample_baked(maxf(far - 0.1, 0.0))
		var aside: Vector3 = Vector3(-ahead.z, 0.0, ahead.x).normalized() * wide * 0.5
		for side: int in 2:
			var at: Vector3 = ground(here + (aside if side == 1 else -aside)) + Vector3.UP * ABOVE_GROUND
			made.set_normal(Vector3.UP)
			made.set_uv(Vector2(side, far / tile))
			made.add_vertex(at)
		if step > 0:
			for corner: int in [0, 1, 2, 1, 3, 2] as Array[int]:
				made.add_index((step - 1) * 2 + corner)
	return _lay(made.commit(), _wet(art, shine))


## One flat patch of it; `flat`: it stays level (water), otherwise it follows the ground.
func patch(art: String, at: Vector3, size: float, yaw: float = 0.0, shine: float = 0.8, flat: bool = false) -> MeshInstance3D:
	var made: SurfaceTool = SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cells: int = 1 if flat else 6
	for row: int in cells + 1:
		for column: int in cells + 1:
			var uv: Vector2 = Vector2(column, row) / cells
			var off: Vector3 = Vector3(uv.x - 0.5, 0.0, uv.y - 0.5).rotated(Vector3.UP, yaw) * size
			made.set_normal(Vector3.UP)
			made.set_uv(uv)
			made.add_vertex((at if flat else ground(at + off)) + (off if flat else Vector3.ZERO) + Vector3.UP * ABOVE_GROUND * 1.4)
	for row: int in cells:
		for column: int in cells:
			var first: int = row * (cells + 1) + column
			for corner: int in [0, 1, cells + 1, 1, cells + 2, cells + 1] as Array[int]:
				made.add_index(first + corner)
	return _lay(made.commit(), _wet(art, shine))


func _lay(mesh: Mesh, material: Material) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = material
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	return made


## A wet road: old asphalt, water in its hollows.
func road(from: Vector3, size: Vector2, art: String = "road_wet") -> MeshInstance3D:
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = size
	var made: MeshInstance3D = _lay(mesh, _wet(art, 0.5))
	var material: StandardMaterial3D = made.material_override as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	material.roughness_texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(ART % (art + "_rough"))))
	material.roughness = 1.0
	material.uv1_scale = Vector3(size.x / 5.0, size.y / 5.0, 1.0)
	made.global_position = from
	_road = Rect2(from.x - size.x * 0.5, from.z - size.y * 0.5, size.x, size.y)
	_road_y = from.y
	return made


## No corn stands on our road (x, z).
func clear_corn(level: Node3D, where: Rect2) -> void:
	var cut: Shader = Shader.new()
	cut.code = FOLIAGE.code.replace("void vertex() {", "varying vec3 stands;\nvoid vertex() {\n\tstands = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;") \
		.replace("void fragment() {", "void fragment() {\n\tif (stands.x > %f && stands.x < %f && stands.z > %f && stands.z < %f) {\n\t\tdiscard;\n\t}" % [where.position.x, where.end.x, where.position.y, where.end.y])
	var swapped: Dictionary[Material, Material] = {}
	for node: Node in level.find_children("*", "GeometryInstance3D", true, false):
		var materials: Array[Material] = [(node as GeometryInstance3D).material_override]
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in (mesh.get_surface_override_material_count() if mesh != null else 0):
			materials.append(mesh.get_active_material(surface))
		for index: int in materials.size():
			var old: ShaderMaterial = materials[index] as ShaderMaterial
			if old == null or old.shader != FOLIAGE:
				continue
			if not swapped.has(old):
				swapped[old] = old.duplicate() as Material
				(swapped[old] as ShaderMaterial).shader = cut
			if index == 0:
				(node as GeometryInstance3D).material_override = swapped[old]
			else:
				mesh.set_surface_override_material(index - 1, swapped[old])


## Somebody, standing quite still. `to`: whom they look at.
func body(who: Who, at: Vector3, to: Vector3, dark: float = DARK, clip: String = "", moment: float = -1.0) -> Node3D:
	var facts: Array = BODIES[who]
	var holder: Node3D = Node3D.new()
	var model: Node3D = PsxMaterial.spawn(load(facts[0] as String) as PackedScene)
	model.rotation.y = facts[3]
	holder.add_child(model)
	add_child(holder)
	holder.global_position = at
	holder.look_at(Vector3(to.x, at.y, to.z))
	pose(holder, clip if clip != "" else str(facts[1]), moment if moment >= 0.0 else float(facts[2]))
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if dark < 1.0 and mesh.name.contains("eyes"):
			# Eyes that glow would say at once who it is.
			mesh.visible = false
		for surface: int in mesh.mesh.get_surface_count():
			var material: Material = mesh.get_active_material(surface).duplicate() as Material
			if material is ShaderMaterial:
				var colour: Color = (material as ShaderMaterial).get_shader_parameter(&"albedo") as Color
				(material as ShaderMaterial).set_shader_parameter(&"albedo", colour * Color(dark, dark, dark))
			else:
				(material as StandardMaterial3D).albedo_color *= Color(dark, dark, dark)
				(material as StandardMaterial3D).emission_enabled = false
			mesh.set_surface_override_material(surface, material)
	return holder


static func pose(holder: Node3D, clip: String, moment: float) -> void:
	var player: AnimationPlayer = holder.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.play(clip)
	player.seek(moment, true)
	player.pause()
