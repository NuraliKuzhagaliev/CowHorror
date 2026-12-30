extends GutTest
## The stand-ins that throw the shadows of the artist's houses (ShadowCasters), and the small things of the town that end
## at the reach of the graphics level (TownDetail).

var _root: Node3D


func before_each() -> void:
	_root = add_child_autofree(Node3D.new()) as Node3D


func _model(materials: Array[Material]) -> MeshInstance3D:
	var form: ArrayMesh = ArrayMesh.new()
	for index: int in materials.size():
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3.ONE * (index + 1.0)
		form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
		form.surface_set_material(index, materials[index])
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = form
	_root.add_child(made)
	return made


func _solid() -> StandardMaterial3D:
	return StandardMaterial3D.new()


func _with(transparency: BaseMaterial3D.Transparency) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.transparency = transparency
	return made


func test_all_solid_materials_become_one_and_the_form_stays() -> void:
	var house: MeshInstance3D = _model([_solid(), _solid(), _solid(), _solid(), _with(BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR), _with(BaseMaterial3D.TRANSPARENCY_ALPHA)])
	PsxMaterial.apply_to(_root)
	assert_eq(ShadowCasters.join(_root), 1)
	var shadow: MeshInstance3D = house.get_node(NodePath(ShadowCasters.NODE_NAME)) as MeshInstance3D
	assert_eq(house.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_eq(shadow.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	assert_eq(shadow.mesh.get_surface_count(), 2, "the solid ones in one, the wire by itself, the glass not at all")
	assert_eq((shadow.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), 4 * 36)
	assert_eq(shadow.mesh.get_aabb(), AABB(Vector3.ONE * -2.5, Vector3.ONE * 5.0))
	house.visible = false
	assert_false(shadow.is_visible_in_tree(), "it goes with the house")


func test_a_second_time_does_nothing_and_a_few_at_a_time_come_to_the_same() -> void:
	for index: int in 5:
		_model([_solid(), _solid(), _solid(), _solid()])
	assert_eq(ShadowCasters.join(_root, 2), 2)
	assert_eq(ShadowCasters.join(_root, 2), 2)
	assert_eq(ShadowCasters.join(_root), 1)
	assert_eq(ShadowCasters.join(_root), 0)


func test_small_models_and_those_without_a_shadow_are_left_alone() -> void:
	_model([_solid(), _solid()])
	var none: MeshInstance3D = _model([_solid(), _solid(), _solid(), _solid()])
	none.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	assert_eq(ShadowCasters.join(_root), 0)


func test_small_things_end_at_the_reach_of_the_level() -> void:
	var keep: int = Settings.quality
	var bush: MeshInstance3D = _model([_solid()])
	var house: MeshInstance3D = _model([_solid()])
	house.scale = Vector3.ONE * 12.0
	var detail: TownDetail = TownDetail.create(_root)
	assert_eq(detail.count(), 1)
	for level: int in Settings.Quality.values():
		Settings.quality = level
		Settings.apply()
		var reach: float = Settings.detail_reach()
		assert_between(bush.visibility_range_end, reach, reach + TownDetail.SPREAD)
		assert_eq(house.visibility_range_end, 0.0)
	Settings.quality = keep
	Settings.apply()
