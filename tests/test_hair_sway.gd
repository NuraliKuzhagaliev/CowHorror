extends GutTest
## Playtest of 2026-12-23, change 18: the long hair hangs at rest, streams back gently with speed, never stands up or goes
## through the back, never stretches, and looks the same at any frame rate (HairSway).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const UPRIGHT: Basis = Basis.IDENTITY


## The angle from the plumb after riding at `pace` (towards -Z) for so long at so many frames a second.
func _swung(pace: float, seconds: float, fps: float) -> Vector3:
	var direction: Vector3 = Vector3.DOWN
	var moving: Vector3 = Vector3.ZERO
	for frame: int in int(round(seconds * fps)):
		var goal: Vector3 = HairSway.hanging(Vector3(0.0, 0.0, -pace), Vector3.ZERO, 1.0, Vector2.ZERO)
		var next: Array[Vector3] = HairSway.swing_to(direction, moving, goal, HairSway.SWING[0], 1.0 / fps)
		direction = next[0]
		moving = next[1]
	return direction


func test_it_hangs_at_rest_and_streams_back_with_speed() -> void:
	assert_almost_eq(_swung(0.0, 2.0, 60.0).angle_to(Vector3.DOWN), 0.0, 0.01)
	var last: float = 0.0
	for pace: float in [1.5, 3.0, 5.0, 7.0]:
		var hung: Vector3 = _swung(pace, 3.0, 60.0)
		assert_gt(hung.z, 0.0, "back from the way they go")
		assert_gt(hung.angle_to(Vector3.DOWN), last, "more at %.1f m/s" % pace)
		last = hung.angle_to(Vector3.DOWN)
	assert_lt(last, HairSway.WIND_LIFT, "gently: it never stands off like a board")


func test_the_same_swing_at_30_and_144_frames() -> void:
	for seconds: float in [0.1, 0.3, 0.6, 1.5]:
		assert_lt(_swung(6.5, seconds, 30.0).distance_to(_swung(6.5, seconds, 150.0)), 0.001, "after %.1f s" % seconds)


func test_it_stays_on_the_back_and_never_points_up() -> void:
	for way: Vector3 in [Vector3.UP, Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3(0.5, 0.3, 0.8)] as Array[Vector3]:
		var kept: Vector3 = HairSway.on_the_back(way.normalized(), UPRIGHT)
		assert_almost_eq(kept.length(), 1.0, 0.001)
		assert_lt(kept.y, 0.0, "%s: down" % way)
		assert_lt(kept.z, 0.0, "%s: behind the back (the model faces +Z)" % way)
		assert_lt(absf(kept.x), HairSway.MAX_ASIDE + 0.01, "%s: not over a shoulder" % way)


## A rider's back leans so far that hair would lie on it at any speed: the wind raises the ends a little.
func test_the_wind_raises_it_off_a_riders_back() -> void:
	var leaning: Basis = Basis(Vector3.RIGHT, deg_to_rad(50.0))
	var still: Vector3 = HairSway.on_the_back(Vector3.DOWN, leaning)
	var blown: Vector3 = HairSway.on_the_back(Vector3.DOWN, leaning, deg_to_rad(12.0))
	assert_almost_eq(rad_to_deg(still.angle_to(blown)), 12.0, 0.5)
	assert_gt(blown.y, still.y, "up, off the back")
	assert_lt(blown.y, 0.0, "and never above the level")


func test_only_the_long_haired_one_has_it() -> void:
	for character: int in 4:
		var player: Player = PLAYER.instantiate() as Player
		player.name = "2"
		player.character = character
		add_child_autofree(player)
		assert_eq(player.find_children("HairSway", "HairSway", true, false).size(), 1 if character == 3 else 0, "character %d" % character)
		player.free()


func test_the_strands_are_turned_never_stretched() -> void:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "2"
	player.character = 3
	add_child_autofree(player)
	player.set_physics_process(false)
	(player.get_node(^"Sync") as PlayerSync).set_physics_process(false)
	var hair: HairSway = player.find_children("HairSway", "HairSway", true, false)[0] as HairSway
	var skeleton: Skeleton3D = hair.get_skeleton()
	var root: int = skeleton.find_bone(HairSway.BONES[0])
	var middle: int = skeleton.find_bone(HairSway.BONES[1])
	var long: float = skeleton.get_bone_global_rest(root).origin.distance_to(skeleton.get_bone_global_rest(middle).origin)
	var worst: Array[float] = [0.0]
	var measure: Callable = func() -> void:
		var now: float = skeleton.get_bone_global_pose(root).origin.distance_to(skeleton.get_bone_global_pose(middle).origin)
		worst[0] = maxf(worst[0], absf(now - long))
	skeleton.skeleton_updated.connect(measure)
	for frame: int in 90:
		await get_tree().physics_frame
		player.global_position.z -= 0.1 if frame < 45 else 0.0
		player.rotation.y = sin(frame * 0.2)
	skeleton.skeleton_updated.disconnect(measure)
	assert_lt(worst[0], 0.005)
