extends GutTest
## The button phone (docs/story/SCRIPT_CH1_2026-12-25.md, the basic item): dialling, no service, and the radio in it.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player
var _screen: PhoneScreen


## A world where the phone has a network, or has none.
class World:
	extends Node3D
	var has_network: bool = true

	func has_phone_signal() -> bool:
		return has_network


var _world: World


func before_each() -> void:
	_world = add_child_autofree(World.new())
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_world.add_child(_player)
	_screen = _player.pocket_light.get_node(^"PhoneScreen") as PhoneScreen


func after_each() -> void:
	PhoneMemory.clear()


func _keys(names: Array[StringName]) -> void:
	for name_of_key: StringName in names:
		_screen.press(name_of_key)


func _type(number: String) -> void:
	for digit: String in number:
		_screen.press(StringName(digit))


## Whoever reads has the phone before the face; the light key only shines with it.
func test_reading_and_shining_are_two_things() -> void:
	assert_false(_screen.visible)
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_true(_screen.visible)
	assert_false(_player.pocket_light.is_reading, "a torch: the digits stay the belt's, the feet run")
	_player.pocket_light.read(true)
	assert_true(_player.pocket_light.is_reading)
	assert_true(_player.pocket_light.is_shining())
	_player.pocket_light.read(false)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE, "away at once")
	assert_false(_player.pocket_light.is_reading)
	assert_false(_screen.visible)


func test_putting_it_away_ends_the_call() -> void:
	_player.pocket_light.read(true)
	_type("112")
	_screen.press(&"call")
	assert_true(_screen.ui.top() is PhoneCall)
	_player.pocket_light.read(false)
	assert_true(_screen.ui.top() is PhoneHome)


func test_whoever_reads_walks_slowly_and_does_not_run() -> void:
	var walk: float = _player._target_velocity(Vector2.UP).length()
	_player.pocket_light.read(true)
	assert_almost_eq(_player._target_velocity(Vector2.UP).length(), walk * Player.READING_PACE, 0.01)
	_player.pocket_light.shine(PocketLight.Kind.NONE)
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_almost_eq(_player._target_velocity(Vector2.UP).length(), walk, 0.01)


func test_nobody_reads_with_something_heavy_in_both_hands() -> void:
	_player.pocket_light.read(true)
	_player.inventory.model.heavy = "Canister"
	_player.pocket_light._process(0.02)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	_player.pocket_light.read(true)
	assert_false(_player.pocket_light.is_reading)
	_player.inventory.model.heavy = ""


## One clock for the phone, the picture of the cut and the files of Arman's camera.
func test_the_phone_says_the_time_of_the_story() -> void:
	assert_eq(_screen.ui.clock(), "20:05")
	assert_eq(_screen.ui.date(), PhoneBook.DATE)
	PhoneMemory.it_is(PhoneMemory.AT_THE_STATION)
	assert_eq(_screen.ui.clock(), (load("res://levels/riverside_road/riverside_road.gd") as GDScript).get_script_constant_map()["CLOCK_AFTER_CUT"])
	var files: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(CameraFiles.FOLDERS)) as Dictionary)["files"]
	var at: Callable = func(id: String) -> float:
		var words: PackedStringArray = String(files[id]["time"]).split(":")
		return float(words[0]) * 60.0 + float(words[1])
	assert_eq(at.call("VID_03_BRIDGE"), PhoneMemory.BRIDGE_FALLS)
	assert_between(float(at.call("VID_01_BRIDGE")), PhoneMemory.EVENING, PhoneMemory.EVENING + 6.0)
	assert_eq(at.call("VID_04_TREE"), PhoneMemory.HE_SCREAMS)
	PhoneMemory.it_is_past(PhoneMemory.THE_TAPE_PLAYS)
	assert_eq(_screen.ui.clock(), "23:47")
	PhoneMemory.it_is_past(PhoneMemory.BRIDGE_FALLS)
	assert_eq(_screen.ui.clock(), "23:47", "it never goes back")
	PhoneMemory.it_is(PhoneMemory.AT_THE_FARM)
	assert_eq(_screen.ui.clock(), "00:12")
	assert_eq(_screen.ui.date(), PhoneBook.NEXT_DATE)
	PhoneMemory._set_at -= 180000
	assert_eq(_screen.ui.clock(), "00:15", "it goes on in the pocket")


func test_which_keys_are_the_phones() -> void:
	var event: InputEventKey = InputEventKey.new()
	for pair: Array in [[KEY_7, &"7"], [KEY_KP_3, &"3"], [KEY_UP, &"up"], [KEY_ENTER, &"ok"], [KEY_BACKSPACE, &"soft_r"], [KEY_W, &""], [KEY_ESCAPE, &""]]:
		event.physical_keycode = pair[0]
		assert_eq(PhoneScreen.key_of(event), pair[1], OS.get_keycode_string(pair[0]))


