extends Node
## Player preferences, stored in user://settings.cfg (docs/TECH_ARCHITECTURE.md section 14).
## Only what Stage 1 uses; the settings menu comes in Stage 17.

const PATH: String = "user://settings.cfg"
const SECTION: String = "player"

var field_of_view: float = 75.0
var mouse_sensitivity: float = 2.0
var invert_y: bool = false
var crouch_toggle: bool = true
var head_bob: bool = true
## 1.0 = on, 0.5 = reduced, 0.0 = off.
var camera_shake: float = 1.0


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
