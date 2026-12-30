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
	assert_eq(house.get_child_count(), 2, "the solid ones in one, the wire by itself, the glass not at all")
	var shadow: MeshInstance3D = house.get_child(0) as MeshInstance3D
	assert_eq(house.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_eq(shadow.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	assert_eq(shadow.mesh.get_surface_count(), 1)
	assert_eq((shadow.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), 4 * 36)
	assert_eq(shadow.mesh.get_aabb(), AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0))
	house.visible = false
	assert_false(shadow.is_visible_in_tree(), "it goes with the house")


func test_a_second_time_does_nothing_and_little_by_little_comes_to_the_same() -> void:
	for index: int in 5:
		_model([_solid(), _solid(), _solid(), _solid()])
	var worker: ShadowCasters = ShadowCasters.new()
	worker.start(_root)
	var steps: int = 0
	while not worker.work(0):
		steps += 1
	assert_gt(steps, 4, "it stops when its time is over")
	assert_eq(_root.find_children(ShadowCasters.NODE_NAME, "MeshInstance3D", true, false).size(), 5)
	assert_eq(ShadowCasters.join(_root), 0)


## All the walls of the farm are one model: a bulb draws the squares around it, not the farm.
func test_a_wide_model_is_cut_into_squares_and_no_triangle_is_lost() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box: BoxMesh = BoxMesh.new()
	for index: int in 60:
		tool.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3(index * 2.0 + 0.6, 0.0, 1.0)))
	var walls: MeshInstance3D = MeshInstance3D.new()
	walls.mesh = tool.commit()
	walls.set_surface_override_material(0, _solid())
	_root.add_child(walls)
	walls.position = Vector3(0.0, 2.0, 0.0)
	walls.layers = 4
	assert_eq(ShadowCasters.join(_root), 0, "only when it is asked for: such a model may be a bridge that falls")
	assert_eq(ShadowCasters.join(_root, Rect2(0.0, -10.0, 64.0, 20.0)), 1)
	var squares: Node = _root.get_node(ShadowCasters.SQUARES_NAME)
	var corners: int = 0
	var whole: AABB = AABB()
	for square: MeshInstance3D in squares.get_children():
		corners += square.mesh.surface_get_array_index_len(0)
		assert_eq(square.layers, 4, "the lamps of a room go by them")
		if square.get_aabb().position.x < 63.0:
			assert_lt(square.get_aabb().size.x, ShadowCasters.SQUARE + 2.0)
		whole = square.get_aabb() if whole.size == Vector3.ZERO else whole.merge(square.get_aabb())
	assert_eq(squares.get_child_count(), 5, "four where the lamps are, one for all the rest")
	assert_eq(corners, 60 * 36)
	assert_almost_eq(whole.position, walls.get_aabb().position + walls.position, Vector3.ONE * 0.01)
	assert_almost_eq(whole.size, walls.get_aabb().size, Vector3.ONE * 0.01)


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
