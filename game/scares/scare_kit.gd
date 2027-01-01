class_name ScareKit
extends Node
## What every scare needs, on one player's machine (nothing here is sent; whoever runs a scare on every peer calls it on
## every peer): the hush, the hit, a face lit so that one frame is enough to read it, nothing written on the screen
## meanwhile, the look torn round, the blood in the ears afterwards. All of it knows the soft mode of this player and works without any
## camera shake. Get it with `ScareKit.of(level)`; it goes with the level and leaves everything as it was.

## So far behind a lit face the room turns black, and how black.
## All that a light can fall on.
const EVERYTHING: int = 0xFFFFFFFF
const BLACK_BEHIND: float = 0.75
const BLACK: float = 0.8
const BLACK_SIZE: float = 12.0
## What a player of a sound is marked with, and how fast one is cut off (seconds).
const SOUND: StringName = &"scare_sound"
const CUT_OFF: float = 0.04
const NODE_NAME: String = "ScareKit"
## The beds are gone so soon, and come back so slowly (seconds).
const HUSH_DOWN: float = 0.3
const HUSH_BACK: float = 4.0
## A face fills this much of the picture's height; in the soft mode it stays smaller and further off.
const FACE_SHARE: float = 0.74
const SOFT_FACE_SHARE: float = 0.3
## The look is taken from the player no longer than this, and for one scare of a chapter only.
const SEIZE_MOST: float = 1.5
const SEIZE_TURN: float = 0.2
## The torn picture: how long, at most.
const TEAR_SECONDS: float = 0.16
const TEAR: Shader = preload("res://game/scares/torn_picture.gdshader")
const EARS: String = "HeartInTheEars"
const SILENCE: String = "silence"
const SILENCE_UP: float = 24.0

## Chapter -> the scare that has taken the look in it (a scare played again after a death may do it again).
static var _seized: Dictionary[int, String] = {}

var _hush: float = 0.0
var _hush_goal: float = 0.0
var _hush_rate: float = 1.0
var _hush_left: float = 0.0
var _hush_back: float = HUSH_BACK
var _hidden_for: float = 0.0
var _tear: ColorRect
var _tear_left: float = 0.0
var _look_at: Vector3 = Vector3.INF
var _look_left: float = 0.0
var _look_turn: float = 0.0
var _key: SpotLight3D
var _fill: OmniLight3D
## The black behind a face: whatever else is in the room must not be read beside it.
var _black: MeshInstance3D
## The lamps that are out for a moment, and what each of them falls on otherwise.
var _out: Dictionary[Light3D, int] = {}
var _out_for: float = 0.0
var _heart: AudioStreamPlayer
## What is left in the ears while everything else is hushed.
var _silence: AudioStreamPlayer


## The kit of a level; it is made the first time.
static func of(level: Node) -> ScareKit:
	var found: ScareKit = level.get_node_or_null(NODE_NAME) as ScareKit
	if found != null:
		return found
	var made: ScareKit = ScareKit.new()
	made.name = NODE_NAME
	level.add_child(made)
	return made


func _ready() -> void:
	# After the player and the camera have moved.
	process_priority = 60
	_key = SpotLight3D.new()
	_key.name = "FaceKey"
	_key.visible = false
	_key.spot_range = 2.2
	_key.spot_angle = 34.0
	_key.shadow_enabled = true
	_key.shadow_bias = 0.02
	_key.light_volumetric_fog_energy = 0.0
	add_child(_key)
	_fill = OmniLight3D.new()
	_fill.name = "FaceFill"
	_fill.visible = false
	_fill.omni_range = 1.1
	_fill.light_volumetric_fog_energy = 0.0
	add_child(_fill)
	_black = _black_sheet()
	add_child(_black)
	_heart = AudioStreamPlayer.new()
	_heart.name = EARS
	_heart.stream = load(ScareSounds.HEART) as AudioStream
	_heart.bus = AudioMix.SCARE
	add_child(_heart)
	_silence = AudioStreamPlayer.new()
	_silence.name = "Silence"
	_silence.stream = ScareSounds.loop(SILENCE)
	_silence.bus = AudioMix.SCARE
	_silence.volume_db = -60.0
	add_child(_silence)
	_build_tear()


func _exit_tree() -> void:
	AudioMix.set_hush(0.0)
	_lamps_back()
	if _hidden_for > 0.0:
		show_screen()
	if is_instance_valid(_tear):
		_tear.queue_free()


