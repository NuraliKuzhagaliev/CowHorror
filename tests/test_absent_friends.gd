extends GutTest
## Friends who stayed at home write while there is a network: the ones nobody plays, one at a time, three times an evening. Whoever
## writes back is answered twice at most. Behind the tree the answer does not go out any more.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.25


class World:
	extends Node3D
	var has_network: bool = true

	func has_phone_signal() -> bool:
		return has_network


var _world: World
var _friends: AbsentFriends
var _team: Array[Player] = []


func before_each() -> void:
	PhoneMemory.clear()
	_world = World.new()
	add_child(_world)
	_friends = AbsentFriends.create(_world, null)
	_friends.set_physics_process(false)


func after_each() -> void:
	_team.clear()
	_world.free()
	PhoneMemory.clear()


func _join(heroes: Array[int]) -> void:
	for hero: int in heroes:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(_team.size() + 1)
		player.character = hero
		_world.add_child(player)
		player.set_physics_process(false)
		_team.append(player)


func _run(seconds: float, moment: int) -> void:
	for step: int in roundi(seconds / STEP):
		_friends.tick(STEP, _team, moment)


func _inbox() -> Array[PhoneMessage]:
	return PhoneMemory.of(_team[0].character).inbox


func _from_home() -> Array[PhoneMessage]:
	return _inbox().filter(func(message: PhoneMessage) -> bool: return message.is_key and PhoneBook.is_friend_sms(message.text))


func _screen() -> PhoneScreen:
	return _team[0].pocket_light.get_node(^"PhoneScreen") as PhoneScreen


func test_only_those_who_stayed_at_home() -> void:
	assert_eq(AbsentFriends.of([] as Array[Player]), [] as Array[int])
	_join([0])
	assert_eq(AbsentFriends.of(_team), [1, 2, 3] as Array[int])
	_join([2])
	assert_eq(AbsentFriends.of(_team), [1, 3] as Array[int])
	_join([1])
	assert_eq(AbsentFriends.of(_team), [] as Array[int], "three of them are company enough")
	assert_eq(AbsentFriends.who_writes(AbsentFriends.Moment.START, _team), -1)


func test_three_messages_from_different_friends_and_the_words_are_on_the_screen() -> void:
	_join([0])
	watch_signals(_team[0])
	for moment: AbsentFriends.Moment in AbsentFriends.Moment.values():
		_run(AbsentFriends.AFTER[moment] + 1.0, moment)
		_run(3.0, moment)
	var got: Array[PhoneMessage] = _from_home()
	assert_eq(got.size(), 3, "each once")
	assert_eq(got.map(func(message: PhoneMessage) -> String: return message.number).filter(func(number: String) -> bool: return number == got[0].number).size(), 1)
	assert_signal_emit_count(_team[0], "message_requested", 3)
	var said: String = str(get_signal_parameters(_team[0], "message_requested", 0)[0])
	assert_string_contains(said, tr(got[2].text))
	assert_string_contains(said, tr(PlayerRegistry.CHARACTERS[1]))


func test_every_message_has_words_in_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for hero: int in 4:
			for part: String in PhoneBook.HOME_PARTS:
				var key: String = PhoneBook.friend_sms(hero, part)
				assert_ne(tr(key), key)
				assert_lte(tr(key).length(), 60, key)
		for key: String in PhoneMail.Ready.WORDS + ["AF_CAME", "AF_HELP", "AF_SENDING", "AF_NOT_SENT"]:
			assert_ne(tr(key), key)
	TranslationServer.set_locale(before)
	assert_false(PhoneBook.is_friend_sms("AF_HELP"))
	assert_false(PhoneBook.is_friend_sms("MSG_NO_SIGNAL"))


func test_a_ready_word_goes_out_and_is_answered_twice_at_most() -> void:
	_join([0])
	_run(2.0, AbsentFriends.Moment.START)
	_team[0].pocket_light.read(true)
	var ui: PhoneUi = _screen().ui
	for turn: int in 3:
		# What it said last is off the screen by then.
		ui._said_left = 0.0
		ui.home()
		ui.open(PhoneMail.new())
		ui.open(PhoneMail.Box.of(true))
		ui.top().chosen = _inbox().find(_from_home().back())
		ui.press(&"ok")
		ui.press(&"ok")
		assert_true(ui.top() is PhoneMail.Ready)
		_team[0].pocket_light.post._last_msec = -100000
		ui.press(&"ok")
		assert_false(ui.top() is PhoneMail.Ready, "sent")
		_run(AbsentFriends.THINKS + 0.5, -1)
	assert_eq(PhoneMemory.of(0).sent.size(), 3)
	var texts: Array = _from_home().map(func(message: PhoneMessage) -> String: return message.text)
	assert_eq(texts, ["AF_ALI_A2", "AF_ALI_A1", "AF_ALI_START"])


func test_nothing_comes_without_a_network() -> void:
	_join([0])
	_world.has_network = false
	_run(8.0, AbsentFriends.Moment.FENCE)
	assert_eq(_from_home().size(), 0)


func test_behind_the_tree_the_answer_is_not_sent() -> void:
	_join([0])
	var memory: PhoneMemory = PhoneMemory.of(0)
	_run(5.0, AbsentFriends.Moment.FENCE)
	_world.has_network = false
	var last: PhoneMessage = AbsentFriends.waits_for_an_answer(memory, _team)
	assert_eq(last, _from_home()[0])
	memory.unanswered = last
	_team[0].pocket_light.shine(PocketLight.Kind.PHONE)
	assert_false(_screen().ui.top() is PhoneUnsent, "as a torch it only shines")
	_team[0].pocket_light.read(true)
	var page: PhoneUnsent = _screen().ui.top() as PhoneUnsent
	assert_not_null(page)
	assert_null(memory.unanswered, "once")
	watch_signals(_screen().ui)
	page.tick(PhoneUnsent.SENDING * 0.5)
	assert_false(page.has_failed())
	page.tick(PhoneUnsent.SENDING)
	assert_true(page.has_failed())
	assert_signal_emitted_with_parameters(_screen().ui, "beeped", ["phone_fail"])
	page.tick(1.0)
	assert_signal_emit_count(_screen().ui, "beeped", 1)
	_screen().ui._said_left = 0.0
	_screen().ui.press(&"soft_r")
	assert_false(_screen().ui.top() is PhoneUnsent)


## A saved game begins behind the bridge with a new phone.
func test_after_a_saved_game_there_is_a_message_all_the_same() -> void:
	_join([3])
	var memory: PhoneMemory = PhoneMemory.of(3)
	var made: PhoneMessage = AbsentFriends.waits_for_an_answer(memory, _team)
	assert_not_null(made)
	assert_true(PhoneBook.is_friend_sms(made.text))
	assert_eq(AbsentFriends.waits_for_an_answer(memory, _team), made, "the same one")
	_join([0, 1])
	assert_null(AbsentFriends.waits_for_an_answer(memory, _team))
