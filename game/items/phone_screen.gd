class_name PhoneScreen
extends CanvasLayer
## The button phone in use: its screen (`PhoneUi`) runs in a small viewport, is seen on the phone in the hand, and while the
## phone is before the face also exactly over its glass in the full picture, so that it can be read in any quality. The
## digits, the arrows, Enter, Backspace, Home and End are the keys of the phone then, and the mouse: left OK, right back,
## the wheel up and down. The feet are free. Q (the phone key) puts it away at once.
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

var ui: PhoneUi = PhoneUi.new()

var _light: PocketLight
var _live: SubViewport
var _glass: Polygon2D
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
	_loop = AudioStreamPlayer.new()
	_loop.name = "Loop"
	_loop.bus = AudioMix.SFX
	add_child(_loop)


func _on_shone(kind: PocketLight.Kind) -> void:
	visible = kind == PocketLight.Kind.PHONE
	ui.is_lamp_on = _light.is_lamp_on
	_live.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	if visible:
		ui.memory = PhoneMemory.of(_light.player.character)
		_look_for_a_network()
	else:
		_glass.visible = false
	if not _light.is_reading:
		ui.rest()


func _process(_delta: float) -> void:
	if _light.kind != PocketLight.Kind.PHONE:
		return
	if Time.get_ticks_msec() >= _look_again:
		_look_for_a_network()
	var radio: PhoneRadio = _light.radio
	ui.radio_state = PhoneUi.RadioState.TALKS if radio.is_on_air else \
		(PhoneUi.RadioState.HEARS if radio.is_receiving() else PhoneUi.RadioState.SILENT)
	var look: PhoneLook = _light.look()
	if look != null:
		look.set_picture(_live.get_texture())
	_glass.visible = look != null and _light.player.camera().current and _light.lift >= 1.0 and _light.player.animator.torch_in_hand()
	if _glass.visible:
		_glass.polygon = _over_the_glass()


func _look_for_a_network() -> void:
	_look_again = Time.get_ticks_msec() + LOOK_EVERY_MSEC
	ui.bars = 4 if PocketLight.finds_network(_light.player) else 0


## Where the glass of the phone is in the full picture.
func _over_the_glass() -> PackedVector2Array:
	var eyes: Camera3D = _light.player.camera()
	var small: Viewport = eyes.get_viewport()
	var frame: SubViewportContainer = small.get_parent() as SubViewportContainer
	var to_full: Transform2D = Transform2D.IDENTITY
	if frame != null:
		to_full = frame.get_global_transform() * Transform2D(0.0, frame.size / Vector2((small as SubViewport).size), 0.0, Vector2.ZERO)
	var corners: PackedVector2Array = []
	for corner: Vector3 in PhonePose.glass_corners():
		corners.append(to_full * eyes.unproject_position(eyes.global_transform * corner))
	return corners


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
	var name_of_key: StringName = key_of(event)
	if name_of_key == &"":
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and (not event.is_echo() or REPEATS.has(name_of_key)):
		press(name_of_key)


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


## A key of the phone goes down.
func press(name_of_key: StringName) -> void:
	var look: PhoneLook = _light.look()
	if look != null:
		look.press(name_of_key)
	ui.press(name_of_key)


# ---- what it says ------------------------------------------------------------------------------------------

func _on_message(character: int, words: String) -> void:
	ui.memory = PhoneMemory.of(_light.player.character)
	ui.receive(character, words)
	_beep("gsm_buzz")
	_beep("phone_sms")
	if not _light.is_reading:
		_light.player.show_message("PHONE_NEW_MESSAGE")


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
