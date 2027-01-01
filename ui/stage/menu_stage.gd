class_name MenuStage
extends Control
## The picture behind the main menu and the lobby: a place of the game (`MenuPlace`), Arman's camcorder before it, and what
## little moves there. It was drawn once in the real level (tools/menu); here it only goes through the last step of the look,
## so the player's brightness is right in it, and it is drawn again only when something in it has moved. No level is
## loaded for it, and the graphics card sleeps between two moments.

## Everything has moved to a new place on the screen (a window of another shape).
signal laid_out
## The picture has been drawn once more: what else is on the tape moves with it.
signal moved_on(moment: int)
## For whoever makes the sounds: see `MenuHaunt`, which says the same. Find this node in `GROUP`.
signal drop_fell
signal light_failed(seconds: float)
signal light_returned
signal figure_moved(to: MenuHaunt.Figure)
signal something_passed(seconds: float)
signal tape_tore(seconds: float)

const GROUP: StringName = &"menu_stage"
## A window of 16:9 sees the middle 640x360 of it, one of 16:10 or 21:9 more.
const PICTURE: Vector2i = Vector2i(860, 400)
## The flip screen of the camcorder (GLASS in tools/menu/make_menu_pictures.gd).
const GLASS: Rect2 = Rect2(484.0, 84.0, 248.0, 186.0)
const CAMERA_AT: Vector2 = Vector2(300.0, 0.0)
## One pixel of the picture in units of the interface.
const PIXEL: float = 2.0
## The left part of the picture, where something moves, and how often (a second).
const LIFE_WIDTH: int = 400
const LIFE_RATE: float = 7.0
## While a drop runs or something goes by.
const LIVELY_RATE: float = 15.0
const POST: Shader = preload("res://assets/shaders/psx_post.gdshader")
const SOUND_DB: float = -7.0
const SOUND_COMES: float = 1.6
const UNHEARD_DB: float = -50.0
## The light on the camcorder while the lamp of the place is out.
const CAMERA_IN_THE_DARK: Color = Color(0.5, 0.5, 0.58)
const PASSES: String = "res://assets/menu/passes.png"
const PASS_CELL: Vector2 = Vector2(430.0, 200.0)
const PASSES_IN_A_ROW: int = 4
## The way of a drop: beside the glass down the frame, off its lower edge, and into what the camcorder lies on.
const DROP_FROM: Vector2 = Vector2(470.0, 72.0)
const DROP_EDGE: float = 294.0
const DROP_GROUND: float = 352.0
const DROP_WET: Color = Color(0.60, 0.07, 0.07)
const DROP_LEFT: Color = Color(0.30, 0.025, 0.035)
const DROP_LIGHT: Color = Color(0.86, 0.5, 0.44)
## Behind the settings: a share of the light.
const DIMMED: float = 0.35

## Draw more into the picture, behind the camcorder: called with the canvas (the lobby's friends).
var painter: Callable = Callable()
var place: MenuPlace.Place = MenuPlace.Place.ROAD
var haunt: MenuHaunt

var _port: SubViewport
var _paper: Control
var _shown: TextureRect
var _shade: ColorRect
var _picture: Texture2D
var _life: Texture2D
var _dark: Texture2D
var _far: Texture2D
var _near: Texture2D
var _passes: Texture2D
var _camera: Texture2D
var _moment: int = 0
var _clock: float = 0.0
var _first: Vector2 = Vector2.ZERO
var _sound: AudioStreamPlayer
var _wanted_sound: String = ""


static func create(at: MenuPlace.Place) -> MenuStage:
	var made: MenuStage = MenuStage.new()
	made.name = "Stage"
	made.place = at
	return made


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture = MenuPlace.picture(place)
	_life = MenuPlace.life(place)
	_dark = MenuPlace.dark(place)
	_far = MenuPlace.figure(place, false)
	_near = MenuPlace.figure(place, true)
	_passes = load(PASSES) as Texture2D
	_camera = MenuPlace.camera(place)
	_haunt_it()
	var black: ColorRect = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	_port = SubViewport.new()
	_port.disable_3d = true
	_port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_port)
	_paper = Control.new()
	_paper.size = PICTURE
	_paper.draw.connect(_paint)
	_port.add_child(_paper)
	_shown = TextureRect.new()
	_shown.texture = _port.get_texture()
	_shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = POST
	_shown.material = look
	add_child(_shown)
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.0, 0.0, 1.0 - DIMMED)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	add_child(_shade)
	_sound = AudioStreamPlayer.new()
	_sound.bus = Settings.BUS_AMBIENCE
	_sound.volume_db = UNHEARD_DB
	add_child(_sound)
	resized.connect(_lay_out)
	visibility_changed.connect(_follow_visibility)
	Settings.applied.connect(redraw)
	_lay_out()
	_follow_visibility()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_listen()
	if not _shade.visible:
		haunt.advance(delta)
	_clock += delta * (LIVELY_RATE if haunt.is_lively() else LIFE_RATE)
	if _clock >= 1.0:
		_clock = fmod(_clock, 1.0)
		_moment += 1
		redraw()
		moved_on.emit(_moment)


## What comes and goes there. Where friends meet their own pictures stand in the lamp's light: it does not go out on them.
func _haunt_it() -> void:
	haunt = MenuHaunt.new()
	haunt.drop_fell.connect(drop_fell.emit)
	haunt.light_failed.connect(func(seconds: float) -> void: _changed(light_failed, seconds))
	haunt.light_returned.connect(func() -> void:
		redraw()
		light_returned.emit())
	haunt.figure_moved.connect(func(to: MenuHaunt.Figure) -> void: _changed(figure_moved, to))
	haunt.something_passed.connect(something_passed.emit)
	haunt.tape_tore.connect(tape_tore.emit)
	_be_gentle()
	Settings.applied.connect(_be_gentle)


