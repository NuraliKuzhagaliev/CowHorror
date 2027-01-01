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


## So many players near each other, the first with the camera. What it shows them by itself first is behind them, unless asked for.
func _begin(count: int, with_the_lights: bool = false) -> Array[Player]:
	var team: Array[Player] = []
	for number: int in count:
		team.append(_join(number + 1, Vector3(number * 0.9, 0.1, 0.0)))
	await wait_physics_frames(3)
	team[0].inventory.pick_up(_camera)
	await wait_process_frames(2)
	_circle.begin(_camera, team[0], team)
	_circle._lights_are_shown = not with_the_lights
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


func test_alone_too_it_shows_what_he_told_nobody_and_then_trembles() -> void:
	var team: Array[Player] = await _begin(1, true)
	_tick(team, TapeCircle.LIGHTS_AFTER + 0.2)
	var browser: CameraBrowser = _circle.browser
	assert_eq(browser.by_itself, CameraBrowser.ByItself.SHOWS_THE_LIGHTS)
	assert_true(browser.is_viewing)
	assert_eq(browser.current().id, CameraFiles.LIGHTS)
	assert_false(_press(1, CameraBrowser.Press.BACK), "no key does anything now")
	assert_true(_circle.is_esc_the_pause(), "so Esc is not a key of the camera but the pause")
	_tick(team, TapeCircle.LIGHTS_FOR - 0.5)
	assert_eq(browser.current().id, CameraFiles.LIGHTS)
	_tick(team, 0.6)
	assert_true(browser.is_on_the_last())
	assert_false(browser.is_viewing)
	assert_eq(browser.by_itself, CameraBrowser.ByItself.TREMBLES)
	assert_false(_circle.is_esc_the_pause(), "in a folder it goes back")
	assert_eq(_asked, 0)
	_press(1, CameraBrowser.Press.OK)
	_tick(team, 0.1)
	assert_eq(_asked, 1, "one key from there")


func test_the_lights_wait_for_all_come_once_and_reach_who_joins_later() -> void:
	var team: Array[Player] = await _begin(2, true)
	_tick(team, TapeCircle.LIGHTS_AFTER * 3.0)
	assert_eq(_circle.browser.by_itself, CameraBrowser.ByItself.NO)
	_look(team[1])
	_tick(team, TapeCircle.LIGHTS_AFTER + 0.2)
	var late: CameraBrowser = TapeCircle._new_browser(2)
	late.restore(_circle.browser.state())
	assert_eq(late.current().id, CameraFiles.LIGHTS)
	assert_eq(late.by_itself, CameraBrowser.ByItself.SHOWS_THE_LIGHTS)
	_tick(team, TapeCircle.LIGHTS_FOR + 0.2)
	_press(1, CameraBrowser.Press.DOWN)
	assert_eq(_circle.browser.by_itself, CameraBrowser.ByItself.NO, "a key, and it is still")
	_circle._asked_at.clear()
	_circle.host_leave(2)
	_look(team[1])
	_tick(team, TapeCircle.LIGHTS_AFTER + 0.5)
	assert_eq(_circle.browser.by_itself, CameraBrowser.ByItself.NO, "once")


func test_it_was_a_tuesday() -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_eq(CameraFiles.with_weekday("15.08.2006"), "TUE 15.08.2006")
	assert_eq(CameraFiles.with_weekday("18.08.2006"), "FRI 18.08.2006")
	TranslationServer.set_locale("ru")
	assert_eq(CameraFiles.with_weekday("15.08.2006"), "ВТ 15.08.2006")
	TranslationServer.set_locale(before)
	for lost: String in ["--.--.----", "", "15.08"]:
		assert_eq(CameraFiles.with_weekday(lost), lost, "a date the camera has lost")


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


## Whoever has the camera and never stops leafing, and a friend who steps away and comes back, keep the others no longer
## than this.
func test_no_key_and_no_step_aside_keeps_the_team_there_for_ever() -> void:
	var team: Array[Player] = await _begin(2)
	_tick(team, 30.0)
	assert_eq(_asked, 0, "the clock begins when everybody is there")
	_look(team[1])
	for second: int in int(TapeCircle.STARTS_AT_LAST) - 2:
		_press(1, CameraBrowser.Press.DOWN)
		if second == 40:
			_circle._asked_at.clear()
			assert_true(_circle.host_leave(2))
		elif second == 41:
			_look(team[1])
		_tick(team, 1.0)
	assert_eq(_asked, 0)
	for second: int in 3:
		_press(1, CameraBrowser.Press.DOWN)
		_tick(team, 1.0)
	assert_gt(_asked, 0, "it starts whatever is pressed")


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


