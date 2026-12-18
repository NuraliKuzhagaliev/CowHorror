extends GutTest
## The wind of the open maps: one strength curve that moves plants and clouds (WindField, WindSway, NightSky).


func _plant_mesh(material_name: String, size: Vector3) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.resource_name = material_name
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.4
	material.albedo_texture = PlaceholderTexture2D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size.x, size.y)
	quad.center_offset = Vector3(0.0, size.y * 0.5, 0.0)
	quad.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = quad
	return instance


func test_the_wind_is_always_a_breeze_and_has_gusts() -> void:
	var lowest: float = 1.0
	var highest: float = 0.0
	for second: int in range(0, 600):
		var strength: float = WindField.strength_at(float(second))
		assert_between(strength, 0.0, 1.0, "the strength stays in 0..1")
		lowest = minf(lowest, strength)
		highest = maxf(highest, strength)
	assert_gt(lowest, 0.1, "there is always a breeze: the grass is never dead still")
	assert_gt(highest, 0.8, "and some gusts are strong")


func test_the_wind_is_the_same_at_the_same_moment_on_every_peer() -> void:
	assert_eq(WindField.strength_at(123.4), WindField.strength_at(123.4))


func test_the_driver_puts_the_wind_where_the_shaders_read_it() -> void:
	var driver: WindField = add_child_autofree(WindField.new())
	await wait_process_frames(2)
	assert_not_null(driver)
	assert_true(float(Settings.shader_value(&"wind_strength")) > 0.0)
	assert_eq(Settings.shader_value(&"wind_dir"), WindField.DIRECTION)


func test_plants_get_the_wind_material_with_their_own_base_and_solid_things_do_not() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var corn: MeshInstance3D = _plant_mesh("mat_corn_row", Vector3(2.0, 2.0, 0.0))
	var trunk: MeshInstance3D = _plant_mesh("mat_tree_bark", Vector3(0.4, 4.0, 0.0))
	holder.add_child(corn)
	holder.add_child(trunk)
	var changed: int = WindSway.apply_to(holder, Vector2(1.3, 3.5))
	assert_eq(changed, 1, "only the corn")
	var material: ShaderMaterial = corn.get_surface_override_material(0) as ShaderMaterial
	assert_not_null(material)
	assert_eq(material.get_shader_parameter(&"fade_range"), Vector2(1.3, 3.5), "corn dithers away close to the eye")
	assert_almost_eq(float(material.get_shader_parameter(&"alpha_cut")), 0.4, 0.001, "the alpha cut is kept")
	assert_almost_eq(float(corn.get_instance_shader_parameter(&"height")), 2.0, 0.001)
	assert_null(trunk.get_surface_override_material(0), "a trunk is solid and stays")


func test_only_plants_lean_and_tall_trees_lean_more_than_bushes() -> void:
	assert_eq(WindSway.lean_for("mat_road_asphalt"), 0.0)
	assert_gt(WindSway.lean_for("mat_foliage_poplar"), WindSway.lean_for("mat_foliage_bush"))
	assert_gt(WindSway.lean_for("mat_foliage_something_new"), 0.0, "a new foliage material still moves")


func test_the_night_sky_has_stars_and_dusk_has_none() -> void:
	var night: ShaderMaterial = NightSky.make_material(Color.BLACK, Color.DARK_BLUE, Color.BLACK, 1.0, 0.5, Color.GRAY, 1.0)
	assert_almost_eq(float(night.get_shader_parameter(&"star_amount")), 1.0, 0.001)
	NightSky.look(night, Color.BLACK, Color.ORANGE, Color.BLACK, 0.0, 0.4, Color.PINK, 0.9)
	assert_almost_eq(float(night.get_shader_parameter(&"star_amount")), 0.0, 0.001)
	var environment: Environment = Environment.new()
	NightSky.attach(environment, night)
	assert_eq(environment.background_mode, Environment.BG_SKY)


func test_the_gust_layer_of_the_sound_follows_the_wind() -> void:
	assert_lt(RiversideAmbience.wind_db(0.1), -35.0, "a breeze is nearly silent")
	assert_almost_eq(RiversideAmbience.wind_db(1.0), RiversideAmbience.WIND_DB.y, 0.01, "the strongest gust is the loudest")
	assert_gt(RiversideAmbience.wind_db(0.8), RiversideAmbience.wind_db(0.5), "louder as the wind picks up")
	assert_true(AiSfx.LOOPS.has(RiversideAmbience.WIND))
	assert_true(ResourceLoader.exists("res://assets/audio/sfx/ai/amb_wind_gusts.ogg"), "the file the list promises exists")
