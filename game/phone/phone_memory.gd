class_name PhoneMemory
extends RefCounted
## What the phone of this machine's hero remembers from one level to the next: messages, calls, the best snake, how it is
## set. A new game (or another hero) starts with the phone as `PhoneBook` has it. Nothing of it goes into a save.

const LONGEST_LIST: int = 20
const TONES: int = 3
const WALLPAPERS: int = 4
## The wallpaper of each hero at the beginning.
const PAPERS: Array[int] = [2, 0, 3, 1]
## The one clock of the story (minutes of the day), as the files of Arman's camera have it: five past eight under the
## bridge; the cut to the station (21:40, on the picture too); the bridge falls (his file 23:21); the road after it; he
## screams behind the tree (his last file 23:39); they have found the camera and play it; the farm, after midnight.
const EVENING: float = 1205.0
const AT_THE_STATION: float = 1300.0
const BRIDGE_FALLS: float = 1401.0
const ON_THE_ROAD: float = 1406.0
const HE_SCREAMS: float = 1419.0
const THE_TAPE_PLAYS: float = 1427.0
const AT_THE_FARM: float = 1452.0
const DAY: float = 1440.0

static var _current: PhoneMemory
## It was so late (minutes) when it was last set, and when that was (milliseconds of the machine): it goes on in the pocket.
static var _set_to: float = EVENING
static var _set_at: int = 0

var character: int = 0
var inbox: Array[PhoneMessage] = []
var sent: Array[PhoneMessage] = []
## The calls made, newest first: number, time and how many seconds were talked.
var calls: Array[PhoneMessage] = []
var snake_best: int = 0
## Behind the tree: what a friend at home wrote, and what cannot be answered any more (PhoneUnsent); null: nothing.
var unanswered: PhoneMessage
## They were told which keys drive it.
var is_explained: bool = false
## They were told that there is no network here (the bars on the screen say it from then on).
var knows_no_signal: bool = false
var key_tones: bool = true
var tone: int = 0
var wallpaper: int = 0
## The time of day in minutes; it goes on, past midnight too.
var minutes: float:
	get:
		return time_now()
var stopwatch: float = 0.0
var stopwatch_runs: bool = false


static func of(who: int) -> PhoneMemory:
	if _current == null or _current.character != who:
		_current = PhoneMemory.new()
		_current.character = who
		_current.inbox = PhoneBook.inbox_of(who)
		_current.snake_best = PhoneBook.SNAKE_BEST[who] if who >= 0 and who < PhoneBook.SNAKE_BEST.size() else 0
		_current.wallpaper = PAPERS[who] if who >= 0 and who < WALLPAPERS else 0
	return _current


static func clear() -> void:
	_current = null
	it_is(EVENING)


static func time_now() -> float:
	return _set_to + float(GameClock.msec() - _set_at) / 60000.0


## Every peer: a place of the story begins, at this time of the day.
static func it_is(time: float) -> void:
	_set_to = time
	_set_at = GameClock.msec()


## Every peer: it is at least so late by now.
static func it_is_past(time: float) -> void:
	if time_now() < time:
		it_is(time)


func unread() -> int:
	return inbox.filter(func(message: PhoneMessage) -> bool: return not message.is_read).size()


static func remember(list: Array[PhoneMessage], message: PhoneMessage) -> void:
	list.push_front(message)
	if list.size() > LONGEST_LIST:
		list.pop_back()
