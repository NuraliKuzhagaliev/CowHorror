class_name PhoneScreen
extends CanvasLayer
## The button phone in use: its screen (`PhoneUi`) runs in a small viewport, is seen on the phone in the hand, and while the
## phone is before the face also exactly over its glass in the full picture, so that it can be read in any quality. The
## digits, the arrows, Enter, Backspace, Home and End are the keys of the phone then, and each is seen going in on it. The
## mouse (Settings.phone_control): with the arrows left is OK, right back, the wheel up and down; else it moves a big cursor
## of its own and presses the key under it. While a message is written the keyboard types into it. The feet are free
## otherwise. Q (the phone key) puts it away at once.
## Only on the owner's peer; `PocketLight` makes it.

const KEYBOARD: Dictionary[Key, StringName] = {
	KEY_UP: &"up", KEY_DOWN: &"down", KEY_LEFT: &"left", KEY_RIGHT: &"right", KEY_ENTER: &"ok", KEY_KP_ENTER: &"ok",
	KEY_BACKSPACE: &"soft_r", KEY_HOME: &"call", KEY_END: &"end", KEY_MINUS: &"star", KEY_KP_MULTIPLY: &"star",
	KEY_EQUAL: &"hash", KEY_KP_DIVIDE: &"hash",
}
const MOUSE: Dictionary[MouseButton, StringName] = {
	MOUSE_BUTTON_LEFT: &"ok", MOUSE_BUTTON_RIGHT: &"soft_r", MOUSE_BUTTON_WHEEL_UP: &"up", MOUSE_BUTTON_WHEEL_DOWN: &"down",
}
const PAD: Dictionary[JoyButton, StringName] = {
	JOY_BUTTON_DPAD_UP: &"up", JOY_BUTTON_DPAD_DOWN: &"down", JOY_BUTTON_DPAD_LEFT: &"left", JOY_BUTTON_DPAD_RIGHT: &"right",
	JOY_BUTTON_A: &"ok", JOY_BUTTON_B: &"soft_r", JOY_BUTTON_X: &"call",
}
## Held down, these go on.
const REPEATS: Array[StringName] = [&"up", &"down", &"left", &"right", &"soft_r"]
const PAD_CLOSES: JoyButton = JOY_BUTTON_RIGHT_SHOULDER
const VOLUME_DB: float = -12.0
const RADIO_DB: float = -16.0
const LOOK_EVERY_MSEC: int = 300
## The cursor goes so far for a movement of the mouse, for each point of its sensitivity, and starts beside the keys (shares
## of the picture).
const CURSOR_PACE: float = 0.5
const CURSOR_STARTS: Vector2 = Vector2(0.60, 0.66)

var ui: PhoneUi = PhoneUi.new()

var _light: PocketLight
var _live: SubViewport
var _glass: Polygon2D
var _cursor: PhoneCursor = PhoneCursor.new()
var _cursor_at: Vector2 = Vector2.INF
## The key the mouse button holds, or &"".
var _mouse_key: StringName = &""
var _loop: AudioStreamPlayer
## When the network is looked for next (ms).
var _look_again: int = 0


static func create(light: PocketLight) -> PhoneScreen:
	var made: PhoneScreen = PhoneScreen.new()
	made.name = "PhoneScreen"
	made._light = light
	# The world is drawn small; the letters of the phone are not.
	made.custom_viewport = light.get_tree().root
	light.add_child(made)
	return made


func _enter_tree() -> void:
	add_to_group(CutscenePlayer.HUD_GROUP)


func _ready() -> void:
	# Over the drawn world, under the HUD, the loading screen and the cards of the chapters.
	layer = 0
	visible = false
	_build()
	_light.shone.connect(_on_shone)
	_light.post.came.connect(_on_message)
	_light.post.came_from_home.connect(_on_message_from_home)
	ui.lamp_wanted.connect(_light.set_lamp)
	ui.sms_wanted.connect(_light.post.send)
	ui.pocket_wanted.connect(_light.shine.bind(PocketLight.Kind.NONE))
	ui.beeped.connect(_beep)
	ui.looped.connect(_play_loop)


func _build() -> void:
	_live = SubViewport.new()
	_live.name = "Live"
	_live.size = PhoneUi.SIZE
	_live.disable_3d = true
	_live.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# In the pocket nobody sees it: nothing is drawn then (_on_shone).
	ui.visible = false
	_live.add_child(ui)
	add_child(_live)
	_glass = Polygon2D.new()
	_glass.name = "Glass"
	_glass.texture = _live.get_texture()
	_glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var size_px: Vector2 = Vector2(PhoneUi.SIZE)
	_glass.uv = PackedVector2Array([Vector2.ZERO, Vector2(size_px.x, 0.0), size_px, Vector2(0.0, size_px.y)])
	_glass.visible = false
	add_child(_glass)
	_cursor.visible = false
	add_child(_cursor)
	_loop = AudioStreamPlayer.new()
	_loop.name = "Loop"
	_loop.bus = AudioMix.SFX
	add_child(_loop)


