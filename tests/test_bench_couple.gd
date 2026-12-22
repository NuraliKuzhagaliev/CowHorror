extends GutTest
## Batarkhan and Karina on the bench by the first ride: where they sit, how, and what is said when the team rides by.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TICK: float = 0.1

var _level: Node3D
var _couple: BenchCouple
var _story: RiversideStory
var _player: Player
var _joints: Dictionary[String, Transform3D] = {}


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_couple = _level.couple
	_story = _level.story
	_story.set_physics_process(false)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(4)


func after_all() -> void:
	_player.free()
	_level.free()


func before_each() -> void:
	_couple.said = 0
	_story.narrator.heard.clear()
	_story.phase = RiversideStory.Phase.RIDE


func _team() -> Array[Player]:
	return [_player]


func _pass_time(seconds: float) -> void:
	for step: int in int(seconds / TICK):
		_couple.overhear(_team(), _story.narrator, TICK)


func test_the_bench_stands_on_the_grass_right_of_the_way_and_halfway() -> void:
	var at: Vector3 = _couple.global_position
	var way: PackedVector3Array = RiversideKit.ROUTE
	var along: float = PathWalker.project(way, at)
	var there: Vector3 = PathWalker.point_at(way, along)
	assert_gt(at.x, there.x + 1.6, "right of the way for who rides toward -Z")
	assert_lt(at.x, there.x + 9.0, "near enough to be seen")
	assert_gt(_couple.global_basis.z.dot((there - at).normalized()), 0.9, "it faces the path")
	assert_eq(_level.get_node(^"Riverside").find_children(BenchCouple.BENCH_MODEL, "", true, false).size(), 0, "no second bench in the same place")
	var until_cut: float = PathWalker.project(way, Vector3(-9.0, 0.0, _level.CUT_Z))
	assert_between(along / until_cut, 0.4, 0.6, "halfway to the time skip")
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	# The map's own box for the bench (one body for all its props) is still where the bench was.
	var skip: Array[RID] = [_couple.get_rid()]
	for node: Node in _level.get_node(^"Riverside").find_children("env_seg01*props*", "CollisionObject3D", true, false):
		skip.append((node as CollisionObject3D).get_rid())
	for corner: Vector3 in [Vector3(-0.85, 0.0, -0.25), Vector3(0.85, 0.0, -0.25), Vector3(-0.85, 0.0, 0.3), Vector3(0.85, 0.0, 0.3)]:
		var over: Vector3 = _couple.to_global(corner) + Vector3.UP * 3.0
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 6.0, 1, skip))
		assert_almost_eq((hit["position"] as Vector3).y, at.y, 0.06, "the feet of the bench are on the ground, not %s" % (hit["collider"] as Node).name)


func test_they_hold_hands_and_look_at_each_other() -> void:
	assert_eq(_couple.poses.size(), 2)
	for speaker: String in _couple.poses:
		var skeleton: Skeleton3D = _couple.poses[speaker].get_skeleton()
		var heads: Array[Node] = skeleton.find_children("*", "MeshInstance3D", true, false).filter(
			func(mesh: Node) -> bool: return HumanRig.is_head_mesh(mesh.name))
		assert_eq(heads.size(), 1, "one head each")
		skeleton.skeleton_updated.connect(_read_joints.bind(speaker, skeleton), CONNECT_ONE_SHOT)
	await wait_process_frames(3)
	var his: Transform3D = _joints[BenchCouple.BATARKHAN + "head"]
	var hers: Transform3D = _joints[BenchCouple.KARINA + "head"]
	for pair: Array in [[his, hers], [hers, his]]:
		var to: Vector3 = ((pair[1] as Transform3D).origin - (pair[0] as Transform3D).origin).normalized()
		assert_gt((pair[0] as Transform3D).basis.z.normalized().dot(to), 0.85, "the face is turned to the other one")
	var clasp: Vector3 = _couple.to_global(BenchCouple.CLASP)
	for speaker: String in _couple.poses:
		for hand: String in ["hand.R", "hand.L"]:
			assert_lt(_joints[speaker + hand].origin.distance_to(clasp), 0.16, speaker + " " + hand)


func _read_joints(speaker: String, skeleton: Skeleton3D) -> void:
	for joint: String in ["head", "hand.R", "hand.L"]:
		_joints[speaker + joint] = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(joint))


