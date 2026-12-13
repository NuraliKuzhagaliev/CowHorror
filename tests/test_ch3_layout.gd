extends GutTest
## The geometry of chapter 3: path lengths, progress along a path, hard and soft ground.


func test_the_playable_path_is_about_a_kilometre_and_a_half() -> void:
	var track: float = Ch3Layout.length_of(Ch3Layout.track())
	assert_between(track, 650.0, 800.0, "the track of the chase is about two minutes of riding")
	var on_foot: float = Ch3Layout.CANAL_SOUTH_Z - Ch3Layout.BARN_FRONT_Z
	assert_between(-Ch3Layout.FORK.z + track + on_foot, 1400.0, 1700.0, "road + track + canal to barn")


func test_progress_and_point_at_are_inverse_on_the_path() -> void:
	var path: PackedVector3Array = Ch3Layout.chase_path()
	for distance: float in [0.0, 10.0, 100.0, 333.0, 600.0]:
		var point: Vector3 = Ch3Layout.point_at(path, distance)
		assert_almost_eq(Ch3Layout.progress(path, point), distance, 0.5)
	assert_eq(Ch3Layout.point_at(path, 99999.0), path[path.size() - 1])


func test_riders_before_the_fork_are_ahead_of_her_on_the_path() -> void:
	var path: PackedVector3Array = Ch3Layout.chase_path()
	var rider: float = Ch3Layout.progress(path, Vector3(0.0, 0.0, -440.0))
	var zorka: float = Ch3Layout.progress(path, Ch3Layout.ZORKA_START)
	assert_gt(rider, zorka)
	assert_almost_eq(zorka, 0.0, 0.01)


func test_the_road_and_the_track_are_hard_ground_and_the_field_is_soft() -> void:
	assert_true(Ch3Layout.is_hard_ground(Vector3(1.0, 0.0, -200.0)))
	assert_true(Ch3Layout.is_hard_ground(Ch3Layout.point_at(Ch3Layout.track(), 300.0)))
	assert_false(Ch3Layout.is_hard_ground(Vector3(25.0, 0.0, -200.0)))
	assert_false(Ch3Layout.is_hard_ground(Vector3(-30.0, 0.0, -600.0)))


func test_hazards_leave_the_middle_of_the_track_free() -> void:
	var track: PackedVector3Array = Ch3Layout.track()
	for hazard: Dictionary in Ch3Layout.hazards():
		var at: Vector3 = hazard["at"]
		var off_centre: float = Ch3Layout.distance_to_path(track, at)
		assert_gt(off_centre, float(hazard["radius"]) + 0.5, "a rider on the middle line misses it")
		assert_lt(off_centre, Ch3Layout.ROAD_HALF_WIDTH + 1.0, "but it is on the track")


func test_pieces_leave_the_gaps() -> void:
	var gaps: Array[Vector2] = [Vector2(2.0, 3.0), Vector2(6.0, 7.0)]
	assert_eq(Ch3World.pieces(0.0, 10.0, gaps), [Vector2(0.0, 2.0), Vector2(3.0, 6.0), Vector2(7.0, 10.0)] as Array[Vector2])


func test_key_items_are_lost_below_the_canal_or_outside_the_level() -> void:
	assert_false(KeyItemGuard.is_lost(Vector3(0.0, 0.3, -380.0)))
	assert_false(KeyItemGuard.is_lost(Vector3(-95.0, -2.4, -1149.0)))
	assert_true(KeyItemGuard.is_lost(Vector3(0.0, -8.0, -380.0)))
	assert_true(KeyItemGuard.is_lost(Vector3(900.0, 0.3, 0.0)))