func test_the_lamp_goes_out_and_the_phone_stays() -> void:
	_player.pocket_light.read(true)
	_player.flashlight.toggle()
	assert_false(_player.pocket_light.is_shining())
	assert_true(_player.pocket_light.is_reading)
	_keys([&"ok", &"8"])
	assert_true(_player.pocket_light.is_shining(), "from the menu")


func test_a_number_has_an_end() -> void:
	_player.pocket_light.read(true)
	_type("12345678901234567")
	var dial: PhoneDial = _screen.ui.top() as PhoneDial
	assert_eq(dial.digits.length(), PhoneDial.LONGEST)
	for _digit: int in PhoneDial.LONGEST:
		_screen.press(&"soft_r")
	assert_true(_screen.ui.top() is PhoneHome)


func test_a_call_rings_and_is_answered_or_not() -> void:
	_player.pocket_light.read(true)
	_screen._process(0.0)
	_type("112")
	_screen.press(&"call")
	var call: PhoneCall = _screen.ui.top() as PhoneCall
	assert_eq(call.phase, PhoneCall.Phase.DIAL)
	call.tick(PhoneCall.DIAL_SECONDS + 0.1)
	assert_eq(call.phase, PhoneCall.Phase.RINGING)
	call.tick(3.0)
	assert_eq(call.phase, PhoneCall.Phase.TALK)
	_screen.press(&"end")
	assert_eq(_screen.ui.memory.calls.size(), 1)
	_type("999")
	_screen.press(&"call")
	call = _screen.ui.top() as PhoneCall
	call.tick(PhoneCall.DIAL_SECONDS + 0.1)
	assert_eq(call.phase, PhoneCall.Phase.VOICE, "no such number")
	call.tick(PhoneCall.VOICE_SECONDS + 0.1)
	assert_false(_screen.ui.top() is PhoneCall)


func test_without_a_network_nothing_rings_and_nothing_is_sent() -> void:
	_world.has_network = false
	_player.pocket_light.read(true)
	_type("112")
	_screen.press(&"call")
	assert_eq((_screen.ui.top() as PhoneCall).phase, PhoneCall.Phase.NO_SERVICE)
	_screen.press(&"end")
	_screen.ui.send(PhoneBook.number_of(1), "hello")
	assert_eq(_screen.ui.memory.sent.size(), 0)


# ---- messages ----------------------------------------------------------------------------------------------

func test_a_key_goes_through_its_letters() -> void:
	TranslationServer.set_locale("en")
	_player.pocket_light.read(true)
	var page: PhoneMail.Write = PhoneMail.Write.to(PhoneBook.number_of(1))
	_screen.ui.open(page)
	_keys([&"4", &"4"])
	page.tick(PhoneMail.Write.AGAIN_SECONDS + 0.1)
	_keys([&"4", &"4", &"4"])
	assert_eq(page.text, "Hi", "the first letter is big by itself")
	_screen.press(&"soft_r")
	assert_eq(page.text, "H")
	_screen.press(&"star")
	_screen.press(&"star")
	_screen.press(&"2")
	assert_eq(page.text, "Hа", "the other alphabet")


func test_a_message_is_never_too_long() -> void:
	_player.pocket_light.read(true)
	var page: PhoneMail.Write = PhoneMail.Write.to(PhoneBook.number_of(1))
	_screen.ui.open(page)
	page.text = "x".repeat(PhoneMail.LONGEST)
	_screen.press(&"2")
	assert_eq(page.text.length(), PhoneMail.LONGEST)


func _friend(character: int) -> Player:
	var friend: Player = PLAYER.instantiate() as Player
	friend.name = "2"
	friend.character = character
	_world.add_child(friend)
	return friend


func test_a_message_reaches_the_one_it_is_for() -> void:
	var friend: Player = _friend(2)
	# Played on this machine, so that the host can reach them.
	friend.set_multiplayer_authority(1)
	var came: Array[String] = []
	friend.pocket_light.post.came.connect(func(_from: int, words: String) -> void: came.append(words))
	var post: PhonePost = _player.pocket_light.post
	post.send(2, "[b]hi[/b]\n\t" + char(0x202E) + "дом")
	assert_eq(came, ["[b]hi[/b]дом"] as Array[String], "plain words: no control signs")
	post.send(2, "again")
	assert_eq(came.size(), 1, "not two at once")
	post._last_msec = -10000
	_world.has_network = false
	post.send(2, "no network")
	assert_eq(came.size(), 1)
	_world.has_network = true
	post.send(3, "nobody plays her")
	post.send(0, "to myself")
	assert_eq(came.size(), 1)


func test_a_message_lies_in_the_inbox_unread() -> void:
	var before: int = PhoneMemory.of(_player.character).unread()
	_player.pocket_light.post.came.emit(1, "PHONE_MOM")
	var memory: PhoneMemory = PhoneMemory.of(_player.character)
	assert_eq(memory.unread(), before + 1)
	assert_eq(memory.inbox[0].words(), "PHONE_MOM", "somebody's words are never taken for a key")