func _on_shone(kind: PocketLight.Kind) -> void:
	var is_out: bool = kind == PocketLight.Kind.PHONE
	HudCurtain.put(self, is_out)
	ui.is_lamp_on = _light.is_lamp_on
	ui.visible = is_out
	_live.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_out else SubViewport.UPDATE_DISABLED
	if is_out:
		ui.memory = PhoneMemory.of(_light.player.character)
		_look_for_a_network()
	else:
		_glass.visible = false
	if not _light.is_reading:
		ui.rest()
		_let_go()
	elif ui.memory.unanswered != null:
		# Their friend at home: it was all still there an hour ago.
		ui.open(PhoneUnsent.to(ui.memory.unanswered))
		ui.memory.unanswered = null


func _process(_delta: float) -> void:
	_take_the_keys()
	if _light.kind != PocketLight.Kind.PHONE:
		return
	if GameClock.msec() >= _look_again:
		_look_for_a_network()
	var radio: PhoneRadio = _light.radio
	ui.radio_state = PhoneUi.RadioState.TALKS if radio.is_on_air else \
		(PhoneUi.RadioState.HEARS if radio.is_receiving() else PhoneUi.RadioState.SILENT)
	var look: PhoneLook = _light.look()
	if look != null:
		look.set_picture(_live.get_texture())
	_glass.visible = look != null and _light.player.camera().current and _light.lift >= 1.0 and _light.player.animator.torch_in_hand()
	if _glass.visible:
		_glass.polygon = _over_the_glass(look.nod())
	_show_cursor(look)


## While a message is written every key of the keyboard is a letter: nobody walks or opens a door with it.
func _take_the_keys() -> void:
	var player: Player = _light.player
	if is_typing():
		player.key_owner = self
	elif player.key_owner == self:
		player.key_owner = null


func _exit_tree() -> void:
	if is_instance_valid(_light) and is_instance_valid(_light.player) and _light.player.key_owner == self:
		_light.player.key_owner = null


func is_typing() -> bool:
	return _light.is_reading and ui.top() is PhoneMail.Write


# ---- the mouse on the keys ---------------------------------------------------------------------------------

func uses_cursor() -> bool:
	return Settings.phone_control == Settings.PHONE_MOUSE


func _show_cursor(look: PhoneLook) -> void:
	if not uses_cursor() or not _glass.visible:
		_cursor.visible = false
		_cursor_at = Vector2.INF
		if look != null:
			look.keys.pointed = &""
		return
	var window: Vector2 = get_tree().root.get_visible_rect().size
	if not _cursor_at.is_finite():
		_cursor_at = window * CURSOR_STARTS
	_cursor_at = _cursor_at.clamp(Vector2.ZERO, window)
	look.keys.pointed = key_under(_cursor_at)
	_cursor.show_at(_cursor_at.floor(), look.keys.pointed != &"", _mouse_key != &"")


## The key of the phone at this point of the window, or &"".
func key_under(at: Vector2) -> StringName:
	var look: PhoneLook = _light.look()
	if look == null:
		return &""
	var small: Viewport = _light.player.camera().get_viewport()
	var frame: SubViewportContainer = small.get_parent() as SubViewportContainer
	var size: Vector2 = frame.size if frame != null else small.get_visible_rect().size
	if frame != null:
		at = frame.get_global_transform().affine_inverse() * at
	return look.key_at(PhonePose.on_the_keys(at, size, _light.player.animator.phone_angle))


## True when the event was the cursor's.
func _use_the_mouse(event: InputEvent) -> bool:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if _cursor_at.is_finite():
			_cursor_at += motion.screen_relative * Settings.mouse_sensitivity * CURSOR_PACE
		return true
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	_release(_mouse_key)
	_mouse_key = key_under(_cursor_at) if button.pressed and _cursor_at.is_finite() else &""
	press(_mouse_key)
	return true


func _look_for_a_network() -> void:
	_look_again = GameClock.msec() + LOOK_EVERY_MSEC
	ui.bars = 4 if PocketLight.finds_network(_light.player) else 0


