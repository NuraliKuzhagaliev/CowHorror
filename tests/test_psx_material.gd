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
	var keep: PsxMaterial.Effect = Settings.psx_effect
	Settings.psx_effect = PsxMaterial.Effect.DEFAULT
	Settings.apply()
	assert_eq(Settings.shader_value(&"psx_snap_grid"), PsxMaterial.SNAP_GRID)
	assert_gt(float(Settings.shader_value(&"psx_affine_strength")), 0.0)
	Settings.psx_effect = PsxMaterial.Effect.OFF
	Settings.apply()
	assert_eq(Settings.shader_value(&"psx_snap_grid"), Vector2.ZERO)
	assert_eq(Settings.shader_value(&"psx_affine_strength"), 0.0)
	assert_eq(Settings.shader_value(&"psx_jitter_strength"), 0.0)
	Settings.psx_effect = keep
	Settings.apply()


func test_presets_grow_from_off_to_strong_and_spare_what_is_close() -> void:
	var previous: Dictionary[StringName, Variant] = PsxMaterial.globals_for(PsxMaterial.Effect.OFF)
	for effect: int in [PsxMaterial.Effect.WEAK, PsxMaterial.Effect.DEFAULT, PsxMaterial.Effect.STRONG]:
		var values: Dictionary[StringName, Variant] = PsxMaterial.globals_for(effect)
		assert_gt(float(values[&"psx_jitter_strength"]), float(previous[&"psx_jitter_strength"]))
		assert_lte(float(values[&"psx_jitter_strength"]), 1.0, "a vertex never moves more than one cell")
		assert_gt(float(values[&"psx_affine_pixels"]), float(previous[&"psx_affine_pixels"]))
		# Nothing within a metre of the camera snaps or warps, at any strength.
		assert_true((values[&"psx_snap_fade"] as Vector2).x >= 1.0, "snap fades in past arm's reach")
		assert_true((values[&"psx_affine_fade"] as Vector2).x >= 1.0, "warp fades in past arm's reach")
		assert_true((values[&"psx_snap_fade"] as Vector2).y > (values[&"psx_snap_fade"] as Vector2).x)
		previous = values
	assert_eq(PsxMaterial.globals_for(99), PsxMaterial.globals_for(PsxMaterial.Effect.DEFAULT), "bad values get the default")


func test_large_surfaces_warp_less() -> void:
	var plain: StandardMaterial3D = StandardMaterial3D.new()
	var small: ShaderMaterial = PsxMaterial.convert_material(plain, true)
	var large: ShaderMaterial = PsxMaterial.convert_material(plain, false)
	assert_eq(small.get_shader_parameter(&"affine_scale"), 1.0)
	assert_eq(large.get_shader_parameter(&"affine_scale"), PsxMaterial.LARGE_AFFINE_SCALE)
	assert_lt(PsxMaterial.LARGE_AFFINE_SCALE, 1.0)


func test_old_settings_files_keep_their_choice() -> void:
	assert_eq(Settings.migrate_psx_effect(null, 0.0), PsxMaterial.Effect.OFF)
	assert_eq(Settings.migrate_psx_effect(null, 0.5), PsxMaterial.Effect.WEAK)
	assert_eq(Settings.migrate_psx_effect(null, 1.0), PsxMaterial.Effect.DEFAULT)
	assert_eq(Settings.migrate_psx_effect(null, 1.0, false), PsxMaterial.Effect.WEAK, "warp switched off")
	assert_eq(Settings.migrate_psx_effect(null, 0.0, false), PsxMaterial.Effect.OFF)
	assert_eq(Settings.migrate_psx_effect(PsxMaterial.Effect.STRONG, 0.0), PsxMaterial.Effect.STRONG)
	assert_eq(Settings.migrate_psx_effect(42, 1.0), PsxMaterial.Effect.DEFAULT)
	assert_eq(Settings.migrate_psx_effect("strong", 1.0), PsxMaterial.Effect.DEFAULT)


func test_the_menu_row_changes_the_ps1_effect() -> void:
	var keep: PsxMaterial.Effect = Settings.psx_effect
	var menu: SettingsMenu = add_child_autofree(SettingsMenu.new())
	var row: OptionButton = null
	for choice: Node in menu.find_children("*", "OptionButton", true, false):
		if (choice as OptionButton).item_count == PsxMaterial.Effect.size():
			row = choice as OptionButton
	assert_not_null(row, "the PS1 effect row is a choice with one item per Effect")
	if row != null:
		assert_eq(row.selected, int(keep))
		row.select(PsxMaterial.Effect.STRONG)
		row.item_selected.emit(PsxMaterial.Effect.STRONG)
		assert_eq(Settings.psx_effect, PsxMaterial.Effect.STRONG)
		assert_eq(Settings.shader_value(&"psx_affine_pixels"), PsxMaterial.globals_for(PsxMaterial.Effect.STRONG)[&"psx_affine_pixels"])
	Settings.psx_effect = keep
	Settings.apply()
	Settings.save()


func test_the_menu_names_every_ps1_choice_in_both_languages() -> void:
	var file: FileAccess = FileAccess.open("res://localization/strings.csv", FileAccess.READ)
	var rows: Dictionary[String, PackedStringArray] = {}
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			rows[row[0]] = row
	for key: String in ["SET_PSX_EFFECT", "SET_PSX_OFF", "SET_PSX_WEAK", "SET_PSX_DEFAULT", "SET_PSX_STRONG"]:
		assert_true(rows.has(key), key)
		if rows.has(key):
			assert_ne(rows[key][1], "", key + " en")
			assert_ne(rows[key][2], "", key + " ru")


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