func test_the_places_stand_close_round_the_screen_and_face_it() -> void:
	var team: Array[Player] = await _begin(1)
	var screen: Vector3 = TapeCircle.screen_of(team[0])
	for seat: int in TapeCircle.SEATS.size():
		var place: Transform3D = TapeCircle.seat_of(team[0], seat)
		assert_between(place.origin.distance_to(screen), 0.5, 0.8, "near the screen")
		assert_gt((-place.basis.z).dot((screen - place.origin).normalized()), 0.99)


## The trunk of a body seen from above: from shoulder to shoulder, so thick (metres).
const TRUNK: float = 0.22


## Whoever of the four stands at whichever place, no trunk is in another, for two, three and four people.
func test_no_two_bodies_are_in_each_other() -> void:
	var team: Array[Player] = []
	for number: int in 4:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(number + 1)
		player.character = number
		player.position = Vector3(number * 2.0, 0.1, 0.0)
		_level.add_child(player)
		team.append(player)
	await wait_physics_frames(3)
	for holds: int in 4:
		var places: Array[Transform3D] = [team[holds].global_transform]
		for seat: int in TapeCircle.SEATS.size():
			places.append(TapeCircle.seat_of(team[holds], seat))
		for one: int in places.size():
			for other: int in range(one + 1, places.size()):
				for who: int in 4:
					for whom: int in 4:
						if who == whom or (one == 0 and who != holds) or whom == holds:
							continue
						var a: PackedVector3Array = _shoulders(team[who], places[one])
						var b: PackedVector3Array = _shoulders(team[whom], places[other])
						var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(a[0], a[1], b[0], b[1])
						assert_gt(near[0].distance_to(near[1]), TRUNK, "%d at %d, %d at %d" % [who, one, whom, other])


func _shoulders(player: Player, place: Transform3D) -> PackedVector3Array:
	var rig: RigMeasure = player.animator.pose_modifier().rig
	var ends: PackedVector3Array = []
	for side: int in 2:
		var at: Vector3 = place * rig.shoulder_rest[side]
		ends.append(Vector3(at.x, 0.0, at.z))
	return ends


func _name_of(player: Player) -> bool:
	return (player.get_node(^"%NameTag") as Label3D).visible


func test_the_names_are_out_while_they_stand_there() -> void:
	var team: Array[Player] = await _begin(3)
	await wait_process_frames(2)
	assert_eq([_name_of(team[1]), _name_of(team[2])], [false, false], "from the first grab")
	var late: Player = _join(4, Vector3(4.0, 0.1, 0.0))
	await wait_process_frames(2)
	assert_false(_name_of(late), "somebody who comes later")
	_circle.play()
	await wait_process_frames(2)
	assert_false(_name_of(team[1]), "the tape runs")
	_circle.finish()
	await wait_process_frames(2)
	assert_eq([_name_of(team[1]), _name_of(team[2]), _name_of(late)], [true, true, true])
	assert_false(_name_of(team[0]), "never one's own")


func test_the_names_come_back_when_the_holder_dies_or_the_level_goes() -> void:
	var team: Array[Player] = await _begin(3)
	await wait_process_frames(2)
	team[1].is_dead = true
	_camera.release(Vector3(0.0, 0.3, 1.0), Vector3.ZERO)
	_tick(team, 0.1)
	await wait_process_frames(2)
	assert_false(_circle.is_on())
	assert_eq([_name_of(team[1]), _name_of(team[2])], [true, true], "the dead one's too")
	team[0].inventory.pick_up(_camera)
	_tick(team, 0.1)
	await wait_process_frames(2)
	assert_false(_name_of(team[2]))
	_circle.free()
	assert_true(_name_of(team[2]), "a checkpoint is loaded")


## Its owner's word that it stands where it is, which moves the body of a player who is not at this machine.
func _stands(player: Player) -> bool:
	var sync: PlayerSync = player.get_node(^"Sync") as PlayerSync
	sync._interpolator.push(sync._now(), player.global_position, player.rotation.y)
	sync.net_solid = not _circle.has_in(player.get_multiplayer_authority())
	return true


