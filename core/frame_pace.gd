class_name FramePace
extends Node
## How many pictures a second the game makes. A fast screen would have 240 of them, and the whole laptop works for that:
## heat, noise, an empty battery, for a picture nobody can tell from 60 or 120. Main makes one; a tool or a test that builds
## Main itself keeps the limit it asked for.

## Settings.frame_limit: a number of pictures, or one of these.
const NO_LIMIT: int = 0
const AS_THE_SCREEN: int = -1
const LIMITS: Array[int] = [30, 60, 120, 144, AS_THE_SCREEN, NO_LIMIT]
const NAMES: Array[String] = ["SET_LIMIT_30", "SET_LIMIT_60", "SET_LIMIT_120", "SET_LIMIT_144", "SET_LIMIT_SCREEN", "SET_LIMIT_NONE"]
## Words on a still picture need no more.
const IN_A_MENU: int = 60
const UNKNOWN_SCREEN: float = 60.0

## The screen is asked now and then: the window may be on another one.
const ASK_EVERY: float = 1.0

## What the world is shown in: hidden behind the main menu.
var world: Control
var _set: int = -1
var _screen: float = UNKNOWN_SCREEN
var _ask_in: float = 0.0


## The limit for Engine.max_fps (0: none). `screen` is how many pictures a second the screen shows.
static func cap(choice: int, is_menu: bool, screen: float) -> int:
	var limit: int = roundi(screen if screen > 1.0 else UNKNOWN_SCREEN) if choice == AS_THE_SCREEN else maxi(choice, 0)
	if is_menu:
		return IN_A_MENU if limit == NO_LIMIT else mini(limit, IN_A_MENU)
	return limit


static func is_choice(limit: int) -> bool:
	return LIMITS.has(limit)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.applied.connect(_follow_vsync)
	_follow_vsync()


## The mouse is free in every menu over the game; in the main menu there is no world.
func _process(delta: float) -> void:
	_ask_in -= delta
	if _ask_in <= 0.0:
		_ask_in = ASK_EVERY
		_screen = DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	# Behind the main menu and in the lobby there is no world: the picture is made again only when it has changed.
	OS.low_processor_usage_mode = world != null and not world.visible
	var is_menu: bool = Input.mouse_mode == Input.MOUSE_MODE_VISIBLE or (world != null and not world.visible)
	var wanted: int = cap(Settings.frame_limit, is_menu, _screen)
	if wanted != _set:
		_set = wanted
		Engine.max_fps = wanted


func _exit_tree() -> void:
	OS.low_processor_usage_mode = false


func _follow_vsync() -> void:
	var wanted: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED if Settings.vsync else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != wanted:
		DisplayServer.window_set_vsync_mode(wanted)
