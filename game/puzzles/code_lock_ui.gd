class_name CodeLockUi
extends CanvasLayer
## The keypad. Digits from the keyboard or the buttons; Enter sends, Backspace erases, Esc closes.

var _lock: CodeLock
var _player: Player
var _typed: String = ""

@onready var _display: Label = %Display
@onready var _note: Label = %Note


func setup(lock: CodeLock, player: Player) -> void:
	_lock = lock
	_player = player


func _ready() -> void:
	layer = 20
	_player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_to_group(PauseMenu.HAS_THE_MOUSE)
	for digit: int in 10:
		(%Pad.get_node("D%d" % digit) as Button).pressed.connect(_type.bind(str(digit)))
	(%Erase as Button).pressed.connect(_erase)
	(%Send as Button).pressed.connect(_send)
	(%Close as Button).pressed.connect(queue_free)
	_refresh()


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.input_locked = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if not is_instance_valid(_lock) or not is_instance_valid(_player):
		queue_free()
	elif _player.global_position.distance_to(_lock.global_position) > CodeLock.MAX_DISTANCE + 0.5:
		queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	if key.keycode >= KEY_0 and key.keycode <= KEY_9:
		_type(str(key.keycode - KEY_0))
	elif key.keycode >= KEY_KP_0 and key.keycode <= KEY_KP_9:
		_type(str(key.keycode - KEY_KP_0))
	elif key.keycode == KEY_BACKSPACE:
		_erase()
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_send()
	elif key.keycode == KEY_ESCAPE:
		queue_free()


func show_result(result: StringName) -> void:
	match result:
		&"solved":
			_note.text = tr("UI_CODE_OK")
			get_tree().create_timer(0.8, false).timeout.connect(queue_free)
		&"wrong":
			_note.text = tr("UI_CODE_WRONG")
			_typed = ""
		&"locked":
			_note.text = tr("UI_CODE_LOCKED")
			_typed = ""
	_refresh()


func _type(digit: String) -> void:
	if _typed.length() < _lock.digits:
		_typed += digit
		_note.text = ""
		_refresh()


func _erase() -> void:
	_typed = _typed.left(-1)
	_refresh()


func _send() -> void:
	if _typed.length() == _lock.digits:
		_lock.submit(_typed)


func _refresh() -> void:
	var shown: String = _typed
	for i: int in _lock.digits - _typed.length():
		shown += "_"
	_display.text = " ".join(shown.split(""))
