extends GutTest
## The crows on the roof of the slaughterhouse (`FarmCrows`) and the places of the spare flashlights.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _crows: FarmCrows


func before_each() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_level.story.set_physics_process(false)
	_player = add_child_autofree(PLAYER.instantiate())
	_player.set_physics_process(false)
	_player.global_position = Vector3(86.0, 0.1, -70.0)
	_crows = _level.crows
	await wait_physics_frames(3)


func test_a_quiet_visitor_leaves_them_asleep() -> void:
	_player.global_position = Vector3(86.0, 0.1, -86.0)
	await wait_physics_frames(6)
	assert_false(_crows.is_up)


func test_a_runner_drives_them_up_and_the_farmer_comes() -> void:
	watch_signals(_crows)
	_level.hunters.wake_farmer(Vector3(60.0, 0.1, -60.0))
	_player.global_position = Vector3(86.0, 0.1, -86.0)
	_player.is_sprinting = true
	await wait_physics_frames(6)
	assert_true(_crows.is_up)
	assert_signal_emit_count(_crows, "flew", 1, "once, not every frame")
	var farmer: FarmsteadFarmer = _level.hunters.farmer
	assert_lt(Vector2(farmer._goal.x - _crows.middle().x, farmer._goal.z - _crows.middle().z).length(), 8.0, "he goes to look")
	await wait_seconds(1.0)
	assert_gt((_crows.get_node(^"Crow2") as Node3D).position.y, _crows.middle().y + 2.0)
	_crows.set_state({})
	assert_false(_crows.is_up)


func test_only_a_beam_on_them_counts() -> void:
	var torch: Transform3D = Transform3D(Basis.IDENTITY, Vector3(86.0, 1.5, -75.0))
	assert_true(FarmCrows.is_in_beam(torch.looking_at(_crows.middle()), _crows.middle()))
	assert_false(FarmCrows.is_in_beam(torch.looking_at(Vector3(86.0, 0.0, -80.0)), _crows.middle()), "at the ground before the feet")
	assert_false(FarmCrows.is_in_beam(torch.translated(Vector3(0.0, 0.0, 30.0)).looking_at(_crows.middle()), _crows.middle()), "too far")


func test_every_spare_flashlight_of_the_map_has_a_place() -> void:
	var places: Array[Vector3] = FarmsteadKit.spare_flashlights(_level.farm)
	assert_eq(places.size(), 7)
	for index: int in places.size():
		assert_eq(FarmsteadRules.corn_at(places[index]), FarmsteadRules.Corn.SAFE, "place %d lies inside the farm" % index)


func test_they_sit_on_the_wall_where_the_yard_sees_them() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for crow: Node3D in _crows._crows:
		var at: Vector3 = crow.global_position
		var under: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN, 1))
		assert_almost_eq((under["position"] as Vector3).y, at.y, 0.04, "%s stands on the wall" % crow.name)
		assert_true(_crows._is_seen_from(Vector3(at.x, 1.6, -76.0), at), "%s is seen from the yard" % crow.name)


## The flashlight of a player who stands in the yard and looks up.
func test_the_light_of_a_player_in_the_yard_drives_them_up() -> void:
	_player.global_position = Vector3(86.0, 0.1, -74.0)
	var torch: Flashlight = _player.get_node(^"%Flashlight") as Flashlight
	torch.is_on = true
	torch.look_at(Vector3(86.0, 0.0, -80.0))
	await wait_physics_frames(3)
	assert_false(_crows.is_up, "the light on the ground lets them sleep")
	torch.look_at(_crows.middle())
	await wait_physics_frames(3)
	assert_true(_crows.is_up)