# ---- the other screens -------------------------------------------------------------------------------------

func test_every_screen_of_the_menu_opens_and_draws() -> void:
	_player.pocket_light.read(true)
	_screen.press(&"ok")
	for number: int in range(1, 10):
		_screen.press(StringName(str(number)))
		await wait_process_frames(1)
		if _screen.ui.stack.size() > 2:
			_screen.press(&"soft_r")
		assert_true(_screen.ui.top() is PhoneMenu, "back in the menu after %d" % number)
		_screen.ui._said_left = 0.0


func test_the_snake_eats_grows_and_dies() -> void:
	var ui: PhoneUi = autofree(PhoneUi.new())
	var snake: PhoneSnake = PhoneSnake.new()
	ui.open(snake)
	snake.food = snake.body[0] + Vector2i.RIGHT
	snake.step()
	assert_eq(snake.score, 1)
	assert_eq(snake.body.size(), 5)
	snake.key(&"left")
	snake.step()
	assert_false(snake.is_dead, "it does not turn round into itself")
	ui.memory.snake_best = 0
	for _step: int in PhoneSnake.FIELD.x:
		snake.food = Vector2i(1, 1)
		snake.step()
		if snake.is_dead:
			break
	assert_true(snake.is_dead, "the wall")
	assert_eq(ui.memory.snake_best, snake.score)


func test_the_calculator() -> void:
	var ui: PhoneUi = autofree(PhoneUi.new())
	var calc: PhoneCalc = PhoneCalc.new()
	ui.open(calc)
	for name_of_key: StringName in [&"1", &"2", &"up", &"3", &"right", &"2", &"ok"] as Array[StringName]:
		calc.key(name_of_key)
	assert_eq(calc.shown, "30")
	for name_of_key: StringName in [&"left", &"0", &"ok"] as Array[StringName]:
		calc.key(name_of_key)
	assert_eq(calc.shown, "0", "nothing breaks")


func test_the_radio_has_stations_only_with_the_masts() -> void:
	var ui: PhoneUi = autofree(PhoneUi.new())
	var radio: PhoneRadioFm = PhoneRadioFm.new()
	ui.open(radio)
	assert_ne(radio.station(), "")
	ui.bars = 0
	assert_eq(radio.station(), "")


func test_every_hero_has_a_case_and_number_of_their_own() -> void:
	for hero: int in PlayerRegistry.CHARACTERS.size():
		assert_false(PhoneBook.contacts_of(hero).has(PhoneBook.number_of(hero)))
		assert_eq(PhoneBook.hero_of(PhoneBook.number_of(hero)), hero)
		var look: PhoneLook = autofree(PhoneLook.new())
		look.dress(PhoneLook.case_of(hero))
		assert_eq(look._case, PhoneBook.CASES[hero])


func test_the_radio_reaches_the_phones_of_those_far_away_only() -> void:
	var friend: Player = PLAYER.instantiate() as Player
	friend.name = "2"
	_world.add_child(friend)
	var frames: PackedVector2Array = PackedVector2Array()
	frames.resize(480)
	frames.fill(Vector2.ONE * 0.2)
	_player.global_position = Vector3(200.0, 0.0, 0.0)
	friend.global_position = Vector3.ZERO
	var radio: PhoneRadio = _player.pocket_light.radio
	radio.deliver(friend, frames)
	assert_false(friend.pocket_light.radio.is_receiving(), "not on the air")
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_true(radio.can_talk())
	radio.talk(true)
	radio.deliver(friend, frames)
	assert_true(friend.pocket_light.radio.is_receiving(), "two hundred metres away, the phone in the pocket")
	friend.pocket_light.radio._heard_msec = -10000
	_player.global_position = Vector3(3.0, 0.0, 0.0)
	radio.deliver(friend, frames)
	assert_false(friend.pocket_light.radio.is_receiving(), "beside each other one hears the voice itself")
	_player.global_position = Vector3(200.0, 0.0, 0.0)
	_player.pocket_light.shine(PocketLight.Kind.NONE)
	assert_false(radio.can_talk())
	radio.deliver(friend, frames)
	assert_false(friend.pocket_light.radio.is_receiving(), "put away")


func test_the_phone_on_the_air_is_a_noise_for_the_monsters() -> void:
	var heard: Array[Vector3] = []
	var listen: Callable = func(at: Vector3, _radius: float, _kind: int, _peer: int) -> void: heard.append(at)
	var system: NoiseSystem = add_child_autofree(NoiseSystem.new())
	system.noise_made.connect(listen)
	_player.pocket_light.radio.talk(true)
	await wait_process_frames(2)
	assert_eq(heard.size(), 0, "the phone is in the pocket")
	assert_false(_player.pocket_light.radio.is_on_air)
	_player.pocket_light.radio.talk(false)
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	_player.pocket_light.radio.talk(true)
	await wait_process_frames(2)
	assert_eq(heard.size(), 1, "one crackle, not one every frame")
