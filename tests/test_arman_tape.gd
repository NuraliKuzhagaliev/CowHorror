extends GutTest
## Arman's camcorder and his last tape (the owner's request of 2026-12-22): he holds a real camcorder, its tape is what
## it filmed (the ride, the tree, the fog from the grass), the camera falls by his torn right arm and looks at
## where he stood, and after the tape it is an item to take along.

const STEP: float = 0.05

var _level: Node3D
var _story: SteppeStory


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	await wait_physics_frames(4)


func _png(colour: Color) -> PackedByteArray:
	var image: Image = Image.create(ArmanFootage.SIZE.x, ArmanFootage.SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(colour)
	return TapeStills.encode(image, ArmanFootage.SIZE)


# ---- the scene ------------------------------------------------------------------------------------------------------

func test_the_counts_from_the_network_are_clamped() -> void:
	assert_eq(RoadScenes.clean_counts("junk"), [0, 0, 0] as Array[int])
	assert_eq(RoadScenes.clean_counts([3, -2, 999, 7]), [3, 0, ArmanFootage.KEEP[2]] as Array[int])
	assert_eq(RoadScenes.clean_counts([2.0, "x"]), [2, 0, 0] as Array[int])


func test_each_part_lasts_as_long_as_it_was_filmed() -> void:
	var counts: Array[int] = [10, 16, 40]
	var plan: Dictionary = RoadScenes.layout(counts)
	var start: Array[float] = plan["start"]
	var length: Array[float] = plan["length"]
	assert_almost_eq(length[0], 5.0, 0.001)
	assert_almost_eq(length[1], 8.0, 0.001)
	assert_almost_eq(length[2], 10.0, 0.001)
	assert_almost_eq(start[1], start[0] + length[0] + RoadScenes.GAP_SECONDS, 0.001, "static between the ride and the tree")
	assert_almost_eq(start[2], start[1] + length[1], 0.001, "the fall follows the tree at once")
	assert_eq(int(RoadScenes.frame_at(0.1, counts)["part"]), -1, "static first")
	var ride: Dictionary = RoadScenes.frame_at(start[0] + 1.6, counts)
	assert_eq([int(ride["part"]), int(ride["frame"])], [0, 3])
	assert_eq(int(RoadScenes.frame_at(start[0] + length[0] + 0.1, counts)["part"]), -1, "the gap")
	var taken: Dictionary = RoadScenes.frame_at(start[2] + 9.99, counts)
	assert_eq([int(taken["part"]), int(taken["frame"])], [2, 39])
	assert_eq(int(RoadScenes.frame_at(start[2] + 10.5, counts)["part"]), 3, "the tape has run out")
	var script: CutsceneScript = RoadScenes.tape({"counts": counts})
	assert_gt(script.duration(), float(plan["total"]))
	assert_eq(script.signature(), RoadScenes.tape({"counts": counts}).signature(), "the same on every peer")


func test_with_nothing_filmed_it_still_plays_the_tree_and_the_fall() -> void:
	var plan: Dictionary = RoadScenes.layout([0, 0, 0] as Array[int])
	var length: Array[float] = plan["length"]
	assert_eq(length[0], 0.0, "no ride part")
	assert_gt(length[1], 3.0)
	assert_gt(length[2], 5.0)


# ---- the footage ----------------------------------------------------------------------------------------------------

func test_somebody_in_front_of_the_lens_is_in_frame() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.global_position = Vector3(0.0, 0.0, -8.0)
	var team: Array[Player] = [player]
	var lens: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0))
	assert_eq(ArmanFootage.count_in_frame(lens, team), 1, "ahead")
	assert_eq(ArmanFootage.count_in_frame(lens.rotated(Vector3.UP, PI), team), 0, "behind the camera")
	assert_eq(ArmanFootage.count_in_frame(lens.rotated(Vector3.UP, 1.2), team), 0, "out to the side")
	player.global_position = Vector3(0.0, 0.0, -ArmanFootage.REACH - 5.0)
	assert_eq(ArmanFootage.count_in_frame(lens, team), 0, "too far to be seen")


func test_a_part_keeps_its_newest_frames_and_is_closed_for_good() -> void:
	var footage: ArmanFootage = _story.footage
	var red: PackedByteArray = _png(Color.RED)
	assert_false(red.is_empty())
	for index: int in ArmanFootage.KEEP[0] + 3:
		footage.put(ArmanFootage.Part.RIDE, red)
	assert_eq(footage.counts()[0], ArmanFootage.KEEP[0])
	assert_not_null(footage.texture(0, 0))
	assert_null(footage.texture(0, ArmanFootage.KEEP[0]))
	footage.close(ArmanFootage.Part.RIDE)
	footage.put(ArmanFootage.Part.RIDE, red)
	assert_eq(footage.counts()[0], ArmanFootage.KEEP[0], "nothing more after it is closed")
	assert_true(footage.is_closed(ArmanFootage.Part.RIDE))


