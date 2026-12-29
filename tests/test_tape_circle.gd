extends GutTest
## Arman's camera watched together (`TapeCircle`), the rules of the host: who may leaf, the last file locked until
## everybody living is there, the start by itself, somebody dying, leaving or never coming.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _level: Node3D
var _camera: WorldItem
var _circle: TapeCircle
var _log: TapeLog
var _asked: int = 0


func before_each() -> void:
	_asked = 0
	add_child_autofree(ChapterDirector.new())
	_log = add_child_autofree(TapeLog.new()) as TapeLog
	ItemTools.register_defaults()
	_level = add_child_autofree(Node3D.new()) as Node3D
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	_level.add_child(ground)
	_camera = ITEM.instantiate() as WorldItem
	_camera.name = "Camcorder"
	_camera.data = ItemCatalog.data(ItemCatalog.CAMERA)
	_level.add_child(_camera)
	_circle = TapeCircle.create(_level)
	_circle.tape_wanted.connect(func() -> void: _asked += 1)
	await wait_physics_frames(2)


func _join(peer: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.position = at
	_level.add_child(player)
	return player


## So many players near each other, the first with the camera.
func _begin(count: int) -> Array[Player]:
	var team: Array[Player] = []
	for number: int in count:
		team.append(_join(number + 1, Vector3(number * 0.9, 0.1, 0.0)))
	await wait_physics_frames(3)
	team[0].inventory.pick_up(_camera)
	await wait_process_frames(2)
	_circle.begin(_camera, team[0], team)
	return team


func _look(player: Player) -> bool:
	_circle._asked_at.clear()
	return _circle.host_look(player)


func _press(peer: int, key: CameraBrowser.Press) -> bool:
	_circle._keyed_at = -TapeCircle.KEY_EVERY
	return _circle.host_press(peer, key)


## On his last recording: the first file of the first folder.
func _to_the_last() -> void:
	_press(1, CameraBrowser.Press.OK)
	assert_true(_circle.browser.is_on_the_last())


func _tick(team: Array[Player], seconds: float) -> void:
	for step: int in int(seconds / 0.1):
		_circle.tick(0.1, team, true)


func test_alone_it_is_open_at_once_but_never_starts_by_itself() -> void:
	var team: Array[Player] = await _begin(1)
	assert_true(_circle.holds(team[0]))
	assert_true(_circle.is_complete())
	_tick(team, TapeCircle.STARTS_AFTER * 3.0)
	assert_eq(_asked, 0, "the one who has it presses")
	_to_the_last()
	_press(1, CameraBrowser.Press.OK)
	_tick(team, 0.1)
	assert_eq(_asked, 1)


func test_the_last_file_waits_for_everybody() -> void:
	var team: Array[Player] = await _begin(4)
	_tick(team, 0.1)
	assert_eq([_circle.here, _circle.needed], [1, 4])
	assert_true(_look(team[1]))
	assert_eq([_circle.here, _circle.needed], [2, 4])
	_to_the_last()
	_press(1, CameraBrowser.Press.OK)
	_tick(team, TapeCircle.STARTS_AFTER + 1.0)
	assert_eq(_asked, 0, "two of four")
	assert_false(_circle.browser.is_viewing)
	assert_true(_look(team[2]))
	assert_true(_look(team[3]))
	_tick(team, 0.1)
	assert_eq(_asked, 0, "what was pressed too early is not kept")
	_press(1, CameraBrowser.Press.OK)
	_tick(team, 0.1)
	assert_eq(_asked, 1)


func test_all_there_and_nobody_presses_it_starts_by_itself() -> void:
	var team: Array[Player] = await _begin(2)
	_look(team[1])
	_tick(team, TapeCircle.STARTS_AFTER - 1.0)
	assert_eq(_asked, 0)
	_press(1, CameraBrowser.Press.DOWN)
	_tick(team, TapeCircle.STARTS_AFTER - 1.0)
	assert_eq(_asked, 0, "a key puts it off")
	_tick(team, 1.3)
	assert_eq(_asked, 1)


func test_nobody_is_cut_short() -> void:
	var team: Array[Player] = await _begin(1)
	_to_the_last()
	_press(1, CameraBrowser.Press.OK)
	_circle.tick(0.1, team, false)
	assert_eq(_asked, 0, "somebody is speaking")
	_circle.tick(0.1, team, true)
	assert_eq(_asked, 1)


func test_only_the_one_with_the_camera_leafs() -> void:
	var team: Array[Player] = await _begin(2)
	_look(team[1])
	assert_false(_press(2, CameraBrowser.Press.DOWN), "looks on")
	assert_false(_press(77, CameraBrowser.Press.DOWN), "nobody of ours")
	assert_false(_press(1, 99 as CameraBrowser.Press), "no such key")
	assert_false(_press(1, -1 as CameraBrowser.Press))
	assert_eq(_circle.browser.folder_index, 0)
	assert_true(_press(1, CameraBrowser.Press.DOWN))
	assert_false(_circle.host_press(1, CameraBrowser.Press.DOWN), "too quick after the last one")
	assert_eq(_circle.browser.folder_index, 1)


func test_one_looks_only_from_near_and_once() -> void:
	var team: Array[Player] = await _begin(3)
	team[1].global_position = Vector3(TapeCircle.REACH + 1.0, 0.1, 0.0)
	assert_false(_look(team[1]), "too far")
	assert_true(_look(team[2]))
	assert_false(_look(team[2]), "is in it")
	assert_false(_look(team[0]), "has the camera")
	team[1].global_position = Vector3(1.0, 0.1, 0.0)
	assert_true(_look(team[1]))
	assert_false(_circle.host_leave(2), "too quick after coming")
	_circle._asked_at.clear()
	assert_true(_circle.host_leave(2))
	_circle._asked_at.clear()
	assert_false(_circle.host_leave(1), "the one with the camera stays")


func test_nobody_leaves_or_leafs_while_it_plays() -> void:
	var team: Array[Player] = await _begin(3)
	_look(team[1])
	_circle.play()
	_circle._asked_at.clear()
	assert_false(_circle.host_leave(2))
	assert_false(_press(1, CameraBrowser.Press.DOWN))
	assert_false(_look(team[2]))
	assert_true(team[0].keys_go_elsewhere())
	_circle.finish()
	assert_false(_circle.is_on())
	assert_false(team[0].keys_go_elsewhere(), "everybody goes on")


func test_the_dead_and_the_gone_are_not_counted() -> void:
	var team: Array[Player] = await _begin(3)
	_look(team[1])
	_tick(team, 0.1)
	assert_false(_circle.is_complete())
	var left: Array[Player] = [team[0], team[1]]
	_tick(left, 0.1)
	assert_eq([_circle.here, _circle.needed], [2, 2])
	assert_true(_circle.is_complete())
	var alone: Array[Player] = [team[0]]
	_tick(alone, 0.1)
	assert_eq([_circle.here, _circle.needed], [1, 1], "a place is free again")
	_tick(team, 0.1)
	assert_eq([_circle.here, _circle.needed], [1, 3], "somebody new is waited for")


func test_the_camera_goes_on_when_its_holder_dies() -> void:
	var team: Array[Player] = await _begin(3)
	_look(team[1])
	_look(team[2])
	_press(1, CameraBrowser.Press.DOWN)
	team[0].is_dead = true
	team[0].camera_strap.pass_on()
	var living: Array[Player] = [team[1], team[2]]
	_tick(living, 0.1)
	assert_eq(_circle.holder, 2, "the nearest has it")
	assert_false(_circle.seats.has(2))
	assert_true(_circle.has_in(3), "the other looks on")
	assert_true(_press(2, CameraBrowser.Press.DOWN))
	assert_eq(_circle.browser.folder_index, 2, "the files are where they were")
	assert_false(_press(1, CameraBrowser.Press.DOWN))
	assert_false(team[0].keys_go_elsewhere())


## It lies on the ground: anybody takes it, and after a while somebody has it anyway.
func test_a_camera_on_the_ground_is_not_the_end() -> void:
	var team: Array[Player] = await _begin(2)
	_look(team[1])
	_camera.release(Vector3(0.0, 0.3, 1.0), Vector3.ZERO)
	_tick(team, 0.1)
	assert_false(_circle.is_on())
	assert_false(team[0].keys_go_elsewhere())
	_tick(team, TapeCircle.LIES_FOR + 0.2)
	assert_true(_circle.is_on())
	assert_eq(_circle.holder, _camera.holder_id)


func test_somebody_who_never_comes_is_brought() -> void:
	var team: Array[Player] = await _begin(2)
	team[1].set_physics_process(false)
	team[1].global_position = Vector3(40.0, 0.1, 0.0)
	_tick(team, TeamPatience.SECONDS - 1.0)
	assert_false(_circle.has_in(2))
	_tick(team, 2.0)
	assert_true(_circle.has_in(2), "away from the keyboard: seated")
	assert_true(_circle.is_complete())
	_tick(team, TapeCircle.STARTS_AFTER + 0.2)
	assert_eq(_asked, 1, "the team goes on")


func test_the_places_stand_round_the_screen_and_face_it() -> void:
	var team: Array[Player] = await _begin(1)
	var screen: Vector3 = team[0].global_position - team[0].global_basis.z * TapeCircle.SCREEN_AHEAD
	for seat: int in TapeCircle.SEAT_ANGLES.size():
		var place: Transform3D = TapeCircle.seat_of(team[0], seat)
		assert_almost_eq(place.origin.distance_to(screen), TapeCircle.SEAT_AWAY, 0.01)
		assert_gt((-place.basis.z).dot((screen - place.origin).normalized()), 0.99)
		assert_gt(place.origin.distance_to(team[0].global_position), 0.6, "not in each other")


# ---- the files -------------------------------------------------------------------------------------------------

func test_the_browser_stays_among_the_files() -> void:
	var browser: CameraBrowser = TapeCircle._new_browser(4)
	browser.restore(PackedInt32Array([99, 1, 99, 1]))
	assert_lt(browser.folder_index, browser.rows())
	browser.restore(PackedInt32Array([-5, 1, -7, 0]))
	assert_eq([browser.folder_index, browser.index], [0, 0])
	browser.restore(PackedInt32Array([1, 0]))
	assert_eq(browser.folder_index, 0, "a broken state changes nothing")
	browser.restore(PackedInt32Array([0, 1, 0, 1]))
	assert_true(browser.is_on_the_last())
	assert_false(browser.is_viewing, "the last one is opened by nobody this way")


func test_leafing_never_opens_the_last_one() -> void:
	var browser: CameraBrowser = TapeCircle._new_browser(4)
	browser.go_in()
	browser.step(1)
	assert_eq(browser.go_in(), CameraBrowser.Did.WENT_IN)
	assert_true(browser.is_viewing)
	browser.step(-1)
	assert_true(browser.is_on_the_last())
	assert_false(browser.is_viewing)
	assert_eq(browser.go_in(), CameraBrowser.Did.LAST_TAPE)
	assert_false(browser.is_viewing)


func test_the_wait_has_words() -> void:
	var menu: CameraMenu = add_child_autofree(CameraMenu.new()) as CameraMenu
	menu.here = 2
	menu.needed = 4
	assert_string_contains(menu.wait_words(), "2/4")
	assert_ne(tr("CAM_PROMPT_LOOK"), "CAM_PROMPT_LOOK")


## At every usual height of a window the whole flip screen and the cross of keys left of it are in the picture, and a pixel
## of the one is a whole number of pixels of the other.
func test_the_screen_and_its_keys_fit_the_picture() -> void:
	var look: CamcorderLook = add_child_autofree(TapeCircle.MODEL.instantiate()) as CamcorderLook
	look.set_open(1.0)
	for height: float in [540.0, 720.0, 768.0, 900.0, 1080.0, 1200.0, 1440.0, 2160.0]:
		var size: Vector2 = Vector2(height * (1.6 if height > 540.0 else 16.0 / 9.0), height)
		var angle: float = CamcorderPose.leaf_angle(height)
		var glass: PackedVector2Array = CamcorderPose.leaf_glass(size, angle)
		for corner: Vector2 in glass:
			assert_true(Rect2(Vector2.ZERO, size).has_point(corner), "%d %s" % [height, corner])
		var tall: float = (glass[3].y - glass[0].y) / CameraMenu.SCREEN.y
		assert_almost_eq(tall, roundf(tall), 0.02, str(height))
		assert_gt((glass[3].y - glass[0].y) / height, 0.4, "near")
		for key: StringName in CamcorderLook.KEYS:
			var node: Node3D = look.find_child("cam_key_" + key, true, false) as Node3D
			var at: Vector3 = CamcorderPose.leaf_place() * (look.global_transform.affine_inverse() * node.global_position)
			var seen: Vector2 = size * 0.5 + Vector2(at.x, -at.y) / (-at.z * tan(deg_to_rad(angle) * 0.5)) * height * 0.5
			assert_true(Rect2(Vector2.ZERO, size).has_point(seen), "%s at %d: %s" % [key, height, seen])
			assert_lt(seen.x, glass[0].x, "beside the screen")
