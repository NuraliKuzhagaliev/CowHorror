extends Node
## Player preferences, stored in user://settings.cfg (docs/TECH_ARCHITECTURE.md section 14).
## The full settings menu comes in Stage 17.

enum VoiceMode { PUSH_TO_TALK, OPEN_MIC, OFF }

const PATH: String = "user://settings.cfg"
const SECTION: String = "player"

var field_of_view: float = 75.0
var mouse_sensitivity: float = 2.0
var invert_y: bool = false
var crouch_toggle: bool = true
var head_bob: bool = true
## 1.0 = on, 0.5 = reduced, 0.0 = off.
var camera_shake: float = 1.0
## Subtitles for everything characters say.
var subtitles: bool = true
var voice_mode: VoiceMode = VoiceMode.PUSH_TO_TALK
## With an open mic, sound quieter than this is not sent (0 to 1).
var voice_gate: float = 0.02
## Whether monsters hear what the player says.
var mic_detection: bool = true


func _ready() -> void:
	load_from_disk()


func load_from_disk() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(PATH) != OK:
		return
	field_of_view = clampf(float(config.get_value(SECTION, "field_of_view", field_of_view)), 60.0, 100.0)
	mouse_sensitivity = clampf(
		float(config.get_value(SECTION, "mouse_sensitivity", mouse_sensitivity)), 0.1, 10.0
	)
	invert_y = bool(config.get_value(SECTION, "invert_y", invert_y))
	crouch_toggle = bool(config.get_value(SECTION, "crouch_toggle", crouch_toggle))
	head_bob = bool(config.get_value(SECTION, "head_bob", head_bob))
	camera_shake = clampf(float(config.get_value(SECTION, "camera_shake", camera_shake)), 0.0, 1.0)
	voice_mode = clampi(
		int(config.get_value(SECTION, "voice_mode", voice_mode)), 0, VoiceMode.size() - 1
	) as VoiceMode
	voice_gate = clampf(float(config.get_value(SECTION, "voice_gate", voice_gate)), 0.0, 0.5)
	mic_detection = bool(config.get_value(SECTION, "mic_detection", mic_detection))
	subtitles = bool(config.get_value(SECTION, "subtitles", subtitles))


## Keeps the voice choices made in the menu.
func save_voice() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(PATH)
	config.set_value(SECTION, "voice_mode", voice_mode)
	config.set_value(SECTION, "voice_gate", voice_gate)
	config.set_value(SECTION, "mic_detection", mic_detection)
	config.save(PATH)
