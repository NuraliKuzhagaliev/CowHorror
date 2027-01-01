class_name StressFx
extends Node
## What the local player's stress looks and sounds like (StressDirector sends the number; the owner's spec):
##   below 30 %   nothing
##   30 to 70 %   a light shake of the view and a haze in the eyes
##   above 70 %   the player reels: the view sways, sees double, the edges of the screen throb with the pulse
## and a small bar on the HUD. The picture effect is stress_screen.gdshader over the world (under the HUD); the camera is
## moved after CameraFeel has placed it each frame (a later process priority), so the two never fight.
## `add_stress` asks the host for a fright of the player's own; `heart_attack` fires on the owner's peer.

signal heart_attack

## Whatever is in this group is a picture that must stay sharp (Arman's tape): the haze waits while it shows.
const SHARP_GROUP: StringName = &"sharp_picture"
## How much of the haze and the double vision is left while the eyes are clear, and how fast they clear (per second).
const CLEAR_LEFT: float = 0.15
const CLEARING: float = 2.0
## After CameraFeel (priority 0) has placed the camera this frame.
const LATE: int = 100
const SHAKE_METRES: float = 0.012
## From here on the eyes cloud over, and so much of the haze is there when panic begins.
const HAZE_FROM: float = 33.0
const HAZE_BEFORE_PANIC: float = 0.54
## Panic shivers through the view, it does not rock it like a boat: small and quick (a slow sway makes one sick, a quick
## one is one's own heart), in waves with quiet between them.
const SWAY_ROLL: float = deg_to_rad(1.2)
const SWAY_LIFT: float = 0.006
const SWAY_HZ: float = 0.9
const SWAY_WAVE: float = 3.6
## Heartbeats per minute: calm at the start of unease, racing at the top.
const BEAT_SLOW: float = 70.0
const BEAT_FAST: float = 150.0
## How fast the shown value follows the host's (per second), so that 10 updates a second do not step.
const FOLLOW: float = 4.0
## A heart that pounds after a death in a dream: how hard the edges of the picture throb (0..1) and how loud it is at least.
const POUNDING_THROB: float = 0.55
const POUNDING_DB: float = -9.0
## The HUD bar: size in pixels and the colours from calm to panic.
const BAR_SIZE: Vector2 = Vector2(150.0, 5.0)
## The bar's frame, and its colour while a snack shields the player (a cool blue, thicker, the caption blue too).
const FRAME_COLOUR: Color = Color(0.82, 0.78, 0.68, 0.5)
const SHIELD_COLOUR: Color = Color(0.45, 0.78, 1.0, 0.95)
const CAPTION_COLOUR: Color = Color(0.86, 0.82, 0.72, 0.9)
const CALM_COLOUR: Color = Color(0.82, 0.78, 0.68, 0.55)
const UNEASY_COLOUR: Color = Color(0.86, 0.6, 0.26, 0.8)
const PANIC_COLOUR: Color = Color(0.75, 0.08, 0.06, 0.95)

## A scene beats the heart itself (`FieldPresence`): this one is silent.
var is_heart_lent: bool = false
## The shown stress, 0 to 100 (follows StressDirector.own_value).
var shown: float = 0.0

var _screen: ColorRect
var _material: ShaderMaterial
var _bar: Control
var _fill: ColorRect
var _frame: ColorRect
var _label: Label
var _heart: AudioStreamPlayer
var _clock: float = 0.0
var _beat_phase: float = 0.0
var _beat_played: bool = false
var _clear_for: float = 0.0
var _dimness: float = 1.0
var _pounding: float = 0.0


func _ready() -> void:
	process_priority = LATE
	_build_heart()
	_attach.call_deferred()


## The parts that go into Main's screen and HUD (found by their place in Main; a test may have neither).
func _attach() -> void:
	var main: Node = get_parent().get_parent() if get_parent() != null else null
	var screen: Control = main.get_node_or_null(^"Screen") as Control if main != null else null
	if screen != null:
		_screen = ColorRect.new()
		_screen.name = "StressScreen"
		_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
		_material = ShaderMaterial.new()
		_material.shader = preload("res://game/stress/stress_screen.gdshader")
		_screen.material = _material
		_screen.visible = false
		screen.add_child(_screen)
	var hud: Control = main.get_node_or_null(^"UI/Hud") as Control if main != null else null
	if hud != null:
		_build_bar(hud)


## What happens now must be seen: for `seconds` hardly any haze is left (the heart, the shake and the bar go on).
func clear_eyes(seconds: float) -> void:
	_clear_for = maxf(_clear_for, seconds)


## Asks the host for a fright of this player's own (0 to 20).
func add_stress(amount: float) -> void:
	if StressDirector.current != null:
		StressDirector.current.request_stress.rpc_id(1, amount)


## The owner's peer: the heart gave out.
func on_heart_attack() -> void:
	heart_attack.emit()
	var player: Player = _own_player()
	if player != null:
		player.show_message("MSG_HEART_ATTACK")


