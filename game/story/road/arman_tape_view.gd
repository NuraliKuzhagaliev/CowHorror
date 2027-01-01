class_name ArmanTapeView
extends CanvasLayer
## The picture of the friend's last recording: his real frames (`ArmanFootage`) full screen, as a worn camcorder tape:
## the REC corner and the date of his camera, static between the parts, and black when the tape runs out. Driven by
## its own clock from `begin`; freed when the scene ends. A frame that never reached this peer is static, never an
## invented picture.

const LAYER_INDEX: int = 8
## The day and the clock of his camera, the same as in the list of its files (CameraFiles) and everywhere else: the last shot by
## the bikes, and the second in which it falls (VID_04_TREE: 23:39).
const DAY: String = "18.08.2006"
const LAST_SHOT_AT: int = (23 * 60 + 36) * 60 + 12
const FALLS_AT: int = (23 * 60 + 39) * 60 + 7
const CHASE_AT: int = (20 * 60 + 27) * 60 + 17
## The picture grows out of the flip screen before their eyes until it fills everything (seconds).
const GROWS: float = 0.45
const CHAIN_DB: float = -12.0
## The parts of `_at` besides those of `ArmanFootage`.
const ENDED: int = 3
const CHASE: int = 4
const TINT: Color = Color(0.96, 0.98, 0.95)
## As much of the tape itself as says "a tape" and hides nothing: the colours apart (shares of the height, and how strong), the lines,
## and the band that rolls through now and then (every so many seconds, for so long).
const BLEEDS: float = 0.0025
const BLEED: float = 0.12
const LINES: float = 0.09
const BAND_EVERY: float = 5.0
const BAND_SECONDS: float = 1.1
const EDGE: float = 0.14

var clock: float = 0.0
var counts: Array[int] = [0, 0, 0]
## Their own chase before it: its frames on the reel from this one on, as many as are shown.
var chase: int = 0

var _footage: ArmanFootage
var _chase: Array[Texture2D] = []
var _chain: AudioStreamPlayer
var _view: Control
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _last_part: int = -2


## Hooks the level's cutscene player: the picture shows while the tape scene runs. Every peer.
static func attach(level: Node, footage: ArmanFootage) -> void:
	var player: CutscenePlayer = CutscenePlayer.ensure(level)
	var holder: Array[ArmanTapeView] = []
	player.started.connect(func(id: StringName) -> void:
		if id != RoadScenes.TAPE or not is_instance_valid(footage):
			return
		var view: ArmanTapeView = ArmanTapeView.new()
		view.name = "ArmanTapeView"
		footage.add_child(view)
		view.begin(footage, RoadScenes.last_counts.duplicate(), RoadScenes.last_chase)
		holder.append(view))
	var stop: Callable = func(_id: StringName, _skipped: bool = false) -> void:
		for view: ArmanTapeView in holder:
			if is_instance_valid(view):
				view.queue_free()
		holder.clear()
	player.finished.connect(stop)
	player.cancelled.connect(stop.bind(false))


func _ready() -> void:
	layer = LAYER_INDEX
	add_to_group(StressFx.SHARP_GROUP)
	_view = Control.new()
	_view.name = "Tape"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.draw.connect(_draw_tape)
	add_child(_view)


func begin(footage: ArmanFootage, part_counts: Array[int], chase_frames: int = 0) -> void:
	_footage = footage
	counts = part_counts
	chase = chase_frames
	_chase.clear()
	var first: int = maxi(ArmanReel.count(ArmanReel.CHASING_THE_MUG) - chase, 0)
	for index: int in chase:
		_chase.append(ArmanReel.texture(ArmanReel.CHASING_THE_MUG, first + index))
	clock = 0.0
	TapeSounds.play_flat(self, "click", -8.0)


func _process(delta: float) -> void:
	clock += delta
	var part: int = int(_at()["part"])
	if part != _last_part:
		_last_part = part
		_sound_the_chase(part == CHASE)
		if part >= 0 and part != ENDED:
			TapeSounds.play_flat(self, "static", -14.0)
	_view.queue_redraw()


## Somebody pedals after him, and it breaks off with the picture.
func _sound_the_chase(on: bool) -> void:
	if not on:
		if _chain != null:
			_chain.stop()
		return
	_chain = AudioStreamPlayer.new()
	_chain.name = "Chain"
	_chain.stream = load(VehicleRideSound.CHAIN_PATH) as AudioStream
	_chain.bus = Settings.BUS_SFX
	_chain.volume_db = CHAIN_DB
	_chain.pitch_scale = 1.15
	add_child(_chain)
	_chain.play()


## What is on the tape now: as `RoadScenes.frame_at`, and before that their own chase.
func _at() -> Dictionary:
	var late: float = RoadScenes.lead(chase)
	if clock >= late:
		return RoadScenes.frame_at(clock - late, counts)
	var frame: int = RoadScenes.chase_frame_at(clock, chase)
	return {"part": CHASE if frame >= 0 else -1, "frame": maxi(frame, 0), "into": maxf(clock - RoadScenes.CHASE_STATIC, 0.0)}


func _texture(part: int, frame: int) -> Texture2D:
	if part == CHASE:
		return _chase[frame] if frame < _chase.size() else null
	return _footage.texture(part, frame) if part >= 0 and is_instance_valid(_footage) else null


