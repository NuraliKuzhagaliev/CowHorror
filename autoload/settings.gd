extends Node
## Player preferences, stored in user://settings.cfg (docs/TECH_ARCHITECTURE.md section 14).
## The pause menu changes them; apply() puts them to work.

enum VoiceMode { PUSH_TO_TALK, OPEN_MIC, OFF }
## Whether monsters hear the voice chat (docs/GDD.md section 9.8): not at all, at half the radius
## (the default), or at the full radius.
enum MicDetection { OFF, REDUCED, FULL }
## The graphics levels: what the picture costs. What each one changes stands in one table, GraphicsLevels.
enum Quality { VERY_LOW, LOW, MEDIUM, HIGH }
## How the world's small picture fills the window: hard pixels (the default), or smooth by FSR 2 (WorldPicture).
enum Picture { PIXELS, SMOOTH }
## How hard the scares hit: as they were made, or with a smaller face, further off and quieter. The way through the game is
## the same (docs/SCARES.md).
enum Scares { FULL, SOFT }

## Emitted after apply(), so screens can follow the quality preset.
signal applied

const PATH: String = "user://settings.cfg"
## What a test run uses in place of PATH: the tests press every button of the menu, "Clean" too, and save what it did.
const TEST_PATH: String = "user://settings_test.cfg"
const SECTION: String = "player"
const BUS_SFX: StringName = &"SFX"
const BUS_VOICE: StringName = &"Voice"
const BUS_MUSIC: StringName = &"Music"
const BUS_AMBIENCE: StringName = &"Ambience"

## The languages of the game and what each calls itself.
const LANGUAGES: Dictionary[String, String] = {"en": "English", "ru": "Русский"}
const FALLBACK_LANGUAGE: String = "en"
## The darkest and the brightest a player may choose.
const BRIGHTNESS: Vector2 = Vector2(0.8, 1.6)
## How the button phone is used: with the arrows and the digits, or with a cursor on its keys.
const PHONE_ARROWS: String = "arrows"
const PHONE_MOUSE: String = "mouse"
const PHONE_CONTROLS: Array[String] = [PHONE_ARROWS, PHONE_MOUSE]
## How the file is to be read. 1 (or no number): `quality` counted from Low, there was no Very low below it.
const VERSION: int = 2
const VERSION_KEY: String = "settings_version"

## The chosen language (a key of LANGUAGES); empty until the player picks one: English.
var language: String = ""
## Full screen or the size of the window (ScreenMode); empty until the player picks one.
var screen: String = ""
var field_of_view: float = 75.0
var mouse_sensitivity: float = 2.0
var invert_y: bool = false
var crouch_toggle: bool = true
## One of PHONE_CONTROLS.
var phone_control: String = PHONE_ARROWS
var head_bob: bool = true
## 1.0 = on, 0.5 = reduced, 0.0 = off.
var camera_shake: float = 1.0
## A Scares value kept as a number.
var scares: int = Scares.FULL
## Subtitles for everything characters say.
var subtitles: bool = true
## Hint ladder (docs/GDD.md section 12): the team is nudged when stuck.
var hints: bool = true
var voice_mode: VoiceMode = VoiceMode.PUSH_TO_TALK
## With an open mic, sound quieter than this is not sent (0 to 1).
var voice_gate: float = 0.02
## Whether monsters hear what the player says. The file once held a bool under this name.
var mic_detection: MicDetection = MicDetection.REDUCED
## Volumes from 0 to 1.
var volume_master: float = 1.0
var volume_sfx: float = 1.0
var volume_voice: float = 1.0
var volume_music: float = 1.0
var volume_ambience: float = 1.0
## PS1 look: how much vertices jitter and textures warp (PsxMaterial.globals_for), then switches.
## The shaders read them as global parameters (psx_*).
var psx_effect: PsxMaterial.Effect = PsxMaterial.Effect.DEFAULT
var psx_dither: bool = true
var psx_vignette: bool = true
## How bright this player's screen shows the dark (a gamma): 1.0 is the picture as it was made.
var brightness: float = 1.0
## The screen that asks for it has been seen (BrightnessScreen).
var brightness_seen: bool = false
## Subtitle text size: 1.0 is normal.
var subtitle_size: float = 1.0
## Graphics level (a Quality value kept as a number, the place in the list of the menu).
var quality: int = Quality.MEDIUM
## A Picture value kept as a number. What is really shown says is_smooth().
var picture: int = Picture.PIXELS
## At most so many pictures a second (one of FramePace.LIMITS).
var frame_limit: int = 60
## The screen shows only whole pictures.
var vsync: bool = true
## The number of pictures a second in the corner.
var show_fps: bool = false