func test_frames_from_anybody_but_the_host_are_ignored() -> void:
	var footage: ArmanFootage = _story.footage
	footage._apply_frame(1, 0, _png(Color.BLUE))
	footage._apply_frame(7, 0, PackedByteArray([1, 2, 3]))
	assert_eq(footage.counts(), [0, 0, 0] as Array[int])


func test_the_tape_shows_his_frames_full_screen() -> void:
	var footage: ArmanFootage = _story.footage
	footage.put(ArmanFootage.Part.TREE, _png(Color.GREEN))
	var view: ArmanTapeView = ArmanTapeView.new()
	add_child_autofree(view)
	view.begin(footage, footage.counts())
	view._process(RoadScenes.INTRO_SECONDS + 0.3)
	assert_eq(int(RoadScenes.frame_at(view.clock, view.counts)["part"]), ArmanFootage.Part.TREE)
	assert_not_null(footage.texture(ArmanFootage.Part.TREE, 0))


# ---- the camcorder --------------------------------------------------------------------------------------------------

func test_he_films_the_nearest_of_the_others() -> void:
	var near: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	near.name = "1"
	add_child_autofree(near)
	near.global_position = Vector3(4.0, 0.0, 0.0)
	var team: Array[Player] = [near]
	var eye: Vector3 = Vector3(0.0, 1.6, 0.0)
	assert_almost_eq(RoadFriend.film_target(eye, team), Vector3(4.0, 1.2, 0.0), Vector3.ONE * 0.01)
	near.global_position = Vector3(RoadFriend.FILM_REACH + 3.0, 0.0, 0.0)
	assert_false(RoadFriend.film_target(eye, team).is_finite(), "nobody near: he pans round himself")


func test_the_camcorder_falls_and_films_on() -> void:
	var loss: TreeLoss = _story.loss
	var camcorder: ArmanCamcorder = loss.camcorder
	assert_eq(_story.footage.camcorder, camcorder, "the tape is filmed through his camcorder")
	_story.friend.place(loss.spot, 0.0)
	loss.scream()
	loss.set_process(false)
	while loss.is_running and loss.clock < TreeLoss.FALL_AT + 1.0:
		loss.advance(STEP)
	var rest: Transform3D = loss.camera_rest()
	assert_lt(camcorder.global_position.distance_to(rest.origin), 0.01, "it lies where it fell, at once")
	var lens: Transform3D = camcorder.lens()
	var stand_in: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(stand_in)
	stand_in.global_position = loss.spot + Vector3.DOWN * 0.6
	var team: Array[Player] = [stand_in]
	assert_eq(ArmanFootage.count_in_frame(lens, team), 1, "the place where he stood is in its picture")
	assert_gt(absf(lens.basis.x.y), 0.3, "tipped over: the picture is tilted")
	assert_lt(rest.origin.distance_to(_story.clues.camera_at), 0.01, "the tape is watched where it lies")


func test_after_the_tape_the_camcorder_can_be_taken_along() -> void:
	var clues: RoadClues = _story.clues
	assert_not_null(clues.item)
	assert_true(clues.item.dormant, "not an item before the tape")
	assert_eq(clues.item.data.tool, ItemData.Tool.CAMCORDER)
	assert_true(clues.item.data.is_key, "a key item: it goes to the backpack (ui-coop)")
	clues.show_clues()
	_story.phase = SteppeStory.Phase.SEARCH
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.global_position = clues.camera_at + Vector3(0.0, 0.3, 1.0)
	_story._on_camera_taken(player)
	_story.talk.stop()
	_story.tick(0.05)
	assert_eq(_story.phase, SteppeStory.Phase.PHONE, "no scene in a test: the tape is over at once")
	assert_false(clues.item.dormant, "an item now")
	assert_false(_story.loss.camcorder.visible, "the one in the grass is that item now")
	assert_lt(clues.item.global_position.distance_to(clues.camera_at), 0.5)


## In a run of two copies of the game (2026-12-25) the place asked from the ground was wrong for the second player: the
## camcorder lay before them and could not be used, and nobody got any further.
func test_the_camcorder_is_used_where_it_is_seen_to_lie() -> void:
	var clues: RoadClues = _story.clues
	_story.loss.skip_to_end()
	var zone: Node3D = clues.get_node(^"CameraZone") as Node3D
	zone.global_position += Vector3.DOWN * 3.0
	clues.item.global_position += Vector3.DOWN * 3.0
	clues.show_clues()
	await wait_physics_frames(3)
	var seen: Vector3 = _story.loss.camcorder.global_position
	assert_lt(zone.global_position.distance_to(seen), 0.05)
	assert_lt(clues.camera_at.distance_to(seen), 0.05)
	clues.free_camera()
	assert_lt(clues.item.global_position.distance_to(seen), 0.3, "and the item takes its place there")