func _draw_tape() -> void:
	var area: Vector2 = _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, area), Color.BLACK, true)
	var picture: Rect2 = TapeDraw.frame_43(area)
	if clock < GROWS and CameraMenu.last_glass.has_area():
		var share: float = smoothstep(0.0, 1.0, clock / GROWS)
		var from: Rect2 = Rect2(CameraMenu.last_glass.position * area, CameraMenu.last_glass.size * area)
		picture = Rect2(from.position.lerp(picture.position, share), from.size.lerp(picture.size, share))
	var size: int = maxi(int(picture.size.y * 0.04), 14)
	_rng.seed = int(clock * 24.0)
	var at: Dictionary = _at()
	var part: int = int(at["part"])
	if part == ENDED:
		# The tape has run out: black, then the blue of an empty tape.
		if float(at["into"]) > 0.6:
			_view.draw_rect(picture, Color(0.05, 0.08, 0.35), true)
			TapeDraw.text(_view, picture.position + Vector2(size, size * 2.0), "STOP", size * 2, TapeDraw.INK)
		return
	var texture: Texture2D = _texture(part, int(at["frame"]))
	if texture == null:
		TapeDraw.static_noise(_view, picture, _rng, maxf(picture.size.x / 110.0, 4.0), 0.6)
	else:
		_draw_frame(picture, texture, part, float(at["into"]))
	_draw_overlay(picture, part, size)
	_draw_vhs(picture)


## The frame with the colour bleeding to the sides; the camera that falls shakes the picture for a moment.
func _draw_frame(picture: Rect2, texture: Texture2D, part: int, into: float) -> void:
	var shake: Vector2 = Vector2.ZERO
	if part == ArmanFootage.Part.TAKEN and into < 0.8:
		shake = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * picture.size.y * 0.04 * (1.0 - into / 0.8)
	var shown: Rect2 = Rect2(picture.position + shake, picture.size)
	_view.draw_texture_rect(texture, shown, false, TINT)
	var aside: Vector2 = Vector2(maxf(picture.size.y * BLEEDS, 1.0), 0.0)
	_view.draw_texture_rect(texture, Rect2(shown.position + aside, shown.size), false, Color(1.0, 0.2, 0.2, BLEED))
	_view.draw_texture_rect(texture, Rect2(shown.position - aside, shown.size), false, Color(0.2, 0.9, 1.0, BLEED))
	# What shook out of the picture is the black of the screen.
	_view.draw_rect(Rect2(Vector2.ZERO, Vector2(picture.position.x, _view.size.y)), Color.BLACK, true)
	_view.draw_rect(Rect2(Vector2(picture.end.x, 0.0), Vector2(_view.size.x - picture.end.x, _view.size.y)), Color.BLACK, true)
	# A tear of static at the start of every part (the camera was paused and started again).
	if into < 0.2:
		TapeDraw.static_noise(_view, picture, _rng, maxf(picture.size.x / 90.0, 4.0), 0.9 * (1.0 - into / 0.2))


## The camcorder's own writing over the picture: REC and the date and time it thinks it is.
func _draw_overlay(picture: Rect2, part: int, size: int) -> void:
	if part < 0:
		return
	var pad: float = size * 0.8
	if fmod(clock, 1.0) < 0.6:
		_view.draw_circle(picture.position + Vector2(pad + size * 0.35, pad + size * 0.6), size * 0.32, TapeDraw.REC_RED)
	TapeDraw.text(_view, picture.position + Vector2(pad + size, pad + size), "REC", size)
	if part == ArmanFootage.Part.TREE:
		TapeDraw.text(_view, picture.position + Vector2(pad, pad + size * 2.5), tr("TAPE_UI_NIGHTSHOT"), size, TapeDraw.LOCK_GREEN)
	TapeDraw.text(_view, picture.position + Vector2(pad, picture.size.y - pad), CameraFiles.with_weekday(DAY), size)
	TapeDraw.text(_view, picture.end - Vector2(pad, pad), time_of(part), size, TapeDraw.INK, HORIZONTAL_ALIGNMENT_RIGHT, size * 8.0)


## The clock of the camera while this part is shown.
func time_of(part: int) -> String:
	var plan: Dictionary = RoadScenes.layout(counts)
	var starts: Array[float] = plan["start"]
	var into: float = clock - RoadScenes.lead(chase)
	var seconds: int = CHASE_AT + int(clock)
	if part == ArmanFootage.Part.RIDE:
		seconds = LAST_SHOT_AT + int(into - starts[part])
	elif part != CHASE:
		seconds = FALLS_AT + floori(into - starts[ArmanFootage.Part.TAKEN])
	return "%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]


## The lines of a screen, now and then a band that rolls through, and darker edges behind the writing.
func _draw_vhs(picture: Rect2) -> void:
	for row: int in range(0, int(picture.size.y), 3):
		_view.draw_line(picture.position + Vector2(0, row), picture.position + Vector2(picture.size.x, row), Color(0, 0, 0, LINES), 1.0)
	var rolls: float = fmod(clock, BAND_EVERY) / BAND_SECONDS
	if rolls < 1.0:
		_view.draw_rect(Rect2(picture.position + Vector2(0, rolls * picture.size.y * 0.97), Vector2(picture.size.x, picture.size.y * 0.025)), Color(1, 1, 1, 0.07), true)
	var edge: float = picture.size.y * 0.1
	_view.draw_rect(Rect2(picture.position, Vector2(picture.size.x, edge)), Color(0, 0, 0, EDGE), true)
	_view.draw_rect(Rect2(picture.position + Vector2(0, picture.size.y - edge), Vector2(picture.size.x, edge)), Color(0, 0, 0, EDGE), true)