func test_nothing_is_said_far_away() -> void:
	_player.global_position = _level.spawn_point
	_pass_time(12.0)
	assert_eq(_story.narrator.heard, [] as Array[String])


func _all_lines() -> Array[String]:
	var keys: Array[String] = []
	for line: Array in BenchCouple.TALK:
		keys.append(str(line[1]))
	keys.append(BenchCouple.REMARK)
	return keys


func test_the_whole_talk_comes_once_and_in_order() -> void:
	_player.global_position = _couple.global_position + Vector3(-6.0, 1.0, 60.0)
	_pass_time(0.2)
	assert_eq(_story.narrator.heard, ["BC_AGAIN"] as Array[String])
	_player.global_position += Vector3(0.0, 0.0, -100.0)
	_pass_time(60.0)
	assert_eq(_story.narrator.heard, _all_lines())
	assert_eq(BenchCouple.LINES, _all_lines().size())


## Each line stays as long as the HUD shows it, in both languages.
func test_every_line_can_be_read_to_its_end() -> void:
	for language: String in ["en", "ru"]:
		var words: Translation = load("res://localization/strings.%s.translation" % language) as Translation
		for line: Array in BenchCouple.TALK:
			var text: String = words.get_message(StringName(str(line[1])))
			assert_ne(text, "", "%s in %s" % [line[1], language])
			var shown: float = maxf(2.0, text.length() * 0.06)
			assert_gt(float(line[2]), shown, "%s %s: %s" % [language, line[1], text])


## A rider at full speed who never stops still gets all of it before the time skip.
func test_a_rider_at_full_speed_hears_it_all_before_the_time_skip() -> void:
	var way: PackedVector3Array = RiversideKit.ROUTE
	var speed: float = RiversideStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
	var metres: float = 0.0
	while _couple.is_heard() or _couple.said == 0:
		_player.global_position = PathWalker.point_at(way, metres)
		_couple.overhear(_team(), _story.narrator, TICK)
		metres += speed * TICK
		if metres > PathWalker.length(way):
			break
	assert_eq(_story.narrator.heard, _all_lines())
	assert_gt(PathWalker.point_at(way, metres).z, _level.CUT_Z, "and has read the last one")


## A rider who stops to look: the friend waits too far ahead and would hurry them, over the lines on the screen.
func test_nobody_hurries_the_team_while_the_lines_are_read() -> void:
	_player.global_position = _couple.global_position + Vector3(-6.0, 1.0, 5.0)
	_pass_time(0.2)
	while _couple.is_heard():
		_story._hurry_clock = 0.0
		_story._nag(TICK)
		_couple.overhear(_team(), _story.narrator, TICK)
	assert_eq(_story.narrator.heard, _all_lines())
	_story._hurry_clock = 0.0
	_story._nag(TICK)
	assert_eq(_story.narrator.heard[-1].left(8), "FR_HURRY", "and then he does again")


func test_the_rest_is_not_said_to_nobody() -> void:
	_player.global_position = _couple.global_position + Vector3(-6.0, 1.0, 20.0)
	_pass_time(0.2)
	_player.global_position = _level.spawn_point
	_pass_time(12.0)
	assert_eq(_story.narrator.heard, ["BC_AGAIN"] as Array[String])
	assert_false(_couple.is_heard())


func test_one_of_the_three_wonders_and_kira_only_without_them() -> void:
	_player.global_position = _couple.global_position + Vector3(-6.0, 1.0, 0.0)
	var before: int = _player.character
	for character: int in BenchCouple.WONDERS:
		_player.character = character
		assert_eq(_couple._who_wonders(_team()), [character] as Array[int])
	_player.character = 3
	assert_eq(_couple._who_wonders(_team()), [] as Array[int], "then the nearest one says it")
	_player.character = before


func test_the_story_lets_them_speak_only_on_the_first_ride() -> void:
	_player.global_position = _couple.global_position + Vector3(-6.0, 1.0, 0.0)
	_story.phase = RiversideStory.Phase.SHOPPING
	_story.tick(TICK)
	assert_eq(_couple.said, 0)


func test_they_are_gone_at_night() -> void:
	_level.set_night(true)
	assert_false(_couple.visible)
	_level.set_night(false)
	assert_true(_couple.visible)