func _changed(what: Signal, value: Variant) -> void:
	redraw()
	what.emit(value)


func _be_gentle() -> void:
	haunt.is_gentle = place == MenuPlace.Place.LOBBY or Settings.soft_scares()


## The picture is drawn once more.
func redraw() -> void:
	_paper.queue_redraw()
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE


## Where a part of the picture is on the screen.
func on_screen(part: Rect2) -> Rect2:
	return Rect2(_shown.position + (part.position - _first) * PIXEL, part.size * PIXEL)


## The settings or the credits lie over it.
func dim(is_dim: bool) -> void:
	_shade.visible = is_dim


## The moments of the picture there and back again, so that nothing jumps.
static func moment_of(count: int, kept: int) -> int:
	var round_trip: int = maxi(kept * 2, 1)
	var at: int = count % round_trip
	return at if at <= kept else round_trip - at


func _lay_out() -> void:
	var area: Vector2 = size
	if area.x < 1.0 or area.y < 1.0:
		return
	var seen: Vector2i = Vector2i((area / PIXEL).ceil()).min(PICTURE)
	_first = Vector2(((PICTURE - seen) / 2).max(Vector2i.ZERO))
	_port.size = seen
	_paper.position = -_first
	_shown.size = Vector2(seen) * PIXEL
	# A window higher or wider than the picture (4:3, 32:9) has black beside it, like a film.
	_shown.position = ((area - _shown.size) * 0.5).max(Vector2.ZERO).floor()
	redraw()
	laid_out.emit()


func _paint() -> void:
	_paper.draw_texture(_dark if haunt.is_dark else _picture, Vector2.ZERO)
	var kept: int = _life.get_width() / LIFE_WIDTH
	var moment: int = moment_of(_moment, kept)
	if moment > 0 and not haunt.is_dark:
		var tall: int = _life.get_height()
		_paper.draw_texture_rect_region(_life, Rect2(0.0, MenuPlace.LIVES_FROM[place], LIFE_WIDTH, tall),
				Rect2((moment - 1) * LIFE_WIDTH, 0.0, LIFE_WIDTH, tall))
	if haunt.figure != MenuHaunt.Figure.AWAY and not haunt.is_dark:
		_paper.draw_texture(_near if haunt.figure == MenuHaunt.Figure.NEAR else _far, Vector2.ZERO)
	if painter.is_valid():
		painter.call(_paper)
	var passing: int = haunt.passing()
	if passing >= 0:
		_paper.draw_texture_rect_region(_passes, Rect2(Vector2.ZERO, PASS_CELL * 2.0),
				Rect2(Vector2(passing % PASSES_IN_A_ROW, passing / PASSES_IN_A_ROW) * PASS_CELL, PASS_CELL))
	_paper.draw_texture(_camera, CAMERA_AT, CAMERA_IN_THE_DARK if haunt.is_dark else Color.WHITE)
	_paint_drop()


## It leaves a wet line behind, and falls off the edge.
func _paint_drop() -> void:
	var share: float = haunt.drop()
	if share < 0.0:
		return
	var at: Vector2 = DROP_FROM
	at.y = roundf(lerpf(DROP_FROM.y, DROP_EDGE, share) if share <= 1.0 else lerpf(DROP_EDGE, DROP_GROUND, (share - 1.0) * (share - 1.0)))
	_paper.draw_rect(Rect2(DROP_FROM, Vector2(1.0, minf(at.y, DROP_EDGE) - DROP_FROM.y)), DROP_LEFT)
	_paper.draw_rect(Rect2(at - Vector2(1.0, 3.0), Vector2(3.0, 4.0)), DROP_WET)
	_paper.draw_rect(Rect2(at - Vector2(0.0, 5.0), Vector2(1.0, 2.0)), DROP_WET)
	_paper.draw_rect(Rect2(at - Vector2(1.0, 2.0), Vector2.ONE), DROP_LIGHT)


# ---- what is heard there -----------------------------------------------------------------------------------------------

func _follow_visibility() -> void:
	if is_visible_in_tree():
		# No music and no hum: only the place.
		add_to_group(GROUP)
		add_to_group(MusicDirector.SILENCE)
		_wanted_sound = MenuPlace.SOUNDS[place]
		redraw()
	else:
		for group: StringName in [GROUP, MusicDirector.SILENCE] as Array[StringName]:
			if is_in_group(group):
				remove_from_group(group)
		_wanted_sound = ""
		_sound.stop()


## Read beside the game, after the first picture is up.
func _listen() -> void:
	if _wanted_sound == "" or _sound.playing:
		return
	var path: String = AiSfx.LOOP_FOLDER % _wanted_sound
	match ResourceLoader.load_threaded_get_status(path):
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if ResourceLoader.has_cached(path):
				_play(_wanted_sound)
			else:
				ResourceLoader.load_threaded_request(path)
		ResourceLoader.THREAD_LOAD_LOADED:
			# Taken, or it would lie there for ever.
			ResourceLoader.load_threaded_get(path)
			_play(_wanted_sound)
		ResourceLoader.THREAD_LOAD_FAILED:
			_wanted_sound = ""


func _play(loop_name: String) -> void:
	_sound.stream = AiSfx.loop(loop_name)
	_sound.volume_db = UNHEARD_DB
	_sound.play()
	create_tween().tween_property(_sound, ^"volume_db", SOUND_DB, SOUND_COMES).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
