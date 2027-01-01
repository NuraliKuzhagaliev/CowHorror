class_name MenuSounds
extends Node
## What the menu on Arman's camcorder sounds like: the wheel ticks from line to line, a relay and the zoom go in and out of a page, a key goes
## down, the relay falls back when a line cannot be had, and the tape is pulled in when the evening begins. It works by what has
## happened on the screen, so the mouse, the keys and a pad all sound the same. A menu that has one does not click (`Main`).

const GROUP: StringName = &"menu_with_sounds"
const FOLDER: String = "res://assets/audio/sfx/menu/%s.ogg"
## Sound -> how many takes, its level (dB).
const SOUNDS: Dictionary[StringName, Vector2] = {
	&"move": Vector2(4, -2.0), &"open": Vector2(1, 0.0), &"back": Vector2(1, 0.0), &"choose": Vector2(1, 0.0), &"refuse": Vector2(1, 0.0),
	&"start": Vector2(1, 0.0),
}
## The wheel does not tick faster than this, however fast the mouse goes over the lines; and a menu that has just come up says nothing.
const TICK_EVERY: float = 0.055
const SETTLES_FOR: float = 0.25
const PITCH_SPREAD: float = 0.03

## Every sound so far, in order (tests).
var played: Array[StringName] = []

var _menu: Control
## The name of the button that leads out of it, back to where one came from.
var _way_out: String = ""
var _state: String = ""
var _depth: int = 0
var _has_moved: bool = false
var _is_pressed: bool = false
var _is_refused: bool = false
var _goes_out: bool = false
var _was_visible: bool = false
var _settles: float = SETTLES_FOR
var _ticked: float = 0.0
var _last_take: int = 0


## To be made before the menu has its buttons. The menu has its pages in `_screen` (`CameraPanel`); what else covers it is a visible PanelContainer.
static func create(menu: Control, way_out: String = "") -> MenuSounds:
	var made: MenuSounds = MenuSounds.new()
	made.name = "MenuSounds"
	made._menu = menu
	made._way_out = way_out
	menu.add_to_group(GROUP)
	menu.add_child(made)
	return made


## Whether this button belongs to a menu with sounds of its own.
static func has(button: Node) -> bool:
	var over: Node = button
	while over != null:
		if over.is_in_group(GROUP):
			return true
		over = over.get_parent()
	return false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_visible = _menu.visible
	get_viewport().gui_focus_changed.connect(_on_focus)
	get_tree().node_added.connect(_watch)
	_menu.visibility_changed.connect(_on_visibility)
	for node: Node in _menu.find_children("*", "BaseButton", true, false):
		_watch(node)


func _watch(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button != null and _menu.is_ancestor_of(button) and not button.button_down.is_connected(_on_down):
		button.button_down.connect(_on_down.bind(button))
		button.pressed.connect(func() -> void: _is_pressed = true)


## The key goes down before anything comes of it: by now it has to be known whether it leads out.
func _on_down(button: BaseButton) -> void:
	_goes_out = _way_out != "" and button.name == _way_out


func _on_focus(to: Control) -> void:
	_has_moved = _has_moved or to != null and _menu.is_ancestor_of(to)


func _input(event: InputEvent) -> void:
	if not _menu.is_visible_in_tree():
		return
	var at: Control = null
	if event.is_action_pressed(&"ui_accept"):
		at = get_viewport().gui_get_focus_owner()
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		at = get_viewport().gui_get_hovered_control()
	if at is BaseButton and (at as BaseButton).disabled and _menu.is_ancestor_of(at):
		_is_refused = true


## The menu is gone: the evening begins, or one has gone back out of it.
func _on_visibility() -> void:
	if _menu.visible == _was_visible:
		return
	_was_visible = _menu.visible
	_forget()
	if _menu.visible:
		_settles = SETTLES_FOR
	else:
		play(&"back" if _goes_out else &"start")


func _process(delta: float) -> void:
	_ticked += delta
	_settles -= delta
	if not _menu.is_visible_in_tree():
		return
	var state: String = _state_now()
	var depth: int = 0 if state == "main" else 1
	if _settles > 0.0:
		pass
	elif _is_refused:
		play(&"refuse")
	elif state != _state:
		play(&"open" if depth > 0 and depth >= _depth else &"back")
	elif _is_pressed:
		# In the page of addresses a key that leads nowhere had nothing to go by.
		play(&"refuse" if state == MainMenu.JOIN else &"choose")
	elif _has_moved and _ticked >= TICK_EVERY:
		play(&"move")
		_ticked = 0.0
	_state = state
	_depth = depth
	_forget()


func _forget() -> void:
	_has_moved = false
	_is_pressed = false
	_is_refused = false


func _state_now() -> String:
	for child: Node in _menu.get_children():
		if child is PanelContainer and (child as PanelContainer).visible:
			return child.get_class() + str(child.get_index())
	var screen: CameraPanel = _menu.get(&"_screen") as CameraPanel
	return screen.page if screen != null else "main"


func play(sound: StringName) -> void:
	played.append(sound)
	var of: Vector2 = SOUNDS[sound]
	var take: int = FootstepBank.pick(int(of.x), _last_take, randf()) if of.x > 1.0 else 0
	if take > 0:
		_last_take = take
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.name = "MenuSound"
	speaker.stream = load(FOLDER % (String(sound) if take == 0 else "%s_%d" % [sound, take])) as AudioStream
	speaker.bus = Settings.BUS_SFX
	speaker.volume_db = of.y
	speaker.pitch_scale = randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	speaker.process_mode = Node.PROCESS_MODE_ALWAYS
	speaker.finished.connect(speaker.queue_free)
	# Not in the menu: that is taken away while the last of it is still heard.
	get_tree().root.add_child.call_deferred(speaker)
	speaker.ready.connect(speaker.play)
