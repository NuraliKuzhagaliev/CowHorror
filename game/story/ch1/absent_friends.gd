class_name AbsentFriends
extends Node
## Nobody of the four is missing in a small team (docs/CHAPTER1_ALIVE.md, section 12, 10): the others stayed at home, and write to
## them while there is a network. Three messages an evening, one friend at a time: as they get on their bikes, at the petrol station,
## and with the last bar before the bridge. Whoever writes back is answered, twice at most. With three or four players nobody writes.
## Behind the tree the last of them cannot be answered any more (`waits_for_an_answer`, PhoneUnsent).
##
## The host decides; only text keys go over the network (PhonePost).

enum Moment { START, STATION, FENCE }

const NODE_NAME: String = "AbsentFriends"
const GROUP: StringName = &"absent_friends"
const TEAM_AT_MOST: int = 2
## The moment lasts so long before the phone buzzes (seconds), and no longer than this is it that moment.
const AFTER: Array[float] = [1.0, 2.0, 4.0]
const NO_LATER_THAN: Array[float] = [60.0, 14.0, 600.0]
## Whoever writes to them is answered in so many seconds, and never oftener than this in an evening.
const THINKS: float = 5.0
const ANSWERS_AT_MOST: int = 2

var _story: RiversideStory
var _sent: Dictionary[int, bool] = {}
var _moment: int = -1
var _moment_for: float = 0.0
## [peer, hero, seconds left], and how often each hero has answered each peer (peer * 10 + hero).
var _answers: Array[Array] = []
var _answered: Dictionary[int, int] = {}


static func create(level: Node, story: RiversideStory) -> AbsentFriends:
	var made: AbsentFriends = AbsentFriends.new()
	made.name = NODE_NAME
	made._story = story
	level.add_child(made)
	return made


func _ready() -> void:
	add_to_group(GROUP)


## Who stayed at home: nobody, when there are more than two of them on the road.
static func of(team: Array[Player]) -> Array[int]:
	var absent: Array[int] = []
	if team.is_empty() or team.size() > TEAM_AT_MOST:
		return absent
	for hero: int in PlayerRegistry.CHARACTERS.size():
		if not team.any(func(player: Player) -> bool: return player.character == hero):
			absent.append(hero)
	return absent


## Who of them writes then; -1: nobody.
static func who_writes(moment: Moment, team: Array[Player]) -> int:
	var absent: Array[int] = of(team)
	return absent[int(moment) % absent.size()] if not absent.is_empty() else -1


## The message behind the tree that waits for an answer: the last one that came, or the one they had by the bridge (a saved game
## does not keep the phones). Null: nobody is at home.
static func waits_for_an_answer(memory: PhoneMemory, team: Array[Player]) -> PhoneMessage:
	var hero: int = who_writes(Moment.FENCE, team)
	if hero < 0:
		return null
	for message: PhoneMessage in memory.inbox:
		if message.is_key and PhoneBook.is_friend_sms(message.text):
			return message
	var made: PhoneMessage = PhoneMessage.old(
		PhoneBook.number_of(hero), PhoneBook.friend_sms(hero, Moment.find_key(Moment.FENCE) as String), PhoneBook.DATE, "23:09")
	PhoneMemory.remember(memory.inbox, made)
	return made


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	tick(delta, _team(), _moment_of())


func _team() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool: return player.multiplayer == multiplayer)


## Host.
func tick(delta: float, team: Array[Player], moment: int) -> void:
	_moment_for = _moment_for + delta if moment == _moment else 0.0
	_moment = moment
	if moment >= 0 and not _sent.has(moment) and _moment_for >= AFTER[moment] and _moment_for <= NO_LATER_THAN[moment]:
		if moment == Moment.START or _story == null or _story.talk.is_over():
			_sent[moment] = true
			_write(moment as Moment, team)
	for waiting: Array in _answers.duplicate():
		waiting[2] = float(waiting[2]) - delta
		if float(waiting[2]) <= 0.0:
			_answers.erase(waiting)
			_answer(int(waiting[0]), int(waiting[1]), team)


func _moment_of() -> int:
	match _story.phase:
		RiversideStory.Phase.GATHER:
			return Moment.START if _story.is_met() else -1
		RiversideStory.Phase.SHOPPING:
			return Moment.STATION
		RiversideStory.Phase.TO_BRIDGE:
			return Moment.FENCE
	return -1


func _write(moment: Moment, team: Array[Player]) -> void:
	var hero: int = who_writes(moment, team)
	for player: Player in team:
		if hero >= 0:
			player.pocket_light.post.bring_from_home(hero, PhoneBook.friend_sms(hero, Moment.find_key(moment) as String))


## Host: this player has written to a hero whom nobody plays (PhonePost).
func host_written(from: Player, hero: int) -> void:
	if not multiplayer.is_server() or from.multiplayer != multiplayer:
		return
	var team: Array[Player] = _team()
	var peer: int = from.get_multiplayer_authority()
	if not of(team).has(hero) or _answers.any(func(waiting: Array) -> bool: return int(waiting[0]) == peer and int(waiting[1]) == hero):
		return
	if int(_answered.get(peer * 10 + hero, 0)) < ANSWERS_AT_MOST:
		_answers.append([peer, hero, THINKS])


func _answer(peer: int, hero: int, team: Array[Player]) -> void:
	for player: Player in team:
		if player.get_multiplayer_authority() == peer and of(team).has(hero):
			var turn: int = int(_answered.get(peer * 10 + hero, 0)) + 1
			_answered[peer * 10 + hero] = turn
			player.pocket_light.post.bring_from_home(hero, PhoneBook.friend_sms(hero, "A%d" % turn))
