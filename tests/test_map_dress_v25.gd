extends GutTest
## What map set v25 brought and the code keeps: photographs that are files, tubes that go out with their light, the marks
## of the basement and the new furniture upstairs.

const FARM: PackedScene = preload("res://assets/farm/models/env_farm.glb")
const STATION: PackedScene = preload("res://assets/riverside/models/env_riverside_seg02.glb")
const PHOTOS: int = 12


func _surfaces(model: Node3D, called: String) -> Array[BaseMaterial3D]:
	var found: Array[BaseMaterial3D] = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var paint: BaseMaterial3D = mesh.get_active_material(surface) as BaseMaterial3D
			if paint != null and paint.resource_name.contains(called):
				found.append(paint)
	return found


func test_every_photograph_is_a_file_that_can_be_replaced() -> void:
	var farm: Node3D = autofree(FARM.instantiate()) as Node3D
	HouseDress.materials(farm)
	var files: Dictionary[String, bool] = {}
	for photo: BaseMaterial3D in _surfaces(farm, HouseDress.PHOTO):
		assert_true(photo.albedo_texture.resource_path.begins_with("res://assets/farm/photos/photo_"), photo.resource_name)
		assert_true(photo.albedo_texture.resource_path.contains(photo.resource_name.right(2)), "its own number")
		files[photo.albedo_texture.resource_path] = true
	assert_eq(files.size(), PHOTOS)
	for web: BaseMaterial3D in _surfaces(farm, HouseDress.COBWEB):
		assert_eq(web.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, "no thread is blurred away")


func test_the_tubes_of_the_station_go_out_with_their_light() -> void:
	var station: Node3D = add_child_autofree(STATION.instantiate()) as Node3D
	RiversideKit.build_lights_and_led(station)
	var glass: LampGlass = station.get_node(^"LampGlass") as LampGlass
	assert_eq(glass.glasses.size(), 3, "under the canopy, in the shop, over the sign")
	var hall: LampGlass.Glass = glass.glasses[1]
	assert_eq(hall.lights.size(), 5)
	await wait_process_frames(2)
	assert_almost_eq(hall.paint.emission_energy_multiplier, 1.0, 0.05)
	for light: Light3D in hall.lights:
		light.light_energy = 0.0
	await wait_process_frames(2)
	assert_almost_eq(hall.paint.emission_energy_multiplier, LampGlass.DEAD, 0.001, "black in the shop")
	assert_almost_eq(glass.glasses[0].paint.emission_energy_multiplier, 1.0, 0.05, "the canopy burns on")
	hall.lights[2].light_energy = hall.full[2]
	await wait_process_frames(2)
	assert_almost_eq(hall.paint.emission_energy_multiplier, 1.0, 0.05, "one of them is enough")


func test_the_marks_the_story_needs_are_there() -> void:
	var farm: Node3D = autofree(FARM.instantiate()) as Node3D
	for mark: String in ["marker_arman_hang", "marker_arman_hook", "marker_friend_body", "marker_friend_sacking", "marker_nursery", "marker_wife_room"]:
		assert_not_null(farm.find_child(mark, true, false), mark)
	var hang: Node3D = farm.find_child("marker_arman_hang", true, false) as Node3D
	var floor_under: Node3D = farm.find_child("marker_friend_body", true, false) as Node3D
	assert_almost_eq(hang.position.y - floor_under.position.y, 2.0, 0.05, "his wrists hang two metres over the floor")
	for furniture: String in ["openable_house_kid_wardrobe", "openable_house_wife_wardrobe", "openable_house_vanity_l", "openable_house_vanity_r"]:
		assert_not_null(farm.find_child(furniture, true, false), furniture)