## Haze (0..1) at a stress value: from a third of the bar up. All of it a tenth weaker than it was, only the very top is the
## same (the owner, 2027-01-01).
static func haze_of(value: float) -> float:
	return smoothstep(HAZE_FROM, StressMeter.PANIC_FROM, value) * HAZE_BEFORE_PANIC + panic_of(value) * (1.0 - HAZE_BEFORE_PANIC)


## Panic (0..1): above 70 %.
static func panic_of(value: float) -> float:
	return smoothstep(StressMeter.PANIC_FROM, StressMeter.MAXIMUM, value)


## The view's shake (metres either way) at a stress value: none below 30 %.
static func shake_of(value: float) -> float:
	return SHAKE_METRES * smoothstep(StressMeter.UNEASY_FROM, StressMeter.MAXIMUM, value)


## The heart rate (beats a minute) at a stress value.
static func beat_of(value: float) -> float:
	return lerpf(BEAT_SLOW, BEAT_FAST, clampf((value - StressMeter.UNEASY_FROM) / (StressMeter.MAXIMUM - StressMeter.UNEASY_FROM), 0.0, 1.0))


func _process(delta: float) -> void:
	var director: StressDirector = get_parent() as StressDirector
	var target: float = director.own_value if director != null and director.own_active else 0.0
	var player: Player = _own_player()
	if player == null or player.is_dead:
		target = 0.0
	shown = move_toward(shown, target, maxf(absf(target - shown), 1.0) * FOLLOW * delta)
	_clock += delta
	_clear_for = maxf(_clear_for - delta, 0.0)
	_dimness = move_toward(_dimness, CLEAR_LEFT if _clear_for > 0.0 else 1.0, CLEARING * delta)
	var beat: float = beat_of(shown)
	_beat_phase = fmod(_beat_phase + delta * beat / 60.0, 1.0)
	var throb: float = _throb(_beat_phase)
	_pounding = move_toward(_pounding, 1.0 if director != null and director.own_active and director.own_pounding else 0.0, delta)
	_update_screen(throb)
	_update_camera(player)
	_update_bar(director != null and director.own_active and player != null and not player.is_dead, throb, director != null and director.own_shielded)
	# While the farmer looks at them the heart is beaten elsewhere (`FarmerNerves`).
	if player == null or player.hiding.strain <= 0.0:
		_update_heart(throb)


## How strong the heartbeat is right now, 0..1 (tests and captures wait for a beat).
func throb_now() -> float:
	return _throb(_beat_phase)


## Two quick knocks per beat ("lub-dub"), 0..1.
static func _throb(phase: float) -> float:
	var first: float = exp(-pow((phase - 0.05) * 18.0, 2.0))
	var second: float = exp(-pow((phase - 0.28) * 20.0, 2.0)) * 0.7
	return clampf(first + second, 0.0, 1.0)


func _update_screen(throb: float) -> void:
	if _screen == null:
		return
	var haze: float = haze_of(shown) * _dimness
	var panic: float = panic_of(shown)
	_screen.visible = haze > 0.001 and get_tree().get_first_node_in_group(SHARP_GROUP) == null
	if not _screen.visible:
		return
	_material.set_shader_parameter(&"haze", haze)
	_material.set_shader_parameter(&"double_vision", panic * _dimness * (0.6 + 0.4 * sin(_clock * 0.6)))
	_material.set_shader_parameter(&"pulse", maxf(panic, POUNDING_THROB * _pounding) * throb)
	_material.set_shader_parameter(&"clock", _clock)


## Added on top of what CameraFeel set this frame (it sets the offsets and the roll anew every frame).
func _update_camera(player: Player) -> void:
	if player == null or player.is_dead or shown < StressMeter.UNEASY_FROM:
		return
	var camera: Camera3D = player.get_node_or_null(^"Head/Camera") as Camera3D
	# CameraFeel sets the offsets and the roll anew only while it runs (not while the players wait out a load): adding
	# to them then would pile up.
	if camera == null or not camera.current or not camera.can_process():
		return
	var amount: float = Settings.camera_shake
	var shake: float = shake_of(shown) * amount
	camera.h_offset += randf_range(-shake, shake)
	camera.v_offset += randf_range(-shake, shake)
	var panic: float = panic_of(shown) * amount
	if panic > 0.0:
		var wave: float = sway_wave(_clock) * panic
		camera.rotation.z += sin(_clock * TAU * SWAY_HZ) * SWAY_ROLL * wave
		camera.v_offset += sin(_clock * TAU * SWAY_HZ * 1.31 + 1.3) * SWAY_LIFT * wave


## How strong the shiver is now (0.15 to 1): it comes and goes.
static func sway_wave(time: float) -> float:
	return lerpf(0.15, 1.0, smoothstep(0.2, 0.9, 0.5 - 0.5 * cos(TAU * time / SWAY_WAVE)))