var screen_mode: ScreenMode = ScreenMode.new()

## The PS1 shader parameters this autoload has created.
var _shader_parameters: Dictionary[StringName, Variant] = {}

## Every setting kept in the file.
var _keys: PackedStringArray = [
	"language", "screen", "field_of_view", "mouse_sensitivity", "invert_y", "crouch_toggle", "head_bob", "camera_shake",
	"subtitles", "hints", "voice_mode", "voice_gate", "mic_detection", "volume_master", "volume_sfx",
	"volume_voice", "volume_music", "psx_effect", "psx_dither", "psx_vignette", "quality", "subtitle_size",
	"volume_ambience", "brightness", "brightness_seen", "phone_control", "frame_limit", "vsync", "show_fps",
	"picture", "scares",
]


func _ready() -> void:
	ControlBindings.setup()
	load_from_disk()
	apply_language()
	apply()
	screen_mode.name = "ScreenMode"
	add_child(screen_mode)
	# The wind of the open maps: the shaders read two global parameters that this node keeps moving.
	add_child(WindField.new())
	add_child(ShaderClock.new())


## The language the game speaks: the player's stored choice, else English (the owner, 2026-12-22), whatever
## the system speaks.
static func language_for(stored: String) -> String:
	return stored if LANGUAGES.has(stored) else FALLBACK_LANGUAGE


func current_language() -> String:
	return language_for(language)


## Everything on screen changes at once: controls translate their keys again, the rest listens to
## NOTIFICATION_TRANSLATION_CHANGED. Only this player's copy of the game: keys go over the network, never words.
func choose_language(code: String) -> void:
	if not LANGUAGES.has(code):
		return
	language = code
	apply_language()
	save()


## Not a part of apply(): moving a volume slider must not undo a language set by a test or a capture tool.
func apply_language() -> void:
	TranslationServer.set_locale(current_language())


## The slider of BrightnessScreen: seen at once, kept with the next save().
func set_brightness(value: float) -> void:
	brightness = clampf(value if is_finite(value) else 1.0, BRIGHTNESS.x, BRIGHTNESS.y)
	set_shader(&"psx_gamma", brightness)


func choose_screen(choice: String) -> void:
	if not ScreenMode.is_choice(choice):
		return
	screen = choice
	save()
	screen_mode.apply(choice)


## The wind the plants follow (WindField calls this every frame). `travel` is how far its waves have gone so far.
func set_wind(strength: float, direction: Vector2, travel: float) -> void:
	set_shader(&"wind_strength", strength)
	set_shader(&"wind_travel", travel)
	set_shader(&"wind_dir", direction)


func load_from_disk() -> void:
	var config: ConfigFile = ConfigFile.new()
	var is_there: bool = config.load(path()) == OK
	if not is_there or not config.has_section_key(SECTION, "quality"):
		# Nobody has chosen yet: this computer's card does. From the first change of any setting on it stands in the file.
		quality = GraphicsLevels.for_card(RenderingServer.get_video_adapter_type())
	if not is_there:
		return
	for key: String in _keys:
		var value: Variant = config.get_value(SECTION, key, get(key))
		if typeof(value) == typeof(get(key)) or (value is int and get(key) is float):
			set(key, value)
	if not ScreenMode.is_choice(screen):
		screen = ""
	if not PHONE_CONTROLS.has(phone_control):
		phone_control = PHONE_ARROWS
	mic_detection = migrate_mic_detection(config.get_value(SECTION, "mic_detection", mic_detection))
	var stored_effect: Variant = config.get_value(SECTION, "psx_effect") if config.has_section_key(SECTION, "psx_effect") else null
	psx_effect = migrate_psx_effect(stored_effect, config.get_value(SECTION, "psx_jitter", 1.0), config.get_value(SECTION, "psx_affine", true))
	for key: String in ["field_of_view", "mouse_sensitivity", "camera_shake", "voice_gate", "volume_master", "volume_sfx", "volume_voice", "volume_music", "volume_ambience"]:
		if not is_finite(float(get(key))):
			set(key, 1.0 if key.begins_with("volume") else 75.0 if key == "field_of_view" else 2.0 if key == "mouse_sensitivity" else 0.02 if key == "voice_gate" else 1.0)
	field_of_view = clampf(field_of_view, 60.0, 100.0)
	mouse_sensitivity = clampf(mouse_sensitivity, 0.1, 10.0)
	camera_shake = clampf(camera_shake, 0.0, 1.0)
	voice_gate = clampf(voice_gate, 0.0, 0.5)
	brightness = clampf(brightness if is_finite(brightness) else 1.0, BRIGHTNESS.x, BRIGHTNESS.y)
	voice_mode = clampi(int(voice_mode), 0, VoiceMode.size() - 1) as VoiceMode
	if config.has_section_key(SECTION, "quality"):
		quality = migrate_quality(quality, config.get_value(SECTION, VERSION_KEY, 1))
	if picture != Picture.SMOOTH:
		picture = Picture.PIXELS
	if scares != Scares.SOFT:
		scares = Scares.FULL
	if not FramePace.is_choice(frame_limit):
		frame_limit = 60
	subtitle_size = clampf(subtitle_size if is_finite(subtitle_size) else 1.0, 0.8, 1.8)
	for key: String in ["volume_master", "volume_sfx", "volume_voice", "volume_music", "volume_ambience"]:
		set(key, clampf(float(get(key)), 0.0, 1.0))


