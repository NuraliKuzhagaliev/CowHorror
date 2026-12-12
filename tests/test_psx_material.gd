extends GutTest
## The PS1 material swap.


func test_a_plain_material_becomes_a_ps1_one() -> void:
	var plain: StandardMaterial3D = StandardMaterial3D.new()
	plain.albedo_color = Color(0.2, 0.4, 0.6)
	var converted: ShaderMaterial = PsxMaterial.convert_material(plain)
	assert_not_null(converted)
	assert_eq(converted.shader, PsxMaterial.SHADER)
	assert_eq(converted.get_shader_parameter(&"albedo"), Color(0.2, 0.4, 0.6))
	assert_eq(PsxMaterial.convert_material(plain), converted, "one per source material")


func test_materials_the_shader_cannot_do_are_left_alone() -> void:
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	assert_null(PsxMaterial.convert_material(glass))
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.emission_enabled = true
	assert_null(PsxMaterial.convert_material(glow))
	var tri: StandardMaterial3D = StandardMaterial3D.new()
	tri.uv1_triplanar = true
	assert_null(PsxMaterial.convert_material(tri))
	var both: StandardMaterial3D = StandardMaterial3D.new()
	both.cull_mode = BaseMaterial3D.CULL_DISABLED
	assert_null(PsxMaterial.convert_material(both))


func test_a_scene_is_converted_without_changing_the_shared_material() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var shared: StandardMaterial3D = StandardMaterial3D.new()
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.material = shared
	mesh.mesh = box
	holder.add_child(mesh)
	PsxMaterial.apply_to(holder)
	assert_true(mesh.get_surface_override_material(0) is ShaderMaterial)
	assert_eq(box.material, shared, "the mesh resource itself is untouched")
	var over: MeshInstance3D = MeshInstance3D.new()
	over.mesh = BoxMesh.new()
	over.material_override = StandardMaterial3D.new()
	holder.add_child(over)
	PsxMaterial.apply_to(holder)
	assert_true(over.material_override is ShaderMaterial)


func test_the_snap_parameters_are_set_from_the_settings() -> void:
	Settings.psx_jitter = 1.0
	Settings.psx_affine = true
	Settings.apply()
	assert_eq(Settings.shader_value(&"psx_snap_grid"), Vector2(320.0, 180.0))
	assert_eq(Settings.shader_value(&"psx_affine_strength"), 0.6)
	Settings.psx_jitter = 0.0
	Settings.psx_affine = false
	Settings.apply()
	assert_eq(Settings.shader_value(&"psx_snap_grid"), Vector2.ZERO)
	assert_eq(Settings.shader_value(&"psx_affine_strength"), 0.0)
	Settings.psx_jitter = 1.0
	Settings.psx_affine = true
	Settings.apply()


func test_quality_presets_change_the_cost_of_the_picture() -> void:
	var keep: int = Settings.quality
	Settings.quality = Settings.Quality.LOW
	assert_eq(Settings.render_shrink(), 3)
	assert_false(Settings.flashlight_shadows())
	assert_false(Settings.fog_enabled())
	Settings.quality = Settings.Quality.HIGH
	assert_eq(Settings.render_shrink(), 2)
	assert_true(Settings.flashlight_shadows())
	Settings.quality = keep