func _build_bar(hud: Control) -> void:
	_bar = Control.new()
	_bar.name = "StressBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.anchor_left = 0.025
	_bar.anchor_right = 0.025
	_bar.anchor_top = 0.955
	_bar.anchor_bottom = 0.955
	_bar.offset_right = BAR_SIZE.x
	_bar.offset_bottom = BAR_SIZE.y
	_bar.visible = false
	# A thin pale frame, so the empty bar still reads against the night.
	_frame = ColorRect.new()
	_frame.name = "Frame"
	_frame.color = FRAME_COLOUR
	_frame.position = Vector2(-1.0, -1.0)
	_frame.size = BAR_SIZE + Vector2(2.0, 2.0)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_frame)
	var back: ColorRect = ColorRect.new()
	back.name = "Back"
	back.color = Color(0.03, 0.03, 0.03, 0.85)
	back.size = BAR_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(back)
	_fill = ColorRect.new()
	_fill.name = "Fill"
	_fill.size = Vector2(0.0, BAR_SIZE.y)
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_fill)
	for mark: float in [StressMeter.UNEASY_FROM, StressMeter.PANIC_FROM]:
		var tick: ColorRect = ColorRect.new()
		tick.color = Color(0.0, 0.0, 0.0, 0.7)
		tick.size = Vector2(1.0, BAR_SIZE.y)
		tick.position = Vector2(BAR_SIZE.x * mark / StressMeter.MAXIMUM, 0.0)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.add_child(tick)
	_label = Label.new()
	_label.name = "Caption"
	_label.text = "HUD_STRESS"
	_label.position = Vector2(0.0, -22.0)
	_label.add_theme_font_size_override(&"font_size", 17)
	_label.add_theme_color_override(&"font_color", CAPTION_COLOUR)
	_label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_label)
	hud.add_child(_bar)


## The colour of the bar at a stress value.
static func bar_colour(value: float) -> Color:
	if value < StressMeter.UNEASY_FROM:
		return CALM_COLOUR
	if value <= StressMeter.PANIC_FROM:
		return CALM_COLOUR.lerp(UNEASY_COLOUR, (value - StressMeter.UNEASY_FROM) / (StressMeter.PANIC_FROM - StressMeter.UNEASY_FROM))
	return UNEASY_COLOUR.lerp(PANIC_COLOUR, panic_of(value))


func _update_bar(on: bool, throb: float, shielded: bool) -> void:
	if _bar == null:
		return
	_bar.visible = on
	if not on:
		return
	_frame.color = SHIELD_COLOUR if shielded else FRAME_COLOUR
	_frame.size = BAR_SIZE + (Vector2(4.0, 4.0) if shielded else Vector2(2.0, 2.0))
	_frame.position = Vector2(-2.0, -2.0) if shielded else Vector2(-1.0, -1.0)
	var caption: Color = SHIELD_COLOUR if shielded else CAPTION_COLOUR
	if _label.get_theme_color(&"font_color") != caption:
		_label.add_theme_color_override(&"font_color", caption)
	var colour: Color = bar_colour(shown)
	# At panic the bar beats with the heart.
	colour = colour.lightened(throb * panic_of(shown) * 0.35)
	_fill.color = colour
	_fill.size = Vector2(BAR_SIZE.x * shown / StressMeter.MAXIMUM, BAR_SIZE.y)


## A heartbeat of its own, made here (two low thumps), heard from unease up and loud in panic.
func _build_heart() -> void:
	_heart = AudioStreamPlayer.new()
	_heart.name = "Heartbeat"
	_heart.stream = heartbeat_sound()
	_heart.bus = AudioMix.SFX
	add_child(_heart)


func _update_heart(throb: float) -> void:
	if shown < StressMeter.UNEASY_FROM + 10.0 or is_heart_lent:
		_beat_played = false
		return
	# One thump at the start of every beat.
	if throb > 0.6 and not _beat_played:
		_beat_played = true
		_heart.volume_db = lerpf(-26.0, -6.0, clampf((shown - 40.0) / 60.0, 0.0, 1.0))
		_heart.volume_db = maxf(_heart.volume_db, lerpf(-26.0, POUNDING_DB, _pounding))
		_heart.play()
	elif throb < 0.2:
		_beat_played = false


## One heart knock: a short low thump with a quick fall (16-bit mono, 22 050 Hz).
static func heartbeat_sound() -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(rate * 0.18)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for index: int in count:
		var t: float = float(index) / rate
		var body: float = sin(TAU * lerpf(70.0, 42.0, t / 0.18) * t)
		var envelope: float = (1.0 - exp(-t * 400.0)) * exp(-t * 26.0)
		data.encode_s16(index * 2, int(clampf(body * envelope, -1.0, 1.0) * 26000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _own_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority():
			return player
	return null