## The stored number of the graphics level as one of today's. Files from before there was a Very low counted Low as 0.
static func migrate_quality(stored: int, version: Variant) -> int:
	var is_old: bool = not version is int or int(version) < 2
	return clampi(stored + 1 if is_old else stored, Quality.LOW if is_old else Quality.VERY_LOW, Quality.HIGH)


## The stored value of the mic detection setting as an enum. Old files hold a bool: on was the
## only way to be heard, so it becomes the new default (Reduced), off stays Off. Anything else
## unknown becomes the default.
static func migrate_mic_detection(stored: Variant) -> MicDetection:
	if stored is bool:
		return MicDetection.REDUCED if stored else MicDetection.OFF
	if stored is int and int(stored) >= MicDetection.OFF and int(stored) <= MicDetection.FULL:
		return int(stored) as MicDetection
	return MicDetection.REDUCED


## The stored "PS1 effect" as an Effect. Files from before it held a jitter slider (0 / 0.5 / 1)
## and a texture warp switch: jitter off stays off, half jitter or the warp switched off becomes
## weak, anything else the default.
static func migrate_psx_effect(stored: Variant, old_jitter: Variant, old_affine: Variant = true) -> PsxMaterial.Effect:
	if stored is int and int(stored) >= PsxMaterial.Effect.OFF and int(stored) <= PsxMaterial.Effect.STRONG:
		return int(stored) as PsxMaterial.Effect
	if stored == null and (old_jitter is float or old_jitter is int):
		if float(old_jitter) <= 0.0:
			return PsxMaterial.Effect.OFF
		if float(old_jitter) < 1.0 or (old_affine is bool and not old_affine):
			return PsxMaterial.Effect.WEAK
	return PsxMaterial.Effect.DEFAULT


static func path() -> String:
	return TEST_PATH if SaveData.is_test_run(OS.get_cmdline_args()) else PATH


## Writes every setting, keeping what other parts of the file hold.
func save() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(path())
	for key: String in _keys:
		config.set_value(SECTION, key, get(key))
	config.set_value(SECTION, VERSION_KEY, VERSION)
	config.save(path())


## Kept for the temporary development menu.
func save_voice() -> void:
	save()


## Puts the volumes and the PS1 switches to work. The buses, their effects and base levels are AudioMix's.
func apply() -> void:
	AudioMix.ensure_buses()
	AudioMix.set_volume(AudioMix.MASTER, volume_master)
	AudioMix.set_volume(BUS_SFX, volume_sfx)
	AudioMix.set_volume(BUS_VOICE, volume_voice)
	AudioMix.set_volume(BUS_MUSIC, volume_music)
	AudioMix.set_volume(BUS_AMBIENCE, volume_ambience)
	AudioMix.set_volume(AudioMix.HUM, 1.0)
	AudioMix.set_volume(AudioMix.SCARE, volume_sfx)
	var psx: Dictionary[StringName, Variant] = PsxMaterial.globals_for(psx_effect)
	if is_smooth():
		psx.merge(PsxMaterial.UNSNAPPED, true)
	for parameter: StringName in psx:
		set_shader(parameter, psx[parameter])
	set_shader(&"psx_dither", 1.0 if psx_dither else 0.0)
	set_shader(&"psx_vignette", 0.3 if psx_vignette else 0.0)
	set_shader(&"psx_gamma", brightness)
	set_wind(WindField.strength_now(), WindField.DIRECTION, WindField.travel_now())
	if not _shader_parameters.has(RoomLight.TABLE):
		# The shaders of the world read the rooms of the level (RoomLight): there are none until a level names them.
		set_shader(RoomLight.TABLE, RoomLight.empty_table())
		for parameter: StringName in RoomLight.NUMBERS:
			set_shader(parameter, 0.0)
	applied.emit()


