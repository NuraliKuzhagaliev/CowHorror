extends Node
## The phone and the camcorder before the face, and Arman's recordings watched together by the lone tree, in the real level
## and through the game's own low-resolution picture, for looking at. Not shipped.
## godot --path . --resolution 960x540 res://tools/capture_items_v25.tscn -- OUT_DIR case ...

const LEVEL: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SHRINK: int = 2

var _view: SubViewport
var _level: Node3D
var _story: SteppeStory
var _eye: Camera3D
var _out: String


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.quality = Settings.Quality.LOW
	Settings.apply()
	var screen: SubViewportContainer = SubViewportContainer.new()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.stretch = true
	screen.stretch_shrink = SHRINK
	add_child(screen)
	_view = SubViewport.new()
	_view.handle_input_locally = false
	screen.add_child(_view)
	_level = LEVEL.instantiate() as Node3D
	_view.add_child(_level)
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	_eye = Camera3D.new()
	_eye.fov = 50.0
	_view.add_child(_eye)
	await _wait(1.5)
	for called: String in args.slice(1):
		await call(StringName(called))
	get_tree().quit()


## The bodies of the others stand still only when somebody says so, as their own peers would.
func _process(_delta: float) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.name != &"1":
			var sync: PlayerSync = player.get_node(^"Sync") as PlayerSync
			sync._interpolator.push(sync._now(), player.get_meta(&"at", player.global_position) as Vector3, player.get_meta(&"yaw", player.rotation.y) as float)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])
	print("saved ", called)


func _spawn(peer: int, character: int, at: Vector3, yaw: float) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.character = character
	player.position = at
	player.rotation.y = yaw
	_view.add_child(player)
	player.set_meta(&"at", at)
	player.set_meta(&"yaw", yaw)
	return player


func _by_the_tree() -> Vector3:
	return _on_the_ground(_story.loss.spot + Vector3(2.0, 0.3, 1.0))


func _on_the_ground(at: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 4.0, 1)
	var hit: Dictionary = _view.find_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] as Vector3 if not hit.is_empty() else at


# ---- the phone -------------------------------------------------------------------------------------------------------

func phone() -> void:
	var player: Player = _spawn(1, 0, _by_the_tree(), 0.6)
	var screen: PhoneScreen = player.pocket_light.get_node(^"PhoneScreen") as PhoneScreen
	var before: String = Settings.phone_control
	Settings.phone_control = Settings.PHONE_ARROWS
	player.pocket_light.read(true)
	await _wait(1.4)
	await _shot("phone_1_open")
	screen.press(&"down")
	await _wait(0.06)
	await _shot("phone_2_arrow_down")
	player.pocket_light.look().keys.up(&"down")
	await _wait(0.4)
	for digit: String in "871":
		screen.press(StringName(digit))
		await _wait(0.06)
		player.pocket_light.look().keys.up(StringName(digit))
	screen.press(&"5")
	await _wait(0.06)
	await _shot("phone_3_digit_5")
	player.pocket_light.look().keys.up(&"5")
	Settings.phone_control = Settings.PHONE_MOUSE
	await _wait(0.5)
	await _shot("phone_4_mouse_arrow")
	screen._cursor_at = _over(player, &"8")
	await _wait(0.2)
	await _shot("phone_5_mouse_over_8")
	screen._mouse_key = screen.key_under(screen._cursor_at)
	print("under the cursor: ", screen._mouse_key)
	screen.press(screen._mouse_key)
	await _wait(0.06)
	await _shot("phone_6_mouse_presses_8")
	Settings.phone_control = before
	player.queue_free()
	await _wait(0.3)


## Where a key of the phone is in the window.
func _over(player: Player, key: StringName) -> Vector2:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var rest: Vector3 = player.pocket_light.look().keys.rest_of(key)
	var seen: Vector3 = PhonePose.before_eyes(true) * Vector3(rest.x, rest.y, PhoneLook.KEYS_AT)
	var tall: float = tan(deg_to_rad(player.animator.phone_angle) * 0.5)
	return size * 0.5 + Vector2(seen.x, -seen.y) / (-seen.z * tall) * size.y * 0.5


# ---- the camera ------------------------------------------------------------------------------------------------------

## The one with the camera, as they see it themselves: folders, a file, the last one locked, then the same as somebody who
## only looks on.
func camera() -> void:
	var team: Array[Player] = await _circle(1, 4)
	await _wait(1.4)
	await _shot("camera_1_folders")
	await _key(CameraBrowser.Press.DOWN, "camera_2_key_down")
	await _key(CameraBrowser.Press.UP, "")
	await _key(CameraBrowser.Press.OK, "camera_3_in_the_folder")
	await _key(CameraBrowser.Press.OK, "camera_4_locked_1_of_4")
	_story.circle.host_look(team[1])
	_story.circle.tick(0.1, team, true)
	await _wait(1.4)
	await _shot("camera_5_locked_2_of_4")
	await _key(CameraBrowser.Press.RIGHT, "camera_6_key_right")
	await _key(CameraBrowser.Press.OK, "camera_7_photo")
	await _end(team)


func looker() -> void:
	var team: Array[Player] = await _circle(2, 4)
	_story.circle.host_look(team[0])
	_story.circle.tick(0.1, team, true)
	await _wait(0.2)
	await _shot("looker_1_it_comes")
	await _wait(1.2)
	await _shot("looker_2_there")
	_story.circle._keyed_at = 0
	_story.circle.host_press(2, CameraBrowser.Press.OK)
	await _wait(0.06)
	await _shot("looker_3_a_friend_presses")
	await _end(team)


