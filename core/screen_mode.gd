class_name ScreenMode
extends Node
## How the game sits on the player's screen: full screen, or a window of one of the usual sizes. The picture fills any of
## them: the world is drawn at about 640x360 and blown up, the interface is drawn sharp at the size of the window.
## A child of Settings; F11 and Alt+Enter switch between the full screen and the window.

signal changed

## What Settings.screen holds: "" (never chosen: the window as it opened), FULL, or "1920x1080".
const FULL: String = "full"
const SIZES: Array[Vector2i] = [
	Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160),
]
const DEFAULT_SIZE: Vector2i = Vector2i(1280, 720)
const SMALLEST: Vector2i = Vector2i(640, 360)
## The names players know, by height for the 16:9 sizes.
const NAMES: Dictionary[Vector2i, String] = {
	Vector2i(1280, 720): "HD", Vector2i(1920, 1080): "Full HD", Vector2i(2560, 1440): "2K", Vector2i(3840, 2160): "4K",
}


## The size in a stored choice, or (0, 0) when it is not one of ours.
static func size_of(choice: String) -> Vector2i:
	for size: Vector2i in SIZES:
		if choice == text_of(size):
			return size
	return Vector2i.ZERO


static func text_of(size: Vector2i) -> String:
	return "%dx%d" % [size.x, size.y]


static func is_choice(choice: String) -> bool:
	return choice == "" or choice == FULL or size_of(choice) != Vector2i.ZERO


## The windows that fit on a screen whose free part (without the taskbar) is `room`; the smallest always does.
static func sizes_for(room: Vector2i) -> Array[Vector2i]:
	var fitting: Array[Vector2i] = []
	for size: Vector2i in SIZES:
		if fitting.is_empty() or (size.x <= room.x and size.y <= room.y):
			fitting.append(size)
	return fitting


## "1920 x 1080 (Full HD)".
static func label_of(size: Vector2i) -> String:
	var text: String = "%d × %d" % [size.x, size.y]
	return "%s (%s)" % [text, NAMES[size]] if NAMES.has(size) else text


## False in tests without a window and in the game panel of the Godot editor, which the editor sizes by itself.
static func can_change() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor()


## The window to go back to from the full screen.
var _last_window: Vector2i = DEFAULT_SIZE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var window: Window = get_window()
	# Whole steps only (the project's old setting) left a black frame round 1280x720 on a Full HD screen.
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	window.min_size = SMALLEST


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or not can_change():
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		get_viewport().set_input_as_handled()
		Settings.choose_screen(text_of(_last_window) if is_full() else FULL)


func is_full() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func screen_size() -> Vector2i:
	return DisplayServer.screen_get_size(get_window().current_screen)


## The free part of the player's screen, without the taskbar and the title bar of a window.
func room() -> Vector2i:
	var free: Vector2i = DisplayServer.screen_get_usable_rect(get_window().current_screen).size
	# Only the title bar takes room: the side frames of Windows are invisible and may hang over the edge.
	if get_window().mode == Window.MODE_WINDOWED:
		free.y -= get_window().get_size_with_decorations().y - get_window().size.y
	return free


## Puts a choice to work; "" leaves the window alone.
func apply(choice: String) -> void:
	if not can_change() or choice == "" or not is_choice(choice):
		return
	var window: Window = get_window()
	if choice == FULL:
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		var wanted: Vector2i = size_of(choice)
		var fitting: Array[Vector2i] = sizes_for(room())
		# The file may come from a bigger screen.
		window.size = wanted if fitting.has(wanted) else fitting.back()
		window.move_to_center()
		_last_window = window.size
	changed.emit()