## The "Clean" accessibility preset: no dither, vignette, wobble, shake or head bob.
func apply_clean_preset() -> void:
	psx_effect = PsxMaterial.Effect.OFF
	psx_dither = false
	psx_vignette = false
	camera_shake = 0.0
	head_bob = false
	subtitles = true
	subtitle_size = 1.4
	apply()
	save()


## What the chosen level says about one thing (GraphicsLevels).
func _level(what: StringName) -> Variant:
	return GraphicsLevels.value(quality, what)


## Whether the scares are to be soft on this machine.
func soft_scares() -> bool:
	return scares == Scares.SOFT


## How many screen pixels make one picture pixel: the low levels draw fewer.
func render_shrink() -> int:
	return WorldPicture.shrink_for(_level(GraphicsLevels.SHRINK), is_smooth())


## Whether the smooth picture is chosen and this computer can show it. Where it cannot, the pixels stay.
func is_smooth() -> bool:
	return picture == Picture.SMOOTH and WorldPicture.can_be_smooth()


## How many pixels of the world's finished picture one drawn pixel covers: noise laid over it keeps its grain.
func world_grain() -> int:
	return render_shrink() if is_smooth() else 1


## Whether the flashlight casts shadows (the most expensive light of the game).
func flashlight_shadows() -> bool:
	return _level(GraphicsLevels.FRIENDS_SHADOWS)


## One's own torch always casts them: without shadows the renderer leaves out the picture of its lens too (TorchBeam).
func own_torch_shadow() -> bool:
	return true


## How many lamps of the map cast shadows at once (LampShadows).
func lamp_shadows() -> int:
	return _level(GraphicsLevels.LAMP_SHADOWS)


## Whether a street lamp may be one of them. The low levels pay only for a bulb in a room, whose shade keeps the walls
## dark, and for the lamps of the story: without their shadows nothing frightens indoors.
func street_lamp_shadows() -> bool:
	return _level(GraphicsLevels.STREET_SHADOWS)


## The side of the picture all the shadows of lamps and torches share (pixels), for the viewport of the world.
func shadow_atlas() -> int:
	return _level(GraphicsLevels.SHADOW_ATLAS)


## The same for the sun or the moon, which have one of their own.
func sun_atlas() -> int:
	return _level(GraphicsLevels.SUN_ATLAS)


## Whether the mist is drawn.
func fog_enabled() -> bool:
	return _level(GraphicsLevels.MIST)


## How many specks of dust hang in a light (AirDust).
func dust_specks() -> int:
	return _level(GraphicsLevels.SPECKS)


## How far small things of the town are drawn (metres, 0: as far as anything; TownDetail).
func detail_reach() -> float:
	return _level(GraphicsLevels.DETAIL)


## The value a PS1 shader parameter was last given (the renderer cannot be asked when headless).
func shader_value(parameter: StringName) -> Variant:
	return _shader_parameters.get(parameter)


## Gives all shaders of the game one value (a number, a pair or a texture). It is made the first time.
func set_shader(parameter: StringName, value: Variant) -> void:
	# The list of existing parameters can only be asked in the editor, so we remember our own.
	if not _shader_parameters.has(parameter):
		var kind: RenderingServer.GlobalShaderParameterType = RenderingServer.GLOBAL_VAR_TYPE_FLOAT
		if value is Vector2:
			kind = RenderingServer.GLOBAL_VAR_TYPE_VEC2
		elif value is Texture2D:
			kind = RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D
		RenderingServer.global_shader_parameter_add(parameter, kind, value)
	else:
		RenderingServer.global_shader_parameter_set(parameter, value)
	_shader_parameters[parameter] = value
