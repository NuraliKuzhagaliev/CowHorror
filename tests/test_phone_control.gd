extends GutTest
## How the phone is used (Settings.phone_control): with the arrows, or with a cursor on its keys; its living keys; and a
## message typed on the keyboard while nobody walks.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player
var _screen: PhoneScreen
var _kept: String


func before_each() -> void:
	_kept = Settings.phone_control
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_screen = _player.pocket_light.get_node(^"PhoneScreen") as PhoneScreen
	_player.pocket_light.read(true)
	await wait_process_frames(2)


func after_each() -> void:
	PhoneMemory.clear()
	Settings.phone_control = _kept
	Settings.save()


func _look() -> PhoneLook:
	return _player.pocket_light.look()


func _key(code: Key, down: bool, sign: String = "") -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	event.unicode = sign.unicode_at(0) if sign != "" else 0
	return event


func _write() -> void:
	_screen.ui.open(PhoneMail.Write.to("1234567"))


func test_the_setting_is_kept_and_nonsense_falls_back_to_the_arrows() -> void:
	Settings.phone_control = Settings.PHONE_MOUSE
	Settings.save()
	Settings.phone_control = Settings.PHONE_ARROWS
	Settings.load_from_disk()
	assert_eq(Settings.phone_control, Settings.PHONE_MOUSE)
	Settings.phone_control = "telepathy"
	Settings.save()
	Settings.load_from_disk()
	assert_eq(Settings.phone_control, Settings.PHONE_ARROWS)


func test_the_menu_has_a_row_for_it() -> void:
	Settings.phone_control = Settings.PHONE_ARROWS
	var menu: SettingsMenu = add_child_autofree(SettingsMenu.new())
	var words: Array[Node] = menu.find_children("Word*", "OptionButton", true, false)
	var mine: Array[Node] = words.filter(func(word: Node) -> bool: return (word.get_parent().get_child(0) as Label).text == "SET_PHONE_CONTROL")
	assert_eq(mine.size(), 1)
	var row: OptionButton = mine[0] as OptionButton
	assert_eq(row.selected, 0)
	row.item_selected.emit(1)
	assert_eq(Settings.phone_control, Settings.PHONE_MOUSE)
	for key: String in ["SET_PHONE_CONTROL", "SET_PHONE_ARROWS", "SET_PHONE_MOUSE", "PHONE_HOW_MOUSE"]:
		assert_ne(tr(key), key)


func test_every_key_of_the_phone_is_on_the_model() -> void:
	for key: StringName in PhoneUi.KEYS:
		assert_true(_look().keys.has(key), key)


## A key stays in while it is held, and all of them come out when the phone is put away.
func test_a_key_goes_in_and_comes_out() -> void:
	_screen.press(&"5")
	assert_true(_look().keys.is_in(&"5"))
	assert_gt(_look().keys.heat(&"5"), _look().keys.heat(&"4"))
	_screen.press(&"up")
	assert_true(_look().keys.is_in(&"up"))
	var keys: LivingKeys = _look().keys
	_player.pocket_light.read(false)
	await wait_seconds(LivingKeys.LEAST_SEEN + 0.1)
	keys.tick(0.2)
	assert_false(keys.is_in(&"5"))


func test_the_point_under_the_cursor_finds_its_key() -> void:
	for key: StringName in [&"1", &"5", &"9", &"0", &"call", &"end", &"soft_l", &"soft_r", &"ok"]:
		var rest: Vector3 = _look().keys.rest_of(key)
		assert_eq(_look().key_at(Vector2(rest.x, rest.y)), key)
	var joystick: Vector3 = _look().keys.rest_of(&"ok")
	assert_eq(_look().key_at(Vector2(joystick.x, joystick.y + 0.0045)), &"up")
	assert_eq(_look().key_at(Vector2(joystick.x + 0.0045, joystick.y)), &"right")
	assert_eq(_look().key_at(Vector2(0.2, 0.2)), &"")


## The place on the picture and the place on the keys are the same point, there and back.
func test_the_picture_and_the_keys_agree() -> void:
	var size: Vector2 = Vector2(960.0, 540.0)
	var rest: Vector3 = _look().keys.rest_of(&"5")
	var seen: Vector3 = PhonePose.before_eyes(true) * Vector3(rest.x, rest.y, PhoneLook.KEYS_AT)
	var tall: float = tan(deg_to_rad(PhonePose.ANGLE) * 0.5)
	var at: Vector2 = size * 0.5 + Vector2(seen.x, -seen.y) / (-seen.z * tall) * size.y * 0.5
	assert_almost_eq(PhonePose.on_the_keys(at, size, PhonePose.ANGLE), Vector2(rest.x, rest.y), Vector2.ONE * 0.0002)


func test_a_message_is_typed_and_nobody_walks_meanwhile() -> void:
	_write()
	await wait_process_frames(2)
	assert_true(_player.keys_go_elsewhere())
	var page: PhoneMail.Write = _screen.ui.top() as PhoneMail.Write
	for sign: String in "Мы у wq":
		assert_true(_screen._type(_key(KEY_W, true, sign)), sign)
	assert_eq(page.text.to_lower(), "мы у wq")
	assert_false(_screen._type(_key(KEY_BACKSPACE, true)), "a key of the phone, not a letter")
	_screen.press(&"end")
	await wait_process_frames(2)
	assert_false(_player.keys_go_elsewhere(), "the feet are free again")


func test_putting_the_phone_away_gives_the_keys_back() -> void:
	_write()
	await wait_process_frames(2)
	assert_true(_player.keys_go_elsewhere())
	_player.pocket_light.read(false)
	await wait_process_frames(2)
	assert_false(_player.keys_go_elsewhere())


func test_the_brand_is_gone() -> void:
	assert_eq(FileAccess.get_file_as_string("res://localization/phone.csv").findn("telko"), -1)
	assert_eq(FileAccess.get_file_as_string("res://game/phone/apps/phone_settings.gd").findn("telko"), -1)


## Whatever the window, every key of the phone is in the picture while it is read.
func test_the_whole_phone_is_in_the_picture() -> void:
	for height: float in [540.0, 720.0, 768.0, 900.0, 1080.0, 1200.0, 1440.0, 2160.0]:
		var tall: float = tan(deg_to_rad(PhonePose.angle_for(height)) * 0.5)
		for key: StringName in PhoneUi.KEYS:
			var rest: Vector3 = _look().keys.rest_of(key)
			var seen: Vector3 = PhonePose.before_eyes(true) * rest
			assert_lt((absf(seen.y) + PhoneLook.KEY_HALF.y) / (-seen.z * tall), 1.0, "%s at %d" % [key, height])
		for corner: Vector2 in PhonePose.glass_in(Vector2(height * 1.6, height), PhonePose.angle_for(height)):
			assert_true(Rect2(0.0, 0.0, height * 1.6, height).has_point(corner))