## Where the glass of the phone is in the full picture.
func _over_the_glass(nod: Transform3D) -> PackedVector2Array:
	# The phone is drawn with its own angle of view and stays before the eyes, whatever shakes the camera.
	var small: Viewport = _light.player.camera().get_viewport()
	var frame: SubViewportContainer = small.get_parent() as SubViewportContainer
	if frame == null:
		return PhonePose.glass_in(small.get_visible_rect().size, _light.player.animator.phone_angle, nod)
	return frame.get_global_transform() * PhonePose.glass_in(frame.size, _light.player.animator.phone_angle, nod)


# ---- its keys ----------------------------------------------------------------------------------------------

## Before anything else hears of them: while the phone is before the face a digit is not a place on the belt.
func _input(event: InputEvent) -> void:
	if not visible or not _light.is_reading or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null and button.button_index == PAD_CLOSES and button.pressed:
		_light.shine(PocketLight.Kind.NONE)
		get_viewport().set_input_as_handled()
		return
	if _type(event) or (uses_cursor() and _use_the_mouse(event)):
		get_viewport().set_input_as_handled()
		return
	var name_of_key: StringName = key_of(event)
	if name_of_key == &"":
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and (not event.is_echo() or REPEATS.has(name_of_key)):
		press(name_of_key)
	elif not event.is_pressed():
		_release(name_of_key)


## A letter for the message that is being written. True when the event was one.
func _type(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or not is_typing() or key.alt_pressed or key.ctrl_pressed or KEYBOARD.has(key.physical_keycode):
		return false
	if not key.pressed:
		# The release of a letter carries no sign: whichever key of the phone is in comes out.
		_let_go()
		return false
	var sign: String = char(key.unicode) if key.unicode >= 32 else ""
	if sign == "" or not ui.type_sign(sign):
		return false
	var look: PhoneLook = _light.look()
	if look != null and not key.echo:
		look.keys.down(PhoneMail.Write.key_with(sign))
	return true


## The key of the phone this event is, or &"" when it is not the phone's (walking, the radio, the pause).
static func key_of(event: InputEvent) -> StringName:
	var key: InputEventKey = event as InputEventKey
	if key != null and not key.alt_pressed and not key.ctrl_pressed:
		var digit: int = digit_of(key.physical_keycode)
		return StringName(str(digit)) if digit >= 0 else KEYBOARD.get(key.physical_keycode, &"")
	if event is InputEventMouseButton:
		return MOUSE.get((event as InputEventMouseButton).button_index, &"")
	if event is InputEventJoypadButton:
		return PAD.get((event as InputEventJoypadButton).button_index, &"")
	return &""


static func digit_of(code: Key) -> int:
	if code >= KEY_0 and code <= KEY_9:
		return code - KEY_0
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return code - KEY_KP_0
	return -1


## A key of the phone goes down, and stays in until it is let go.
func press(name_of_key: StringName) -> void:
	if name_of_key == &"":
		return
	var look: PhoneLook = _light.look()
	if look != null:
		look.keys.down(name_of_key)
	ui.press(name_of_key)


func _release(name_of_key: StringName) -> void:
	var look: PhoneLook = _light.look()
	if look != null:
		look.keys.up(name_of_key)


func _let_go() -> void:
	_mouse_key = &""
	var look: PhoneLook = _light.look()
	if look != null:
		look.keys.let_go()


# ---- what it says ------------------------------------------------------------------------------------------

func _on_message(character: int, words: String) -> void:
	ui.memory = PhoneMemory.of(_light.player.character)
	ui.receive(character, words)
	_beep("gsm_buzz")
	_beep("phone_sms")
	if not _light.is_reading:
		_light.player.show_message("PHONE_NEW_MESSAGE")


## From somebody who is not here: who it is and what they write is on the screen at once, the phone need not come out.
func _on_message_from_home(character: int, key: String) -> void:
	ui.memory = PhoneMemory.of(_light.player.character)
	ui.receive(character, key, true)
	_beep("gsm_buzz")
	_beep("phone_sms")
	if not _light.is_reading:
		_light.player.show_message(tr("AF_CAME") % [tr(PlayerRegistry.CHARACTERS[character]), tr(key)])


func _beep(sound: String) -> void:
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = ItemSounds.stream(sound)
	speaker.bus = AudioMix.SFX
	speaker.volume_db = VOLUME_DB
	add_child(speaker)
	speaker.finished.connect(speaker.queue_free)
	speaker.play()


func _play_loop(sound: String) -> void:
	_loop.stop()
	if sound != "":
		_loop.stream = ItemSounds.looped(sound)
		_loop.volume_db = RADIO_DB if sound.begins_with("radio") else VOLUME_DB
		_loop.play()