## The whole way alone, with the real scene: into the folder, his last recording, and what comes after it, once.
func tape() -> void:
	CutscenePlayer.enabled = true
	var player: Player = _spawn(1, 0, _by_the_tree(), 0.6)
	await _wait(0.6)
	_story.phase = SteppeStory.Phase.SEARCH
	_story.loss.skip_to_end()
	_story.set_physics_process(true)
	_story._on_camera_taken(player)
	await _wait(1.5)
	print("phase ", SteppeStory.Phase.find_key(_story.phase), " circle ", _story.circle.here, "/", _story.circle.needed)
	for press: int in 2:
		_story.circle.press(CameraBrowser.Press.OK)
		await _wait(0.4)
	for step: int in 60:
		if _story.phase != SteppeStory.Phase.GATHER:
			break
		await _wait(0.25)
	await _shot("tape_1_grows")
	print("while it plays: playing ", _story.circle.is_playing, " may leave ", _story.circle.host_leave(1), " keys taken ", player.keys_go_elsewhere())
	await _wait(2.5)
	await _shot("tape_2_runs")
	var seen: Array[String] = []
	for step: int in 120:
		var now: String = SteppeStory.Phase.find_key(_story.phase)
		if seen.is_empty() or seen.back() != now:
			seen.append(now)
		if _story.phase == SteppeStory.Phase.PHONE:
			break
		await _wait(0.5)
	await _wait(1.0)
	await _shot("tape_3_after")
	print("phases ", seen, " circle on ", _story.circle.is_on(), " keys taken ", player.keys_go_elsewhere(), " locked ", player.input_locked,
		" whistle heard ", _story.narrator.heard.count("S9_WHISTLE_S"), " camera out ", player.camera_strap.is_out())


# ---- from outside ----------------------------------------------------------------------------------------------------

func circle() -> void:
	await _from_outside([2, 3, 4], "circle", [Vector3(0.5, 0.15, -1.9), Vector3(-2.0, 0.25, -0.7), Vector3(1.9, 0.3, -0.9), Vector3(0.9, 0.9, 2.1)])


## Each of the four with the camera in their hands, from near.
func hands() -> void:
	for character: int in 4:
		var team: Array[Player] = await _circle(2, 5, character)
		await _wait(1.6)
		var head: Vector3 = team[1].global_position + Vector3.UP * 1.42
		var heading: Basis = Basis(Vector3.UP, team[1].global_rotation.y)
		for side: int in 2:
			_eye.global_position = head + heading * [Vector3(-0.55, 0.1, -0.95), Vector3(-0.45, 0.35, 0.6)][side]
			_eye.look_at(head + heading * Vector3(0.0, -0.05, -0.2))
			_eye.make_current()
			await _wait(0.3)
			await _shot("hands_%d_%d" % [character, side])
		await _end(team)


func pair() -> void:
	await _from_outside([4], "pair", [Vector3(-0.7, 0.15, -1.5), Vector3(1.5, 0.3, -1.0), Vector3(-1.7, 0.2, 0.2)])


## Peer 2 has the camera, these of the team look on; peer 1, whose machine this is, stands far off.
func _from_outside(lookers: Array[int], called: String, ways: Array[Vector3]) -> void:
	var team: Array[Player] = await _circle(2, 5)
	for number: int in lookers:
		_story.circle.host_look(team[number])
		var place: Transform3D = TapeCircle.seat_of(team[1], _story.circle.seats.find(number + 1))
		team[number].set_meta(&"at", _on_the_ground(place.origin))
		team[number].set_meta(&"yaw", place.basis.get_euler().y)
	_story.circle.tick(0.1, team, true)
	for number: int in range(2, 5):
		if not lookers.has(number):
			team[number].set_meta(&"at", _by_the_tree() + Vector3(12.0, 0.5, 10.0 - number))
	await _wait(1.6)
	var middle: Vector3 = team[1].global_position - team[1].global_basis.z * TapeCircle.SCREEN_AHEAD + Vector3.UP * 1.45
	var heading: Basis = Basis(Vector3.UP, team[1].global_rotation.y)
	for index: int in ways.size():
		_eye.global_position = middle + heading * ways[index]
		_eye.look_at(middle - Vector3.UP * 0.12)
		_eye.make_current()
		await _wait(0.3)
		await _shot("%s_%d" % [called, index + 1])
	await _end(team)


## So many players by the tree, peer `holder` with the camera; peer 1 is this machine's.
func _circle(holder: int, count: int, shown: int = -1) -> Array[Player]:
	var team: Array[Player] = []
	for number: int in count:
		var at: Vector3 = _by_the_tree() + Vector3(0.0 if number + 1 == holder else (1.1 if number < 4 else 0.0), 0.0, number * 0.7 if number + 1 != holder else 0.0)
		if holder == 2 and count > 4 and number == 0:
			at = _by_the_tree() + Vector3(12.0, 0.5, 12.0)
		team.append(_spawn(number + 1, shown if shown >= 0 and number + 1 == holder else number % 4, _on_the_ground(at), 0.6))
	await _wait(0.8)
	_story.clues.lift(team[holder - 1])
	await _wait(0.2)
	var counted: Array[Player] = team.slice(1) if holder == 2 and count > 4 else team
	_story.circle.begin(_story.clues.item, team[holder - 1], counted)
	_story.circle.tick(0.1, counted, true)
	return team


func _key(key: CameraBrowser.Press, called: String) -> void:
	_story.circle._keyed_at = 0
	_story.circle.host_press(1, key)
	await _wait(0.06)
	if called != "":
		await _shot(called)
	await _wait(0.4)


func _end(team: Array[Player]) -> void:
	_story.circle.finish()
	_story.clues.item.release(_by_the_tree(), Vector3.ZERO)
	# The hands let go of it first.
	await _wait(0.6)
	for player: Player in team:
		player.queue_free()
	await _wait(0.4)