# ---- the player ----------------------------------------------------------------------------------------------------

## Whether this machine's player wants the soft mode.
static func is_soft() -> bool:
	return Settings.soft_scares()


## The player at this machine, or null (dead ones too: they watch).
func own() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority():
			return player
	return null


## The eyes this machine shows the world with.
func eye() -> Camera3D:
	return get_viewport().get_camera_3d()


## How far from the eye a thing of this height (metres) fills this share of the picture's height.
static func distance_for(height: float, share: float, fov: float) -> float:
	return height / (2.0 * tan(deg_to_rad(fov) * 0.5) * maxf(share, 0.01))


## How far from this machine's eye a face of this height has to be.
func face_distance(height: float) -> float:
	var camera: Camera3D = eye()
	return distance_for(height, SOFT_FACE_SHARE if is_soft() else FACE_SHARE, camera.fov if camera != null else 75.0)


## A scare that keeps so far off (metres) by a rule of its own keeps further off in the soft mode: his face is smaller by as much as any other's.
static func stand_off(metres: float) -> float:
	return metres * (FACE_SHARE / SOFT_FACE_SHARE if is_soft() else 1.0)


## Where a face has to be to be looked in the eye: `distance` before the camera, `aside` and `up` of its middle.
func before_the_eyes(distance: float, aside: float = 0.0, up: float = 0.0) -> Vector3:
	var camera: Camera3D = eye()
	if camera == null:
		return Vector3.INF
	var view: Transform3D = camera.global_transform
	return view.origin - view.basis.z * distance + view.basis.x * aside + view.basis.y * up


# ---- sound ---------------------------------------------------------------------------------------------------------

## The beds go: crickets, wind, fridges, lamps, music. `keep` seconds later they come back by themselves, `back` seconds long.
func hush(down: float = HUSH_DOWN, keep: float = 6.0, back: float = HUSH_BACK) -> void:
	_hush_goal = 1.0
	_hush_rate = 1.0 / maxf(down, 0.02)
	_hush_left = maxf(keep, 0.0)
	_hush_back = maxf(back, 0.1)


## They come back now.
func breathe(back: float = HUSH_BACK) -> void:
	_hush_goal = 0.0
	_hush_left = 0.0
	_hush_rate = 1.0 / maxf(back, 0.1)


## How far the beds are gone (0 to 1).
func hushed() -> float:
	return _hush


## A sound of the table (ScareSounds), at a place or, without one, in the player's own ears. All its layers start together. `unit`: within this
## distance it is as loud as it was made.
func hit(sound: String, at: Vector3 = Vector3.INF, volume_db: float = 0.0, reach: float = 45.0, unit: float = 5.0) -> void:
	var level: float = volume_db + (ScareSounds.SOFT_DB if is_soft() else 0.0)
	for layer: Array in ScareSounds.layers(sound):
		if at.is_finite():
			var there: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
			there.stream = layer[0]
			there.volume_db = level + float(layer[1])
			there.pitch_scale = layer[2]
			there.unit_size = unit
			# Right at the ear it is as loud as its row in the table says, and no louder.
			there.max_db = clampf(there.volume_db, -24.0, 6.0)
			there.max_distance = reach
			there.bus = AudioMix.SCARE
			there.finished.connect(there.queue_free)
			there.set_meta(SOUND, sound)
			add_child(there)
			there.global_position = at
			there.play(layer[3])
		else:
			var here: AudioStreamPlayer = AudioStreamPlayer.new()
			here.stream = layer[0]
			here.volume_db = level + float(layer[1])
			here.pitch_scale = layer[2]
			here.bus = AudioMix.SCARE
			here.finished.connect(here.queue_free)
			here.set_meta(SOUND, sound)
			add_child(here)
			here.play(layer[3])


## A sound that is still going on stops here (the breath, when he screams).
func cut_off(sound: String) -> void:
	for child: Node in get_children():
		if child.get_meta(SOUND, "") == sound:
			var tween: Tween = child.create_tween()
			tween.tween_property(child, ^"volume_db", -60.0, CUT_OFF)
			tween.tween_callback(child.queue_free)


