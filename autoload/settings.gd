extends Node
## Player preferences, stored in user://settings.cfg (docs/TECH_ARCHITECTURE.md section 14).
## The pause menu changes them; apply() puts them to work.

enum VoiceMode { PUSH_TO_TALK, OPEN_MIC, OFF }
## Whether monsters hear the voice chat (docs/GDD.md section 9.8): not at all, at half the radius
## (the default), or at the full radius.
enum MicDetection { OFF, REDUCED, FULL }
## Graphics presets: what the picture costs. See the helpers below for what each one changes.
enum Quality { LOW, MEDIUM, HIGH }

## Emitted after apply(), so screens can follow the quality preset.
signal applied

const PATH: String = "user://settings.cfg"
const SECTION: String = "player"
const BUS_SFX: StringName = &"SFX"
const BUS_VOICE: StringName = &"Voice"
const BUS_MUSIC: StringName = &"Music"
const BUS_AMBIENCE: StringName = &"Ambience"

## The languages of the game and what each calls itself.
const LANGUAGES: Dictionary[String, String] = {"en": "English", "ru": "Русский"}
const FALLBACK_LANGUAGE: String = "en"

## The chosen language (a key of LANGUAGES); empty until the player picks one: the language of the system.
var language: String = ""
## Full screen or the size of the window (ScreenMode); empty until the player picks one.
var screen: String = ""
var field_of_view: float = 75.0
var mouse_sensitivity: float = 2.0
var invert_y: bool = false
var crouch_toggle: bool = true
var head_bob: bool = true
## 1.0 = on, 0.5 = reduced, 0.0 = off.
var camera_shake: float = 1.0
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
## Subtitle text size: 1.0 is normal.
var subtitle_size: float = 1.0
## Graphics preset (a Quality value kept as a number so the menu slider can change it).
var quality: int = Quality.MEDIUM

var screen_mode: ScreenMode = ScreenMode.new()

## What the system (or --language) asked for when the game started.
var _system_locale: String = ""
## The PS1 shader parameters this autoload has created.
var _shader_parameters: Dictionary[StringName, Variant] = {}

## Every setting kept in the file.
var _keys: PackedStringArray = [
	"language", "screen", "field_of_view", "mouse_sensitivity", "invert_y", "crouch_toggle", "head_bob", "camera_shake",
	"subtitles", "hints", "voice_mode", "voice_gate", "mic_detection", "volume_master", "volume_sfx",
	"volume_voice", "volume_music", "psx_effect", "psx_dither", "psx_vignette", "quality", "subtitle_size",
	"volume_ambience",
]


func _ready() -> void:
	_system_locale = TranslationServer.get_locale()
	ControlBindings.setup()
	load_from_disk()
	apply_language()
	apply()
	screen_mode.name = "ScreenMode"
	add_child(screen_mode)
	# The wind of the open maps: the shaders read two global parameters that this node keeps moving.
	add_child(WindField.new())


## The language the game speaks: the stored choice, else the system's, else English.
static func language_for(stored: String, system_locale: String) -> String:
	if LANGUAGES.has(stored):
		return stored
	var system_language: String = system_locale.left(2)
	return system_language if LANGUAGES.has(system_language) else FALLBACK_LANGUAGE


func current_language() -> String:
	return language_for(language, _system_locale)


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


func choose_screen(choice: String) -> void:
	if not ScreenMode.is_choice(choice):
		return
	screen = choice
	save()
	screen_mode.apply(choice)


## The wind the plants follow (WindField calls this every frame). `travel` is how far its waves have gone so far.
func set_wind(strength: float, direction: Vector2, travel: float) -> void:
	_set_shader(&"wind_strength", strength)
	_set_shader(&"wind_travel", travel)
	_set_shader(&"wind_dir", direction)


func load_from_disk() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(PATH) != OK:
		return
	for key: String in _keys:
		var value: Variant = config.get_value(SECTION, key, get(key))
		if typeof(value) == typeof(get(key)) or (value is int and get(key) is float):
			set(key, value)
	if not ScreenMode.is_choice(screen):
		screen = ""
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
	voice_mode = clampi(int(voice_mode), 0, VoiceMode.size() - 1) as VoiceMode
	quality = clampi(quality, Quality.LOW, Quality.HIGH)
	subtitle_size = clampf(subtitle_size if is_finite(subtitle_size) else 1.0, 0.8, 1.8)
	for key: String in ["volume_master", "volume_sfx", "volume_voice", "volume_music", "volume_ambience"]:
		set(key, clampf(float(get(key)), 0.0, 1.0))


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


## Writes every setting, keeping what other parts of the file hold.
func save() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	for key: String in _keys:
		config.set_value(SECTION, key, get(key))
	config.save(PATH)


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
	var psx: Dictionary[StringName, Variant] = PsxMaterial.globals_for(psx_effect)
	for parameter: StringName in psx:
		_set_shader(parameter, psx[parameter])
	_set_shader(&"psx_dither", 1.0 if psx_dither else 0.0)
	_set_shader(&"psx_vignette", 0.3 if psx_vignette else 0.0)
	set_wind(WindField.strength_now(), WindField.DIRECTION, WindField.travel_now())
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


## How many screen pixels make one picture pixel: the low preset draws fewer.
func render_shrink() -> int:
	return 3 if quality == Quality.LOW else 2


## Whether the flashlight casts shadows (the most expensive light of the game).
func flashlight_shadows() -> bool:
	return quality != Quality.LOW


## Whether the mist is drawn.
func fog_enabled() -> bool:
	return quality != Quality.LOW


## The value a PS1 shader parameter was last given (the renderer cannot be asked when headless).
func shader_value(parameter: StringName) -> Variant:
	return _shader_parameters.get(parameter)


func _set_shader(parameter: StringName, value: Variant) -> void:
	# The list of existing parameters can only be asked in the editor, so we remember our own.
	if not _shader_parameters.has(parameter):
		var kind: RenderingServer.GlobalShaderParameterType = (
			RenderingServer.GLOBAL_VAR_TYPE_VEC2 if value is Vector2 else RenderingServer.GLOBAL_VAR_TYPE_FLOAT
		)
		RenderingServer.global_shader_parameter_add(parameter, kind, value)
	else:
		RenderingServer.global_shader_parameter_set(parameter, value)
	_shader_parameters[parameter] = value