## As the others see it: before the breast under the chin, both hands on it, and it lights them; its holder has it at the eyes.
func test_a_friend_holds_it_low_in_both_hands() -> void:
	var team: Array[Player] = await _begin(2)
	_camera.take(team[1])
	_tick(team, 0.1)
	_look(team[0])
	await wait_until(func() -> bool: return _stands(team[1]) and team[1].camera_strap.shown_shared() >= 1.0 and team[1].camera_strap.lift >= 1.0, 4.0)
	await wait_until(func() -> bool: return not _stands(team[1]), 0.6)
	assert_eq(_circle.holder, 2)
	assert_almost_eq(team[0].camera_strap.shown_shared(), 0.0, 0.001)
	var seat: Vector3 = TapeCircle.seat_of(team[1], _circle.seats.find(1)).origin
	assert_lt(Vector2(team[0].global_position.x - seat.x, team[0].global_position.z - seat.z).length(), 0.03, "this machine's player stays at their place, so near")
	assert_false(team[0].wants_solid(), "nobody pushes them apart")
	var look: CamcorderLook = CamcorderLook.inside(_camera)
	var pose: InteractionPose = team[1].animator.pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var head: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(pose.rig.head).origin
	var screen: Vector3 = look.global_transform * CamcorderLook.SCREEN_AT
	assert_between(head.y - screen.y, 0.05, 0.3, "below the chin")
	assert_between(Vector2(head.x - screen.x, head.z - screen.z).length(), 0.2, 0.42, "before the breast")
	assert_gt((look.global_basis.z).dot((head - screen).normalized()), 0.8, "turned up to the face")
	var hands: HeldHands = pose.hands
	for side: int in 2:
		assert_gt(hands.weight[side], 0.9, "both hands")
		assert_lt(hands.target[side].distance_to(_camera.global_position), 0.12)
	var light: SpotLight3D = look.find_child("FaceLight", true, false) as SpotLight3D
	assert_true(light.visible and not light.shadow_enabled)
	_circle.finish()
	await wait_until(func() -> bool: return _stands(team[1]) and not team[1].camera_strap.is_out(), 4.0)
	assert_false(light.visible, "it goes out")
	assert_eq(team[1].camera_strap.shared, 0.0)


func test_the_light_is_steady_for_whoever_wants_no_movement() -> void:
	var before: Array = [Settings.camera_shake, Settings.head_bob]
	Settings.camera_shake = 1.0
	assert_ne(TapeCircle.flicker(0.3), TapeCircle.flicker(1.9))
	for step: int in 60:
		assert_between(TapeCircle.flicker(step * 0.21), 1.0 - TapeCircle.FLICKER, 1.0)
	Settings.camera_shake = 0.0
	Settings.head_bob = false
	assert_eq(TapeCircle.flicker(0.3), TapeCircle.flicker(1.9))
	Settings.camera_shake = before[0]
	Settings.head_bob = before[1]


# ---- the files -------------------------------------------------------------------------------------------------

func test_the_browser_stays_among_the_files() -> void:
	var browser: CameraBrowser = TapeCircle._new_browser(4)
	browser.restore(PackedInt32Array([99, 1, 99, 1, 0, 9]))
	assert_lt(browser.folder_index, browser.rows())
	browser.restore(PackedInt32Array([-5, 1, -7, 0, 0, -1]))
	assert_eq([browser.folder_index, browser.index], [0, 0])
	browser.restore(PackedInt32Array([1, 0]))
	assert_eq(browser.folder_index, 0, "a broken state changes nothing")
	browser.restore(PackedInt32Array([0, 1, 0, 1, 0, 0]))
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


## Only the little screen shines there: a lit flashlight goes dark meanwhile and burns again afterwards.
func test_a_flashlight_goes_dark_for_the_tape() -> void:
	var team: Array[Player] = await _begin(1)
	_circle.finish()
	await wait_process_frames(2)
	var torch: WorldItem = ITEM.instantiate() as WorldItem
	torch.name = "Torch"
	torch.data = ItemCatalog.data(ItemCatalog.FLASHLIGHT)
	_level.add_child(torch)
	await wait_physics_frames(2)
	team[0].inventory.pick_up(torch)
	await wait_process_frames(2)
	team[0].flashlight.hold(torch)
	team[0].flashlight.set_on(true)
	assert_true(team[0].flashlight.is_on)
	_circle.begin(_camera, team[0], team)
	await wait_process_frames(2)
	assert_false(team[0].flashlight.is_on)
	_circle.finish()
	await wait_process_frames(2)
	assert_true(team[0].flashlight.is_on)


## A friend who steps in and out before they have all stood there for a second puts off his lights of Tuesday, but not for ever.
func test_who_steps_in_and_out_before_the_lights_keeps_nobody_for_ever() -> void:
	var team: Array[Player] = await _begin(2, true)
	for turn: int in int(TapeCircle.STARTS_AT_LAST):
		_look(team[1])
		_tick(team, 0.5)
		_circle._asked_at.clear()
		_circle.host_leave(2)
		_tick(team, 0.5)
		assert_eq(_circle.browser.by_itself, CameraBrowser.ByItself.NO)
	assert_eq(_asked, 0)
	_look(team[1])
	_tick(team, 0.5)
	assert_gt(_asked, 0, "they have waited long enough: his last recording, without the lights")