## After the hit: one's own heart, slower and slower, for so long; then the beds come back.
func aftermath(seconds: float = 5.0, volume_db: float = -7.0) -> void:
	hush(HUSH_DOWN, seconds * 0.35, seconds)
	if _heart.playing:
		return
	_heart.volume_db = volume_db + (ScareSounds.SOFT_DB if is_soft() else 0.0)
	_heart.pitch_scale = 1.15
	_heart.play()
	var tween: Tween = _heart.create_tween().set_parallel()
	tween.tween_property(_heart, "volume_db", -50.0, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_heart, "pitch_scale", 0.9, seconds)
	tween.chain().tween_callback(_heart.stop)


# ---- the picture ---------------------------------------------------------------------------------------------------

## The hit: nothing is written on the screen for so long (prompts, lines, the hotbar), and nothing is held before the face.
func hide_screen(seconds: float) -> void:
	free_the_eyes()
	_hidden_for = maxf(_hidden_for, seconds)
	HudCurtain.lower(self)
	_show_names(false)


## Whatever the own player reads or looks through is down at once, without its usual way: the phone (it stays in the hand, lit), the camcorder, a thing that
## is looked over, a page (the backpack shuts with the screen). For every scare: they all hide the screen when they hit.
func free_the_eyes() -> void:
	var player: Player = own()
	if player == null or player.is_dead:
		return
	player.pocket_light.drop_from_eyes()
	player.camera_strap.drop_from_eyes()
	if player.inspect != null:
		player.inspect.drop_from_eyes()
	NotebookPanel.close_page()


func show_screen() -> void:
	_hidden_for = 0.0
	HudCurtain.raise(self)
	_show_names(true)


## The names over the heads of the others are writing on the screen as well.
func _show_names(on: bool) -> void:
	for player: Player in Graybox.players(get_tree()):
		player.show_name(on)


func is_screen_hidden() -> bool:
	return _hidden_for > 0.0


## A face stands out of the dark: one hard light from the side and a little below, the other half of it stays black. Say it again every
## frame while it is shown (`at` the middle of the face, `from` the eye); `dark()` ends it.
## `shows_nothing`: only drawn ahead, in the dark, so that the card knows it when it is needed.
func light_face(at: Vector3, from: Vector3, energy: float = 1.0, colour: Color = Color(1.0, 0.92, 0.8), shows_nothing: bool = false, layers: int = EVERYTHING) -> void:
	_key.light_cull_mask = layers
	var way: Vector3 = (from - at).normalized()
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	_key.global_position = at + way * 0.32 + Vector3.DOWN * 0.16 - side * 0.5
	_key.look_at(at + Vector3.UP * 0.02, Vector3.UP if absf(way.y) < 0.95 else side)
	_key.light_color = colour
	_key.light_energy = 2.4 * energy
	_key.visible = true
	_fill.global_position = at + way * 0.4 + side * 0.2
	_fill.light_color = colour
	_fill.light_energy = 0.035 * energy
	_fill.visible = true
	_black.global_position = at - way * BLACK_BEHIND
	_black.look_at(from, Vector3.UP if absf(way.y) < 0.95 else side)
	# Only before the eyes that have it in front of them: from aside it would be a sheet in the room.
	var own_eye: Camera3D = eye()
	(_black.mesh as QuadMesh).size = Vector2.ONE * (0.02 if shows_nothing else BLACK_SIZE)
	_black.visible = own_eye != null and own_eye.global_position.distance_to(from) < 0.3


static func _black_sheet() -> MeshInstance3D:
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.disable_fog = true
	look.albedo_color = Color(0.004, 0.004, 0.006, BLACK)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * BLACK_SIZE
	quad.material = look
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.name = "BlackBehind"
	sheet.mesh = quad
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visible = false
	return sheet


func dark() -> void:
	_black.visible = false
	_key.visible = false
	_fill.visible = false


## Whatever anybody near a place shines with goes out for so long, and comes back by itself: hands, phones, the lamps of bikes. Nobody's
## switch is touched and nothing is sent.
func lamps_out(seconds: float, at: Vector3, reach: float = 14.0) -> void:
	_out_for = maxf(_out_for, seconds)
	for player: Player in Graybox.players(get_tree()):
		if player.global_position.distance_to(at) > reach:
			continue
		var held: Array[Node] = player.find_children("*", "Light3D", true, false)
		if player.vehicle != null:
			held.append_array(player.vehicle.find_children("*", "Light3D", true, false))
		for node: Node in held:
			var lamp: Light3D = node as Light3D
			if not _out.has(lamp):
				_out[lamp] = lamp.light_cull_mask
				lamp.light_cull_mask = 0


func _lamps_back() -> void:
	for lamp: Variant in _out:
		if is_instance_valid(lamp):
			(lamp as Light3D).light_cull_mask = _out[lamp]
	_out.clear()


## The picture is torn once, for a moment. Never in the soft mode.
func tear(seconds: float = 0.12) -> void:
	if _tear == null or is_soft():
		return
	_tear_left = clampf(seconds, 0.0, TEAR_SECONDS)
	(_tear.material as ShaderMaterial).set_shader_parameter(&"grain", randf() * 40.0)
	_tear.visible = true


## The player's own shake, as much of it as they have set.
func jolt(amount: float) -> void:
	var player: Player = own()
	if player != null:
		player.shake(amount * (0.4 if is_soft() else 1.0))


# ---- the look ------------------------------------------------------------------------------------------------------

## Whether `scare` may take the look from the player in this chapter.
static func may_seize(scare: String, chapter: int) -> bool:
	return not _seized.has(chapter) or _seized[chapter] == scare


static func forget_seized() -> void:
	_seized.clear()


## Turns the own player's eyes to a point in SEIZE_TURN seconds and holds them there. False when it may not: another scare of the
## chapter has done it, or the player has the soft mode. A scare must work without.
func seize(scare: String, at: Vector3, seconds: float) -> bool:
	var chapter: int = ChapterDirector.current.chapter if ChapterDirector.current != null else 0
	if is_soft() or not at.is_finite() or not may_seize(scare, chapter):
		return false
	_seized[chapter] = scare
	_look_at = at
	_look_left = clampf(seconds, 0.0, SEIZE_MOST)
	_look_turn = SEIZE_TURN
	return true


## The point the eyes are held on has moved.
func keep_eyes_on(at: Vector3) -> void:
	if _look_left > 0.0:
		_look_at = at


func has_eyes() -> bool:
	return _look_left > 0.0


func _process(delta: float) -> void:
	_run_hush(delta)
	if _hidden_for > 0.0:
		_hidden_for -= delta
		if _hidden_for <= 0.0:
			show_screen()
	if _out_for > 0.0:
		_out_for -= delta
		if _out_for <= 0.0:
			_lamps_back()
	if _tear_left > 0.0:
		_tear_left -= delta
		_tear.visible = _tear_left > 0.0
	if _look_left > 0.0:
		_look_left -= delta
		_turn_eyes(delta)


func _run_hush(delta: float) -> void:
	if _hush_goal > 0.0 and _hush >= 1.0:
		_hush_left -= delta
		if _hush_left <= 0.0:
			breathe(_hush_back)
	if _hush != _hush_goal:
		_hush = move_toward(_hush, _hush_goal, _hush_rate * delta)
	AudioMix.set_hush(_hush)
	var full: float = ScareSounds.loop_db(SILENCE)
	_silence.volume_db = move_toward(_silence.volume_db, full if _hush > 0.8 else -60.0, SILENCE_UP * delta)
	if _silence.volume_db > -59.0 and not _silence.playing:
		_silence.play()
	elif _silence.volume_db <= -59.0 and _silence.playing:
		_silence.stop()


## Through the player's own `turn_view`, so that a rider's limits hold as with the mouse; from where the eyes are headed, not from the picture.
func _turn_eyes(delta: float) -> void:
	var player: Player = own()
	if player == null or player.is_dead:
		return
	var share: float = 1.0 if _look_turn <= delta else delta / _look_turn
	_look_turn = maxf(_look_turn - delta, 0.0)
	var view: Transform3D = player.view_transform()
	var to: Vector3 = _look_at - view.origin
	var yaw: float = wrapf(PathWalker.yaw_of(to) - player.view_heading(), -PI, PI)
	var pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
	player.turn_view(yaw * share, (pitch - player.get_pitch()) * share)


## Over the world, under the HUD (as StressFx's haze); without the game's screen, as in a test, there is none.
func _build_tear() -> void:
	var screen: SubViewportContainer = get_viewport().get_parent() as SubViewportContainer
	if screen == null:
		return
	_tear = ColorRect.new()
	_tear.name = "TornPicture"
	_tear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tear.set_anchors_preset(Control.PRESET_FULL_RECT)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = TEAR
	_tear.material = look
	_tear.visible = false
	screen.add_child.call_deferred(_tear)
